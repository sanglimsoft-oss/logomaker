import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show Matrix4;
import 'package:logomaker_core/logomaker_core.dart';
import 'package:pdf/pdf.dart';

import '../render/renderer.dart';

/// Pixel size with the longer side equal to [longSide].
(int, int) pngSize(LogoDocument document, int longSide) {
  final k = longSide / math.max(document.width, document.height);
  return (
    math.max(1, (document.width * k).round()),
    math.max(1, (document.height * k).round()),
  );
}

/// A PNG without watermark; a null background stays transparent.
Future<Uint8List> exportPng(
  LogoRenderer renderer,
  LogoDocument document,
  int longSide,
) async {
  await renderer.prepare(document);
  final (width, height) = pngSize(document, longSide);
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder)
    ..scale(width / document.width, height / document.height);
  renderer.paint(canvas, document);
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  picture.dispose();
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List();
}

Future<String> exportSvgText(
  LogoRenderer renderer,
  LogoDocument document,
) async {
  await renderer.prepare(document);
  return exportSvg(document, textOutline: renderer.textPathData);
}

typedef _Pixels = ({Uint8List rgba, int width, int height});

/// A vector PDF; text is drawn as outlines like everywhere else.
Future<Uint8List> exportPdf(
  LogoRenderer renderer,
  LogoDocument document,
) async {
  await renderer.prepare(document);
  final texts = <String, String>{};
  final images = <String, _Pixels>{};
  Future<void> collect(LogoObject object) async {
    switch (object) {
      case TextObject():
        texts[object.id] = renderer.textPathData(object);
      case ImageObject():
        final codec = await ui.instantiateImageCodec(
          base64.decode(object.data),
        );
        final image = (await codec.getNextFrame()).image;
        final raw = await image.toByteData(
          format: ui.ImageByteFormat.rawStraightRgba,
        );
        images[object.id] = (
          rgba: raw!.buffer.asUint8List(),
          width: image.width,
          height: image.height,
        );
        image.dispose();
        codec.dispose();
      case GroupObject(:final children):
        for (final child in children) {
          await collect(child);
        }
      case PathObject():
        break;
    }
  }

  for (final object in document.objects) {
    await collect(object);
  }
  return compute(_writePdf, (document.encode(), texts, images));
}

Future<Uint8List> _writePdf(
  (String, Map<String, String>, Map<String, _Pixels>) input,
) async {
  final (json, texts, images) = input;
  final document = LogoDocument.decode(json);
  final pdf = PdfDocument();
  final page = PdfPage(
    pdf,
    pageFormat: PdfPageFormat(document.width, document.height),
  );
  final g = page.getGraphics();
  // PDF has y pointing up.
  g.setTransform(
    Matrix4.identity()
      ..translateByDouble(0, document.height, 0, 1)
      ..scaleByDouble(1, -1, 1, 1),
  );
  double alpha(int argb) => ((argb >> 24) & 0xFF) / 255;
  PdfColor color(int argb) => PdfColor.fromInt(argb | 0xFF000000);

  final background = document.background;
  if (background != null) {
    g
      ..saveContext()
      ..setGraphicState(PdfGraphicState(opacity: alpha(background)))
      ..setFillColor(color(background))
      ..drawRect(0, 0, document.width, document.height)
      ..fillPath()
      ..restoreContext();
  }

  void draw(LogoObject object, double opacity) {
    final style = object.style;
    final m = style.transform;
    final total = opacity * style.opacity;
    g
      ..saveContext()
      ..setTransform(
        Matrix4(m.a, m.b, 0, 0, m.c, m.d, 0, 0, 0, 0, 1, 0, m.e, m.f, 0, 1),
      );
    void path(String data) {
      final fill = style.fill;
      if (fill != null) {
        g
          ..saveContext()
          ..setGraphicState(PdfGraphicState(opacity: total * alpha(fill)))
          ..setFillColor(color(fill))
          ..drawShape(data)
          ..fillPath()
          ..restoreContext();
      }
      final outline = style.outline;
      if (outline != null) {
        g
          ..saveContext()
          ..setGraphicState(
            PdfGraphicState(opacity: total * alpha(outline.color)),
          )
          ..setStrokeColor(color(outline.color))
          ..setLineWidth(outline.width)
          // The same joins as the screen and the SVG.
          ..setMiterLimit(4)
          ..drawShape(data)
          ..strokePath()
          ..restoreContext();
      }
    }

    switch (object) {
      case PathObject():
        path(object.pathData);
      case TextObject():
        final data = texts[object.id]!;
        if (data.isNotEmpty) path(data);
      case ImageObject():
        final p = images[object.id]!;
        g
          ..setGraphicState(PdfGraphicState(opacity: total))
          // Flip back so that the picture is upright.
          ..setTransform(
            Matrix4.identity()
              ..translateByDouble(0, object.height, 0, 1)
              ..scaleByDouble(1, -1, 1, 1),
          )
          ..drawImage(
            PdfImage(pdf, image: p.rgba, width: p.width, height: p.height),
            0,
            0,
            object.width,
            object.height,
          );
      case GroupObject(:final children):
        for (final child in children) {
          draw(child, total);
        }
    }
    g.restoreContext();
  }

  for (final object in document.objects) {
    draw(object, 1);
  }
  return pdf.save();
}
