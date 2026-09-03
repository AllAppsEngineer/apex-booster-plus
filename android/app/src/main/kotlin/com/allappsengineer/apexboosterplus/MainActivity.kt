package com.allappsengineer.apexboosterplus
import android.Manifest
import android.app.Activity
import android.app.ActivityManager
import android.app.NotificationManager
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.AdaptiveIconDrawable
import android.graphics.drawable.BitmapDrawable
import android.media.projection.MediaProjectionManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.activity.result.ActivityResult
import androidx.activity.result.ActivityResultLauncher
import androidx.activity.result.contract.ActivityResultContracts
import androidx.core.content.ContextCompat
import androidx.media3.common.util.UnstableApi
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec
import java.io.ByteArrayOutputStream
import java.io.File

@UnstableApi
class MainActivity : FlutterFragmentActivity() {
    private val overlayManager get() = FloatingOverlayManager.getInstance(applicationContext)
    private val videoCardExporter by lazy { VideoCardExporter(applicationContext) }
    private var _previousFilter: Int? = null
    private var _focusModeActivatedByApp: Boolean = false
    private var overlayChannel: MethodChannel? = null
    private var _pendingOverlayTap = false

    // Holds the pending Flutter result while waiting for MediaProjection consent.
    private var pendingCaptureResult: MethodChannel.Result? = null

    // Mode requested via armSession — screenshot or video — carried across
    // the consent round-trip so captureResultLauncher's callback can forward
    // it to ScreenCaptureService. Defaults to screenshot for safety.
    private var pendingSessionMode: String = ScreenCaptureService.MODE_SCREENSHOT

    // SOCIAL-U7B: video recording cap requested via armSession, carried
    // across the same consent round-trip as pendingSessionMode. Only used
    // when pendingSessionMode == MODE_VIDEO; defaults to the service's
    // default duration for safety.
    private var pendingVideoDurationMs: Long = ScreenCaptureService.DEFAULT_VIDEO_DURATION_MS

    // Activity Result launcher for MediaProjection consent dialog.
    private lateinit var captureResultLauncher: ActivityResultLauncher<Intent>

    // AUDIO-CAPTURE-U2.7: requested BEFORE the MediaProjection consent dialog
    // for video sessions — best-effort/fire-and-forget (a denial just means
    // InternalAudioRecorder no-ops later; video is never blocked or gated by
    // this). Order is load-bearing: RECORD_AUDIO must be resolved before
    // consent, and consent before the foreground service starts, so
    // ScreenCaptureService.onStartCommand() knows whether to declare the
    // MICROPHONE foreground service type on its very first startForeground()
    // call — that type can never be added to an already-running FGS.
    private lateinit var audioPermissionLauncher: ActivityResultLauncher<String>

