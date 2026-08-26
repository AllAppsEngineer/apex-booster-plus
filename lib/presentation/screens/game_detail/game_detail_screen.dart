import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:apex_booster_plus/core/accessibility/low_distraction_service.dart';
import 'package:apex_booster_plus/core/constants/app_colors.dart';
import 'package:apex_booster_plus/core/i18n/app_language.dart';
import 'package:apex_booster_plus/core/i18n/app_strings.dart';
import 'package:apex_booster_plus/core/theme/apex_theme_colors.dart';
import 'package:apex_booster_plus/data/datasources/installed_apps_datasource.dart';
import 'package:apex_booster_plus/data/repositories/shared_preferences_game_library_repository.dart';
import 'package:apex_booster_plus/domain/entities/apex_game.dart';
import 'package:apex_booster_plus/domain/entities/gfx_profile.dart';
import 'package:apex_booster_plus/domain/entities/installed_app.dart';
import 'package:apex_booster_plus/presentation/widgets/apex_background.dart';
import 'package:apex_booster_plus/presentation/widgets/game_detail/preparation_panel.dart';
import 'package:apex_booster_plus/data/services/device_metrics_service_impl.dart';
import 'package:apex_booster_plus/domain/entities/apex_scan_result.dart';
import 'package:apex_booster_plus/domain/entities/device_metrics.dart';
import 'package:apex_booster_plus/domain/services/apex_scan_service.dart';
import 'package:apex_booster_plus/presentation/widgets/app_icon_widget.dart';
import 'package:apex_booster_plus/data/services/focus_mode_service_impl.dart';
import 'package:apex_booster_plus/domain/services/focus_mode_service.dart';
import 'package:apex_booster_plus/domain/entities/session_record.dart';
import 'package:apex_booster_plus/data/repositories/shared_preferences_session_repository.dart';
import 'package:apex_booster_plus/presentation/widgets/apex_pulse.dart';
import 'package:apex_booster_plus/presentation/widgets/apex_ring.dart';
import 'package:apex_booster_plus/presentation/widgets/status_chip.dart';

class GameDetailScreen extends StatefulWidget {
  final String gameId;
  final ApexGame? initialGame;

  const GameDetailScreen({super.key, required this.gameId, this.initialGame});

  @override
  State<GameDetailScreen> createState() => _GameDetailScreenState();
}

enum _GameDetailAction { launch, edit, gfxProfile, createCard }

