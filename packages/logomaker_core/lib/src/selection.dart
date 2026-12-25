import 'dart:math' as math;

import 'command.dart';
import 'document.dart';
import 'geometry.dart';
import 'objects.dart';

/// Whether [point], in the parent's coordinates, lies on a box of [object].
///
/// Rotated boxes are tested exactly, not by their axis-aligned bounds.
bool containsPoint(LogoObject object, Point2 point) {
  final inverse = object.style.transform.inverse();
  if (inverse == null) return false;
  final local = inverse.apply(point);
  return switch (object) {
    LeafObject(:final width, :final height) =>
      local.x >= 0 && local.x <= width && local.y >= 0 && local.y <= height,
    GroupObject(:final children) => children.any(
        (c) => containsPoint(c, local),
      ),
  };
}

/// Id of the topmost top-level object under [point], or null.
String? hitTest(LogoDocument document, Point2 point) {
  for (final object in document.objects.reversed) {
    if (containsPoint(object, point)) return object.id;
  }
  return null;
}

/// Box around the objects in [ids], or null for an empty selection.
Bounds? selectionBounds(LogoDocument document, Set<String> ids) {
  final picked = pickObjects(document, ids);
  if (picked.isEmpty) return null;
  return picked.map(boundsOf).reduce((a, b) => a.union(b));
}

/// Drag points around a selected object.
enum Handle {
  /// Top left corner.
  topLeft,

  /// Middle of the top edge.
  top,

  /// Top right corner.
  topRight,

  /// Middle of the right edge.
  right,

  /// Bottom right corner.
  bottomRight,

  /// Middle of the bottom edge.
  bottom,

  /// Bottom left corner.
  bottomLeft,

  /// Middle of the left edge.
  left,

  /// Knob above the top edge.
  rotate,
}

/// Canvas positions of the handles, following the object's rotation.
///
/// A group uses its axis-aligned content box before its own transform. The
/// rotate knob sits [rotateOffset] canvas units outward from the top edge.
Map<Handle, Point2> handlesOf(LogoObject object, {double rotateOffset = 24}) {
  final box = switch (object) {
    LeafObject(:final width, :final height) => Bounds(0, 0, width, height),
    GroupObject(:final children) =>
      children.map(boundsOf).reduce((a, b) => a.union(b)),
  };
  final m = object.style.transform;
  Point2 at(double x, double y) => m.apply((x: x, y: y));
  final (:x, :y) = box.center;
  final top = at(x, box.top), middle = at(x, y);
  final dx = top.x - middle.x, dy = top.y - middle.y;
  final length = math.sqrt(dx * dx + dy * dy);
  return {
    Handle.topLeft: at(box.left, box.top),
    Handle.top: top,
    Handle.topRight: at(box.right, box.top),
    Handle.right: at(box.right, y),
    Handle.bottomRight: at(box.right, box.bottom),
    Handle.bottom: at(x, box.bottom),
    Handle.bottomLeft: at(box.left, box.bottom),
    Handle.left: at(box.left, y),
    Handle.rotate: length == 0
        ? top
        : (
            x: top.x + dx / length * rotateOffset,
            y: top.y + dy / length * rotateOffset,
          ),
  };
}

/// Result of [snapToGuides].
typedef Snap = ({double dx, double dy, double? guideX, double? guideY});

/// Finds the small shift that lines [moving] up with nearby boxes.
///
/// Left, center and right (or top, middle and bottom) of [moving] are compared
/// with the same lines of every box in [others]; pass the canvas box there to
/// snap to it. An axis with nothing within [threshold] has no guide.
Snap snapToGuides(
  Bounds moving,
  Iterable<Bounds> others, {
  double threshold = 6,
}) {
  (double, double?) best(List<double> own, Iterable<double> targets) {
    var shift = 0.0;
    var distance = double.infinity;
    double? guide;
    for (final target in targets) {
      for (final line in own) {
        final delta = target - line;
        if (delta.abs() <= threshold && delta.abs() < distance) {
          shift = delta;
          distance = delta.abs();
          guide = target;
        }
      }
    }
    return (shift, guide);
  }

  final (dx, guideX) = best(
    [moving.left, moving.center.x, moving.right],
    [
      for (final b in others) ...[b.left, b.center.x, b.right],
    ],
  );
  final (dy, guideY) = best(
    [moving.top, moving.center.y, moving.bottom],
    [
      for (final b in others) ...[b.top, b.center.y, b.bottom],
    ],
  );
  return (dx: dx, dy: dy, guideX: guideX, guideY: guideY);
}
