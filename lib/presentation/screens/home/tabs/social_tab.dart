import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:apex_booster_plus/core/constants/app_colors.dart';
import 'package:apex_booster_plus/core/i18n/app_language.dart';
import 'package:apex_booster_plus/core/i18n/app_strings.dart';
import 'package:apex_booster_plus/core/theme/apex_theme_colors.dart';
import 'package:apex_booster_plus/data/repositories/shared_preferences_game_library_repository.dart';
import 'package:apex_booster_plus/domain/entities/apex_game.dart';
import 'package:apex_booster_plus/presentation/widgets/apex_background.dart';
import 'package:apex_booster_plus/presentation/widgets/apex_badge.dart';
import 'package:apex_booster_plus/presentation/widgets/app_icon_widget.dart';
import 'package:apex_booster_plus/presentation/widgets/social/floating_capture_card.dart';

class SocialTab extends StatefulWidget {
  final bool isActive;
  const SocialTab({super.key, this.isActive = false});

  @override
  State<SocialTab> createState() => _SocialTabState();
}

class _SocialTabState extends State<SocialTab> {
  List<ApexGame> _games = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(SocialTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final games = await SharedPreferencesGameLibraryRepository(prefs).getGames();
    if (!mounted) return;
    setState(() {
      _games = games;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: languageNotifier,
      builder: (context, _) {
        final s = AppStrings(languageNotifier.value);
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final colors =
            Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
        return ApexBackground(
          child: SafeArea(
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.socialTabTitle,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: isDark ? AppColors.white : colors.textPrimary,
                          fontWeight: FontWeight.bold,
                          height: 1.2,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    s.socialTabSubtitle,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: isDark ? AppColors.textGray : colors.textSecondary,
                        ),
                  ),
                  const SizedBox(height: 28),
                  const FloatingCaptureCard(),
                  const SizedBox(height: 20),
                  _CreateCardSection(s: s, loading: _loading, games: _games),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CreateCardSection extends StatelessWidget {
  final AppStrings s;
  final bool loading;
  final List<ApexGame> games;

  const _CreateCardSection({
    required this.s,
    required this.loading,
    required this.games,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        // Dark keeps the original translucent brand gradient byte-identical;
        // Light uses the soft green tonal container fill (this card is a
        // green-accented "featured" CTA, matching its green badge/border —
        // same container-token technique used for accent cards elsewhere in
        // this migration) since a faint white tint alone doesn't separate
        // the card from an already-light page background.
        gradient: isDark
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.apexGreen.withValues(alpha: 0.08),
                  AppColors.white.withValues(alpha: 0.03),
                ],
              )
            : null,
        color: isDark ? null : colors.greenContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.apexGreen.withValues(alpha: 0.22),
          width: 1,
        ),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ApexBadge(label: s.socialTabCreateBadge, color: AppColors.apexGreen),
          const SizedBox(height: 14),
          Text(
            s.socialStudioCreateCard,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: isDark ? AppColors.white : colors.textPrimary,
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            s.socialStudioCreateCardHint,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: isDark ? AppColors.textGray : colors.textSecondary,
                  fontSize: 13,
                ),
          ),
          const SizedBox(height: 16),
          if (loading)
            const Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else if (games.isEmpty)
            Text(
              s.socialTabPickGameEmpty,
              style: TextStyle(
                color: isDark
                    ? AppColors.textGray.withValues(alpha: 0.8)
                    : colors.textSecondary,
                fontSize: 13,
              ),
            )
          else ...[
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                key: const Key('social_tab_create_new_card_cta'),
                onPressed: () => _openGameChooser(context, s, games),
                icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                label: Text(
                  s.socialTabCreateNewCardCta,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 14),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.apexGreen,
                  foregroundColor: Colors.black,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              s.socialTabQuickAccessLabel.toUpperCase(),
              style: TextStyle(
                color: isDark
                    ? AppColors.textGray.withValues(alpha: 0.6)
                    : colors.textSecondary,
                fontSize: 10,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 4),
            Column(
              children: [for (final game in games) _GamePickerTile(game: game)],
            ),
          ],
        ],
      ),
    );
  }

  void _openGameChooser(
      BuildContext context, AppStrings s, List<ApexGame> games) {
    if (games.isEmpty) return;
    if (games.length == 1) {
      debugPrint('[ApexStudio] create new card cta - single game shortcut');
      context.push('/share-studio/${games.first.id}');
      return;
    }
    debugPrint('[ApexStudio] create new card cta - opening game chooser');
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: isDark ? const Color(0xFF111111) : colors.surfaceContainerHigh,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) => _GameChooserSheet(s: s, games: games),
    );
  }
}

class _GameChooserSheet extends StatelessWidget {
  final AppStrings s;
  final List<ApexGame> games;

  const _GameChooserSheet({required this.s, required this.games});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF333333) : colors.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              s.socialTabChooseGameSheetTitle,
              style: TextStyle(
                color: isDark ? Colors.white : colors.textPrimary,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              s.socialTabChooseGameSheetSubtitle,
              style: TextStyle(
                color: isDark ? const Color(0xFF666666) : colors.textSecondary,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 12),
            for (final game in games)
              _GamePickerTile(
                game: game,
                onBeforeNavigate: () => Navigator.of(context).pop(),
              ),
          ],
        ),
      ),
    );
  }
}

class _GamePickerTile extends StatelessWidget {
  final ApexGame game;
  final VoidCallback? onBeforeNavigate;
  const _GamePickerTile({required this.game, this.onBeforeNavigate});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () {
          debugPrint('[ApexStudio] social tab game tapped');
          onBeforeNavigate?.call();
          context.push('/share-studio/${game.id}');
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          child: Row(
            children: [
              AppIconWidget(packageName: game.packageName, size: 36),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  game.name,
                  style: TextStyle(
                    color: isDark ? AppColors.white : colors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              // Decorative trailing chevron, low-alpha — exempt from the
              // 3:1 icon bar per the established precedent in
              // configuracoes_tab.dart/biblioteca_tab.dart (redundant with
              // the whole tappable row). Kept as the fixed brand hex.
              Icon(
                Icons.arrow_forward_ios_rounded,
                color: AppColors.apexGreen.withValues(alpha: 0.45),
                size: 13,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
