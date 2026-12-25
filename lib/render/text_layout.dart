import 'dart:math' as math;

import 'package:logomaker_core/logomaker_core.dart';

import '../fonts/font_book.dart';
import '../fonts/ttf.dart';

typedef TextShape = ({
  double width,
  double height,
  List<double> widths,
  List<PathCommand> commands,
  Point2 origin,
});

/// Lays [text] out as outlines inside the box (0, 0)-(width, height).
///
/// A non-null [radius] bends the text along a circle of that radius.
TextShape layoutText(
  FontBook fonts, {
  required String text,
  required String family,
  required double size,
  double spacing = 0,
  double? radius,
  bool below = false,
}) {
  final font = fonts.get(family);
  final glyphs = <({TtfFont font, int glyph, double advance})>[];
  for (final rune in text.runes) {
    var used = font;
    var glyph = font.glyphFor(rune);
    if (glyph == 0 && fonts.fallback.glyphFor(rune) != 0) {
      used = fonts.fallback;
      glyph = used.glyphFor(rune);
    }
    final advance = used.advanceOf(glyph) * size / used.unitsPerEm;
    glyphs.add((font: used, glyph: glyph, advance: advance));
  }
  final widths = [for (final g in glyphs) math.max(0.0, g.advance + spacing)];
  final scale = size / font.unitsPerEm;
  // Distance from the middle of a line down to its baseline.
  final baseline = (font.ascender + font.descender) / 2 * scale;
  final commands = <PathCommand>[];
  final corners = <Point2>[];

  void place(
    ({TtfFont font, int glyph, double advance}) g,
    Point2 Function(Point2) world,
  ) {
    final s = size / g.font.unitsPerEm;
    for (final command in g.font.outline(g.glyph)) {
      commands.add(
        mapCommand(
          command,
          (p) => world((x: p.x * s - g.advance / 2, y: baseline - p.y * s)),
        ),
      );
    }
  }

  final half = (font.ascender - font.descender) / 2 * scale;
  void cover(double width, Point2 Function(Point2) world) {
    for (final x in [-width / 2, width / 2]) {
      for (final y in [-half, half]) {
        corners.add(world((x: x, y: y)));
      }
    }
  }

  if (radius == null) {
    var cursor = 0.0;
    for (var i = 0; i < glyphs.length; i++) {
      final center = cursor + glyphs[i].advance / 2;
      Point2 world(Point2 p) => (x: center + p.x, y: p.y);
      place(glyphs[i], world);
      cover(glyphs[i].advance, world);
      cursor += widths[i];
    }
  } else {
    final places = layoutArcText(widths, radius: radius, below: below);
    for (var i = 0; i < glyphs.length; i++) {
      final at = places[i];
      final cos = math.cos(at.angle), sin = math.sin(at.angle);
      Point2 world(Point2 p) =>
          (x: at.x + p.x * cos - p.y * sin, y: at.y + p.x * sin + p.y * cos);
      place(glyphs[i], world);
      cover(glyphs[i].advance, world);
    }
  }
  if (corners.isEmpty) {
    return (
      width: 1,
      height: size,
      widths: widths,
      commands: const [],
      origin: (x: 0, y: 0),
    );
  }
  final box = Bounds.around(corners);
  return (
    width: math.max(1, box.width),
    height: math.max(1, box.height),
    widths: widths,
    origin: (x: -box.left, y: -box.top),
    commands: [
      for (final c in commands)
        mapCommand(c, (p) => (x: p.x - box.left, y: p.y - box.top)),
    ],
  );
}

/// Characters of [text] that neither [family] nor the fallback can draw.
String missingCharacters(FontBook fonts, String text, String family) {
  final font = fonts.get(family);
  return String.fromCharCodes({
    for (final rune in text.runes)
      if (rune > 0x20 &&
          font.glyphFor(rune) == 0 &&
          fonts.fallback.glyphFor(rune) == 0)
        rune,
  });
}

TextShape shapeOf(FontBook fonts, TextObject object) => layoutText(
  fonts,
  text: object.text,
  family: object.fontFamily,
  size: object.fontSize,
  spacing: object.letterSpacing,
  radius: object.curve?.radius,
  below: object.curve?.below ?? false,
);

/// A text object whose box is measured from the font.
TextObject makeText(
  FontBook fonts, {
  required String id,
  required String text,
  required String family,
  required double size,
  double spacing = 0,
  double? radius,
  bool below = false,
  Style? style,
}) {
  final shape = layoutText(
    fonts,
    text: text,
    family: family,
    size: size,
    spacing: spacing,
    radius: radius,
    below: below,
  );
  return TextObject(
    id: id,
    text: text,
    fontFamily: family,
    fontSize: size,
    letterSpacing: spacing,
    width: shape.width,
    height: shape.height,
    curve: radius == null
        ? null
        : Curve(radius: radius, widths: shape.widths, below: below),
    style: style,
  );
}
