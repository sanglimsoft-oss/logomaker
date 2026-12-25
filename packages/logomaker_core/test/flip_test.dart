import 'package:logomaker_core/logomaker_core.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  test('flipping around the selection center keeps the box in place', () {
    final empty = LogoDocument(width: 100, height: 100);
    final document = AddObject(box('a', 10, 20, 30, 40)).apply(empty);
    final before = selectionBounds(document, {'a'})!;
    final flipped = ScaleObjects({'a'}, -1, 1, before.center).apply(document);
    final after = selectionBounds(flipped, {'a'})!;
    expect(after.center.x, closeTo(before.center.x, 1e-9));
    expect(after.center.y, closeTo(before.center.y, 1e-9));
    expect(flipped.objects.single.style.transform.a, -1);
  });
}
