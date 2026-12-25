import 'geometry.dart';
import 'number.dart';

/// One step of a path, in absolute coordinates.
sealed class PathCommand {
  const PathCommand();

  /// The step in SVG path syntax.
  String toPathData();
}

String _pair(Point2 p) => '${formatNumber(p.x)} ${formatNumber(p.y)}';

/// Starts a new subpath.
final class MoveTo extends PathCommand {
  /// Creates the step.
  const MoveTo(this.to);

  /// Start of the subpath.
  final Point2 to;

  @override
  String toPathData() => 'M${_pair(to)}';
}

/// A straight line.
final class LineTo extends PathCommand {
  /// Creates the step.
  const LineTo(this.to);

  /// End point.
  final Point2 to;

  @override
  String toPathData() => 'L${_pair(to)}';
}

/// A cubic Bezier curve.
final class CubicTo extends PathCommand {
  /// Creates the step.
  const CubicTo(this.control1, this.control2, this.to);

  /// Handle at the start.
  final Point2 control1;

  /// Handle at the end.
  final Point2 control2;

  /// End point.
  final Point2 to;

  @override
  String toPathData() => 'C${_pair(control1)} ${_pair(control2)} ${_pair(to)}';
}

/// A quadratic Bezier curve.
final class QuadTo extends PathCommand {
  /// Creates the step.
  const QuadTo(this.control, this.to);

  /// The single handle.
  final Point2 control;

  /// End point.
  final Point2 to;

  @override
  String toPathData() => 'Q${_pair(control)} ${_pair(to)}';
}

/// An elliptical arc, with the meaning of the SVG `A` command.
final class ArcTo extends PathCommand {
  /// Creates the step.
  const ArcTo(
    this.rx,
    this.ry,
    this.rotation,
    this.to, {
    required this.largeArc,
    required this.sweep,
  });

  /// Horizontal radius.
  final double rx;

  /// Vertical radius.
  final double ry;

  /// Rotation of the ellipse in degrees.
  final double rotation;

  /// Whether the longer way round is taken.
  final bool largeArc;

  /// Whether the arc turns clockwise on screen.
  final bool sweep;

  /// End point.
  final Point2 to;

  @override
  String toPathData() => 'A${formatNumber(rx)} ${formatNumber(ry)} '
      '${formatNumber(rotation)} ${largeArc ? 1 : 0} ${sweep ? 1 : 0} '
      '${_pair(to)}';
}

/// Closes the current subpath.
final class ClosePath extends PathCommand {
  /// Creates the step.
  const ClosePath();

  @override
  String toPathData() => 'Z';
}

/// Joins [commands] into the value of an SVG `d` attribute.
String formatPathData(Iterable<PathCommand> commands) =>
    commands.map((c) => c.toPathData()).join(' ');

final _separator = RegExp(r'[\s,]*');
final _number = RegExp(r'[+-]?(\d+\.?\d*|\.\d+)([eE][+-]?\d+)?');
final _letter = RegExp('[MmLlHhVvCcSsQqTtAaZz]');

/// Parses SVG path data.
///
/// Relative and shorthand forms (`H V S T`) come back as absolute [LineTo],
/// [CubicTo] and [QuadTo] steps. Anything else is a [FormatException].
List<PathCommand> parsePathData(String data) {
  var at = 0;
  void skip() => at = _separator.matchAsPrefix(data, at)!.end;

  double number() {
    skip();
    final match = _number.matchAsPrefix(data, at);
    final value = match == null ? null : double.parse(match[0]!);
    if (value == null || !value.isFinite) {
      throw FormatException('number expected', data, at);
    }
    at = match!.end;
    return value;
  }

  // Arc flags are single digits and may touch the next number.
  bool flag() {
    skip();
    if (at < data.length && (data[at] == '0' || data[at] == '1')) {
      return data[at++] == '1';
    }
    throw FormatException('arc flag expected', data, at);
  }

  final result = <PathCommand>[];
  Point2 current = (x: 0, y: 0);
  var start = current;
  Point2? cubicHandle, quadHandle;
  var command = '';
  skip();
  while (at < data.length) {
    if (_letter.matchAsPrefix(data, at) != null) {
      command = data[at++];
    } else if (command.isEmpty || command == 'Z' || command == 'z') {
      throw FormatException('command expected', data, at);
    }
    final kind = command.toUpperCase();
    if (result.isEmpty && kind != 'M') {
      throw FormatException('path must start with M', data);
    }
    final relative = command != kind;
    final origin = current;
    Point2 point() {
      final x = number(), y = number();
      return relative ? (x: origin.x + x, y: origin.y + y) : (x: x, y: y);
    }

    Point2 mirrored(Point2? handle) => handle == null
        ? origin
        : (x: 2 * origin.x - handle.x, y: 2 * origin.y - handle.y);

    Point2? nextCubic, nextQuad;
    switch (kind) {
      case 'M':
        current = start = point();
        result.add(MoveTo(current));
        // Further pairs after a move are lines.
        command = relative ? 'l' : 'L';
      case 'L':
        current = point();
        result.add(LineTo(current));
      case 'H':
        final x = number();
        current = (x: relative ? origin.x + x : x, y: origin.y);
        result.add(LineTo(current));
      case 'V':
        final y = number();
        current = (x: origin.x, y: relative ? origin.y + y : y);
        result.add(LineTo(current));
      case 'C' || 'S':
        final first = kind == 'C' ? point() : mirrored(cubicHandle);
        nextCubic = point();
        current = point();
        result.add(CubicTo(first, nextCubic, current));
      case 'Q' || 'T':
        final handle = kind == 'Q' ? point() : mirrored(quadHandle);
        nextQuad = handle;
        current = point();
        result.add(QuadTo(handle, current));
      case 'A':
        final rx = number().abs(), ry = number().abs(), rotation = number();
        final largeArc = flag(), sweep = flag();
        current = point();
        result.add(
          ArcTo(rx, ry, rotation, current, largeArc: largeArc, sweep: sweep),
        );
      case 'Z':
        current = start;
        result.add(const ClosePath());
    }
    cubicHandle = nextCubic;
    quadHandle = nextQuad;
    skip();
  }
  return result;
}