class _GameDetailScreenState extends State<GameDetailScreen>
    with WidgetsBindingObserver {
  ApexGame? _game;
  bool _loading = true;
  SharedPreferencesGameLibraryRepository? _repo;
  DeviceMetrics? _deviceMetrics;
  bool _metricsLoading = false;
  bool _metricsError = false;
  final _focusService = FocusModeServiceImpl();
  bool _focusWasEnabled = false;

  // GAME-DETAIL-GUARD-U1 — exclusive guard against overlapping CTA taps.
  // Set synchronously as the first statement of each guarded handler (before
  // any await) so a second rapid tap sees it already occupied; cleared in a
  // finally block so an early return or a thrown exception both release it.
  _GameDetailAction? _activeAction;

  // Reference point for T+ timing logs.
  final int _t0 = DateTime.now().millisecondsSinceEpoch;

  int get _tms => DateTime.now().millisecondsSinceEpoch - _t0;

  @override
  void initState() {
    super.initState();
    // When initialGame is provided by the caller (e.g. PrepararTab already has
    // the object in memory), render content immediately on the first frame
    // instead of showing a spinner while SharedPreferences loads.
    if (widget.initialGame != null) {
      _game = widget.initialGame;
      _loading = false;
    }
    debugPrint('[DETAIL-NAV] T+${_tms}ms detail init (loading=$_loading)');
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      debugPrint('[DETAIL-NAV] T+${_tms}ms detail first frame');
      if (mounted) _loadGame();
    });
    if (widget.initialGame != null) {
      // Log when the first frame with actual content is painted.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        debugPrint('[DETAIL-NAV] T+${_tms}ms first meaningful content rendered');
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_focusWasEnabled) {
      _focusWasEnabled = false;
      unawaited(_focusService.restore());
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _focusWasEnabled) {
      _focusWasEnabled = false;
      unawaited(_focusService.restore());
    }
  }

  // refreshMetrics controls whether this load re-runs _loadMetrics() (RAM
  // read + latency probe). It defaults to true for the initial load; callers
  // that only need fresh game/profile data — e.g. returning from GFX
  // Profile, which doesn't touch device metrics at all — pass false to
  // avoid an unrelated spinner/re-measurement on the Real Metrics section.
  Future<void> _loadGame({bool refreshMetrics = true}) async {
    debugPrint('[DETAIL-NAV] T+${_tms}ms data load started');
    final bool providedInitially = widget.initialGame != null;
    if (widget.gameId.isEmpty) {
      if (!providedInitially && mounted) setState(() => _loading = false);
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    _repo = SharedPreferencesGameLibraryRepository(prefs);
    final game = await _repo!.getGameById(widget.gameId);
    debugPrint('[DETAIL-NAV] T+${_tms}ms game loaded: ${game?.name ?? "null"}');

    if (mounted) {
      setState(() {
        // Always update _game so we reflect any change made between tab and detail.
        _game = game;
        // Only toggle _loading when we were the ones that set it to true — i.e.
        // no initialGame was provided. With initialGame the first frame already
        // showed content, so we never showed a spinner.
        if (!providedInitially) _loading = false;
      });
      final resolvedGame = game ?? (providedInitially ? widget.initialGame : null);
      if (resolvedGame != null && refreshMetrics) {
        _loadMetrics();
      }
    }
    debugPrint('[DETAIL-NAV] T+${_tms}ms data load ended');
  }

  Future<void> _loadMetrics() async {
    if (!mounted) return;
    setState(() => _metricsLoading = true);
    try {
      final metrics = await DeviceMetricsServiceImpl()
          .measure()
          .timeout(const Duration(seconds: 4));
      if (mounted) {
        setState(() {
          _deviceMetrics = metrics;
          _metricsLoading = false;
        });
      }
    } on TimeoutException {
      if (mounted) {
        setState(() {
          _metricsError = true;
          _metricsLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _metricsError = true;
          _metricsLoading = false;
        });
      }
    }
  }

  Future<void> _openEditDialog() async {
    if (_activeAction != null) return;
    _activeAction = _GameDetailAction.edit;
    try {
      final game = _game;
      final repo = _repo;
      if (game == null || repo == null) return;

      List<InstalledApp> installedApps;
      try {
        installedApps = await InstalledAppsDatasource().getInstalledApps();
      } catch (_) {
        installedApps = const [];
      }

      final allGames = await repo.getGames();
      final otherPackages = allGames
          .where((g) => g.id != game.id && g.packageName != null)
          .map((g) => g.packageName!)
          .toSet();

      if (!mounted) return;

      final result = await showDialog<(String, String)>(
        context: context,
        barrierColor: Colors.black.withValues(alpha: 0.75),
        builder: (_) => _EditGameDialog(
          initialName: game.name,
          initialPackageName: game.packageName ?? '',
          installedApps: installedApps,
          otherGamePackages: otherPackages,
        ),
      );

      if (result == null) return;
      if (!mounted) return;

      final (newName, newPkg) = result;
      final trimmedPkg = newPkg.trim();

      final updated = game.copyWith(
        name: newName,
        packageName: trimmedPkg.isEmpty ? null : trimmedPkg,
        clearPackageName: trimmedPkg.isEmpty,
        updatedAt: DateTime.now(),
      );

      await repo.updateGame(updated);
      if (mounted) setState(() { _game = updated; });
    } finally {
      _activeAction = null;
    }
  }

  Future<void> _launchGame() async {
    if (_activeAction != null) return;
    _activeAction = _GameDetailAction.launch;
    try {
      final pkg = _game?.packageName;
      if (pkg == null || pkg.isEmpty) return;

      final launchedAt = DateTime.now();

      final focusResult = await _focusService.saveAndEnable();
      if (mounted && focusResult == FocusModeResult.success) {
        _focusWasEnabled = true;
      }
      if (!mounted) return;

      final error = await showModalBottomSheet<Object?>(
        context: context,
        backgroundColor: Colors.transparent,
        isDismissible: false,
        enableDrag: false,
        builder: (_) => _PrepLaunchSheet(
          packageName: pkg,
          profileName: _game?.localProfileName,
        ),
      );

      if (!mounted) return;

      // Build record synchronously — launchStatus known before any await.
      final launchStatus = error == null ? 'success' : 'failed';
      final record = _buildSessionRecord(
        focusResult: focusResult,
        launchStatus: launchStatus,
        launchedAt: launchedAt,
      );
      if (record != null) unawaited(_saveSessionRecord(record));

      if (error == null) {
        if (record != null) _showSessionReadySnack(record);
        return;
      }

      final s = AppStrings(languageNotifier.value);
      final message = error is PlatformException && error.code == 'APP_NOT_FOUND'
          ? s.detailAppNotFound
          : s.detailOpenFailed;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: AppColors.energyOrange,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      _activeAction = null;
    }
  }

  void _showSessionReadySnack(SessionRecord record) {
    final s = AppStrings(languageNotifier.value);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(s.sessionReadySnackMessage),
        backgroundColor: AppColors.apexGreen,
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: s.sessionReadySnackAction,
          textColor: Colors.white,
          onPressed: () => context.push('/result-card', extra: record),
        ),
      ),
    );
  }

  SessionRecord? _buildSessionRecord({
    required FocusModeResult focusResult,
    required String launchStatus,
    required DateTime launchedAt,
  }) {
    final game = _game;
    if (game == null) return null;

    final focusModeAvailable = focusResult != FocusModeResult.noPermission;
    final focusModeResultStr = switch (focusResult) {
      FocusModeResult.success => 'enabled',
      FocusModeResult.noPermission => 'noPermission',
      FocusModeResult.notActive => 'skipped',
      FocusModeResult.error => 'error',
    };

    final metrics = _metricsError ? null : _deviceMetrics;
    final metricsAvailable = metrics != null;

    int? memAvailMb;
    int? memTotalMb;
    String? memState;
    int? latencyMs;

    if (metricsAvailable) {
      if (metrics.availableMemoryBytes > 0) {
        memAvailMb = (metrics.availableMemoryBytes / (1024 * 1024)).round();
      }
      if (metrics.totalMemoryBytes > 0) {
        memTotalMb = (metrics.totalMemoryBytes / (1024 * 1024)).round();
      }
      memState = metrics.isLowMemory ? 'low' : 'normal';
      if (metrics.latencyStatus == LatencyStatus.success) {
        latencyMs = metrics.latencyMs;
      }
    }

    return SessionRecord(
      id: '${launchedAt.millisecondsSinceEpoch}_${game.id}',
      gameId: game.id,
      gameName: game.name,
      packageName: game.packageName,
      launchedAt: launchedAt,
      launchStatus: launchStatus,
      focusModeAvailable: focusModeAvailable,
      focusModeAttempted: true,
      focusModeResult: focusModeResultStr,
      metricsAvailable: metricsAvailable,
      memoryAvailableMb: memAvailMb,
      memoryTotalMb: memTotalMb,
      memoryState: memState,
      apexLatencyMs: latencyMs,
      gfxProfile: game.localProfileName,
    );
  }

  Future<void> _saveSessionRecord(SessionRecord record) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await SharedPreferencesSessionRepository(prefs).addSession(record);
    } catch (_) {}
  }

  Future<void> _openProfileSelector() async {
    if (_activeAction != null) return;
    _activeAction = _GameDetailAction.gfxProfile;
    try {
      final game = _game;
      if (game == null) return;

      await context.push('/gfx-profile/${game.id}');

      if (!mounted) return;
      // GFX Profile only changes local preference/profile data — device
      // metrics are unrelated and already displayed; don't re-measure them.
      await _loadGame(refreshMetrics: false);
    } finally {
      _activeAction = null;
    }
  }

  Future<void> _openCreateCard() async {
    if (_activeAction != null) return;
    _activeAction = _GameDetailAction.createCard;
    try {
      debugPrint('[ApexStudio] studio tapped');
      await context.push('/share-studio/${widget.gameId}');
    } finally {
      _activeAction = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final canEdit = !_loading && _game != null;
    // GAME-DETAIL-MOTION-U1 — single source of truth for this build; passed
    // down as parameters instead of re-read inside each private widget.
    final reducedMotion = lowDistractionNotifier.value;
    final disableAnimations = MediaQuery.of(context).disableAnimations;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: ApexBackground(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _BackHeader(
                onBack: () => context.pop(),
                onEdit: canEdit ? _openEditDialog : null,
              ),
              Expanded(
                child: _loading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.cyberBlue,
                          strokeWidth: 2,
                        ),
                      )
                    : _game == null
                        ? _GameNotFound(
                            onBack: () => context.pop(),
                            reducedMotion: reducedMotion,
                            disableAnimations: disableAnimations,
                          )
                        : _GameDetailContent(
                            game: _game!,
                            onSelectProfile: _openProfileSelector,
                            deviceMetrics: _deviceMetrics,
                            metricsLoading: _metricsLoading,
                            metricsError: _metricsError,
                            reducedMotion: reducedMotion,
                            disableAnimations: disableAnimations,
                          ),
              ),
              if (!_loading && _game != null)
                _LaunchGameButton(
                  hasPackage: _game!.packageName?.isNotEmpty == true,
                  onTap: _launchGame,
                  reducedMotion: reducedMotion,
                  disableAnimations: disableAnimations,
                ),
              if (!_loading && _game != null)
                _CreateCardButton(onTap: _openCreateCard),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Back header ─────────────────────────────────────────────────────────────

class _BackHeader extends StatelessWidget {
  final VoidCallback onBack;
  final VoidCallback? onEdit;

  const _BackHeader({required this.onBack, this.onEdit});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(languageNotifier.value);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 12, 8, 4),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: isDark ? AppColors.white : colors.textPrimary,
              size: 20,
            ),
            tooltip: s.actionBack,
          ),
          Text(
            s.detailTitle,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: isDark ? AppColors.white : colors.textPrimary,
                  fontWeight: FontWeight.bold,
                ),
          ),
          const Spacer(),
          if (onEdit != null)
            IconButton(
              onPressed: onEdit,
              // Class A — cyberBlue icon clears the 3:1 icon bar (3.68:1).
              icon: const Icon(
                Icons.edit_rounded,
                color: AppColors.cyberBlue,
                size: 20,
              ),
              tooltip: s.actionEdit,
            ),
        ],
      ),
    );
  }
}

// ─── Not found ───────────────────────────────────────────────────────────────

class _GameNotFound extends StatelessWidget {
  final VoidCallback onBack;
  final bool reducedMotion;
  final bool disableAnimations;

  const _GameNotFound({
    required this.onBack,
    this.reducedMotion = false,
    this.disableAnimations = false,
  });

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(languageNotifier.value);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
    final content = Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.videogame_asset_off_rounded,
              color: isDark
                  ? AppColors.textGray.withValues(alpha: 0.45)
                  : colors.textSecondary,
              size: 56,
            ),
            const SizedBox(height: 20),
            Text(
              s.detailNotFoundTitle,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: isDark ? AppColors.white : colors.textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              s.detailNotFoundDesc,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: isDark ? AppColors.textGray : colors.textSecondary,
                    fontSize: 13,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: onBack,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.cyberBlue,
                  foregroundColor: AppColors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  elevation: 0,
                ),
                child: Text(
                  s.actionBackButton,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (disableAnimations) return content;
    return content
        .animate()
        .fadeIn(duration: reducedMotion ? 200.ms : 400.ms);
  }
}

// ─── Detail content ──────────────────────────────────────────────────────────

class _GameDetailContent extends StatelessWidget {
  final ApexGame game;
  final VoidCallback? onSelectProfile;
  final DeviceMetrics? deviceMetrics;
  final bool metricsLoading;
  final bool metricsError;
  final bool reducedMotion;
  final bool disableAnimations;

  const _GameDetailContent({
    required this.game,
    this.onSelectProfile,
    this.deviceMetrics,
    this.metricsLoading = false,
    this.metricsError = false,
    this.reducedMotion = false,
    this.disableAnimations = false,
  });

