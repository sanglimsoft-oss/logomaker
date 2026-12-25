import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:logomaker_core/logomaker_core.dart';

import '../fonts/ttf.dart';

/// Fits a box of [width] by [height] into 60% of the canvas, centered.
Matrix2x3 fitCenter(LogoDocument document, double width, double height) {
  final k = math.min(
    document.width * 0.6 / width,
    document.height * 0.6 / height,
  );
  return Matrix2x3(
    k,
    0,
    0,
    k,
    (document.width - width * k) / 2,
    (document.height - height * k) / 2,
  );
}

/// The shapes of an SVG file as one group; throws [FormatException].
LogoObject importSvg(String svg, String id, LogoDocument document) {
  final children = <LogoObject>[];
  for (final (i, path) in importSvgPaths(svg, shapes: true).indexed) {
    final points = <Point2>[];
    for (final command in path.commands) {
      mapCommand(command, (p) {
        points.add(p);
        return p;
      });
      if (command is ArcTo) {
        points
          ..add((x: command.to.x - command.rx, y: command.to.y - command.ry))
          ..add((x: command.to.x + command.rx, y: command.to.y + command.ry));
      }
    }
    if (points.length < 2) continue;
    final stroke = path.strokeWidth > 0 ? path.stroke : null;
    if (path.fill == null && stroke == null) continue;
    final box = Bounds.around(points);
    children.add(
      PathObject(
        id: '${id}p$i',
        pathData: formatPathData([
          for (final c in path.commands)
            mapCommand(c, (p) => (x: p.x - box.left, y: p.y - box.top)),
        ]),
        width: math.max(box.width, 0.001),
        height: math.max(box.height, 0.001),
        style: Style(
          fill: path.fill,
          outline: stroke == null ? null : Outline(stroke, path.strokeWidth),
          transform: path.transform * Matrix2x3.translation(box.left, box.top),
        ),
      ),
    );
  }
  if (children.isEmpty) throw const FormatException('no shapes in this SVG');
  final group = GroupObject(id: id, children: children);
  final bounds = boundsOf(group);
  final width = math.max(bounds.width, 0.001);
  final height = math.max(bounds.height, 0.001);
  return group.withStyle(
    Style(
      transform:
          fitCenter(document, width, height) *
          Matrix2x3.translation(-bounds.left, -bounds.top),
    ),
  );
}

/// A picture file as an image object, scaled down to at most 2048 pixels.
Future<LogoObject> importImage(
  Uint8List bytes,
  String id,
  LogoDocument document,
) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  final descriptor = await ui.ImageDescriptor.encoded(buffer);
  final k = math.min(1.0, 2048 / math.max(descriptor.width, descriptor.height));
  final codec = await descriptor.instantiateCodec(
    targetWidth: math.max(1, (descriptor.width * k).round()),
    targetHeight: math.max(1, (descriptor.height * k).round()),
  );
  final image = (await codec.getNextFrame()).image;
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  final width = image.width.toDouble(), height = image.height.toDouble();
  image.dispose();
  codec.dispose();
  descriptor.dispose();
  buffer.dispose();
  return ImageObject(
    id: id,
    mimeType: 'image/png',
    data: base64.encode(png!.buffer.asUint8List()),
    width: width,
    height: height,
    style: Style(transform: fitCenter(document, width, height)),
  );
}
