import 'dart:math' as math;

import 'package:flutter/material.dart';

/// WCAG 2.1 relative luminance for a color, per the standard formula:
/// https://www.w3.org/TR/WCAG21/#dfn-relative-luminance
double relativeLuminance(Color c) {
  double lin(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  final r = lin(c.r);
  final g = lin(c.g);
  final b = lin(c.b);
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

/// WCAG 2.1 contrast ratio between two colors, per the standard formula:
/// https://www.w3.org/TR/WCAG21/#dfn-contrast-ratio
double contrast(Color a, Color b) {
  final la = relativeLuminance(a);
  final lb = relativeLuminance(b);
  final lighter = la > lb ? la : lb;
  final darker = la > lb ? lb : la;
  return (lighter + 0.05) / (darker + 0.05);
}