  String _formatDate(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final y = dt.year.toString();
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$d/$m/$y  $h:$min';
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(languageNotifier.value);
    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _GameHeaderCard(
            game: game,
            reducedMotion: reducedMotion,
            disableAnimations: disableAnimations,
          ),
          const SizedBox(height: 16),
          _InfoRow(
            title: s.detailPackageLabel,
            icon: Icons.apps_rounded,
            value: game.packageName,
            emptyMessage: s.detailNotConfigured,
            accentColor: AppColors.cyberBlue,
            delay: 100.ms,
            reducedMotion: reducedMotion,
            disableAnimations: disableAnimations,
          ),
          const SizedBox(height: 10),
          _GfxProfileActionCard(
            profileName: game.localProfileName,
            onTap: onSelectProfile,
            reducedMotion: reducedMotion,
            disableAnimations: disableAnimations,
          ),
          const SizedBox(height: 10),
          _InfoRow(
            title: s.detailAddedAt,
            icon: Icons.calendar_today_rounded,
            value: _formatDate(game.createdAt),
            accentColor: AppColors.apexGreen,
            delay: 260.ms,
            reducedMotion: reducedMotion,
            disableAnimations: disableAnimations,
          ),
          const SizedBox(height: 10),
          _InfoRow(
            title: s.detailUpdatedAt,
            icon: Icons.update_rounded,
            value: _formatDate(game.updatedAt),
            accentColor: AppColors.textGray,
            delay: 320.ms,
            reducedMotion: reducedMotion,
            disableAnimations: disableAnimations,
          ),
          const SizedBox(height: 20),
          _ScanSection(
            game: game,
            deviceMetrics: deviceMetrics,
            metricsLoading: metricsLoading,
            metricsError: metricsError,
            reducedMotion: reducedMotion,
            disableAnimations: disableAnimations,
          ),
        ],
      ),
    );
  }
}

// ─── Scan section (self-contained, isolates rebuild from parent) ──────────────

class _ScanSection extends StatefulWidget {
  final ApexGame game;
  final DeviceMetrics? deviceMetrics;
  final bool metricsLoading;
  final bool metricsError;
  final bool reducedMotion;
  final bool disableAnimations;

  const _ScanSection({
    required this.game,
    this.deviceMetrics,
    this.metricsLoading = false,
    this.metricsError = false,
    this.reducedMotion = false,
    this.disableAnimations = false,
  });

  @override
  State<_ScanSection> createState() => _ScanSectionState();
}

class _ScanSectionState extends State<_ScanSection> {
  late ApexScanResult _result;

  @override
  void initState() {
    super.initState();
    _result = _computeLocalScan(widget.game, null);
    _verifyLaunchable();
  }

  @override
  void didUpdateWidget(_ScanSection old) {
    super.didUpdateWidget(old);
    if (old.game.id != widget.game.id ||
        old.game.packageName != widget.game.packageName ||
        old.game.localProfileName != widget.game.localProfileName ||
        old.game.isFavorite != widget.game.isFavorite) {
      setState(() {
        _result = _computeLocalScan(widget.game, null);
      });
      _verifyLaunchable();
    }
  }

  /// Resolves whether [widget.game.packageName] is actually installed and
  /// re-scores the result. Leaves the score as "não verificado" (isLaunchable
  /// stays null) if there's no packageName yet or the lookup fails — never
  /// reports a false "incompleto" from a read error.
  Future<void> _verifyLaunchable() async {
    final pkg = widget.game.packageName;
    if (pkg == null || pkg.isEmpty) return;

    final requestedGameId = widget.game.id;
    bool? isLaunchable;
    try {
      final apps = await InstalledAppsDatasource().getInstalledApps();
      isLaunchable = apps.any((a) => a.packageName == pkg);
    } catch (_) {
      return;
    }

    if (!mounted || widget.game.id != requestedGameId) return;
    setState(() {
      _result = _computeLocalScan(widget.game, isLaunchable);
    });
  }

  static ApexScanResult _computeLocalScan(ApexGame game, bool? isLaunchable) =>
      ApexScanService().scan(game: game, isLaunchable: isLaunchable);

  @override
  Widget build(BuildContext context) {
    return _ApexScanCard(
      result: _result,
      deviceMetrics: widget.deviceMetrics,
      metricsLoading: widget.metricsLoading,
      metricsError: widget.metricsError,
      profileName: widget.game.localProfileName,
      reducedMotion: widget.reducedMotion,
      disableAnimations: widget.disableAnimations,
    );
  }
}

// ─── Game header card ─────────────────────────────────────────────────────────

class _GameHeaderCard extends StatelessWidget {
  final ApexGame game;
  final bool reducedMotion;
  final bool disableAnimations;

