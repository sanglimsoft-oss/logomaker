import 'geometry.dart';
import 'json.dart';
import 'objects.dart';
import 'style.dart';

const _maxDepth = 32;

/// Reads one object found [depth] groups deep.
LogoObject readObject(Object? json, int depth) {
  if (depth > _maxDepth) throw const FormatException('groups nest too deeply');
  final map = asObject(json, 'object');
  return guarded(() {
    final id = asString(map['id'], 'id');
    final outline =
        map['outline'] == null ? null : asObject(map['outline'], 'outline');
    final style = Style(
      transform: Matrix2x3.fromJson(map['transform']),
      fill: asColor(map['fill'], 'fill'),
      outline: outline == null
          ? null
          : Outline(
              asColor(outline['color'], 'color') ?? 0xFF000000,
              asDouble(outline['width'], 'width'),
            ),
      opacity: asDouble(map['opacity'], 'opacity'),
    );
    double size(String key) => asDouble(map[key], key);
    final type = map['type'];
    switch (type) {
      case 'text':
        return TextObject(
          id: id,
          style: style,
          text: asString(map['text'], 'text'),
          width: size('width'),
          height: size('height'),
          fontSize: size('fontSize'),
          letterSpacing: map['letterSpacing'] == null
              ? 0
              : asDouble(map['letterSpacing'], 'letterSpacing'),
          fontFamily: asString(map['fontFamily'], 'fontFamily'),
          curve: map['curve'] == null ? null : _readCurve(map['curve']),
        );
      case 'shape' || 'icon':
        return PathObject(
          id: id,
          style: style,
          pathData: asString(map['path'], 'path'),
          icon: type == 'icon' ? asString(map['icon'], 'icon') : null,
          width: size('width'),
          height: size('height'),
        );
      case 'image':
        return ImageObject(
          id: id,
          style: style,
          mimeType: asString(map['mimeType'], 'mimeType'),
          data: asString(map['data'], 'data'),
          width: size('width'),
          height: size('height'),
        );
      case 'group':
        return GroupObject(
          id: id,
          style: style,
          children: [
            for (final child in asList(map['children'], 'children'))
              readObject(child, depth + 1),
          ],
        );
      default:
        throw FormatException('unknown object type: $type');
    }
  });
}

Curve _readCurve(Object? json) {
  final map = asObject(json, 'curve');
  final below = map['below'] ?? false;
  if (below is! bool) throw const FormatException('below must be a bool');
  return Curve(
    radius: asDouble(map['radius'], 'radius'),
    widths: [
      for (final w in asList(map['widths'], 'widths')) asDouble(w, 'widths'),
    ],
    below: below,
  );
}
