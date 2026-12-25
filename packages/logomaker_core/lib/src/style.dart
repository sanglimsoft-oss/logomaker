import 'geometry.dart';

/// An outline drawn around a shape or glyph.
final class Outline {
  /// Creates an outline; [color] is 32-bit ARGB.
  Outline(this.color, this.width) {
    if (color < 0 || color > 0xFFFFFFFF) {
      throw ArgumentError.value(color, 'color');
    }
    if (!(width > 0 && width.isFinite)) {
      throw ArgumentError.value(width, 'width');
    }
  }

  /// ARGB color.
  final int color;

  /// Line width in the object's own units.
  final double width;

  /// The outline as JSON.
  Map<String, Object?> toJson() => {'color': color, 'width': width};
}

/// Look and placement shared by every object.
final class Style {
  /// Creates a style. A null [fill] leaves the inside empty.
  Style({
    Matrix2x3? transform,
    this.fill = 0xFF000000,
    this.outline,
    this.opacity = 1,
  }) : transform = transform ?? Matrix2x3.identity {
    if (!(opacity >= 0 && opacity <= 1)) {
      throw ArgumentError.value(opacity, 'opacity');
    }
    if (fill != null && (fill! < 0 || fill! > 0xFFFFFFFF)) {
      throw ArgumentError.value(fill, 'fill');
    }
  }

  /// Maps the object's own coordinates into its parent.
  final Matrix2x3 transform;

  /// ARGB fill color.
  final int? fill;

  /// Outline, if any.
  final Outline? outline;

  /// Opacity from 0 to 1.
  final double opacity;

  /// Returns a copy; pass `() => null` to remove the fill or outline.
  Style copyWith({
    Matrix2x3? transform,
    int? Function()? fill,
    Outline? Function()? outline,
    double? opacity,
  }) =>
      Style(
        transform: transform ?? this.transform,
        fill: fill == null ? this.fill : fill(),
        outline: outline == null ? this.outline : outline(),
        opacity: opacity ?? this.opacity,
      );
}

/// Bends text along a circle.
final class Curve {
  /// Creates a curve from the measured advance [widths] of each character.
  Curve({
    required this.radius,
    required Iterable<double> widths,
    this.below = false,
  }) : widths = List.unmodifiable(widths) {
    if (!(radius > 0 && radius.isFinite)) {
      throw ArgumentError.value(radius, 'radius');
    }
    if (!this.widths.every((w) => w >= 0 && w.isFinite)) {
      throw ArgumentError.value(widths, 'widths');
    }
  }

  /// Radius of the circle.
  final double radius;

  /// One advance width per character (code point).
  final List<double> widths;

  /// Whether the text runs along the bottom of the circle.
  final bool below;

  /// The curve as JSON.
  Map<String, Object?> toJson() =>
      {'radius': radius, 'widths': widths, 'below': below};
}
