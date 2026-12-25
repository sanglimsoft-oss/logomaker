import 'dart:math';

import 'package:logomaker_core/logomaker_core.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  LogoDocument start() => LogoDocument(
        width: 100,
        height: 100,
        objects: [
          box('a', 10, 0, 10, 10),
          box('b', 30, 20, 20, 10),
          box('c', 70, 50, 10, 10),
        ],
      );
  List<String> ids(LogoDocument d) => [for (final o in d.objects) o.id];
  Bounds bounds(LogoDocument d, String id) => selectionBounds(d, {id})!;
  const all = {'a', 'b', 'c'};

  test('move and scale', () {
    final moved = const MoveObjects({'a'}, 5, 7).apply(start());
    expect(bounds(moved, 'a'), const Bounds(15, 7, 25, 17));
    final scaled =
        const ScaleObjects({'a'}, 2, 3, (x: 10, y: 0)).apply(start());
    expect(bounds(scaled, 'a'), const Bounds(10, 0, 30, 30));
  });

  test('rotate around a pivot', () {
    final turned =
        const RotateObjects({'a'}, pi / 2, (x: 0, y: 0)).apply(start());
    final box = bounds(turned, 'a');
    expect(box.left, closeTo(-10, 1e-9));
    expect(box.top, closeTo(10, 1e-9));
    expect(box.right, closeTo(0, 1e-9));
    expect(box.bottom, closeTo(20, 1e-9));
  });

  test('reorder', () {
    expect(
        ids(const Reorder('a', ZOrder.front).apply(start())), ['b', 'c', 'a']);
    expect(
        ids(const Reorder('c', ZOrder.back).apply(start())), ['c', 'a', 'b']);
    expect(ids(const Reorder('a', ZOrder.forward).apply(start())),
        ['b', 'a', 'c']);
    final same = start();
    expect(const Reorder('a', ZOrder.backward).apply(same), same);
  });

  test('group, move, ungroup keeps positions', () {
    var d = const Group({'a', 'c'}, 'g').apply(start());
    expect(ids(d), ['b', 'g']);
    expect(bounds(d, 'g'), const Bounds(10, 0, 80, 60));
    d = const MoveObjects({'g'}, 1, 2).apply(d);
    d = const Ungroup('g').apply(d);
    expect(ids(d), ['b', 'a', 'c']);
    expect(bounds(d, 'a'), const Bounds(11, 2, 21, 12));
    expect(bounds(d, 'c'), const Bounds(71, 52, 81, 62));
  });

  test('duplicate and delete', () {
    final grouped = const Group({'a', 'b'}, 'g').apply(start());
    final copied = Duplicate({'g'}, (id) => '$id-2').apply(grouped);
    expect(ids(copied), ['g', 'g-2', 'c']);
    expect(bounds(copied, 'g-2'), const Bounds(20, 10, 60, 40));
    expect(ids(const Delete({'g', 'c'}).apply(copied)), ['g-2']);
  });

  test('align to the selection and to the canvas', () {
    final left = const AlignObjects(all, Align.left).apply(start());
    expect([for (final id in all) bounds(left, id).left], [10, 10, 10]);
    final center =
        const AlignObjects(all, Align.center, toCanvas: true).apply(start());
    expect([for (final id in all) bounds(center, id).left], [45, 40, 45]);
    final bottom = const AlignObjects(all, Align.bottom).apply(start());
    expect([for (final id in all) bounds(bottom, id).bottom], [60, 60, 60]);
  });

  test('distribute evens out the gaps', () {
    // Span 10..80, widths 40 in total, so both gaps are 15.
    final d = const Distribute(all).apply(start());
    expect([for (final id in all) bounds(d, id).left], [10, 35, 70]);
    final two = start();
    expect(const Distribute({'a', 'b'}).apply(two), two);
  });

  test('history undoes, redoes and ignores failures', () {
    final history = LogoHistory(start(), limit: 2);
    history.apply(const MoveObjects({'a'}, 0, 0));
    expect(history.canUndo, isFalse);
    expect(
      () => history.apply(const Delete({'missing'})),
      throwsArgumentError,
    );
    expect(
      () => history.apply(AddObject(box('a', 0, 0, 1, 1))),
      throwsArgumentError,
    );
    expect(history.canUndo, isFalse);
    history
      ..apply(const Delete({'a'}))
      ..apply(const Delete({'b'}))
      ..apply(const Delete({'c'}));
    expect(history.undo().objects.length, 1);
    expect(history.undo().objects.length, 2);
    expect(history.canUndo, isFalse);
    expect(history.redo().objects.length, 1);
  });
}