    // AUDIO-CAPTURE-U2.7: still used to gate diagnostic-artifact retention
    // (see InternalAudioRecorder/ClipAudioMuxer's diagnosticsEnabled) and the
    // release-only orphan sweep below — no longer gates whether RECORD_AUDIO
    // is ever requested at all. Checked at runtime via
    // ApplicationInfo.FLAG_DEBUGGABLE instead of BuildConfig.DEBUG — this
    // project doesn't enable Gradle's buildConfig feature.
    private fun isDebuggableBuild(): Boolean =
        (applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0

    // AUDIO-CAPTURE-U2.6: entries left in PROCESSING for at least this long
    // (crash, kill, or an unresolved mux) are demoted to READY_WITHOUT_AUDIO
    // by the startup recovery sweep below. AUDIO-CAPTURE-U2.7: also the
    // minimum age for the orphan artifact sweep below (same constant — both
    // exist to reclaim state stuck since at least the same crash/kill).
    private val staleAudioProcessingTimeoutMs = 120_000L

    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        super.onCreate(savedInstanceState)

        // AUDIO-CAPTURE-U2.6: startup recovery sweep — never recreates a
        // deleted entry, never re-triggers a mux; pure index cleanup, safe
        // to run unconditionally (a no-op when nothing is stale).
        val clipIndexStore = ClipIndexStore.getInstance(applicationContext)
        runCatching {
            val recoveredIds = clipIndexStore
                .recoverStaleAudioProcessing(System.currentTimeMillis(), staleAudioProcessingTimeoutMs)
            if (recoveredIds.isNotEmpty()) {
                android.util.Log.d("AudioProcessingRecovery", "recovered stale PROCESSING ids=$recoveredIds")
            }
        }

        // AUDIO-CAPTURE-U2.7: release-only — reclaims WAV/M4A/.part artifacts
        // orphaned by a crash or kill in a previous process. Debug builds
        // skip this entirely so every artifact stays available for manual
        // inspection, exactly like before this checkpoint.
        if (!isDebuggableBuild()) {
            runCatching {
                OrphanAudioArtifactCleanup.sweep(
                    context = applicationContext,
                    protectedPaths = clipIndexStore.allVideoClipPaths(),
                    nowMillis = System.currentTimeMillis(),
                    minAgeMs = staleAudioProcessingTimeoutMs,
                )
            }
        }

        audioPermissionLauncher = registerForActivityResult(
            ActivityResultContracts.RequestPermission()
        ) { granted ->
            android.util.Log.d(
                "InternalAudioRecorder",
                "permission ${if (granted) "granted" else "denied"} (runtime request result)",
            )
            // AUDIO-CAPTURE-U2.7: proceed to MediaProjection consent
            // regardless of outcome — RECORD_AUDIO is best-effort and must
            // never block or delay the video session itself.
            proceedToProjectionConsent()
        }
        captureResultLauncher = registerForActivityResult(
            ActivityResultContracts.StartActivityForResult()
        ) { result: ActivityResult ->
            if (result.resultCode == Activity.RESULT_OK && result.data != null) {
                // AUDIO-CAPTURE-U2.7: RECORD_AUDIO was already resolved
                // (granted, denied, or not applicable) before this consent
                // dialog was even shown — see armSession/proceedToProjectionConsent.
                // Screenshot sessions never request audio.
                val audioGranted = pendingSessionMode == ScreenCaptureService.MODE_VIDEO &&
                    ContextCompat.checkSelfPermission(this, Manifest.permission.RECORD_AUDIO) ==
                    PackageManager.PERMISSION_GRANTED

                // Arm the session service — it stays idle/armed until captureNow() is
                // triggered later from the native A+ mini-menu. No capture happens
                // here, no overlay is hidden, no task is moved to background.
                val serviceIntent = Intent(this, ScreenCaptureService::class.java).apply {
                    putExtra(ScreenCaptureService.EXTRA_RESULT_CODE, result.resultCode)
                    putExtra(ScreenCaptureService.EXTRA_RESULT_DATA, result.data)
                    putExtra(ScreenCaptureService.EXTRA_SESSION_MODE, pendingSessionMode)
                    putExtra(ScreenCaptureService.EXTRA_VIDEO_DURATION_MS, pendingVideoDurationMs)
                    putExtra(ScreenCaptureService.EXTRA_AUDIO_PERMISSION_GRANTED, audioGranted)
                }
                startForegroundService(serviceIntent)
                pendingCaptureResult?.success(true)
                pendingCaptureResult = null
            } else {
                // User denied or cancelled — clean shutdown, no retry.
                pendingCaptureResult?.success(false)
                pendingCaptureResult = null
            }
        }
    }

    // AUDIO-CAPTURE-U2.7: extracted so armSession can call it directly when
    // RECORD_AUDIO is already resolved (granted, or not applicable for
    // screenshot mode), and audioPermissionLauncher's callback can call it
    // after the permission dialog resolves either way.
    private fun proceedToProjectionConsent() {
        val mpm = getSystemService(MEDIA_PROJECTION_SERVICE) as MediaProjectionManager
        captureResultLauncher.launch(mpm.createScreenCaptureIntent())
    }

    override fun onNewIntent(intent: android.content.Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (intent.getBooleanExtra("apex_overlay_tap", false)) {
            android.util.Log.d("OverlayTap", "native tap via intent received")
            // Defer delivery to onResume() — Flutter may not be resumed yet.
            _pendingOverlayTap = true
        }
    }

