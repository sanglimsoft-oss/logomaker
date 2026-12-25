import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logomaker_core/logomaker_core.dart';

import '../fonts/font_book.dart';
import 'text_layout.dart';

ui.Path toUiPath(Iterable<PathCommand> commands) {
  final path = ui.Path();
  for (final command in commands) {
    switch (command) {
      case MoveTo(:final to):
        path.moveTo(to.x, to.y);
      case LineTo(:final to):
        path.lineTo(to.x, to.y);
      case QuadTo(:final control, :final to):
        path.quadraticBezierTo(control.x, control.y, to.x, to.y);
      case CubicTo(:final control1, :final control2, :final to):
        path.cubicTo(
          control1.x,
          control1.y,
          control2.x,
          control2.y,
          to.x,
          to.y,
        );
      case ArcTo():
        path.arcToPoint(
          ui.Offset(command.to.x, command.to.y),
          radius: ui.Radius.elliptical(command.rx, command.ry),
          rotation: command.rotation,
          largeArc: command.largeArc,
          clockwise: command.sweep,
        );
      case ClosePath():
        path.close();
    }
  }
  return path;
}

/// Draws documents; the single source of how a logo looks.
class LogoRenderer {
  LogoRenderer(this.fonts);

  final FontBook fonts;
  final Map<String, ui.Path> _paths = {};
  final Map<String, ui.Image> _images = {};
  // Keyed by what shapes the outline, so moving a text does not lay it out
  // again.
  final Map<Object, ui.Path> _texts = {};

  /// Loads the fonts and pictures [document] needs.
  Future<void> prepare(LogoDocument document) async {
    await fonts.ensureFor(document);
    await Future.wait(_imagesOf(document.objects).map(_decode));
  }

  Iterable<ImageObject> _imagesOf(Iterable<LogoObject> objects) sync* {
    for (final o in objects) {
      if (o is ImageObject) yield o;
      if (o is GroupObject) yield* _imagesOf(o.children);
    }
  }

  Future<void> _decode(ImageObject object) async {
    if (_images.containsKey(object.data)) return;
    final codec = await ui.instantiateImageCodec(base64.decode(object.data));
    _images[object.data] = (await codec.getNextFrame()).image;
    codec.dispose();
  }

  /// Text outline as SVG path data in the object's coordinates.
  String textPathData(TextObject object) =>
      formatPathData(shapeOf(fonts, object).commands);

  void paint(ui.Canvas canvas, LogoDocument document) {
    canvas.save();
    canvas.clipRect(ui.Rect.fromLTWH(0, 0, document.width, document.height));
    final background = document.background;
    if (background != null) {
      canvas.drawRect(
        ui.Rect.fromLTWH(0, 0, document.width, document.height),
        ui.Paint()..color = ui.Color(background),
      );
    }
    for (final object in document.objects) {
      paintObject(canvas, object);
    }
    canvas.restore();
  }

  void paintObject(ui.Canvas canvas, LogoObject object) {
    final style = object.style;
    final m = style.transform;
    canvas.save();
    canvas.transform(
      Float64List.fromList([
        m.a,
        m.b,
        0,
        0,
        m.c,
        m.d,
        0,
        0,
        0,
        0,
        1,
        0,
        m.e,
        m.f,
        0,
        1,
      ]),
    );
    final layered = style.opacity < 1;
    if (layered) {
      canvas.saveLayer(
        null,
        ui.Paint()..color = ui.Color.fromRGBO(0, 0, 0, style.opacity),
      );
    }
    switch (object) {
      case GroupObject(:final children):
        for (final child in children) {
          paintObject(canvas, child);
        }
      case ImageObject():
        final image = _images[object.data];
        if (image != null) {
          canvas.drawImageRect(
            image,
            ui.Rect.fromLTWH(
              0,
              0,
              image.width.toDouble(),
              image.height.toDouble(),
            ),
            ui.Rect.fromLTWH(0, 0, object.width, object.height),
            ui.Paint()..filterQuality = ui.FilterQuality.high,
          );
        }
      case PathObject():
        _paintPath(
          canvas,
          _paths[object.pathData] ??= toUiPath(parsePathData(object.pathData)),
          style,
        );
      case TextObject():
        _paintPath(canvas, _textPath(object), style);
    }
    if (layered) canvas.restore();
    canvas.restore();
  }

  ui.Path _textPath(TextObject object) {
    final key = (
      object.text,
      object.fontFamily,
      object.fontSize,
      object.letterSpacing,
      object.curve?.radius,
      object.curve?.below,
    );
    final cached = _texts[key];
    if (cached != null) return cached;
    if (_texts.length >= 256) _texts.remove(_texts.keys.first);
    return _texts[key] = toUiPath(shapeOf(fonts, object).commands);
  }

  void _paintPath(ui.Canvas canvas, ui.Path path, Style style) {
    final fill = style.fill;
    if (fill != null) canvas.drawPath(path, ui.Paint()..color = ui.Color(fill));
    final outline = style.outline;
    if (outline != null) {
      canvas.drawPath(
        path,
        ui.Paint()
          ..style = ui.PaintingStyle.stroke
          ..strokeMiterLimit = 4
          ..strokeWidth = outline.width
          ..color = ui.Color(outline.color),
      );
    }
  }
}

final rendererProvider = Provider<LogoRenderer>(
  (ref) => LogoRenderer(ref.watch(fontBookProvider)),
);
