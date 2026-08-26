import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:apex_booster_plus/core/constants/app_colors.dart';
import 'package:apex_booster_plus/core/i18n/app_language.dart';
import 'package:apex_booster_plus/core/i18n/app_strings.dart';
import 'package:apex_booster_plus/core/theme/apex_theme_colors.dart';
import 'package:apex_booster_plus/data/repositories/shared_preferences_game_library_repository.dart';
import 'package:apex_booster_plus/domain/entities/apex_game.dart';
import 'package:apex_booster_plus/domain/entities/gfx_profile.dart';
import 'package:apex_booster_plus/presentation/widgets/apex_background.dart';
import 'package:apex_booster_plus/presentation/widgets/app_icon_widget.dart';

class GfxProfileScreen extends StatefulWidget {
  final String gameId;

  const GfxProfileScreen({super.key, required this.gameId});

  @override
  State<GfxProfileScreen> createState() => _GfxProfileScreenState();
}

class _GfxProfileScreenState extends State<GfxProfileScreen> {
  ApexGame? _game;
  bool _loading = true;
  bool _saving = false;
  SharedPreferencesGameLibraryRepository? _repo;

  @override
  void initState() {
    super.initState();
    _loadGame();
  }

  Future<void> _loadGame() async {
    if (widget.gameId.isEmpty) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    _repo = SharedPreferencesGameLibraryRepository(prefs);
    final game = await _repo!.getGameById(widget.gameId);
    if (mounted) setState(() { _game = game; _loading = false; });
  }

