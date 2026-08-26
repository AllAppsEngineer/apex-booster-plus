import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/i18n/app_language.dart';
import '../../../core/i18n/app_strings.dart';
import '../../../core/onboarding/onboarding_flow.dart';
import '../../../core/theme/apex_theme_colors.dart';
import '../../widgets/apex_background.dart';
import '../../widgets/apex_feature_card.dart';

class WelcomeScreen extends StatelessWidget {
  final OnboardingMode mode;

  const WelcomeScreen({super.key, required this.mode});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: languageNotifier,
      builder: (context, _) {
        final s = AppStrings(languageNotifier.value);
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Scaffold(
          backgroundColor: isDark
              ? AppColors.background
              : Theme.of(context).scaffoldBackgroundColor,
          body: ApexBackground(
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 20),
                            _buildHero(context, s),
                            const SizedBox(height: 20),
                            _buildFeatures(s),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildCta(context, s),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHero(BuildContext context, AppStrings s) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          s.appName,
          style: Theme.of(context).textTheme.displayMedium?.copyWith(
            color: isDark ? AppColors.apexGreen : colors.greenOnContainerLight,
            shadows: [
              Shadow(
                color: AppColors.apexGreen.withValues(alpha: 0.5),
                blurRadius: 20,
              ),
            ],
          ),
        )
            .animate()
            .fadeIn(duration: 700.ms)
            .scale(begin: const Offset(0.92, 0.92), duration: 700.ms),
        const SizedBox(height: 10),
        Text(
          s.appTagline,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            letterSpacing: 1.2,
          ),
        ).animate().fadeIn(delay: 250.ms, duration: 600.ms),
        const SizedBox(height: 12),
        Text(
          s.welcomeIntroLine,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: isDark ? AppColors.textGray : colors.textSecondary,
            height: 1.5,
          ),
        ).animate().fadeIn(delay: 320.ms, duration: 600.ms),
      ],
    );
  }

  Widget _buildFeatures(AppStrings s) {
    return Column(
      children: [
        ApexFeatureCard(
          badge: s.homeLibraryBadge,
          title: s.welcomeCardBibTitle,
          subtitle: s.welcomeCardBibSubtitle,
          accentColor: AppColors.apexGreen,
          delay: 440.ms,
        ),
        const SizedBox(height: 12),
        ApexFeatureCard(
          badge: 'SCAN',
          title: s.welcomeCardScanTitle,
          subtitle: s.welcomeCardScanSubtitle,
          accentColor: AppColors.cyberBlue,
          delay: 560.ms,
        ),
        const SizedBox(height: 12),
        ApexFeatureCard(
          badge: 'GO',
          title: s.welcomeCardGoTitle,
          subtitle: s.welcomeCardGoSubtitle,
          accentColor: AppColors.apexGreen,
          delay: 680.ms,
        ),
      ],
    );
  }

  Widget _buildCta(BuildContext context, AppStrings s) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            boxShadow: [
              BoxShadow(
                color: AppColors.apexGreen.withValues(alpha: 0.28),
                blurRadius: 18,
                spreadRadius: 1,
              ),
            ],
          ),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => context.push('/how-it-works', extra: mode),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.apexGreen,
                foregroundColor: AppColors.background,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 18),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    s.welcomeCtaStart,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2.0,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Icon(Icons.arrow_forward_ios, size: 13),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => finishOnboarding(context, mode),
          child: Text(
            s.welcomeCtaSkip,
            style: TextStyle(
              color: isDark
                  ? AppColors.textGray.withValues(alpha: 0.85)
                  : colors.textSecondary.withValues(alpha: 0.85),
              fontWeight: FontWeight.w600,
              letterSpacing: 1.0,
              fontSize: 13,
            ),
          ),
        ),
      ],
    ).animate().fadeIn(delay: 800.ms, duration: 500.ms);
  }
}