  const _GameHeaderCard({
    required this.game,
    this.reducedMotion = false,
    this.disableAnimations = false,
  });

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(languageNotifier.value);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
    final content = Container(
      width: double.infinity,
      decoration: BoxDecoration(
        // Dark keeps the translucent gradient byte-identical; Light uses a
        // solid blue-tonal container instead (translucent white-over-dark
        // gradients wash out on a light ambient background).
        gradient: isDark
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.cyberBlue.withValues(alpha: 0.15),
                  AppColors.white.withValues(alpha: 0.04),
                ],
              )
            : null,
        color: isDark ? null : colors.blueContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: game.isFavorite
              ? AppColors.apexGreen.withValues(alpha: 0.4)
              : AppColors.cyberBlue.withValues(alpha: 0.25),
          width: 1,
        ),
      ),
      padding: const EdgeInsets.all(20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          AppIconWidget(packageName: game.packageName, size: 52),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _Badge(label: s.libraryBadgeVerified, color: AppColors.cyberBlue),
                    if (game.isFavorite) ...[
                      const SizedBox(width: 8),
                      _FavoriteBadge(),
                    ],
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  game.name,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: isDark ? AppColors.white : colors.textPrimary,
                        fontWeight: FontWeight.bold,
                        height: 1.2,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    if (disableAnimations) return content;
    return content
        .animate()
        .fadeIn(duration: reducedMotion ? 260.ms : 500.ms)
        .slideY(
          begin: reducedMotion ? 0.015 : 0.04,
          end: 0,
          duration: reducedMotion ? 200.ms : 400.ms,
        );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color color;

  const _Badge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.4), width: 1),
      ),
      // Neutral label text (not the accent hue itself) directly on the
      // badge's own tinted background — needs to flip per theme so it
      // stays readable once that tint is a pale Light wash.
      child: Text(
        label,
        style: TextStyle(
          color: isDark ? Colors.white : colors.textPrimary,
          fontWeight: FontWeight.bold,
          fontSize: 10,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}

class _FavoriteBadge extends StatelessWidget {
  const _FavoriteBadge();

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(languageNotifier.value);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.apexGreen.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: AppColors.apexGreen.withValues(alpha: 0.4),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // apexGreen star icon directly on this badge's own pale green
          // tint in Light — foreground use, qualifies for the derived tone.
          Icon(
            Icons.star_rounded,
            color: isDark ? AppColors.apexGreen : colors.greenOnContainerLight,
            size: 12,
          ),
          const SizedBox(width: 4),
          Text(
            s.detailFavoriteBadge,
            style: TextStyle(
              color: isDark ? Colors.white : colors.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 10,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String title;
  final IconData icon;
  final String? value;
  final String? emptyMessage;
  final Color accentColor;
  final Duration delay;
  final bool reducedMotion;
  final bool disableAnimations;

  const _InfoRow({
    required this.title,
    required this.icon,
    this.value,
    this.emptyMessage,
    required this.accentColor,
    this.delay = Duration.zero,
    this.reducedMotion = false,
    this.disableAnimations = false,
  });

  /// Resolves [accentColor] for foreground use (the row's leading icon)
  /// directly on this card's own Light surface. apexGreen/energyOrange/
  /// cyberBlue/apexNeonRed each map to their derived on-container tone;
  /// textGray is an ordinary muted token, not a brand-color concern, so it
  /// maps straight to `textSecondary`.
  Color _resolvedAccent(ApexThemeColors colors, bool isDark) {
    if (isDark) return accentColor;
    if (accentColor == AppColors.apexGreen) return colors.greenOnContainerLight;
    if (accentColor == AppColors.energyOrange) return colors.orangeOnContainerLight;
    if (accentColor == AppColors.textGray) return colors.textSecondary;
    if (accentColor == AppColors.cyberBlue) return colors.blueOnContainerLight;
    if (accentColor == AppColors.apexNeonRed) return colors.neonRedOnContainerLight;
    return accentColor;
  }

  @override
  Widget build(BuildContext context) {
    final hasValue = value != null && value!.isNotEmpty;
    final displayValue = hasValue ? value! : (emptyMessage ?? '—');
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
    final resolvedAccent = _resolvedAccent(colors, isDark);

    final content = Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? AppColors.white.withValues(alpha: 0.04) : colors.cardSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: hasValue
              ? accentColor.withValues(alpha: 0.2)
              : (isDark ? AppColors.white.withValues(alpha: 0.07) : colors.divider),
          width: 1,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Icon(
            icon,
            color: hasValue
                ? resolvedAccent
                : (isDark ? AppColors.textGray.withValues(alpha: 0.4) : colors.textSecondary),
            size: 18,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: isDark ? AppColors.textGray : colors.textSecondary,
                        fontSize: 11,
                        letterSpacing: 0.5,
                      ),
                ),
                const SizedBox(height: 3),
                Text(
                  displayValue,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: hasValue
                            ? (isDark ? AppColors.white : colors.textPrimary)
                            : (isDark
                                ? AppColors.textGray.withValues(alpha: 0.55)
                                : colors.textSecondary),
                        fontSize: 13,
                        fontStyle:
                            hasValue ? FontStyle.normal : FontStyle.italic,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    if (disableAnimations) return content;
    return content
        .animate()
        .fadeIn(delay: delay, duration: reducedMotion ? 220.ms : 400.ms)
        .slideX(
          begin: reducedMotion ? 0.012 : 0.03,
          end: 0,
          delay: delay,
          duration: reducedMotion ? 160.ms : 300.ms,
        );
  }
}

// ─── GFX Profile action card ──────────────────────────────────────────────────

class _GfxProfileActionCard extends StatelessWidget {
  final String? profileName;
  final VoidCallback? onTap;
  final bool reducedMotion;
  final bool disableAnimations;

  const _GfxProfileActionCard({
    this.profileName,
    this.onTap,
    this.reducedMotion = false,
    this.disableAnimations = false,
  });

  /// Same geometric heuristic as _ApexScanCard._minSafeColumnWidth: a column
  /// narrower than its widest single word forces Flutter to hard-break that
  /// word character by character, so the full natural width of the widest
  /// word (not an arbitrary fraction of it) is the only safe threshold.
  double _minSafeColumnWidth(
      BuildContext context, String text, TextStyle style) {
    var minSafe = 0.0;
    for (final word in text.split(' ')) {
      if (word.isEmpty) continue;
      final painter = TextPainter(
        text: TextSpan(text: word, style: style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      if (painter.width > minSafe) minSafe = painter.width;
    }
    return minSafe;
  }

  double _badgeWidth(BuildContext context, String label, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: label, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    // horizontal padding(10*2) + border(~2)
    return painter.width + 20 + 2;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(languageNotifier.value);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
    final hasProfile = profileName != null && profileName!.isNotEmpty;
    final resolvedProfile = GfxProfile.fromLabel(profileName);
    final resolvedLabel = (hasProfile && resolvedProfile != null)
        ? s.gfxProfileLabel(resolvedProfile)
        : s.detailGfxNoProfileDefined;

    final labelStyle = TextStyle(
      color: isDark ? AppColors.textGray : colors.textSecondary,
      fontSize: 11,
      letterSpacing: 0.5,
    );
    final valueStyle = TextStyle(
      color: hasProfile && resolvedProfile != null
          ? (isDark ? AppColors.white : colors.textPrimary)
          : (isDark
              ? AppColors.textGray.withValues(alpha: 0.55)
              : colors.textSecondary),
      fontWeight: hasProfile && resolvedProfile != null
          ? FontWeight.bold
          : FontWeight.normal,
      fontSize: 14,
      fontStyle: hasProfile && resolvedProfile != null
          ? FontStyle.normal
          : FontStyle.italic,
    );
    final hintStyle = TextStyle(
      color: isDark
          ? AppColors.textGray.withValues(alpha: 0.55)
          : colors.textSecondary,
      fontSize: 10,
      letterSpacing: 0.2,
    );
    final badgeStyle = TextStyle(
      color: isDark ? AppColors.white : colors.textPrimary,
      fontWeight: FontWeight.bold,
      fontSize: 10,
      letterSpacing: 1.2,
    );

    const iconSize = 40.0;
    const iconGap = 14.0;
    const badgeGap = 12.0;
    // ACCESSIBILITY-LARGE-TEXT-U3-FIX revisao — o Ink externo tem
    // BoxDecoration.border (width 1) mas nao recebe `padding:` explicito,
    // entao (ao contrario de Container) nao insere automaticamente esse
    // espaco para o filho: o traco da borda soma 1dp de cada lado sobre a
    // largura de conteudo que o LayoutBuilder relata via constraints.maxWidth.
    const inkBorderWidth = 1.0;
    // Confirmado fisicamente no S24 Ultra: a comparacao antiga
    // (availableForColumn >= minColumnWidth) nao tinha folga para absorver
    // o arredondamento entre esta medicao isolada (TextPainter sem limite
    // de largura) e o layout real (Row -> Expanded -> Padding ->
    // LayoutBuilder -> pixel fisico do aparelho), o que quebrou "Qualidade"
    // em "Qualidad/e" mesmo com a Row "cabendo" pelo calculo antigo.
    const rowSafetyMargin = 8.0;

    final icon = Container(
      width: iconSize,
      height: iconSize,
      decoration: BoxDecoration(
        color: AppColors.energyOrange.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: AppColors.energyOrange.withValues(alpha: 0.28),
          width: 1,
        ),
      ),
      // energyOrange icon directly on this box's own pale tint in Light —
      // foreground use, qualifies for the derived tone.
      child: Icon(
        Icons.tune_rounded,
        color: isDark ? AppColors.energyOrange : colors.orangeOnContainerLight,
        size: 20,
      ),
    );

    final textColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(s.detailGfxProfileLabel, style: labelStyle),
        const SizedBox(height: 3),
        Text(resolvedLabel, style: valueStyle),
        const SizedBox(height: 4),
        Text(s.detailGfxHint, style: hintStyle),
      ],
    );

    final badge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.energyOrange.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: AppColors.energyOrange.withValues(alpha: 0.35),
          width: 1,
        ),
      ),
      child: Text(s.detailGfxAdjust, style: badgeStyle),
    );

    final content = Ink(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0D1016) : colors.cardSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.energyOrange
              .withValues(alpha: hasProfile ? 0.45 : 0.22),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.energyOrange
                .withValues(alpha: hasProfile ? 0.09 : 0.04),
            blurRadius: 14,
            spreadRadius: 0,
          ),
        ],
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        splashColor: AppColors.energyOrange.withValues(alpha: 0.09),
        highlightColor: AppColors.energyOrange.withValues(alpha: 0.04),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final labelSafe =
                  _minSafeColumnWidth(context, s.detailGfxProfileLabel, labelStyle);
              final valueSafe =
                  _minSafeColumnWidth(context, resolvedLabel, valueStyle);
              final hintSafe =
                  _minSafeColumnWidth(context, s.detailGfxHint, hintStyle);
              var minColumnWidth = labelSafe;
              if (valueSafe > minColumnWidth) minColumnWidth = valueSafe;
              if (hintSafe > minColumnWidth) minColumnWidth = hintSafe;

              final badgeW =
                  _badgeWidth(context, s.detailGfxAdjust, badgeStyle);
              final reserved = iconSize +
                  iconGap +
                  badgeGap +
                  badgeW +
                  (inkBorderWidth * 2);
              final availableForColumn = constraints.maxWidth - reserved;

              if (availableForColumn >= minColumnWidth + rowSafetyMargin) {
                return Row(
                  key: const Key('gfxProfileCardRow'),
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    icon,
                    const SizedBox(width: iconGap),
                    Expanded(child: textColumn),
                    const SizedBox(width: badgeGap),
                    badge,
                  ],
                );
              }

              return Column(
                key: const Key('gfxProfileCardColumn'),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      icon,
                      const SizedBox(width: iconGap),
                      Expanded(child: textColumn),
                    ],
                  ),
                  const SizedBox(height: 10),
                  badge,
                ],
              );
            },
          ),
        ),
      ),
    );
    if (disableAnimations) return content;
    return content
        .animate()
        .fadeIn(delay: 180.ms, duration: reducedMotion ? 220.ms : 400.ms)
        .slideX(
          begin: reducedMotion ? 0.012 : 0.03,
          end: 0,
          delay: 180.ms,
          duration: reducedMotion ? 160.ms : 300.ms,
        );
  }
}

