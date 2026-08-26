import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:apex_booster_plus/core/constants/app_colors.dart';
import 'package:apex_booster_plus/core/i18n/app_language.dart';
import 'package:apex_booster_plus/core/i18n/app_strings.dart';
import 'package:apex_booster_plus/core/theme/apex_theme_colors.dart';
import 'package:apex_booster_plus/presentation/widgets/apex_background.dart';

class HonestBoosterModeScreen extends StatelessWidget {
  const HonestBoosterModeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: languageNotifier,
      builder: (context, _) {
        final s = AppStrings(languageNotifier.value);
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Scaffold(
          backgroundColor: isDark
              ? const Color(0xFF050505)
              : Theme.of(context).scaffoldBackgroundColor,
          body: ApexBackground(
            child: SafeArea(
              child: Column(
                children: [
                  _Header(s: s, onBack: () => context.pop()),
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const ClampingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _IntroBox(s: s),
                          const SizedBox(height: 8),
                          _FaqItem(
                            question: s.honestBoosterQ1,
                            answer: s.honestBoosterA1,
                          ),
                          _FaqItem(
                            question: s.honestBoosterQ2,
                            answer: s.honestBoosterA2,
                          ),
                          _FaqItem(
                            question: s.honestBoosterQ3,
                            answer: s.honestBoosterA3,
                          ),
                          _FaqItem(
                            question: s.honestBoosterQ4,
                            answer: s.honestBoosterA4,
                          ),
                          _FaqItem(
                            question: s.honestBoosterQ5,
                            answer: s.honestBoosterA5,
                          ),
                          _FaqItem(
                            question: s.honestBoosterQ6,
                            answer: s.honestBoosterA6,
                          ),
                        ],
                      ),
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

// ─── Header ──────────────────────────────────────────────────────────────────

class _Header extends StatelessWidget {
  final AppStrings s;
  final VoidCallback onBack;

  const _Header({required this.s, required this.onBack});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Row(
        children: [
          GestureDetector(
            onTap: onBack,
            child: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: isDark ? AppColors.white : colors.textPrimary,
              size: 20,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              s.honestBoosterScreenTitle,
              style: TextStyle(
                color: isDark ? AppColors.white : colors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.2,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    )
        .animate()
        .fadeIn(duration: 300.ms)
        .slideY(begin: -0.06, end: 0, duration: 280.ms);
  }
}

// ─── Intro box ───────────────────────────────────────────────────────────────

class _IntroBox extends StatelessWidget {
  final AppStrings s;
  const _IntroBox({required this.s});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        // Container tint/border stay raw cyberBlue in both themes — Class A
        // brand-accent container fill, unchanged (binding rules only govern
        // foreground text/icon, not background/border fills).
        color: AppColors.cyberBlue.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: AppColors.cyberBlue.withValues(alpha: 0.18),
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.verified_outlined,
            color: isDark
                ? AppColors.cyberBlue.withValues(alpha: 0.8)
                : colors.blueOnContainerLight,
            size: 16,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              s.honestBoosterIntro,
              style: TextStyle(
                color: isDark ? AppColors.textGray : colors.textSecondary,
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(delay: 60.ms, duration: 400.ms);
  }
}

// ─── FAQ item ────────────────────────────────────────────────────────────────

class _FaqItem extends StatelessWidget {
  final String question;
  final String answer;

  const _FaqItem({required this.question, required this.answer});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Divider(
          color: isDark ? const Color(0xFF1E1E1E) : colors.divider,
          height: 1,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                question,
                style: TextStyle(
                  color:
                      isDark ? AppColors.apexGreen : colors.greenOnContainerLight,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                answer,
                style: TextStyle(
                  color: isDark ? AppColors.textGray : colors.textSecondary,
                  fontSize: 13,
                  height: 1.55,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
