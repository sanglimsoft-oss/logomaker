import 'command.dart';
import 'document.dart';
import 'geometry.dart';
import 'objects.dart';

/// Edge or center line to align on.
enum Align {
  /// Left edges.
  left,

  /// Horizontal centers.
  center,

  /// Right edges.
  right,

  /// Top edges.
  top,

  /// Vertical centers.
  middle,

  /// Bottom edges.
  bottom,
}

/// Lines objects up against the canvas or against the selection.
final class AlignObjects extends LogoCommand {
  /// Creates the command.
  const AlignObjects(this.ids, this.align, {this.toCanvas = false});

  /// Objects to align.
  final Set<String> ids;

  /// Which line.
  final Align align;

  /// Use the canvas instead of the box around the selection.
  final bool toCanvas;

  @override
  LogoDocument apply(LogoDocument document) {
    final picked = pickObjects(document, ids);
    if (picked.isEmpty) return document;
    final target = toCanvas
        ? Bounds(0, 0, document.width, document.height)
        : picked.map(boundsOf).reduce((a, b) => a.union(b));
    return transformObjects(document, ids, (o) {
      final box = boundsOf(o);
      final (dx, dy) = switch (align) {
        Align.left => (target.left - box.left, 0.0),
        Align.center => (target.center.x - box.center.x, 0.0),
        Align.right => (target.right - box.right, 0.0),
        Align.top => (0.0, target.top - box.top),
        Align.middle => (0.0, target.center.y - box.center.y),
        Align.bottom => (0.0, target.bottom - box.bottom),
      };
      return Matrix2x3.translation(dx, dy);
    });
  }
}

/// Makes the gaps between three or more objects equal; the outer two stay.
final class Distribute extends LogoCommand {
  /// Creates the command.
  const Distribute(this.ids, {this.vertical = false});

  /// Objects to space out.
  final Set<String> ids;

  /// Space along y instead of x.
  final bool vertical;

  @override
  LogoDocument apply(LogoDocument document) {
    final picked = pickObjects(document, ids);
    if (picked.length < 3) return document;
    double start(Bounds b) => vertical ? b.top : b.left;
    double end(Bounds b) => vertical ? b.bottom : b.right;
    final boxes = [for (final o in picked) (o.id, boundsOf(o))]..sort(
        (a, b) => (start(a.$2) + end(a.$2)).compareTo(start(b.$2) + end(b.$2)),
      );
    final total = boxes.fold(0.0, (sum, b) => sum + end(b.$2) - start(b.$2));
    final gap = (end(boxes.last.$2) - start(boxes.first.$2) - total) /
        (boxes.length - 1);
    var cursor = start(boxes.first.$2);
    final shifts = <String, double>{};
    for (final (id, box) in boxes) {
      shifts[id] = cursor - start(box);
      cursor += end(box) - start(box) + gap;
    }
    return transformObjects(document, ids, (o) {
      final shift = shifts[o.id]!;
      return Matrix2x3.translation(
        vertical ? 0 : shift,
        vertical ? shift : 0,
      );
    });
  }
}
