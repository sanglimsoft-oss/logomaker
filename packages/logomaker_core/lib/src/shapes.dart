import 'dart:math' as math;

import 'geometry.dart';
import 'path_data.dart';

// Every builder returns path data that fits the box (0, 0)-(width, height).

void _checkSize(double width, double height) {
  if (!(width > 0 && width.isFinite)) {
    throw ArgumentError.value(width, 'width');
  }
  if (!(height > 0 && height.isFinite)) {
    throw ArgumentError.value(height, 'height');
  }
}

String _closed(Iterable<Point2> points) {
  final list = points.toList();
  return formatPathData([
    MoveTo(list.first),
    for (final p in list.skip(1)) LineTo(p),
    const ClosePath(),
  ]);
}

/// A rectangle, rounded when [radius] is positive.
String rectanglePath(double width, double height, {double radius = 0}) {
  _checkSize(width, height);
  if (!(radius >= 0)) throw ArgumentError.value(radius, 'radius');
  final r = math.min(radius, math.min(width, height) / 2);
  if (r == 0) {
    return _closed([
      (x: 0, y: 0),
      (x: width, y: 0),
      (x: width, y: height),
      (x: 0, y: height),
    ]);
  }
  ArcTo corner(double x, double y) =>
      ArcTo(r, r, 0, (x: x, y: y), largeArc: false, sweep: true);
  return formatPathData([
    MoveTo((x: r, y: 0)),
    LineTo((x: width - r, y: 0)),
    corner(width, r),
    LineTo((x: width, y: height - r)),
    corner(width - r, height),
    LineTo((x: r, y: height)),
    corner(0, height - r),
    LineTo((x: 0, y: r)),
    corner(r, 0),
    const ClosePath(),
  ]);
}

/// An ellipse filling the box.
String ellipsePath(double width, double height) {
  _checkSize(width, height);
  final rx = width / 2, ry = height / 2;
  ArcTo half(double x) =>
      ArcTo(rx, ry, 0, (x: x, y: ry), largeArc: false, sweep: true);
  return formatPathData(
    [MoveTo((x: 0, y: ry)), half(width), half(0), const ClosePath()],
  );
}

Point2 _onEllipse(double width, double height, double turn, double scale) {
  final angle = turn * 2 * math.pi - math.pi / 2;
  return (
    x: width / 2 * (1 + scale * math.cos(angle)),
    y: height / 2 * (1 + scale * math.sin(angle)),
  );
}

/// A regular polygon inscribed in the box's ellipse, first corner on top.
String polygonPath(double width, double height, int sides) {
  _checkSize(width, height);
  if (sides < 3) throw ArgumentError.value(sides, 'sides');
  return _closed([
    for (var i = 0; i < sides; i++) _onEllipse(width, height, i / sides, 1),
  ]);
}

/// A star whose inner corners lie at [innerRatio] of the outer radius.
String starPath(
  double width,
  double height, {
  int points = 5,
  double innerRatio = 0.5,
}) {
  _checkSize(width, height);
  if (points < 3) throw ArgumentError.value(points, 'points');
  if (!(innerRatio > 0 && innerRatio <= 1)) {
    throw ArgumentError.value(innerRatio, 'innerRatio');
  }
  return _closed([
    for (var i = 0; i < points * 2; i++)
      _onEllipse(width, height, i / (points * 2), i.isEven ? 1 : innerRatio),
  ]);
}

/// A shield with a flat top and a pointed bottom.
String shieldPath(double width, double height) {
  _checkSize(width, height);
  Point2 p(double x, double y) => (x: width * x, y: height * y);
  return formatPathData([
    MoveTo(p(0, 0)),
    LineTo(p(1, 0)),
    LineTo(p(1, 0.5)),
    CubicTo(p(1, 0.75), p(0.75, 0.9), p(0.5, 1)),
    CubicTo(p(0.25, 0.9), p(0, 0.75), p(0, 0.5)),
    const ClosePath(),
  ]);
}

/// A flat ribbon with a notch cut into each end.
String ribbonPath(double width, double height, {double notch = 0.15}) {
  _checkSize(width, height);
  if (!(notch >= 0 && notch < 0.5)) {
    throw ArgumentError.value(notch, 'notch');
  }
  return _closed([
    (x: 0, y: 0),
    (x: width, y: 0),
    (x: width * (1 - notch), y: height / 2),
    (x: width, y: height),
    (x: 0, y: height),
    (x: width * notch, y: height / 2),
  ]);
}