  Future<void> _selectProfile(String? label) async {
    final game = _game;
    final repo = _repo;
    if (game == null || repo == null || _saving) return;

    setState(() => _saving = true);

    final ApexGame updated;
    if (label == null) {
      updated = game.copyWith(clearLocalProfileName: true, updatedAt: DateTime.now());
    } else {
      updated = game.copyWith(localProfileName: label, updatedAt: DateTime.now());
    }

    await repo.updateGame(updated);

    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: languageNotifier,
      builder: (context, _) {
        final s = AppStrings(languageNotifier.value);
        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: ApexBackground(
            child: SafeArea(
              child: Column(
                children: [
                  _GfxHeader(s: s, onBack: () => context.pop()),
                  Expanded(
                    child: _loading
                        ? const Center(
                            child: CircularProgressIndicator(
                              color: AppColors.cyberBlue,
                              strokeWidth: 2,
                            ),
                          )
                        : _game == null
                            ? _GameNotFound(s: s, onBack: () => context.pop())
                            : _GfxContent(
                                game: _game!,
                                saving: _saving,
                                s: s,
                                onSelectProfile: _selectProfile,
                              ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// ─── Header ───────────────────────────────────────────────────────────────────

class _GfxHeader extends StatelessWidget {
  final AppStrings s;
  final VoidCallback onBack;

  const _GfxHeader({required this.s, required this.onBack});

  @override
  Widget build(BuildContext context) {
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
            tooltip: s.gfxBackTooltip,
          ),
          Row(
            children: [
              // Title icon sits directly on the ambient (Light) background,
              // not a tinted container — qualifies for the derived tone.
              Icon(
                Icons.tune_rounded,
                color: isDark
                    ? AppColors.energyOrange
                    : colors.orangeOnContainerLight,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                s.gfxTitle,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: isDark ? AppColors.white : colors.textPrimary,
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Not found ────────────────────────────────────────────────────────────────

class _GameNotFound extends StatelessWidget {
  final AppStrings s;
  final VoidCallback onBack;

  const _GameNotFound({required this.s, required this.onBack});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
    return Center(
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
              s.gfxNotFoundTitle,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: isDark ? AppColors.white : colors.textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              s.gfxNotFoundDesc,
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
    ).animate().fadeIn(duration: 400.ms);
  }
}

// ─── GFX content ──────────────────────────────────────────────────────────────

class _GfxContent extends StatelessWidget {
  final ApexGame game;
  final bool saving;
  final AppStrings s;
  final Future<void> Function(String? label) onSelectProfile;

  const _GfxContent({
    required this.game,
    required this.saving,
    required this.s,
    required this.onSelectProfile,
  });

  @override
  Widget build(BuildContext context) {
    final currentProfile = GfxProfile.fromLabel(game.localProfileName);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;

    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _GameBanner(game: game, s: s)
              .animate()
              .fadeIn(duration: 400.ms)
              .slideY(begin: 0.04, end: 0, duration: 350.ms),
          const SizedBox(height: 24),
          Text(
            s.gfxInstruction,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: isDark ? AppColors.textGray : colors.textSecondary,
                  fontSize: 13,
                ),
          ).animate().fadeIn(duration: 400.ms, delay: 80.ms),
          const SizedBox(height: 20),
          ...GfxProfile.values.indexed.map(
            (entry) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _ProfileCard(
                profile: entry.$2,
                isSelected: currentProfile == entry.$2,
                saving: saving,
                s: s,
                onTap: () => onSelectProfile(entry.$2.label),
              ).animate().fadeIn(
                    duration: 350.ms,
                    delay: Duration(milliseconds: 120 + entry.$1 * 60),
                  ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _NoneCard(
              isSelected: currentProfile == null,
              saving: saving,
              s: s,
              onTap: () => onSelectProfile(null),
            )
                .animate()
                .fadeIn(
                  duration: 350.ms,
                  delay: Duration(
                    milliseconds: 120 + GfxProfile.values.length * 60,
                  ),
                ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 12,
                color: isDark
                    ? AppColors.textGray.withValues(alpha: 0.5)
                    : colors.textSecondary,
              ),
              const SizedBox(width: 6),
              // Honest-disclaimer copy (CLAUDE.md §10) — wording unchanged,
              // only the color token migrates.
              Text(
                s.gfxFootnote,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: isDark
                          ? AppColors.textGray.withValues(alpha: 0.5)
                          : colors.textSecondary,
                      fontSize: 11,
                      fontStyle: FontStyle.italic,
                    ),
              ),
            ],
          )
              .animate()
              .fadeIn(
                duration: 350.ms,
                delay: Duration(
                  milliseconds: 160 + GfxProfile.values.length * 60,
                ),
              ),
        ],
      ),
    );
  }
}

// ─── Game banner ──────────────────────────────────────────────────────────────

class _GameBanner extends StatelessWidget {
  final ApexGame game;
  final AppStrings s;

  const _GameBanner({required this.game, required this.s});

  @override
  Widget build(BuildContext context) {
    final resolvedProfile = GfxProfile.fromLabel(game.localProfileName);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        // Dark keeps the translucent gradient byte-identical; Light uses a
        // solid orange-tonal container instead (translucent white-over-dark
        // gradients wash out on a light ambient background).
        gradient: isDark
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.energyOrange.withValues(alpha: 0.12),
                  AppColors.white.withValues(alpha: 0.04),
                ],
              )
            : null,
        color: isDark ? null : colors.orangeContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.energyOrange.withValues(alpha: 0.25),
          width: 1,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          AppIconWidget(packageName: game.packageName, size: 44),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  game.name,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: isDark ? AppColors.white : colors.textPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (game.localProfileName != null) ...[
                  const SizedBox(height: 4),
                  // "Current profile" line is always rendered in the energy-
                  // orange hue regardless of which profile is active — a
                  // foreground use directly on the (Light) banner surface,
                  // so it qualifies for the derived tone.
                  Text(
                    '${s.gfxCurrentPrefix}${resolvedProfile != null ? s.gfxProfileLabel(resolvedProfile) : game.localProfileName!}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: isDark
                              ? AppColors.energyOrange
                              : colors.orangeOnContainerLight,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Profile card ─────────────────────────────────────────────────────────────

class _ProfileCard extends StatelessWidget {
  final GfxProfile profile;
  final bool isSelected;
  final bool saving;
  final AppStrings s;
  final VoidCallback onTap;

  const _ProfileCard({
    required this.profile,
    required this.isSelected,
    required this.saving,
    required this.s,
    required this.onTap,
  });

  /// Resolves the "on-container" foreground substitute for [profile]'s
  /// [GfxProfile.accentColor] when it's rendered directly as text/icon on a
  /// light surface. apexGreen/energyOrange/cyberBlue each map to their
  /// derived on-container tone; textGray (Economia) is an ordinary
  /// muted-text color, not a brand-color concern, so it maps straight to
  /// the semantic `textSecondary` token.
  Color _resolvedAccent(ApexThemeColors colors, bool isDark) {
    final accent = profile.accentColor;
    if (isDark) return accent;
    if (accent == AppColors.apexGreen) return colors.greenOnContainerLight;
    if (accent == AppColors.energyOrange) return colors.orangeOnContainerLight;
    if (accent == AppColors.textGray) return colors.textSecondary;
    if (accent == AppColors.cyberBlue) return colors.blueOnContainerLight;
    return accent;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
    final resolvedAccent = _resolvedAccent(colors, isDark);
    // Light-only solid tonal-container fill for the selected state (Task 0
    // containers), chosen per profile's brand accent; "Economia" has no
    // brand hue (textGray) so it falls back to a neutral elevated surface.
    final Color selectedContainerLight;
    final accent = profile.accentColor;
    if (accent == AppColors.apexGreen) {
      selectedContainerLight = colors.greenContainer;
    } else if (accent == AppColors.energyOrange) {
      selectedContainerLight = colors.orangeContainer;
    } else if (accent == AppColors.cyberBlue) {
      selectedContainerLight = colors.blueContainer;
    } else {
      selectedContainerLight = colors.surfaceContainerHigh;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        gradient: isDark
            ? (isSelected
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      profile.accentColor.withValues(alpha: 0.18),
                      profile.accentColor.withValues(alpha: 0.06),
                    ],
                  )
                : LinearGradient(
                    colors: [
                      AppColors.white.withValues(alpha: 0.05),
                      AppColors.white.withValues(alpha: 0.02),
                    ],
                  ))
            : null,
        color: isDark
            ? null
            : (isSelected ? selectedContainerLight : colors.cardSurface),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSelected
              ? profile.accentColor.withValues(alpha: 0.55)
              : (isDark ? AppColors.white.withValues(alpha: 0.08) : colors.divider),
          width: isSelected ? 1.5 : 1,
        ),
        boxShadow: isSelected
            ? [
                BoxShadow(
                  color: profile.accentColor.withValues(alpha: 0.15),
                  blurRadius: 12,
                  spreadRadius: 0,
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: saving ? null : onTap,
          borderRadius: BorderRadius.circular(12),
          splashColor: profile.accentColor.withValues(alpha: 0.1),
          highlightColor: profile.accentColor.withValues(alpha: 0.05),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: profile.accentColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: profile.accentColor.withValues(alpha: 0.3),
                      width: 1,
                    ),
                  ),
                  child: Icon(
                    profile.icon,
                    color: resolvedAccent,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.gfxProfileLabel(profile),
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: isSelected
                                  ? resolvedAccent
                                  : (isDark ? AppColors.white : colors.textPrimary),
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.w500,
                              fontSize: 14,
                            ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        s.gfxProfileDescription(profile),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: isDark ? AppColors.textGray : colors.textSecondary,
                              fontSize: 12,
                            ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                if (isSelected)
                  Icon(
                    Icons.check_circle_rounded,
                    color: resolvedAccent,
                    size: 22,
                  )
                else
                  Icon(
                    Icons.radio_button_unchecked_rounded,
                    color: isDark
                        ? AppColors.textGray.withValues(alpha: 0.35)
                        : colors.textSecondary.withValues(alpha: 0.6),
                    size: 22,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── None card ────────────────────────────────────────────────────────────────

class _NoneCard extends StatelessWidget {
  final bool isSelected;
  final bool saving;
  final AppStrings s;
  final VoidCallback onTap;

  const _NoneCard({
    required this.isSelected,
    required this.saving,
    required this.s,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: isDark
            ? (isSelected ? AppColors.textGray.withValues(alpha: 0.08) : Colors.transparent)
            : (isSelected ? colors.surfaceContainerHigh : colors.cardSurface),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark
              ? (isSelected
                  ? AppColors.textGray.withValues(alpha: 0.35)
                  : AppColors.white.withValues(alpha: 0.06))
              : colors.divider,
          width: isSelected ? 1.5 : 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: saving ? null : onTap,
          borderRadius: BorderRadius.circular(12),
          splashColor: AppColors.textGray.withValues(alpha: 0.1),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.textGray.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AppColors.textGray.withValues(alpha: 0.2),
                      width: 1,
                    ),
                  ),
                  child: Icon(
                    Icons.remove_circle_outline_rounded,
                    color: isDark
                        ? AppColors.textGray.withValues(alpha: 0.55)
                        : colors.textSecondary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.gfxNoneLabel,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: isSelected
                                  ? (isDark ? AppColors.white : colors.textPrimary)
                                  : (isDark ? AppColors.textGray : colors.textSecondary),
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              fontStyle: isSelected
                                  ? FontStyle.normal
                                  : FontStyle.italic,
                              fontSize: 14,
                            ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        s.gfxNoneDesc,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: isDark
                                  ? AppColors.textGray.withValues(alpha: 0.6)
                                  : colors.textSecondary,
                              fontSize: 12,
                            ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                if (isSelected)
                  Icon(
                    Icons.check_circle_rounded,
                    color: isDark ? AppColors.textGray : colors.textPrimary,
                    size: 22,
                  )
                else
                  Icon(
                    Icons.radio_button_unchecked_rounded,
                    color: isDark
                        ? AppColors.textGray.withValues(alpha: 0.3)
                        : colors.textSecondary.withValues(alpha: 0.6),
                    size: 22,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
