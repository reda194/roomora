import 'package:flutter/material.dart';

/// Color tokens taken from the Figma styles.
abstract final class AppColors {
  /// Figma style: Primary
  static const Color primary = Color(0xFF000000);

  /// Figma style: Bg
  static const Color background = Color(0xFFECE8E5);

  /// Figma style: Card color
  static const Color card = Color(0xFFFFFFFF);

  /// Text/icons placed on [primary] surfaces.
  static const Color onPrimary = Color(0xFFFFFFFF);

  /// Screen titles (#121212).
  static const Color heading = Color(0xFF121212);

  /// Secondary text, hints, dividers — black at 40%.
  static const Color textSecondary = Color(0x66000000);

  /// Figma style: secendary — product image backgrounds.
  static const Color surfaceMuted = Color(0xFFF1F1F1);

  /// Frosted-glass fill (white @40%) for floating bars and chips.
  static const Color glass = Color(0x66FFFFFF);

  /// Inactive navigation item fill — black @6%.
  static const Color navInactive = Color(0x0F000000);

  /// Figma style: Error — destructive actions (e.g. "Clear All").
  static const Color error = Color(0xFFF5221D);

  /// Modal scrim over blurred content — black @24%.
  static const Color scrim = Color(0x3D000000);

  /// Hairline border on muted chips — black @2%.
  static const Color borderSubtle = Color(0x05000000);

  /// Input/outlined-button borders and disabled button fill — black at 10%.
  static const Color border = Color(0x1A000000);

  /// Pending step circle on Track Order (#F3F3F3).
  static const Color stepPending = Color(0xFFF3F3F3);
}
