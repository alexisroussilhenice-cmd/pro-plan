import 'dart:ui' show Color;

/// Palette of « Le Village Maudit ».
abstract final class AppColors {
  /// Very dark night blue: card background and deepest sky.
  static const Color night = Color(0xFF060B16);

  /// Background of screens.
  static const Color dusk = Color(0xFF0B1020);

  /// Glow at the top of screens.
  static const Color moonHalo = Color(0xFF1A2440);

  static const Color gold = Color(0xFFD4A955);
  static const Color goldLight = Color(0xFFE2BD6A);
  static const Color goldDark = Color(0xFF8C6A2C);
  static const Color goldGlow = Color(0xFFF0CB7A);

  /// Titles (role names, headings).
  static const Color parchment = Color(0xFFF3E7C4);

  /// Body text.
  static const Color ink = Color(0xFFE9E4D6);

  /// Secondary text, e.g. a role's power.
  static const Color inkSoft = Color(0xFFD9CFBF);

  /// Discreet hints.
  static const Color inkMuted = Color(0xFFC9B27A);
}