// ─── Edit dialog ─────────────────────────────────────────────────────────────

class _EditGameDialog extends StatefulWidget {
  final String initialName;
  final String initialPackageName;
  final List<InstalledApp> installedApps;
  final Set<String> otherGamePackages;

  const _EditGameDialog({
    required this.initialName,
    required this.initialPackageName,
    this.installedApps = const [],
    this.otherGamePackages = const {},
  });

  @override
  State<_EditGameDialog> createState() => _EditGameDialogState();
}

class _EditGameDialogState extends State<_EditGameDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _pkgController;
  String? _nameError;
  String? _pkgError;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _pkgController = TextEditingController(text: widget.initialPackageName);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _pkgController.dispose();
    super.dispose();
  }

  void _submit() {
    final s = AppStrings(languageNotifier.value);
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = s.libraryValidationNameRequired);
      return;
    }

    final pkg = _pkgController.text.trim();
    if (pkg.isNotEmpty) {
      if (!widget.installedApps.any((a) => a.packageName == pkg)) {
        setState(() => _pkgError = s.libraryValidationAppNotFound);
        return;
      }
      if (widget.otherGamePackages.contains(pkg)) {
        setState(() => _pkgError = s.libraryAlreadyAdded);
        return;
      }
    }

    Navigator.of(context).pop((name, pkg));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(languageNotifier.value);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
    return AlertDialog(
      backgroundColor: isDark ? const Color(0xFF111318) : colors.surfaceContainerHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: AppColors.cyberBlue.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      title: Text(
        s.detailEditTitle,
        style: TextStyle(
          color: isDark ? AppColors.white : colors.textPrimary,
          fontWeight: FontWeight.bold,
          fontSize: 16,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _DialogField(
            controller: _nameController,
            label: s.libraryFieldGameName,
            autofocus: true,
            errorText: _nameError,
            onChanged: (_) {
              if (_nameError != null) setState(() => _nameError = null);
            },
          ),
          const SizedBox(height: 12),
          _DialogField(
            controller: _pkgController,
            label: s.libraryFieldPackageName,
            errorText: _pkgError,
            onChanged: (_) {
              if (_pkgError != null) setState(() => _pkgError = null);
            },
          ),
        ],
      ),
      actionsPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: Text(
            s.libraryCancelLower,
            style: TextStyle(color: isDark ? AppColors.textGray : colors.textSecondary),
          ),
        ),
        ElevatedButton(
          onPressed: _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.cyberBlue,
            foregroundColor: AppColors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            elevation: 0,
          ),
          child: Text(
            s.detailEditSave,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
        ),
      ],
    );
  }
}

class _DialogField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final bool autofocus;
  final String? errorText;
  final ValueChanged<String>? onChanged;

  const _DialogField({
    required this.controller,
    required this.label,
    this.autofocus = false,
    this.errorText,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
    return TextField(
      controller: controller,
      autofocus: autofocus,
      style: TextStyle(color: isDark ? AppColors.white : colors.textPrimary),
      cursorColor: AppColors.cyberBlue,
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: label,
        hintStyle: TextStyle(
          color: isDark ? AppColors.textGray : colors.textSecondary,
          fontSize: 14,
        ),
        errorText: errorText,
        // energyOrange error text directly on the (Light) dialog surface —
        // foreground use, qualifies for the derived tone. errorBorder below
        // stays fixed energyOrange (Class A, border).
        errorStyle: TextStyle(
          color: isDark ? AppColors.energyOrange : colors.orangeOnContainerLight,
          fontSize: 12,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide:
              BorderSide(color: AppColors.cyberBlue.withValues(alpha: 0.3)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide:
              const BorderSide(color: AppColors.cyberBlue, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.energyOrange),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide:
              const BorderSide(color: AppColors.energyOrange, width: 1.5),
        ),
        filled: true,
        fillColor: isDark
            ? AppColors.white.withValues(alpha: 0.05)
            : colors.surfaceContainerLow,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
    );
  }
}

// ─── Launch game button ───────────────────────────────────────────────────────

class _LaunchGameButton extends StatelessWidget {
  final bool hasPackage;
  final VoidCallback onTap;
  final bool reducedMotion;
  final bool disableAnimations;

  const _LaunchGameButton({
    required this.hasPackage,
    required this.onTap,
    this.reducedMotion = false,
    this.disableAnimations = false,
  });

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(languageNotifier.value);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
    final button = Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
      child: SizedBox(
        width: double.infinity,
        height: 52,
        child: ElevatedButton.icon(
          onPressed: hasPackage ? onTap : null,
          icon: const Icon(Icons.sports_esports_rounded, size: 20),
          label: Text(
            hasPackage ? s.detailOpenGame : s.detailNoAppLinked,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              letterSpacing: 1.2,
            ),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.apexGreen,
            foregroundColor: Colors.black,
            // Disabled ("no app linked") state: reuse the already-tuned
            // `colors.disabled`/`colors.divider` tokens (Task 0 comment:
            // disabled CTA text was specifically retuned to stay legible on
            // Light) instead of the translucent-gray overlay that only
            // reads correctly against a near-black Dark button.
            disabledBackgroundColor: isDark
                ? AppColors.textGray.withValues(alpha: 0.12)
                : colors.divider,
            disabledForegroundColor:
                isDark ? AppColors.textGray.withValues(alpha: 0.45) : colors.disabled,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            elevation: 0,
          ),
        ),
      ),
    );

    if (!hasPackage) return button;
    // GAME-DETAIL-MOTION-U1 — the shimmer is a decorative infinite loop; it
    // must never run under disableAnimations, and Baixa Distração keeps it
    // to a single discreet pass instead of an endless repeat.
    if (disableAnimations) return button;
    if (reducedMotion) {
      return button.animate().shimmer(
            duration: 900.ms,
            color: Colors.white.withValues(alpha: 0.18),
            angle: 0.0,
          );
    }

    return button
        .animate(onPlay: (c) => c.repeat())
        .shimmer(
          duration: 2000.ms,
          color: Colors.white.withValues(alpha: 0.32),
          angle: 0.0,
        );
  }
}

// ─── Create card button (Share Studio entry point) ───────────────────────────

