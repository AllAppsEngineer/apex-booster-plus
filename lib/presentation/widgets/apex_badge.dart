import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/apex_theme_colors.dart';

class ApexBadge extends StatelessWidget {
  final String label;
  final Color color;

  const ApexBadge({
    super.key,
    required this.label,
    this.color = AppColors.apexGreen,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
    return Container(
      height: 28,
      constraints: const BoxConstraints(minWidth: 48),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: 0.26),
            color.withValues(alpha: 0.12),
          ],
        ),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: color.withValues(alpha: 0.80),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.30),
            blurRadius: 10,
            spreadRadius: -1,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Text(
        label,
        maxLines: 1,
        style: TextStyle(
          // Label sits on the badge's own low-alpha gradient tint of [color]
          // (the caller's accent, unrestricted). Dark keeps the original
          // white label (readable on a translucent-dark card); Light uses
          // textPrimary since a near-white label would wash out against the
          // badge's pale tint over the ambient Light background.
          color: isDark ? Colors.white : colors.textPrimary,
          fontWeight: FontWeight.bold,
          fontSize: 10,
          letterSpacing: 1.4,
        ),
      ),
    );
  }
}
