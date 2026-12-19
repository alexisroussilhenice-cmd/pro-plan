import 'dart:ui' show Color;

/// The side a role plays for. Drives the card's label and colour band.
enum Camp {
  wolves(
    label: 'Camp des loups',
    band: Color(0xFFB8323A),
    labelColor: Color(0xFFE46A6F),
  ),
  village(
    label: 'Camp du village',
    band: Color(0xFF2F5DA8),
    labelColor: Color(0xFF8FB2F0),
  ),
  ambiguous(
    label: 'Camp au choix',
    band: Color(0xFFC88A2E),
    labelColor: Color(0xFFE8B867),
  ),
  loner(
    label: 'Joue en solitaire',
    band: Color(0xFF7B5CC4),
    labelColor: Color(0xFFB9A3F0),
  );

  const Camp({
    required this.label,
    required this.band,
    required this.labelColor,
  });

  /// Small caps text printed at the top of the card.
  final String label;

  /// Colour of the band at the bottom of the card.
  final Color band;

  /// Lighter tint of [band], readable on the night background.
  final Color labelColor;
}
