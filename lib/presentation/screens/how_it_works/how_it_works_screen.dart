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

class HowItWorksScreen extends StatelessWidget {
  final OnboardingMode mode;

  const HowItWorksScreen({super.key, required this.mode});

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
                            const SizedBox(height: 8),
                            _buildBackNav(context),
                            const SizedBox(height: 20),
                            _buildHeader(context, s),
                            const SizedBox(height: 8),
                            _buildFlowIntro(context, s),
                            const SizedBox(height: 16),
                            _buildCards(s),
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

  Widget _buildBackNav(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
    return GestureDetector(
      onTap: () => context.pop(),
      child: Icon(
        Icons.arrow_back_ios,
        color: isDark ? AppColors.apexGreen : colors.greenOnContainerLight,
        size: 20,
      ),
    ).animate().fadeIn(duration: 300.ms);
  }

  Widget _buildHeader(BuildContext context, AppStrings s) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
    return Text(
      s.howItWorksTitle,
      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
        color: isDark ? AppColors.white : colors.textPrimary,
        fontWeight: FontWeight.bold,
        letterSpacing: 0.5,
      ),
    ).animate().fadeIn(delay: 120.ms, duration: 500.ms);
  }

  Widget _buildFlowIntro(BuildContext context, AppStrings s) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
    return Text(
      s.howItWorksFlowIntro,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
        color: isDark ? AppColors.textGray : colors.textSecondary,
      ),
    ).animate().fadeIn(delay: 160.ms, duration: 500.ms);
  }

  Widget _buildCards(AppStrings s) {
    return Column(
      children: [
        ApexFeatureCard(
          badge: s.homeLibraryBadge,
          title: s.libraryTitle,
          subtitle: s.howItWorksCardBibSubtitle,
          accentColor: AppColors.apexGreen,
          delay: 200.ms,
        ),
        const SizedBox(height: 12),
        ApexFeatureCard(
          badge: 'SCAN',
          title: s.howItWorksCardScanTitle,
          subtitle: s.howItWorksCardScanSubtitle,
          accentColor: AppColors.cyberBlue,
          delay: 320.ms,
        ),
        const SizedBox(height: 12),
        ApexFeatureCard(
          badge: 'PREP',
          title: s.howItWorksCardPrepTitle,
          subtitle: s.howItWorksCardPrepSubtitle,
          accentColor: AppColors.cyberBlue,
          delay: 440.ms,
        ),
        const SizedBox(height: 12),
        ApexFeatureCard(
          badge: 'GO',
          title: s.howItWorksCardPlayTitle,
          subtitle: s.howItWorksCardGoSubtitle,
          accentColor: AppColors.apexGreen,
          delay: 560.ms,
        ),
      ],
    );
  }

  Widget _buildCta(BuildContext context, AppStrings s) {
    return Container(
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
          onPressed: () => context.push('/core-features', extra: mode),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.apexGreen,
            foregroundColor: AppColors.background,
            elevation: 0,
            padding: const EdgeInsets.symmetric(vertical: 18),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          child: Text(
            s.howItWorksCta,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              letterSpacing: 2.0,
              fontSize: 15,
            ),
          ),
        ),
      ),
    ).animate().fadeIn(delay: 680.ms, duration: 500.ms);
  }
}