    override fun onResume() {
        super.onResume()
        // Register direct callback so foreground taps bypass the Intent path.
        overlayManager.setDartCallback {
            android.util.Log.d("OverlayTap", "native dart callback sent")
            overlayChannel?.invokeMethod("onOverlayTapped", null)
        }
        // Deliver any tap that arrived via Intent while Flutter was not ready.
        deliverPendingOverlayTap()
    }

    override fun onPause() {
        super.onPause()
        // Clear callback so the next tap falls back to the Intent path.
        overlayManager.setDartCallback(null)
    }

    private fun deliverPendingOverlayTap() {
        if (!_pendingOverlayTap) return
        _pendingOverlayTap = false
        android.util.Log.d("OverlayTap", "native dart callback sent (deferred)")
        overlayChannel?.invokeMethod("onOverlayTapped", null)
    }

    override fun onDestroy() {
        super.onDestroy()
        if (isFinishing) overlayManager.hide()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // APP-PICKER-PERF-U1: getInstalledApplications(), getLaunchIntentForPackage(),
        // getApplicationLabel() (below) and getApplicationIcon() (in "getAppIcon")
        // are PackageManager calls that can block for several seconds on the
        // first cold invocation after a process start, on devices with many
        // installed packages. Running this channel on a Flutter-managed
        // background TaskQueue (instead of the default platform/main thread)
        // keeps that blocking work off the UI thread. MethodChannel.Result
        // callbacks are safe to invoke from this queue — the engine marshals
        // the reply back itself; this is the officially supported pattern for
        // background platform channels, no extra thread-hopping needed.
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.allappsengineer.apex_booster_plus/apps",
            StandardMethodCodec.INSTANCE,
            flutterEngine.dartExecutor.binaryMessenger.makeBackgroundTaskQueue()
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "getInstalledApps" -> {
                    try {
                        val startNanos = System.nanoTime()
                        val pm = packageManager
                        val selfPkg = packageName
                        val apps = pm.getInstalledApplications(0)
                            .filter { info ->
                                val isSystem =
                                    (info.flags and ApplicationInfo.FLAG_SYSTEM) != 0
                                val hasLauncher =
                                    pm.getLaunchIntentForPackage(info.packageName) != null
                                !isSystem && hasLauncher && info.packageName != selfPkg
                            }
                            .map { info ->
                                @Suppress("DEPRECATION")
                                val isGame = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                                    info.category == ApplicationInfo.CATEGORY_GAME
                                } else {
                                    (info.flags and ApplicationInfo.FLAG_IS_GAME) != 0
                                }
                                mapOf(
                                    "appName" to pm.getApplicationLabel(info).toString(),
                                    "packageName" to info.packageName,
                                    "isGame" to isGame,
                                )
                            }
                            .sortedBy { it["appName"] as String }
                        if (isDebuggableBuild()) {
                            val durationMs = (System.nanoTime() - startNanos) / 1_000_000
                            android.util.Log.d(
                                "InstalledAppsPerf",
                                "getInstalledApps count=${apps.size} durationMs=$durationMs",
                            )
                        }
                        result.success(apps)
                    } catch (e: Exception) {
                        result.error("GET_APPS_ERROR", e.message, null)
                    }
                }

                "getAppIcon" -> {
                    val pkg = call.argument<String>("packageName")
                    if (pkg.isNullOrEmpty()) {
                        result.success(null)
                        return@setMethodCallHandler
                    }
                    try {
                        val drawable = packageManager.getApplicationIcon(pkg)
                        val bitmap: Bitmap = when {
                            Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                                    drawable is AdaptiveIconDrawable -> {
                                val size = 108
                                val bmp = Bitmap.createBitmap(
                                    size, size, Bitmap.Config.ARGB_8888
                                )
                                val canvas = Canvas(bmp)
                                drawable.setBounds(0, 0, size, size)
                                drawable.draw(canvas)
                                bmp
                            }
                            drawable is BitmapDrawable -> drawable.bitmap
                            else -> {
                                val w = drawable.intrinsicWidth.coerceAtLeast(1)
                                val h = drawable.intrinsicHeight.coerceAtLeast(1)
                                val bmp = Bitmap.createBitmap(
                                    w, h, Bitmap.Config.ARGB_8888
                                )
                                val canvas = Canvas(bmp)
                                drawable.setBounds(0, 0, w, h)
                                drawable.draw(canvas)
                                bmp
                            }
                        }
                        val stream = ByteArrayOutputStream()
                        bitmap.compress(Bitmap.CompressFormat.PNG, 85, stream)
                        result.success(stream.toByteArray())
                    } catch (e: PackageManager.NameNotFoundException) {
                        result.success(null)
                    } catch (e: Exception) {
                        result.success(null)
                    }
                }

