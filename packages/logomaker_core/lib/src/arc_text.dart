import 'dart:math' as math;

/// Where one character of curved text goes, relative to the circle center.
typedef GlyphPlacement = ({double x, double y, double angle});

/// Spreads characters of the given advance [widths] along a circle.
///
/// The text is centered on the top of the circle, or on the bottom when
/// [below] is set, and always reads left to right. Each placement is the
/// middle of a character and the clockwise rotation to draw it with.
/// Advances are measured along the circle.
List<GlyphPlacement> layoutArcText(
  List<double> widths, {
  required double radius,
  bool below = false,
  double letterSpacing = 0,
}) {
  if (!(radius > 0 && radius.isFinite)) {
    throw ArgumentError.value(radius, 'radius');
  }
  if (widths.isEmpty) return const [];
  final total = widths.fold(0.0, (sum, w) => sum + w) +
      letterSpacing * (widths.length - 1);
  final direction = below ? -1 : 1;
  final middle = below ? math.pi / 2 : -math.pi / 2;
  final result = <GlyphPlacement>[];
  var cursor = -total / 2;
  for (final width in widths) {
    final theta = middle + direction * (cursor + width / 2) / radius;
    result.add((
      x: radius * math.cos(theta),
      y: radius * math.sin(theta),
      angle: theta + direction * math.pi / 2,
    ));
    cursor += width + letterSpacing;
  }
  return result;
}
