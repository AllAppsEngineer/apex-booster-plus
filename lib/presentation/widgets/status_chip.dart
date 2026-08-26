import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/apex_theme_colors.dart';

/// Chip de status reutilizável do Apex Visual System.
///
/// Sem animação — componente estático adequado para uso em [Wrap] e [Row].
/// Para overflow seguro em Row com espaço restrito, envolva em [Flexible].
class StatusChip extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;

  const StatusChip({
    super.key,
    required this.label,
    this.color = AppColors.apexGreen,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final apexColors =
        Theme.of(context).extension<ApexThemeColors>() ?? ApexThemeColors.dark;
    // Background/border tint stays on the caller's raw `color` in both
    // themes — this is a container/accent use (Class A), not foreground.
    // Only the icon+text foreground painted directly on that pale tint
    // needs a Light-safe substitute. All 4 protected brand hexes now have a
    // derived on-container tone (Task 0/Task 6); any other caller color
    // (Colors.redAccent, AppColors.textGray, GfxProfile.accentColor, etc.)
    // is assumed already Light-safe and passes through unchanged.
    final fgColor = isDark
        ? color
        : color == AppColors.apexGreen
            ? apexColors.greenOnContainerLight
            : color == AppColors.energyOrange
                ? apexColors.orangeOnContainerLight
                : color == AppColors.cyberBlue
                    ? apexColors.blueOnContainerLight
                    : color == AppColors.apexNeonRed
                        ? apexColors.neonRedOnContainerLight
                        : color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: color.withValues(alpha: 0.35),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, color: fgColor, size: 12),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: fgColor,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }
}