class _CreateCardButton extends StatelessWidget {
  final VoidCallback? onTap;
  const _CreateCardButton({this.onTap});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(languageNotifier.value);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          splashColor: AppColors.apexGreen.withValues(alpha: 0.12),
          highlightColor: AppColors.apexGreen.withValues(alpha: 0.06),
          onTap: onTap,
          child: Ink(
            decoration: BoxDecoration(
              // Dark keeps the translucent gradient byte-identical; Light
              // uses a solid green-tonal container (translucent-white-over-
              // dark gradients wash out on a light ambient background).
              gradient: isDark
                  ? LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppColors.apexGreen.withValues(alpha: 0.12),
                        AppColors.cyberBlue.withValues(alpha: 0.06),
                      ],
                    )
                  : null,
              color: isDark ? null : colors.greenContainer,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.apexGreen.withValues(alpha: 0.30),
                width: 1,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.apexGreen.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                        color: AppColors.apexGreen.withValues(alpha: 0.25),
                        width: 0.5,
                      ),
                    ),
                    // apexGreen icon directly on this box's own pale tint in
                    // Light — foreground use, qualifies for the derived tone.
                    child: Icon(
                      Icons.auto_awesome_rounded,
                      color: isDark ? AppColors.apexGreen : colors.greenOnContainerLight,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.socialStudioCreateCard,
                          style: TextStyle(
                            color: isDark ? Colors.white : colors.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        // apexGreen hint text directly on the card's own
                        // (Light) surface — foreground use, qualifies for
                        // the derived tone (kept full-opacity in Light since
                        // the derived hex was already tuned to clear 4.5:1
                        // at full opacity; the 0.65-alpha softening is a
                        // Dark-only styling choice).
                        Text(
                          s.socialStudioCreateCardHint,
                          style: TextStyle(
                            color: isDark
                                ? AppColors.apexGreen.withValues(alpha: 0.65)
                                : colors.greenOnContainerLight,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Decorative trailing chevron — kept Class A (fixed
                  // apexGreen, both themes), matching the established
                  // chevron-exemption precedent.
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: AppColors.apexGreen.withValues(alpha: 0.45),
                    size: 13,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Prep launch sheet (Checklist Apex / Preparação de Sessão) ────────────────

class _Step {
  final String label;
  final bool isCheck;
  const _Step(this.label, {required this.isCheck});
}

const _kStepDelay = Duration(milliseconds: 380);

class _PrepLaunchSheet extends StatefulWidget {
  final String packageName;
  final String? profileName;

  const _PrepLaunchSheet({required this.packageName, this.profileName});

  @override
  State<_PrepLaunchSheet> createState() => _PrepLaunchSheetState();
}

class _PrepLaunchSheetState extends State<_PrepLaunchSheet> {
  int _visibleCount = 1;
  bool _showChips = false;
  bool _ringComplete = false;
  late final List<_Step> _steps;
  late final bool _lowDistraction;

  @override
  void initState() {
    super.initState();
    _lowDistraction = lowDistractionNotifier.value;
    final s = AppStrings(languageNotifier.value);
    final resolvedBoostProfile = GfxProfile.fromLabel(widget.profileName);
    final profileLabel = resolvedBoostProfile != null
        ? s.gfxProfileLabel(resolvedBoostProfile)
        : s.detailProfileDefault;
    _steps = [
      _Step(s.ritualStepGameLock, isCheck: true),
      _Step(
        resolvedBoostProfile != null
            ? s.ritualStepProfileLoad(profileLabel)
            : s.ritualStepProfileReady,
        isCheck: true,
      ),
      _Step(s.ritualStepFocusPrep, isCheck: true),
      _Step(s.ritualStepApexScan, isCheck: true),
      _Step(s.ritualStepVisualSync, isCheck: true),
      _Step(s.ritualStepReadyState, isCheck: false),
    ];
    _runSequence();
  }

  Future<void> _runSequence() async {
    final stepDelay =
        _lowDistraction ? const Duration(milliseconds: 160) : _kStepDelay;
    for (int i = 1; i < _steps.length; i++) {
      await Future.delayed(stepDelay);
      if (!mounted) return;
      setState(() {
        _visibleCount = i + 1;
        if (i == _steps.length - 1) {
          _showChips = true;
          _ringComplete = true;
        }
      });
      if (!_lowDistraction) {
        if (i == 1) unawaited(HapticFeedback.lightImpact());
        if (i == _steps.length - 1) unawaited(HapticFeedback.mediumImpact());
      }
    }
    await Future.delayed(stepDelay);
    if (!mounted) return;
    try {
      await InstalledAppsDatasource().launchApp(widget.packageName);
      if (mounted) Navigator.of(context).pop<Object?>(null);
    } on PlatformException catch (e) {
      if (mounted) Navigator.of(context).pop<Object?>(e);
    } catch (e) {
      if (mounted) Navigator.of(context).pop<Object?>(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(languageNotifier.value);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF111318) : colors.surfaceContainerHigh,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.textGray.withValues(alpha: 0.3) : colors.divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  // apexGreen icon directly on the sheet's own (soon-white)
                  // Light surface — foreground use, qualifies for the
                  // derived tone.
                  Icon(
                    Icons.rocket_launch_rounded,
                    color: isDark ? AppColors.apexGreen : colors.greenOnContainerLight,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Apex Boost Mode',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: isDark ? AppColors.white : colors.textPrimary,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      Text(
                        s.boostSubtitle,
                        style: TextStyle(
                          color: isDark ? AppColors.textGray : colors.textSecondary,
                          fontSize: 11,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Center(
                child: ApexPulse(
                  active: _ringComplete,
                  reducedMotion: _lowDistraction,
                  color: AppColors.apexGreen,
                  size: 100,
                  child: ApexRing(
                    progress: _visibleCount / _steps.length,
                    size: 80,
                    reducedMotion: _lowDistraction,
                    child: const Icon(
                      Icons.rocket_launch_rounded,
                      color: AppColors.apexGreen,
                      size: 22,
                    ),
                  ),
                ),
              ).animate().fadeIn(duration: 350.ms),
              const SizedBox(height: 20),
              for (int i = 0; i < _visibleCount; i++)
                _PrepStepRow(
                  label: _steps[i].label,
                  isCheck: _steps[i].isCheck,
                )
                    .animate(key: ValueKey(i))
                    .fadeIn(duration: 280.ms)
                    .slideX(begin: 0.04, end: 0, duration: 230.ms),
              if (_showChips) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    StatusChip(
                      label: s.boostChipSessionReady,
                      color: AppColors.apexGreen,
                      icon: Icons.check_circle_rounded,
                    ),
                    StatusChip(
                      label: s.boostChipProfileLoaded,
                      color: AppColors.cyberBlue,
                      icon: Icons.tune_rounded,
                    ),
                  ],
                )
                    .animate()
                    .fadeIn(duration: 280.ms)
                    .slideY(begin: 0.04, end: 0, duration: 230.ms),
              ],
            ],
          ),
        ),
      ),
    ),
  );
  }
}

class _PrepStepRow extends StatelessWidget {
  final String label;
  final bool isCheck;

  const _PrepStepRow({required this.label, required this.isCheck});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
    // apexGreen check icon / spinner directly on the sheet's own (soon-
    // white) Light surface — foreground use, qualifies for the derived tone.
    final iconColor = isDark ? AppColors.apexGreen : colors.greenOnContainerLight;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          SizedBox(
            width: 20,
            height: 20,
            child: isCheck
                ? Icon(
                    Icons.check_circle_rounded,
                    color: iconColor,
                    size: 20,
                  )
                : SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: iconColor,
                    ),
                  ),
          ),
          const SizedBox(width: 14),
          Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: isCheck
                      ? (isDark ? AppColors.white : colors.textPrimary)
                      : (isDark ? AppColors.textGray : colors.textSecondary),
                  fontSize: 13,
                ),
          ),
        ],
      ),
    );
  }
}

// ─── Apex Scan card ───────────────────────────────────────────────────────────

class _ApexScanCard extends StatelessWidget {
  final ApexScanResult result;
  final DeviceMetrics? deviceMetrics;
  final bool metricsLoading;
  final bool metricsError;
  final String? profileName;
  final bool reducedMotion;
  final bool disableAnimations;

  const _ApexScanCard({
    required this.result,
    this.deviceMetrics,
    this.metricsLoading = false,
    this.metricsError = false,
    this.profileName,
    this.reducedMotion = false,
    this.disableAnimations = false,
  });

  String _statusLabel(AppStrings s) {
    switch (result.score) {
      case ScanScore.pronto:
        return s.detailScanStatusReady;
      case ScanScore.naoVerificado:
        return s.detailScanStatusUnverified;
      case ScanScore.incompleto:
        final acesso = result.checks.where((c) => c.id == 'acesso').firstOrNull;
        if (acesso?.status == ScanCheckStatus.fail) return s.detailScanStatusAppNotFound;
        return s.detailScanStatusIncomplete;
    }
  }

  Color _statusColor() => switch (result.score) {
        ScanScore.pronto => AppColors.apexGreen,
        ScanScore.naoVerificado => AppColors.cyberBlue,
        ScanScore.incompleto => AppColors.energyOrange,
      };

  /// Resolves [_statusColor] for foreground use (badge/header/check-row
  /// text+icon) directly on the scan card's own Light surface. Each of the
  /// 3 possible status colors (apexGreen/energyOrange/cyberBlue) maps to
  /// its derived on-container tone.
  Color _resolvedStatusColor(ApexThemeColors colors, bool isDark) {
    final statusColor = _statusColor();
    if (isDark) return statusColor;
    if (statusColor == AppColors.apexGreen) return colors.greenOnContainerLight;
    if (statusColor == AppColors.energyOrange) return colors.orangeOnContainerLight;
    if (statusColor == AppColors.cyberBlue) return colors.blueOnContainerLight;
    return statusColor;
  }

