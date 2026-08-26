import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:apex_booster_plus/core/constants/app_colors.dart';
import 'package:apex_booster_plus/core/i18n/app_language.dart';
import 'package:apex_booster_plus/core/i18n/app_strings.dart';
import 'package:apex_booster_plus/core/theme/apex_theme_colors.dart';
import 'package:apex_booster_plus/data/repositories/shared_preferences_session_repository.dart';
import 'package:apex_booster_plus/domain/entities/session_record.dart';
import 'package:apex_booster_plus/domain/entities/gfx_profile.dart';
import 'package:apex_booster_plus/presentation/widgets/apex_background.dart';

class HistoricoTab extends StatefulWidget {
  final bool isActive;

  const HistoricoTab({super.key, this.isActive = false});

  @override
  State<HistoricoTab> createState() => _HistoricoTabState();
}

class _HistoricoTabState extends State<HistoricoTab>
    with WidgetsBindingObserver {
  bool _isLoading = true;
  List<SessionRecord> _sessions = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadSessions();
  }

  @override
  void didUpdateWidget(HistoricoTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      _loadSessions();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadSessions();
    }
  }

  Future<void> _loadSessions() async {
    final prefs = await SharedPreferences.getInstance();
    final repo = SharedPreferencesSessionRepository(prefs);
    final sessions = await repo.getSessions();
    if (mounted) {
      setState(() {
        _sessions = sessions;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: languageNotifier,
      builder: (context, _) {
        return ApexBackground(
          child: SafeArea(
            child: _isLoading
                ? _LoadingState()
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _HistoricoHeader(sessionCount: _sessions.length),
                      Expanded(
                        child: _sessions.isEmpty
                            ? _EmptyState()
                            : _SessionList(sessions: _sessions),
                      ),
                    ],
                  ),
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(languageNotifier.value);
    final colors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(
            color: AppColors.apexGreen,
            strokeWidth: 2,
          ),
          const SizedBox(height: 16),
          Text(
            s.historyLoading,
            style: TextStyle(
              color: colors.textSecondary,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _HistoricoHeader extends StatelessWidget {
  final int sessionCount;

  const _HistoricoHeader({required this.sessionCount});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(languageNotifier.value);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s.historyHeaderLabel,
            style: TextStyle(
              color: colors.textSecondary,
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 2.0,
            ),
          ).animate().fadeIn(duration: 400.ms),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  s.historyTitle,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.bold,
                        height: 1.2,
                      ),
                )
                    .animate()
                    .fadeIn(duration: 500.ms)
                    .slideY(begin: -0.08, end: 0, duration: 400.ms),
              ),
              if (sessionCount > 0)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.cyberBlue.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.cyberBlue.withValues(alpha: 0.35),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    '$sessionCount',
                    style: TextStyle(
                      color: isDark
                          ? AppColors.cyberBlue
                          : colors.blueOnContainerLight,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ).animate().fadeIn(delay: 200.ms, duration: 400.ms),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            s.historySubtitle,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: colors.textSecondary,
                ),
          ).animate().fadeIn(delay: 100.ms, duration: 500.ms),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(languageNotifier.value);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors = Theme.of(context).extension<ApexThemeColors>() ??
        (isDark ? ApexThemeColors.dark : ApexThemeColors.light);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.history_outlined,
              size: 48,
              // Dark preserva alpha 0.5 (regressão zero); Light sobe para
              // 0.65 — mínimo de 3:1 exigido para ícones (mesma técnica de
              // preparar_tab.dart/_EmptyLibraryState).
              color: colors.textSecondary.withValues(alpha: isDark ? 0.5 : 0.65),
            )
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .fade(
                  begin: 0.4,
                  end: 0.75,
                  duration: 1400.ms,
                  curve: Curves.easeInOut,
                ),
            const SizedBox(height: 20),
            Text(
              s.historyEmptyTitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    // Empty-state deve ficar discreto e não competir com o
                    // texto de cartões reais quando a lista for populada
                    // (session card usa colors.textPrimary). Dark preserva
                    // AppColors.white byte a byte via colors.textPrimary
                    // (regressão zero); só o Light usa o tom secundário.
                    color: isDark ? colors.textPrimary : colors.textSecondary,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              s.historyEmptyDesc,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colors.textSecondary,
                    fontSize: 13,
                  ),
            ),
          ],
        ).animate().fadeIn(duration: 500.ms),
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _SessionList extends StatelessWidget {
  final List<SessionRecord> sessions;

  const _SessionList({required this.sessions});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
      itemCount: sessions.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        return _SessionCard(
          session: sessions[index],
          index: index,
          delay: (index * 60).ms,
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------

class _SessionCard extends StatelessWidget {
  final SessionRecord session;
  final int index;
  final Duration delay;

  const _SessionCard({
    required this.session,
    required this.index,
    required this.delay,
  });

  ({String label, Color color, IconData icon}) _statusInfo(
    AppStrings s,
    ApexThemeColors colors,
  ) {
    return switch (session.launchStatus) {
      'success' => (
          label: s.historyStatusSuccess,
          color: AppColors.apexGreen,
          icon: Icons.check_circle_outline,
        ),
      'attempted' => (
          label: s.historyStatusAttempted,
          color: AppColors.energyOrange,
          icon: Icons.warning_amber,
        ),
      'failed' => (
          label: s.historyStatusFailed,
          color: Colors.redAccent,
          icon: Icons.cancel_outlined,
        ),
      _ => (
          label: session.launchStatus,
          color: colors.textSecondary,
          icon: Icons.circle_outlined,
        ),
    };
  }

  String? _focusModeLabel(AppStrings s) {
    if (!session.focusModeAttempted) return null;
    return switch (session.focusModeResult) {
      'enabled'      => s.historyFocusEnabled,
      'noPermission' => s.historyFocusNoPermission,
      'error'        => s.historyFocusError,
      _              => null,
    };
  }

  String _formatDate(DateTime dt) {
    final d = dt.toLocal();
    String pad(int n) => n.toString().padLeft(2, '0');
    return '${pad(d.day)}/${pad(d.month)}/${d.year}  ${pad(d.hour)}:${pad(d.minute)}';
  }

  String _formatRam(AppStrings s) {
    final avail = session.memoryAvailableMb!;
    final total = session.memoryTotalMb!;
    final availGb = (avail / 1024).toStringAsFixed(1);
    final totalGb = (total / 1024).toStringAsFixed(1);
    final state = session.memoryState;
    if (state != null && state.isNotEmpty) {
      return s.historyRamChip(availGb, state);
    }
    return '$availGb GB / $totalGb GB';
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(languageNotifier.value);
    final colors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
    final status = _statusInfo(s, colors);
    final focusLabel = _focusModeLabel(s);
    final hasRam =
        session.memoryAvailableMb != null && session.memoryTotalMb != null;
    final hasLatency = session.apexLatencyMs != null;
    final resolvedGfxProfile = GfxProfile.fromLabel(session.gfxProfile);
    final hasGfxProfile = resolvedGfxProfile != null;
    final hasExtras = hasRam || hasLatency || focusLabel != null || hasGfxProfile;

    final cardRadius = BorderRadius.circular(12);

    final card = Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            status.color.withValues(alpha: 0.08),
            // Tint via textPrimary (não white fixo) para clarear no Dark e
            // escurecer sutilmente no Light — mesma técnica de
            // preparar_tab.dart/_EmptyLibraryState.
            colors.textPrimary.withValues(alpha: 0.03),
          ],
        ),
        borderRadius: cardRadius,
        border: Border.all(
          color: status.color.withValues(alpha: 0.20),
          width: 1,
        ),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: colors.textPrimary.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  '#${(index + 1).toString().padLeft(2, '0')}',
                  style: TextStyle(
                    color: colors.textSecondary,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              Text(
                _formatDate(session.launchedAt),
                style: TextStyle(
                  color: colors.textSecondary,
                  fontSize: 11,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            session.gameName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 8),
          _StatusBadge(
            label: status.label,
            color: status.color,
            icon: status.icon,
          ),
          if (hasExtras) ...[
            const SizedBox(height: 12),
            Divider(
              color: colors.divider,
              height: 1,
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (hasRam)
                  _MetricChip(
                    icon: Icons.memory,
                    label: _formatRam(s),
                  ),
                if (hasLatency)
                  _MetricChip(
                    icon: Icons.network_check,
                    label: '${session.apexLatencyMs} ms',
                  ),
                if (focusLabel != null)
                  _MetricChip(
                    icon: Icons.do_not_disturb_on,
                    label: focusLabel,
                  ),
                if (resolvedGfxProfile != null)
                  _MetricChip(
                    icon: resolvedGfxProfile.icon,
                    label: 'GFX: ${s.gfxProfileLabel(resolvedGfxProfile)}',
                    accentColor: resolvedGfxProfile.accentColor,
                  ),
              ],
            ),
          ],
        ],
      ),
    );

    return Material(
      color: Colors.transparent,
      borderRadius: cardRadius,
      child: InkWell(
        borderRadius: cardRadius,
        onTap: () => context.push('/result-card', extra: session),
        child: card,
      ),
    )
        .animate(delay: delay)
        .fadeIn(duration: 400.ms)
        .slideY(begin: 0.04, end: 0, duration: 300.ms);
  }
}

