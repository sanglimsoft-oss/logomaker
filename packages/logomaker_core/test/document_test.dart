import 'dart:convert';

import 'package:logomaker_core/logomaker_core.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  final document = LogoDocument(
    width: 100,
    height: 100,
    background: 0xFFFFFFFF,
    objects: [
      TextObject(
        id: 't',
        text: 'Hi',
        width: 20,
        height: 10,
        fontSize: 10,
        curve: Curve(radius: 30, widths: [10, 10], below: true),
      ),
      GroupObject(
        id: 'g',
        children: [
          box('a', 0, 0, 5, 5),
          ImageObject(
            id: 'i',
            mimeType: 'image/png',
            data: 'AAAA',
            width: 4,
            height: 4,
            style: Style(fill: null, outline: Outline(0xFF000000, 2)),
          ),
          PathObject(
            id: 'star',
            icon: 'star',
            pathData: starPath(10, 10),
            width: 10,
            height: 10,
          ),
        ],
      ),
    ],
  );

  Map<String, Object?> copy() =>
      jsonDecode(document.encode()) as Map<String, Object?>;

  test('logo.json round trip ignores unknown fields', () {
    final json = copy()..['future'] = 1;
    expect(LogoDocument.fromJson(json).toJson(), document.toJson());
    expect(LogoDocument.decode(document.encode()).toJson(), document.toJson());
  });

  test('broken input is a FormatException', () {
    Map<String, Object?> withFirst(Map<String, Object?> changes) {
      final json = copy();
      final objects = json['objects']! as List<Object?>;
      objects[0] = {...objects[0]! as Map<String, Object?>, ...changes};
      return json;
    }

    for (final bad in <Object?>[
      null,
      copy()..['version'] = 2,
      copy()..['width'] = 0,
      copy()..['objects'] = 'none',
      withFirst({'type': 'video'}),
      withFirst({'id': 'a'}),
      withFirst({'opacity': 2}),
      withFirst({
        'transform': [1, 0, 0],
      }),
      withFirst({'text': 'longer than widths'}),
    ]) {
      expect(
        () => LogoDocument.fromJson(bad),
        throwsFormatException,
        reason: '$bad',
      );
    }
    expect(() => LogoDocument.decode('{'), throwsFormatException);
  });

  test('deeply nested groups are refused', () {
    Map<String, Object?> node = box('leaf', 0, 0, 1, 1).toJson();
    for (var i = 0; i < 40; i++) {
      node = {
        'id': 'g$i',
        'type': 'group',
        'transform': [1, 0, 0, 1, 0, 0],
        'opacity': 1,
        'children': [node],
      };
    }
    expect(() => LogoObject.fromJson(node), throwsFormatException);
  });

  test('invalid objects are refused', () {
    expect(
      () => LogoDocument(
        width: 1,
        height: 1,
        objects: [box('a', 0, 0, 1, 1), box('a', 0, 0, 1, 1)],
      ),
      throwsArgumentError,
    );
    expect(
      () => ImageObject(
        id: 'i',
        mimeType: 'image/svg+xml',
        data: 'AAAA',
        width: 1,
        height: 1,
      ),
      throwsArgumentError,
    );
    expect(() => GroupObject(id: 'g', children: []), throwsArgumentError);
    expect(
      () => PathObject(id: 'p', pathData: '<x>', width: 1, height: 1),
      throwsFormatException,
    );
  });
}