  IconData _statusIcon() => switch (result.score) {
        ScanScore.pronto => Icons.verified_rounded,
        ScanScore.naoVerificado => Icons.help_outline_rounded,
        ScanScore.incompleto => Icons.warning_amber_rounded,
      };

  Widget _buildStatusBadge(AppStrings s, Color statusColor, Color resolvedStatusColor) {
    final badge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: statusColor.withValues(alpha: 0.35),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_statusIcon(), color: resolvedStatusColor, size: 12),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              _statusLabel(s),
              softWrap: true,
              maxLines: 2,
              style: TextStyle(
                color: resolvedStatusColor,
                fontWeight: FontWeight.bold,
                fontSize: 10,
                letterSpacing: 0.6,
              ),
            ),
          ),
        ],
      ),
    );
    if (disableAnimations) return badge;
    return badge
        .animate()
        .fadeIn(delay: 550.ms, duration: reducedMotion ? 160.ms : 300.ms)
        .scale(
          begin: reducedMotion
              ? const Offset(0.94, 0.94)
              : const Offset(0.86, 0.86),
          end: const Offset(1.0, 1.0),
          delay: 550.ms,
          duration: reducedMotion ? 150.ms : 280.ms,
          curve: Curves.easeOutBack,
        );
  }

  /// A column narrower than a word forces Flutter to hard-break that word
  /// character by character (there's no way to place it whole on any line):
  /// unlike a browser's default `overflow-wrap: normal`, Flutter's text
  /// layout hard-breaks any word that doesn't fit its line, regardless of
  /// how many characters would otherwise fit. So the only width that is
  /// actually safe is the FULL natural width of the widest word — a smaller,
  /// dynamically-measured fragment (e.g. "enough for ~3 characters") still
  /// lets the Row branch be picked when the column can't fit a whole word,
  /// which is exactly what produced the physical character-by-character
  /// wrap this heuristic exists to prevent.
  double _minSafeColumnWidth(BuildContext context, String text, TextStyle style) {
    var minSafe = 0.0;
    for (final word in text.split(' ')) {
      if (word.isEmpty) continue;
      final painter = TextPainter(
        text: TextSpan(text: word, style: style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      if (painter.width > minSafe) minSafe = painter.width;
    }
    return minSafe;
  }

  double _badgeWidth(BuildContext context, String label, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: label, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    // icon(12) + gap(5) + horizontal padding(8*2) + border(~2)
    return painter.width + 12 + 5 + 16 + 2;
  }

  /// Decides, from the REAL available width (not a device-model breakpoint),
  /// whether the icon + title/subtitle + status badge fit comfortably on one
  /// row. When they don't, the header stacks vertically instead of letting
  /// the title/subtitle Expanded column collapse into a sliver that forces
  /// character-by-character wrapping.
  Widget _buildHeader(
    BuildContext context,
    AppStrings s,
    Color statusColor,
    Color resolvedStatusColor,
    ApexThemeColors colors,
    bool isDark,
  ) {
    final titleStyle = const TextStyle(
      fontWeight: FontWeight.bold,
      fontSize: 11,
      letterSpacing: 1.4,
    );
    final subtitleStyle = TextStyle(
      color: isDark ? AppColors.textGray : colors.textSecondary,
      fontSize: 10,
      letterSpacing: 0.3,
    );
    const badgeStyle = TextStyle(
      fontWeight: FontWeight.bold,
      fontSize: 10,
      letterSpacing: 0.6,
    );
    const iconSize = 16.0;
    const iconGap = 8.0;
    const badgeGap = 8.0;

    final statusLabel = _statusLabel(s);
    final badge = _buildStatusBadge(s, statusColor, resolvedStatusColor);
    final titleColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('APEX SCAN', style: titleStyle.copyWith(color: resolvedStatusColor)),
        const SizedBox(height: 2),
        Text(s.detailScanSubtitle, style: subtitleStyle),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final titleSafe = _minSafeColumnWidth(context, 'APEX SCAN', titleStyle);
        final subtitleSafe =
            _minSafeColumnWidth(context, s.detailScanSubtitle, subtitleStyle);
        final minColumnWidth = titleSafe > subtitleSafe ? titleSafe : subtitleSafe;
        final badgeW = _badgeWidth(context, statusLabel, badgeStyle);
        final reserved = iconSize + iconGap + badgeGap + badgeW;
        final availableForColumn = constraints.maxWidth - reserved;

        if (availableForColumn >= minColumnWidth) {
          return Row(
            key: const Key('apexScanHeaderRow'),
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(Icons.radar_rounded, color: resolvedStatusColor, size: iconSize),
              const SizedBox(width: iconGap),
              Expanded(child: titleColumn),
              const SizedBox(width: badgeGap),
              badge,
            ],
          );
        }

        return Column(
          key: const Key('apexScanHeaderColumn'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(Icons.radar_rounded, color: resolvedStatusColor, size: iconSize),
                const SizedBox(width: iconGap),
                Expanded(child: titleColumn),
              ],
            ),
            const SizedBox(height: 8),
            badge,
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(languageNotifier.value);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
    final statusColor = _statusColor();
    final resolvedStatusColor = _resolvedStatusColor(colors, isDark);
    // Dividers between APEX SCAN / PREPARAÇÃO APEX / MÉTRICAS REAIS below
    // implement CLAUDE.md §9.2's mandatory visual separation between those
    // sections — kept visible (not translucent-white-on-white) in Light via
    // `colors.divider`.
    final sectionDividerColor =
        isDark ? AppColors.white.withValues(alpha: 0.06) : colors.divider;
    final content = Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0D1016) : colors.cardSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: statusColor.withValues(alpha: 0.30),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: statusColor.withValues(alpha: 0.10),
            blurRadius: 16,
            spreadRadius: 0,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: _buildHeader(context, s, statusColor, resolvedStatusColor, colors, isDark),
          ),
          Divider(height: 1, color: sectionDividerColor),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              children: [
                for (int i = 0; i < result.checks.length; i++)
                  _ScanCheckRow(
                    check: result.checks[i],
                    index: i,
                    translatedMessage: s.detailScanCheckMessage(
                      result.checks[i],
                      profileLabel: profileName,
                    ),
                    reducedMotion: reducedMotion,
                    disableAnimations: disableAnimations,
                  ),
              ],
            ),
          ),
          Divider(height: 1, color: sectionDividerColor),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: PreparationPanel(),
          ),
          Divider(height: 1, color: sectionDividerColor),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: _RealMetricsSection(
              metrics: deviceMetrics,
              loading: metricsLoading,
              hasError: metricsError,
              reducedMotion: reducedMotion,
              disableAnimations: disableAnimations,
            ),
          ),
        ],
      ),
    );
    if (disableAnimations) return content;
    return content
        .animate()
        .fadeIn(delay: 380.ms, duration: reducedMotion ? 260.ms : 500.ms)
        .slideY(
          begin: reducedMotion ? 0.02 : 0.06,
          end: 0,
          delay: 380.ms,
          duration: reducedMotion ? 220.ms : 420.ms,
          curve: Curves.easeOut,
        );
  }
}

// ─── Scan check row ───────────────────────────────────────────────────────────

class _ScanCheckRow extends StatelessWidget {
  final ScanCheck check;
  final int index;
  final String? translatedMessage;
  final bool reducedMotion;
  final bool disableAnimations;

  const _ScanCheckRow({
    required this.check,
    required this.index,
    this.translatedMessage,
    this.reducedMotion = false,
    this.disableAnimations = false,
  });

  (IconData, Color) _iconAndColor() {
    return switch (check.status) {
      ScanCheckStatus.ok => (Icons.check_circle_rounded, AppColors.apexGreen),
      ScanCheckStatus.warn => (
          Icons.warning_amber_rounded,
          AppColors.energyOrange
        ),
      ScanCheckStatus.fail => (Icons.cancel_rounded, AppColors.energyOrange),
      ScanCheckStatus.info => (Icons.info_outline_rounded, AppColors.cyberBlue),
    };
  }

