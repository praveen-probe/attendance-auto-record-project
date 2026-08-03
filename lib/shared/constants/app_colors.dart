import 'package:flutter/material.dart';

/// Premium design system colors for Repogent
/// Inspired by modern SaaS applications (Apple, Linear, Notion, Stripe)
class AppColors {
  AppColors._();

  // Primary palette
  static const Color primary = Color(0xFF2563EB);
  static const Color secondary = Color(0xFF3B82F6);
  static const Color accent = Color(0xFF06B6D4);

  // Status colors
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFEF4444);
  static const Color premiumPurple = Color(0xFF7C3AED);

  // Neutral palette
  static const Color background = Color(0xFFF8FAFC);
  static const Color card = Colors.white;
  static const Color surface = Color(0xFFF1F5F9);
  static const Color border = Color(0xFFE2E8F0);
  static const Color mutedText = Color(0xFF64748B);
  static const Color darkText = Color(0xFF111827);
  static const Color lightText = Color(0xFF9CA3AF);

  // BLE status colors
  static const Color bleConnected = Color(0xFF10B981);
  static const Color bleScanning = Color(0xFF3B82F6);
  static const Color bleDisconnected = Color(0xFFEF4444);

  // Role colors
  static const Color studentColor = Color(0xFF2563EB);
  static const Color teacherColor = Color(0xFF7C3AED);
  static const Color adminColor = Color(0xFFDC2626);

  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primary, secondary],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const LinearGradient accentGradient = LinearGradient(
    colors: [accent, Color(0xFF0891B2)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient successGradient = LinearGradient(
    colors: [success, Color(0xFF059669)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient warningGradient = LinearGradient(
    colors: [warning, Color(0xFFD97706)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient dangerGradient = LinearGradient(
    colors: [danger, Color(0xFFDC2626)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient purpleGradient = LinearGradient(
    colors: [premiumPurple, Color(0xFF6D28D9)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}