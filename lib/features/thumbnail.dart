import 'package:flutter/material.dart';
import 'package:logomaker_core/logomaker_core.dart';

import '../render/renderer.dart';

/// A small picture of a logo, built once its fonts are loaded.
class LogoThumbnail extends StatefulWidget {
  const LogoThumbnail({
    super.key,
    required this.renderer,
    required this.source,
    required this.build,
  });

  final LogoRenderer renderer;

  /// Rebuilds the picture when this changes.
  final Object source;
  final Future<LogoDocument> Function() build;

  @override
  State<LogoThumbnail> createState() => _LogoThumbnailState();
}

class _LogoThumbnailState extends State<LogoThumbnail> {
  late Future<LogoDocument> _document = _load();

  Future<LogoDocument> _load() async {
    final document = await widget.build();
    await widget.renderer.prepare(document);
    return document;
  }

  @override
  void didUpdateWidget(LogoThumbnail old) {
    super.didUpdateWidget(old);
    if (old.source != widget.source) _document = _load();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return FutureBuilder(
      future: _document,
      builder: (context, snapshot) {
        final document = snapshot.data;
        if (document == null) {
          return Center(
            child: snapshot.hasError
                ? const Icon(Icons.broken_image_outlined)
                : const SizedBox.shrink(),
          );
        }
        return CustomPaint(
          size: Size.infinite,
          painter: _Painter(widget.renderer, document, dark),
        );
      },
    );
  }
}

class _Painter extends CustomPainter {
  _Painter(this.renderer, this.document, this.dark);

  final LogoRenderer renderer;
  final LogoDocument document;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final fit = applyBoxFit(
      BoxFit.contain,
      Size(document.width, document.height),
      size,
    ).destination;
    final rect = Alignment.center.inscribe(fit, Offset.zero & size);
    // Transparent logos sit on white so that dark ink stays visible.
    canvas.drawRect(rect, Paint()..color = Colors.white);
    canvas.translate(rect.left, rect.top);
    canvas.scale(rect.width / document.width);
    renderer.paint(canvas, document);
  }

  @override
  bool shouldRepaint(_Painter old) =>
      old.document != document || old.dark != dark;
}
