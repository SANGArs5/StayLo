import 'package:flutter/material.dart';

/// Centralized layout dimensions, padding, margins, and border radii.
class AppDimensions {
  AppDimensions._();

  // Spacing
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 16.0;
  static const double lg = 24.0;
  static const double xl = 32.0;
  static const double xxl = 48.0;

  // Border Radii
  static const double radiusSm = 8.0;
  static const double radiusMd = 16.0;
  static const double radiusLg = 24.0;
  static const double radiusCard = 28.0;
  static const double radiusPill = 50.0;

  // Component Sizes
  static const double buttonHeight = 54.0;
  static const double logoCardSize = 138.0;

  // Padding
  static const EdgeInsets screenPadding =
      EdgeInsets.symmetric(horizontal: 24.0);
}

