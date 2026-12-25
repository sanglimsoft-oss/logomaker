import 'dart:math' as math;

import 'json.dart';

/// A position; y grows downwards.
typedef Point2 = ({double x, double y});

/// An axis-aligned box.
final class Bounds {
  /// Creates a box from its edges.
  const Bounds(this.left, this.top, this.right, this.bottom);

  /// The smallest box around [points], which must not be empty.
  factory Bounds.around(Iterable<Point2> points) {
    var left = double.infinity, top = double.infinity;
    var right = double.negativeInfinity, bottom = double.negativeInfinity;
    for (final p in points) {
      left = math.min(left, p.x);
      top = math.min(top, p.y);
      right = math.max(right, p.x);
      bottom = math.max(bottom, p.y);
    }
    if (left > right) throw ArgumentError.value(points, 'points', 'empty');
    return Bounds(left, top, right, bottom);
  }

  /// Left edge.
  final double left;

  /// Top edge.
  final double top;

  /// Right edge.
  final double right;

  /// Bottom edge.
  final double bottom;

  /// Horizontal size.
  double get width => right - left;

  /// Vertical size.
  double get height => bottom - top;

  /// Middle point.
  Point2 get center => (x: (left + right) / 2, y: (top + bottom) / 2);

  /// The smallest box holding this one and [other].
  Bounds union(Bounds other) => Bounds(
        math.min(left, other.left),
        math.min(top, other.top),
        math.max(right, other.right),
        math.max(bottom, other.bottom),
      );

  @override
  bool operator ==(Object other) =>
      other is Bounds &&
      other.left == left &&
      other.top == top &&
      other.right == right &&
      other.bottom == bottom;

  @override
  int get hashCode => Object.hash(left, top, right, bottom);

  @override
  String toString() => 'Bounds($left, $top, $right, $bottom)';
}

/// A 2 by 3 affine transform, laid out like the SVG `matrix(a b c d e f)`.
///
/// A point maps to `(a*x + c*y + e, b*x + d*y + f)`.
final class Matrix2x3 {
  /// Creates a matrix; every entry must be finite.
  Matrix2x3(this.a, this.b, this.c, this.d, this.e, this.f) {
    if (![a, b, c, d, e, f].every((v) => v.isFinite)) {
      throw ArgumentError.value([a, b, c, d, e, f], 'matrix', 'not finite');
    }
  }

  /// A shift by ([dx], [dy]).
  factory Matrix2x3.translation(double dx, double dy) =>
      Matrix2x3(1, 0, 0, 1, dx, dy);

  /// A scale that leaves [anchor] in place.
  factory Matrix2x3.scaling(
    double sx,
    double sy, [
    Point2 anchor = (x: 0, y: 0),
  ]) =>
      Matrix2x3(sx, 0, 0, sy, anchor.x * (1 - sx), anchor.y * (1 - sy));

  /// A rotation by [radians] around [pivot]; positive turns clockwise on
  /// screen.
  factory Matrix2x3.rotation(double radians, [Point2 pivot = (x: 0, y: 0)]) {
    final cos = math.cos(radians), sin = math.sin(radians);
    return Matrix2x3(
      cos,
      sin,
      -sin,
      cos,
      pivot.x - cos * pivot.x + sin * pivot.y,
      pivot.y - sin * pivot.x - cos * pivot.y,
    );
  }

  /// Reads a list of six numbers.
  factory Matrix2x3.fromJson(Object? json) {
    final list = asList(json, 'transform');
    if (list.length != 6) {
      throw const FormatException('transform needs 6 numbers');
    }
    final v = [for (final n in list) asDouble(n, 'transform')];
    return Matrix2x3(v[0], v[1], v[2], v[3], v[4], v[5]);
  }

  /// The transform that changes nothing.
  static final identity = Matrix2x3(1, 0, 0, 1, 0, 0);

  /// Horizontal scale part.
  final double a;

  /// Vertical shear part.
  final double b;

  /// Horizontal shear part.
  final double c;

  /// Vertical scale part.
  final double d;

  /// Horizontal shift.
  final double e;

  /// Vertical shift.
  final double f;

  /// The transform that applies [inner] first and then this one.
  Matrix2x3 operator *(Matrix2x3 inner) => Matrix2x3(
        a * inner.a + c * inner.b,
        b * inner.a + d * inner.b,
        a * inner.c + c * inner.d,
        b * inner.c + d * inner.d,
        a * inner.e + c * inner.f + e,
        b * inner.e + d * inner.f + f,
      );

  /// Maps a point.
  Point2 apply(Point2 p) =>
      (x: a * p.x + c * p.y + e, y: b * p.x + d * p.y + f);

  /// The reverse transform, or null when this one flattens the plane.
  Matrix2x3? inverse() {
    final det = a * d - b * c;
    if (det.abs() < 1e-12) return null;
    return Matrix2x3(
      d / det,
      -b / det,
      -c / det,
      a / det,
      (c * f - d * e) / det,
      (b * e - a * f) / det,
    );
  }

  /// The matrix as `[a, b, c, d, e, f]`.
  List<double> toJson() => [a, b, c, d, e, f];
}