                "getAppVersion" -> {
                    try {
                        @Suppress("DEPRECATION")
                        val versionName = packageManager.getPackageInfo(packageName, 0).versionName
                        result.success(versionName)
                    } catch (e: Exception) {
                        result.error("VERSION_ERROR", e.message, null)
                    }
                }

                "openUrl" -> {
                    val url = call.argument<String>("url")
                    val uri = url?.let { Uri.parse(it) }
                    if (url.isNullOrEmpty() || uri?.scheme != "https") {
                        result.error("INVALID_URL", "url must be a non-empty https URL", null)
                        return@setMethodCallHandler
                    }
                    // APP-PICKER-PERF-U1: this channel's handler runs on a background
                    // TaskQueue (see channel construction above), but openUrl starts an
                    // Activity and belongs on the UI thread like before — the handler
                    // itself does not reply again after scheduling this.
                    runOnUiThread {
                        try {
                            val intent = Intent(Intent.ACTION_VIEW, uri)
                            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            startActivity(intent)
                            result.success(null)
                        } catch (e: ActivityNotFoundException) {
                            result.error("ACTIVITY_NOT_FOUND", "No app can open this URL", null)
                        } catch (e: Exception) {
                            result.error("OPEN_URL_ERROR", e.message, null)
                        }
                    }
                }