// ---------------------------------------------------------------------------

class _StatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  final IconData icon;

  const _StatusBadge({
    required this.label,
    required this.color,
    required this.icon,
  });

  /// Resolves [color] for foreground icon use directly on this chip's own
  /// alpha-0.12 tint of that same color. apexGreen/energyOrange/cyberBlue/
  /// apexNeonRed each map to their derived on-container tone; any other
  /// caller color (Colors.redAccent, colors.textSecondary) is assumed
  /// already Light-safe and passes through unchanged.
  Color _resolvedIconColor(ApexThemeColors colors, bool isDark) {
    if (isDark) return color;
    if (color == AppColors.apexGreen) return colors.greenOnContainerLight;
    if (color == AppColors.energyOrange) return colors.orangeOnContainerLight;
    if (color == AppColors.cyberBlue) return colors.blueOnContainerLight;
    if (color == AppColors.apexNeonRed) return colors.neonRedOnContainerLight;
    return color;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
    final resolvedIconColor = _resolvedIconColor(colors, isDark);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: color.withValues(alpha: 0.30),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: resolvedIconColor),
          const SizedBox(width: 5),
          Text(
            label,
            // Chip background is only a 12%-alpha tint of `color` — close to
            // the ambient surface, not a solid color fill. Dark keeps the
            // original solid-white label (matches ApexBadge's Dark
            // treatment); Light uses textPrimary instead of white, same
            // rationale as ApexBadge (lib/presentation/widgets/apex_badge.dart)
            // — a near-white label washes out on the chip's pale Light tint.
            style: TextStyle(
              color: isDark ? Colors.white : colors.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _MetricChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? accentColor;

  const _MetricChip({
    required this.icon,
    required this.label,
    this.accentColor,
  });

  /// Resolves [accentColor] for foreground icon use directly on this chip's
  /// own alpha-0.12 tint of that same color. apexGreen/energyOrange/
  /// cyberBlue/apexNeonRed each map to their derived on-container tone; any
  /// other caller color (e.g. GfxProfile.accentColor's textGray) is assumed
  /// already Light-safe and passes through unchanged.
  Color? _resolvedIconColor(ApexThemeColors colors, bool isDark) {
    final color = accentColor;
    if (color == null || isDark) return color;
    if (color == AppColors.apexGreen) return colors.greenOnContainerLight;
    if (color == AppColors.energyOrange) return colors.orangeOnContainerLight;
    if (color == AppColors.cyberBlue) return colors.blueOnContainerLight;
    if (color == AppColors.apexNeonRed) return colors.neonRedOnContainerLight;
    return color;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
    final color = accentColor;
    final resolvedIconColor = _resolvedIconColor(colors, isDark);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color != null
            ? color.withValues(alpha: 0.12)
            // Tint via textPrimary (não white fixo) para escurecer no Light
            // em vez de clarear um fundo já claro — mesma técnica usada no
            // gradiente/badge do _SessionCard acima.
            : colors.textPrimary.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: color != null
              ? color.withValues(alpha: 0.30)
              : colors.textPrimary.withValues(alpha: 0.12),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: resolvedIconColor ?? colors.textSecondary),
          const SizedBox(width: 4),
          Text(
            label,
            // Chip background is only a 12%-alpha tint of `color` when set —
            // same rationale as _StatusBadge above: Dark keeps solid white,
            // Light uses textPrimary instead (near-white washes out on the
            // pale Light tint).
            style: TextStyle(
              color: color != null
                  ? (isDark ? Colors.white : colors.textPrimary)
                  : colors.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
