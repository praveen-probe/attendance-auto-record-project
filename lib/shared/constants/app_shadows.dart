import 'package:flutter/material.dart';

/// Soft, professional shadow system for Repogent
class AppShadows {
  AppShadows._();

  // Very soft, minimal shadows with blur 20 and opacity 0.08
  static const List<BoxShadow> card = [
    BoxShadow(
      color: Color(0x14000000), // 0.08 opacity
      blurRadius: 20,
      offset: Offset(0, 8),
    ),
  ];

  static const List<BoxShadow> cardLg = [
    BoxShadow(
      color: Color(0x14000000), // 0.08 opacity
      blurRadius: 32,
      offset: Offset(0, 12),
    ),
  ];

  static const List<BoxShadow> button = [
    BoxShadow(
      color: Color(0x1A2563EB), // primary with 0.1 opacity
      blurRadius: 16,
      offset: Offset(0, 6),
    ),
  ];

  static const List<BoxShadow> buttonPrimary = [
    BoxShadow(
      color: Color(0x4D2563EB), // primary with 0.3 opacity
      blurRadius: 16,
      offset: Offset(0, 6),
    ),
  ];

  static const List<BoxShadow> floating = [
    BoxShadow(
      color: Color(0x14000000), // 0.08 opacity
      blurRadius: 24,
      offset: Offset(0, 10),
    ),
  ];

  static const List<BoxShadow> dialog = [
    BoxShadow(
      color: Color(0x1F000000), // 0.12 opacity
      blurRadius: 40,
      offset: Offset(0, 16),
    ),
  ];

  static const List<BoxShadow> subtle = [
    BoxShadow(
      color: Color(0x0A000000), // 0.04 opacity
      blurRadius: 12,
      offset: Offset(0, 4),
    ),
  ];

  static List<BoxShadow> colored(Color color, {double opacity = 0.3}) {
    return [
      BoxShadow(
        color: color.withValues(alpha: opacity),
        blurRadius: 24,
        offset: const Offset(0, 10),
      ),
    ];
  }
}