                "launchApp" -> {
                    val pkg = call.argument<String>("packageName")
                    if (pkg.isNullOrEmpty()) {
                        result.error("INVALID_PACKAGE", "packageName is required", null)
                        return@setMethodCallHandler
                    }
                    // APP-PICKER-PERF-U1: same reasoning as openUrl above — launchApp
                    // starts an Activity and belongs on the UI thread; the handler
                    // itself does not reply again after scheduling this.
                    runOnUiThread {
                        try {
                            val intent = packageManager.getLaunchIntentForPackage(pkg)
                            if (intent == null) {
                                result.error("APP_NOT_FOUND", "No launcher intent for $pkg", null)
                            } else {
                                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                startActivity(intent)
                                result.success(null)
                            }
                        } catch (e: Exception) {
                            result.error("LAUNCH_ERROR", e.message, null)
                        }
                    }
                }

                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.allappsengineer.apex_booster_plus/metrics"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "getMemoryInfo" -> {
                    try {
                        val am = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
                        val memInfo = ActivityManager.MemoryInfo()
                        am.getMemoryInfo(memInfo)
                        result.success(
                            mapOf(
                                "availableBytes" to memInfo.availMem,
                                "totalBytes" to memInfo.totalMem,
                                "lowMemory" to memInfo.lowMemory,
                                "thresholdBytes" to memInfo.threshold,
                            )
                        )
                    } catch (e: Exception) {
                        result.error("MEMORY_ERROR", e.message, null)
                    }
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.allappsengineer.apex_booster_plus/focus_mode"
        ).setMethodCallHandler { call, result ->
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            when (call.method) {
                "isPermissionGranted" -> {
                    result.success(nm.isNotificationPolicyAccessGranted)
                }

                "openSettings" -> {
                    try {
                        val intent = Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS)
                        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(intent)
                        result.success(null)
                    } catch (e: Exception) {
                        result.success(null)
                    }
                }

                "saveAndEnable" -> {
                    if (!nm.isNotificationPolicyAccessGranted) {
                        result.error("NO_PERMISSION", "ACCESS_NOTIFICATION_POLICY not granted", null)
                        return@setMethodCallHandler
                    }
                    try {
                        _previousFilter = nm.currentInterruptionFilter
                        _focusModeActivatedByApp = true
                        nm.setInterruptionFilter(NotificationManager.INTERRUPTION_FILTER_ALARMS)
                        result.success(null)
                    } catch (e: SecurityException) {
                        _focusModeActivatedByApp = false
                        _previousFilter = null
                        result.error("SET_FILTER_ERROR", e.message, null)
                    } catch (e: Exception) {
                        _focusModeActivatedByApp = false
                        _previousFilter = null
                        result.error("SET_FILTER_ERROR", e.message, null)
                    }
                }

                "restore" -> {
                    if (!_focusModeActivatedByApp) {
                        result.success(null)
                        return@setMethodCallHandler
                    }
                    try {
                        if (nm.isNotificationPolicyAccessGranted) {
                            val target = _previousFilter ?: NotificationManager.INTERRUPTION_FILTER_ALL
                            nm.setInterruptionFilter(target)
                        }
                    } catch (e: Exception) {
                        // silent — no-op on failure
                    } finally {
                        _focusModeActivatedByApp = false
                        _previousFilter = null
                        result.success(null)
                    }
                }

                else -> result.notImplemented()
            }
        }

        val apexOverlayCh = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "apex/overlay"
        )
        overlayChannel = apexOverlayCh
        apexOverlayCh.setMethodCallHandler { call, result ->
            when (call.method) {
                "bringToForeground" -> {
                    try {
                        val intent = Intent(this, MainActivity::class.java)
                        intent.addFlags(
                            Intent.FLAG_ACTIVITY_REORDER_TO_FRONT or
                            Intent.FLAG_ACTIVITY_NEW_TASK
                        )
                        startActivity(intent)
                        result.success(null)
                    } catch (e: Exception) {
                        result.success(null)
                    }
                }
                "isOverlayPermissionGranted" -> {
                    result.success(overlayManager.isPermissionGranted())
                }
                "openOverlayPermissionSettings" -> {
                    try {
                        val intent = Intent(
                            Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                            android.net.Uri.parse("package:$packageName")
                        )
                        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(intent)
                        result.success(null)
                    } catch (e: Exception) {
                        result.success(null)
                    }
                }
                "showFloating" -> {
                    result.success(overlayManager.show())
                }
                "hideFloating" -> {
                    overlayManager.hide()
                    result.success(null)
                }
                "isFloatingShowing" -> {
                    result.success(overlayManager.isShowing())
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "apex/capture"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "armSession" -> {
                    if (pendingCaptureResult != null) {
                        result.error("CAPTURE_IN_PROGRESS", "A capture consent request is already in progress", null)
                        return@setMethodCallHandler
                    }
                    if (ScreenCaptureService.instance != null) {
                        // Already armed from a previous call — no need to re-prompt.
                        result.success(true)
                        return@setMethodCallHandler
                    }
                    pendingSessionMode = (call.argument<String>("mode"))
                        ?.takeIf { it == ScreenCaptureService.MODE_VIDEO }
                        ?: ScreenCaptureService.MODE_SCREENSHOT
                    // SOCIAL-U7B: durationSeconds only matters for video mode;
                    // allow-listed against ALLOWED_VIDEO_DURATIONS_MS so an
                    // unexpected value from Flutter can never set an
                    // out-of-range recording cap.
                    val requestedMs = (call.argument<Int>("durationSeconds") ?: 10) * 1_000L
                    pendingVideoDurationMs = ScreenCaptureService.ALLOWED_VIDEO_DURATIONS_MS
                        .firstOrNull { it == requestedMs }
                        ?: ScreenCaptureService.DEFAULT_VIDEO_DURATION_MS
                    pendingCaptureResult = result
                    // AUDIO-CAPTURE-U2.7: order is load-bearing — RECORD_AUDIO
                    // must be resolved (video mode only) BEFORE the
                    // MediaProjection consent dialog is even shown, so
                    // ScreenCaptureService knows the outcome before it starts
                    // its foreground service. Screenshot sessions and video
                    // sessions with permission already granted skip straight
                    // to consent.
                    if (pendingSessionMode == ScreenCaptureService.MODE_VIDEO &&
                        ContextCompat.checkSelfPermission(this, Manifest.permission.RECORD_AUDIO) !=
                        PackageManager.PERMISSION_GRANTED
                    ) {
                        audioPermissionLauncher.launch(Manifest.permission.RECORD_AUDIO)
                    } else {
                        proceedToProjectionConsent()
                    }
                }
                "disarmSession" -> {
                    ScreenCaptureService.instance?.stopSession()
                    result.success(null)
                }
                "isSessionArmed" -> {
                    result.success(ScreenCaptureService.instance != null)
                }
                else -> result.notImplemented()
            }
        }

        // AUDIO-CAPTURE-U2.4: Kotlin/native is the only writer of
        // index.json — Flutter reads the index directly but must request
        // deletion through this channel instead of touching the file.
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "apex/gallery"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "deleteEntry" -> {
                    val kind = when (call.argument<String>("kind")) {
                        "screenshot" -> ClipKind.SCREENSHOT
                        "video" -> ClipKind.VIDEO
                        else -> null
                    }
                    val path = call.argument<String>("path")
                    val id = call.argument<String>("id")
                    if (kind == null || path.isNullOrEmpty()) {
                        result.error("INVALID_ARGS", "kind (screenshot|video) and path are required", null)
                        return@setMethodCallHandler
                    }

                    val store = ClipIndexStore.getInstance(applicationContext)
                    // ID is authoritative for video entries; path is only a
                    // fallback lookup key for legacy entries that never got
                    // an id (screenshots, pre-U2.4 clips).
                    val indexResult = if (kind == ClipKind.VIDEO && !id.isNullOrEmpty()) {
                        store.deleteById(id)
                    } else {
                        store.deleteByPath(kind, path)
                    }

                    when (indexResult) {
                        is ClipIndexResult.Success -> {
                            // The physical file is deleted using the path
                            // stored in the removed index entry itself —
                            // never the raw argument received here.
                            val storedPath = indexResult.path
                            if (!storedPath.isNullOrEmpty()) {
                                runCatching { File(storedPath).takeIf { it.exists() }?.delete() }
                            }
                            result.success(mapOf("status" to "success"))
                        }
                        is ClipIndexResult.NotFound -> result.success(mapOf("status" to "not_found"))
                        is ClipIndexResult.Failure -> result.error("DELETE_FAILED", indexResult.reason, null)
                    }
                }
                else -> result.notImplemented()
            }
        }

        // STUDIO-U3: compose a branded MP4 (source video + Apex chrome overlay,
        // positioned exactly at the measured media-slot rect). See
        // VideoCardExporter for the Media3 Transformer composition pipeline.
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "apex/video_export"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "composeVideoCard" -> {
                    val videoPath = call.argument<String>("videoPath")
                    val overlayPath = call.argument<String>("overlayPath")
                    val backgroundPath = call.argument<String>("backgroundPath")
                    val outputPath = call.argument<String>("outputPath")
                    val slotX = call.argument<Int>("slotX")
                    val slotY = call.argument<Int>("slotY")
                    val slotW = call.argument<Int>("slotW")
                    val slotH = call.argument<Int>("slotH")
                    val canvasW = call.argument<Int>("canvasW")
                    val canvasH = call.argument<Int>("canvasH")
                    val fitMode = call.argument<String>("fitMode") ?: "cover"
                    if (videoPath == null || overlayPath == null || backgroundPath == null ||
                        outputPath == null ||
                        slotX == null || slotY == null || slotW == null || slotH == null ||
                        canvasW == null || canvasH == null
                    ) {
                        result.error("INVALID_ARGS", "missing required arguments", null)
                        return@setMethodCallHandler
                    }
                    try {
                        videoCardExporter.compose(
                            videoPath = videoPath,
                            overlayPath = overlayPath,
                            backgroundPath = backgroundPath,
                            outputPath = outputPath,
                            slotX = slotX,
                            slotY = slotY,
                            slotW = slotW,
                            slotH = slotH,
                            canvasW = canvasW,
                            canvasH = canvasH,
                            fitMode = fitMode,
                            result = result,
                        )
                    } catch (e: Exception) {
                        result.error("COMPOSE_START_ERROR", e.message, null)
                    }
                }
                "cancelVideoExport" -> {
                    videoCardExporter.cancel()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }
}
