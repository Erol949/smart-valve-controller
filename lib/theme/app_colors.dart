import 'package:flutter/material.dart';

/// Central design-token file. Keep all UI colors here so the dashboard
/// stays consistent and easy to re-theme later.
class AppColors {
  AppColors._();

  // Backgrounds
  static const Color background = Color(0xFFF2F3F5); // soft light gray
  static const Color backgroundDark = Color(0xFF1E2124); // anthracite option

  // Surfaces / cards
  static const Color cardLight = Color(0xFFFFFFFF);
  static const Color cardDark = Color(0xFF2A2D31);

  // Accent — "Industrial Orange"
  static const Color accentOrange = Color(0xFFFF6600);
  static const Color accentOrangeSoft = Color(0xFFFF8A3D);

  // Status colors
  static const Color statusOnline = Color(0xFF34C759);
  static const Color safeTeal = Color(0xFF2E9E9E);
  static const Color safeBlue = Color(0xFF3E7CB1);
  static const Color criticalRed = Color(0xFFFF3B30);

  // Text
  static const Color textPrimary = Color(0xFF1B1D1F);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textOnDark = Color(0xFFF5F5F5);

  // Borders / dividers
  static const Color borderLight = Color(0xFFE4E6E9);
}