  /// Resolves the check-row icon color for foreground use directly on the
  /// scan card's own Light surface. apexGreen/energyOrange/cyberBlue each
  /// map to their derived on-container tone.
  Color _resolvedColor(Color color, ApexThemeColors colors, bool isDark) {
    if (isDark) return color;
    if (color == AppColors.apexGreen) return colors.greenOnContainerLight;
    if (color == AppColors.energyOrange) return colors.orangeOnContainerLight;
    if (color == AppColors.cyberBlue) return colors.blueOnContainerLight;
    return color;
  }

  @override
  Widget build(BuildContext context) {
    final (icon, color) = _iconAndColor();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
    final resolvedColor = _resolvedColor(color, colors, isDark);
    final delay = Duration(milliseconds: 600 + index * 70);
    final content = Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: resolvedColor, size: 15),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              translatedMessage ?? check.message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: check.status == ScanCheckStatus.info
                        ? (isDark ? AppColors.textGray : colors.textSecondary)
                        : (isDark
                            ? AppColors.white.withValues(alpha: 0.85)
                            : colors.textPrimary),
                    fontSize: 12,
                    height: 1.4,
                  ),
            ),
          ),
        ],
      ),
    );
    if (disableAnimations) return content;
    return content
        .animate()
        .fadeIn(delay: delay, duration: reducedMotion ? 150.ms : 300.ms)
        .slideX(
          begin: reducedMotion ? -0.016 : -0.04,
          end: 0,
          delay: delay,
          duration: reducedMotion ? 130.ms : 250.ms,
        );
  }
}

// ─── Real metrics section ─────────────────────────────────────────────────────

class _RealMetricsSection extends StatelessWidget {
  final DeviceMetrics? metrics;
  final bool loading;
  final bool hasError;
  final bool reducedMotion;
  final bool disableAnimations;

  const _RealMetricsSection({
    required this.metrics,
    required this.loading,
    required this.hasError,
    this.reducedMotion = false,
    this.disableAnimations = false,
  });

  String _formatMb(int bytes, AppStrings s) {
    if (bytes <= 0) return s.snapshotUnavailable;
    final mb = bytes / (1024 * 1024);
    return '${mb.toStringAsFixed(0)} MB';
  }

  String _latencyLabel(DeviceMetrics m, AppStrings s) => switch (m.latencyStatus) {
        LatencyStatus.success => '${m.latencyMs} ms',
        LatencyStatus.timeout => s.snapshotLatencyTimeout,
        LatencyStatus.noNetwork => s.snapshotLatencyNoNetwork,
        LatencyStatus.error => s.snapshotUnavailable,
      };

  Color _latencyColor(DeviceMetrics m) => switch (m.latencyStatus) {
        LatencyStatus.success => AppColors.apexGreen,
        LatencyStatus.timeout => AppColors.energyOrange,
        LatencyStatus.noNetwork => AppColors.energyOrange,
        LatencyStatus.error => AppColors.textGray,
      };

  String _memoryStateLabel(DeviceMetrics m, AppStrings s) {
    if (m.totalMemoryBytes <= 0) return s.snapshotUnavailable;
    return m.isLowMemory ? s.detailMemoryLow : s.snapshotMemoryNormal;
  }

  Color _memoryStateColor(DeviceMetrics m) {
    if (m.totalMemoryBytes <= 0) return AppColors.textGray;
    return m.isLowMemory ? AppColors.energyOrange : AppColors.apexGreen;
  }

  /// Resolves a `_RealMetricRow.valueColor` for foreground use directly on
  /// the (Light) card surface. Only apexGreen/energyOrange are authorized
  /// derived tones; AppColors.white/textGray map to the ordinary neutral
  /// text tokens (not a brand-color concern).
  Color _resolvedValueColor(Color color, ApexThemeColors colors, bool isDark) {
    if (isDark) return color;
    if (color == AppColors.apexGreen) return colors.greenOnContainerLight;
    if (color == AppColors.energyOrange) return colors.orangeOnContainerLight;
    if (color == AppColors.white) return colors.textPrimary;
    if (color == AppColors.textGray) return colors.textSecondary;
    return color;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(languageNotifier.value);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            // Class A — cyberBlue icon clears the 3:1 icon bar (3.68:1).
            const Icon(Icons.memory_rounded, color: AppColors.cyberBlue, size: 13),
            const SizedBox(width: 6),
            // MÉTRICAS REAIS section title (CLAUDE.md §9.2) — muted/
            // secondary label token, distinguishable from the colored
            // chips/badges of the sibling PREPARAÇÃO APEX section.
            Text(
              s.detailMetricsTitle,
              style: TextStyle(
                color: isDark ? AppColors.textGray : colors.textSecondary,
                fontWeight: FontWeight.bold,
                fontSize: 10,
                letterSpacing: 1.4,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          s.detailMetricsSubtitle,
          style: TextStyle(
            color: isDark ? AppColors.textGray : colors.textSecondary,
            fontSize: 9,
            letterSpacing: 0.3,
          ),
        ),
        const SizedBox(height: 12),
        if (loading)
          const _MetricsLoadingRow()
        else if (hasError || metrics == null)
          const _MetricsErrorRow()
        else ...[
          _RealMetricRow(
            label: s.snapshotRamAvail,
            value: _formatMb(metrics!.availableMemoryBytes, s),
            valueColor: _resolvedValueColor(AppColors.white, colors, isDark),
          ),
          _RealMetricRow(
            label: s.snapshotRamTotal,
            value: _formatMb(metrics!.totalMemoryBytes, s),
            valueColor: _resolvedValueColor(AppColors.white, colors, isDark),
          ),
          _RealMetricRow(
            label: s.snapshotRamState,
            value: _memoryStateLabel(metrics!, s),
            valueColor: _resolvedValueColor(_memoryStateColor(metrics!), colors, isDark),
          ),
          _RealMetricRow(
            label: s.snapshotLatency,
            subtitle: s.detailLatencySubtitle,
            value: _latencyLabel(metrics!, s),
            valueColor: _resolvedValueColor(_latencyColor(metrics!), colors, isDark),
          ),
        ],
      ],
    );
    if (disableAnimations) return content;
    return content
        .animate()
        .fadeIn(delay: 900.ms, duration: reducedMotion ? 200.ms : 400.ms)
        .slideY(
          begin: reducedMotion ? 0.016 : 0.04,
          end: 0,
          delay: 900.ms,
          duration: reducedMotion ? 170.ms : 350.ms,
        );
  }
}

class _MetricsLoadingRow extends StatelessWidget {
  const _MetricsLoadingRow();

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(languageNotifier.value);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          SizedBox(
            width: 12,
            height: 12,
            child: CircularProgressIndicator(
              strokeWidth: 1.5,
              color: AppColors.cyberBlue.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            s.detailMetricsLoading,
            style: TextStyle(
              color: isDark
                  ? AppColors.textGray.withValues(alpha: 0.7)
                  : colors.textSecondary,
              fontSize: 11,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricsErrorRow extends StatelessWidget {
  const _MetricsErrorRow();

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(languageNotifier.value);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: isDark
                ? AppColors.textGray.withValues(alpha: 0.5)
                : colors.textSecondary,
            size: 14,
          ),
          const SizedBox(width: 8),
          Text(
            s.detailMetricsUnavailable,
            style: TextStyle(
              color: isDark
                  ? AppColors.textGray.withValues(alpha: 0.6)
                  : colors.textSecondary,
              fontSize: 11,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }
}

class _RealMetricRow extends StatelessWidget {
  final String label;
  final String? subtitle;
  final String value;
  final Color valueColor;

  const _RealMetricRow({
    required this.label,
    this.subtitle,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: isDark ? AppColors.textGray : colors.textSecondary,
                    fontSize: 11,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: TextStyle(
                      color: isDark
                          ? AppColors.textGray.withValues(alpha: 0.55)
                          : colors.textSecondary,
                      fontSize: 9,
                      letterSpacing: 0.2,
                    ),
                  ),
              ],
            ),
          ),
          // valueColor is pre-resolved by the caller (_RealMetricsSection)
          // via _resolvedValueColor — already Light-safe here.
          Text(
            value,
            style: TextStyle(
              color: valueColor,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
