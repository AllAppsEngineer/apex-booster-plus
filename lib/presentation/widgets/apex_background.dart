import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/theme/apex_theme_colors.dart';

class ApexBackground extends StatelessWidget {
  final Widget child;

  const ApexBackground({super.key, required this.child});

  static const _darkGradient = [
    Color(0xFF0A1A0F),
    Color(0xFF070707),
    Color(0xFF050505),
  ];

  // Fundo claro com leve tinta verde no centro para preservar identidade Apex
  // sem ficar branco chapado.
  static const _lightGradient = [
    Color(0xFFE7F3EB),
    Color(0xFFF1F1F3),
    Color(0xFFF7F7F9),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary =
        Theme.of(context).extension<ApexThemeColors>()?.textPrimary ??
        (isDark ? ApexThemeColors.dark : ApexThemeColors.light).textPrimary;

    return Stack(
      fit: StackFit.expand,
      children: [
        Container(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0, -0.3),
              radius: 1.2,
              colors: isDark ? _darkGradient : _lightGradient,
              stops: const [0.0, 0.5, 1.0],
            ),
          ),
        ),
        CustomPaint(painter: _ParticlePainter(color: textPrimary)),
        child,
      ],
    );
  }
}

class _ParticlePainter extends CustomPainter {
  final Color color;

  const _ParticlePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color.withValues(alpha: 0.05);
    final random = math.Random(42);
    for (var i = 0; i < 30; i++) {
      canvas.drawCircle(
        Offset(
          random.nextDouble() * size.width,
          random.nextDouble() * size.height,
        ),
        1.5,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ParticlePainter oldDelegate) =>
      oldDelegate.color != color;
}
