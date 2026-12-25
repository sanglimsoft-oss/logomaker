import 'dart:math' as math;

/// Hue in degrees with saturation and lightness from 0 to 1.
typedef Hsl = ({double h, double s, double l});

/// OKLCH lightness, chroma and hue in degrees.
typedef Oklch = ({double l, double c, double h});

(double, double, double) _rgb(int argb) => (
      ((argb >> 16) & 0xFF) / 255,
      ((argb >> 8) & 0xFF) / 255,
      (argb & 0xFF) / 255,
    );

int _argb(double r, double g, double b, int alpha) {
  int byte(double v) => (v.clamp(0.0, 1.0) * 255).round();
  return (alpha << 24) | (byte(r) << 16) | (byte(g) << 8) | byte(b);
}

/// Converts an ARGB color to HSL; alpha is dropped.
Hsl toHsl(int argb) {
  final (r, g, b) = _rgb(argb);
  final high = math.max(r, math.max(g, b));
  final low = math.min(r, math.min(g, b));
  final l = (high + low) / 2;
  final span = high - low;
  if (span == 0) return (h: 0, s: 0, l: l);
  final s = span / (1 - (2 * l - 1).abs());
  final sector = high == r
      ? ((g - b) / span) % 6
      : high == g
          ? (b - r) / span + 2
          : (r - g) / span + 4;
  return (h: sector * 60, s: s, l: l);
}

/// Converts HSL to an ARGB color.
int fromHsl(Hsl color, {int alpha = 0xFF}) {
  final (:h, :s, :l) = color;
  final a = s * math.min(l, 1 - l);
  double channel(int n) {
    final k = (n + h / 30) % 12;
    return l - a * math.max(-1.0, math.min(math.min(k - 3, 9 - k), 1.0));
  }

  return _argb(channel(0), channel(8), channel(4), alpha);
}

double _linear(double v) =>
    v <= 0.04045 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();

double _gamma(double v) => v <= 0.0031308
    ? v * 12.92
    : 1.055 * math.pow(v, 1 / 2.4).toDouble() - 0.055;

double _cbrt(double v) => v.sign * math.pow(v.abs(), 1 / 3).toDouble();

/// Converts an ARGB color to OKLCH; alpha is dropped.
Oklch toOklch(int argb) {
  final (sr, sg, sb) = _rgb(argb);
  final r = _linear(sr), g = _linear(sg), b = _linear(sb);
  final l = _cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b);
  final m = _cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b);
  final s = _cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
  final lightness = 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s;
  final a = 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s;
  final bb = 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s;
  final chroma = math.sqrt(a * a + bb * bb);
  final hue = chroma < 1e-4 ? 0.0 : (math.atan2(bb, a) * 180 / math.pi) % 360;
  return (l: lightness, c: chroma, h: hue);
}

/// Converts OKLCH to ARGB, clipping colors outside the sRGB range.
int fromOklch(Oklch color, {int alpha = 0xFF}) {
  final angle = color.h * math.pi / 180;
  final a = color.c * math.cos(angle), b = color.c * math.sin(angle);
  double cube(double v) => v * v * v;
  final l = cube(color.l + 0.3963377774 * a + 0.2158037573 * b);
  final m = cube(color.l - 0.1055613458 * a - 0.0638541728 * b);
  final s = cube(color.l - 0.0894841775 * a - 1.2914855480 * b);
  return _argb(
    _gamma(4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s),
    _gamma(-1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s),
    _gamma(-0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s),
    alpha,
  );
}

/// Color wheel relationships.
enum Harmony {
  /// The opposite hue.
  complementary,

  /// The two neighbors 30 degrees away.
  analogous,

  /// The two other corners of a triangle.
  triadic,
}

/// Colors that go with [argb], keeping its saturation, lightness and alpha.
List<int> harmonyColors(int argb, Harmony harmony) {
  final base = toHsl(argb);
  final turns = switch (harmony) {
    Harmony.complementary => const [180],
    Harmony.analogous => const [-30, 30],
    Harmony.triadic => const [120, 240],
  };
  return [
    for (final turn in turns)
      fromHsl(
        (h: (base.h + turn) % 360, s: base.s, l: base.l),
        alpha: (argb >> 24) & 0xFF,
      ),
  ];
}

/// WCAG 2 contrast ratio, from 1 to 21, of [foreground] on [background].
///
/// A translucent foreground is blended onto the background first; the
/// background is treated as opaque.
double contrastRatio(int foreground, int background) {
  final alpha = ((foreground >> 24) & 0xFF) / 255;
  final (fr, fg, fb) = _rgb(foreground);
  final (br, bg, bb) = _rgb(background);
  double mix(double f, double b) => f * alpha + b * (1 - alpha);
  double luminance(double r, double g, double b) =>
      0.2126 * _linear(r) + 0.7152 * _linear(g) + 0.0722 * _linear(b);
  final front = luminance(mix(fr, br), mix(fg, bg), mix(fb, bb));
  final back = luminance(br, bg, bb);
  return (math.max(front, back) + 0.05) / (math.min(front, back) + 0.05);
}

/// Whether the pair meets WCAG AA: 4.5, or 3 for large text and graphics.
bool hasReadableContrast(
  int foreground,
  int background, {
  bool large = false,
}) =>
    contrastRatio(foreground, background) >= (large ? 3 : 4.5);
