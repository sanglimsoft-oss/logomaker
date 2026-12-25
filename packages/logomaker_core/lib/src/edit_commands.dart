import 'command.dart';
import 'document.dart';
import 'geometry.dart';
import 'objects.dart';

/// Adds an object on top, or at [index].
final class AddObject extends LogoCommand {
  /// Creates the command.
  const AddObject(this.object, [this.index]);

  /// Object to add.
  final LogoObject object;

  /// Drawing position.
  final int? index;

  @override
  LogoDocument apply(LogoDocument document) {
    final at = index ?? document.objects.length;
    RangeError.checkValueInInterval(at, 0, document.objects.length, 'index');
    return document.copyWith(
        objects: [...document.objects]..insert(at, object));
  }
}

/// Shifts objects on the canvas.
final class MoveObjects extends LogoCommand {
  /// Creates the command.
  const MoveObjects(this.ids, this.dx, this.dy);

  /// Objects to move.
  final Set<String> ids;

  /// Horizontal shift.
  final double dx;

  /// Vertical shift.
  final double dy;

  @override
  LogoDocument apply(LogoDocument document) => dx == 0 && dy == 0
      ? document
      : transformObjects(document, ids, (_) => Matrix2x3.translation(dx, dy));
}

/// Resizes objects around a fixed canvas point.
final class ScaleObjects extends LogoCommand {
  /// Creates the command; factors may be negative to flip but not zero.
  const ScaleObjects(this.ids, this.sx, this.sy, this.anchor);

  /// Objects to resize.
  final Set<String> ids;

  /// Horizontal factor.
  final double sx;

  /// Vertical factor.
  final double sy;

  /// Canvas point that stays put.
  final Point2 anchor;

  @override
  LogoDocument apply(LogoDocument document) {
    if (sx == 0 || sy == 0) throw ArgumentError('scale factor is zero');
    if (sx == 1 && sy == 1) return document;
    final world = Matrix2x3.scaling(sx, sy, anchor);
    return transformObjects(document, ids, (_) => world);
  }
}

/// Turns objects around a canvas point.
final class RotateObjects extends LogoCommand {
  /// Creates the command.
  const RotateObjects(this.ids, this.radians, this.pivot);

  /// Objects to turn.
  final Set<String> ids;

  /// Angle, clockwise on screen.
  final double radians;

  /// Center of rotation.
  final Point2 pivot;

  @override
  LogoDocument apply(LogoDocument document) {
    if (radians == 0) return document;
    final world = Matrix2x3.rotation(radians, pivot);
    return transformObjects(document, ids, (_) => world);
  }
}
