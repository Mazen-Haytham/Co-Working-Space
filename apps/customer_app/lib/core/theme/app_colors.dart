import 'package:flutter/material.dart';

/// Color palette for the Customer app (cool white-blue + periwinkle).
///
/// Tokens are sampled from the assignment figures. Colors used for text or
/// button fills are darkened where needed to reach WCAG AA contrast.
abstract final class AppColors {
  // --- Surfaces -----------------------------------------------------------
  static const Color background = Color(0xFFF3F6FB);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFDDE2EE);

  // --- Brand --------------------------------------------------------------
  /// Periwinkle from the figures: selected table/chairs, stepper pill,
  /// selected-chip outline. White text on it is only ~2.6:1, so do not use it
  /// as a fill behind small text.
  static const Color periwinkle = Color(0xFF86A0FC);

  /// Darker periwinkle for button fills / links (white text ~4.8:1, AA).
  static const Color primary = Color(0xFF4A68E0);

  // --- Room plan ----------------------------------------------------------
  static const Color table = Color(0xFFD4D7E1);
  static const Color tableTop = Color(0xFFDCDFE8); // subtle vertical tint
  static const Color stepperMinus = Color(0xFFCED1D8);

  // --- Time slot chips ----------------------------------------------------
  static const Color slotUnavailable = Color(0xFFF3F7FA);
  static const Color slotUnavailableText = Color(0xFF8A93A6);

  // --- Text ---------------------------------------------------------------
  static const Color ink = Color(0xFF1F2433);

  /// Secondary/label text (~5.6:1 on [background]).
  static const Color muted = Color(0xFF5B6475);

  // --- Status -------------------------------------------------------------
  static const Color error = Color(0xFFC0392B);
  static const Color success = Color(0xFF2E7D4F);

  // --- Legacy names still used by the auth screens ------------------------
  // They map onto the new palette so the auth UI re-styles automatically.
  static const Color white = surface;
  static const Color lagoon = primary;
  static const Color deepSpruce = ink;
  static const Color apricot = Color(0xFFF6A23A);
  static const Color cream = background;
  static const Color sageLine = border;
  static const Color mossGrey = muted;
  static const Color brick = error;
  static const Color fern = success;
}
