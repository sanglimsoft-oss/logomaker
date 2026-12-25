import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:logomaker_core/logomaker_core.dart';

import '../../render/renderer.dart';
import 'editor_controller.dart';

class CanvasView extends StatefulWidget {
  const CanvasView({
    super.key,
    required this.controller,
    required this.renderer,
    required this.onPickOverlapping,
  });

  final EditorController controller;
  final LogoRenderer renderer;

  /// Long press: let the user choose among the objects under the finger.
  final void Function(List<LogoObject> hits) onPickOverlapping;

  @override
  State<CanvasView> createState() => _CanvasViewState();
}

class _CanvasViewState extends State<CanvasView> {
  double _scale = 1;
  Offset _origin = Offset.zero;
  Handle? _handle;
  Point2? _start;
  Set<String> _ids = {};
  LogoCommand? _command;
  Snap? _snap;

  EditorController get c => widget.controller;

  Point2 _toCanvas(Offset local) => (
    x: (local.dx - _origin.dx) / _scale,
    y: (local.dy - _origin.dy) / _scale,
  );

  Handle? _handleAt(Point2 at) {
    final object = c.single;
    if (object == null) return null;
    Handle? best;
    var distance = 24 / _scale;
    for (final entry in handlesOf(object, rotateOffset: 32 / _scale).entries) {
      final d = math.sqrt(
        math.pow(entry.value.x - at.x, 2) + math.pow(entry.value.y - at.y, 2),
      );
      // Corners and the knob win over the body of a small object.
      if (d < distance) {
        distance = d;
        best = entry.key;
      }
    }
    return best;
  }

  void _panStart(DragStartDetails details) {
    final at = _toCanvas(details.localPosition);
    _start = at;
    _handle = _handleAt(at);
    _command = null;
    if (_handle == null) {
      final hit = hitTest(c.document, at);
      final selected = selectionBounds(c.document, c.selection);
      final inside =
          selected != null &&
          at.x >= selected.left &&
          at.x <= selected.right &&
          at.y >= selected.top &&
          at.y <= selected.bottom;
      // Dragging inside the selection moves it even under another object.
      if (!inside) {
        if (hit == null) {
          _start = null;
          return;
        }
        if (!c.selection.contains(hit)) c.select(hit);
      }
    }
    _ids = {...c.selection};
  }

  void _panUpdate(DragUpdateDetails details) {
    final start = _start;
    if (start == null || _ids.isEmpty) return;
    final at = _toCanvas(details.localPosition);
    c.cancelPreview();
    final handle = _handle;
    LogoCommand? command;
    _snap = null;
    if (handle == null) {
      var dx = at.x - start.x, dy = at.y - start.y;
      final box = selectionBounds(c.document, _ids)!;
      final snap = snapToGuides(
        Bounds(box.left + dx, box.top + dy, box.right + dx, box.bottom + dy),
        [
          Bounds(0, 0, c.document.width, c.document.height),
          for (final o in c.document.objects)
            if (!_ids.contains(o.id)) boundsOf(o),
        ],
        threshold: 6 / _scale,
      );
      _snap = snap;
      command = MoveObjects(_ids, dx + snap.dx, dy + snap.dy);
    } else {
      command = _transformBy(handle, start, at);
    }
    _command = command;
    if (command != null) c.preview(command);
  }

  LogoCommand? _transformBy(Handle handle, Point2 start, Point2 at) {
    final object = c.single;
    if (object == null) return null;
    final handles = handlesOf(object);
    if (handle == Handle.rotate) {
      final a = handles[Handle.topLeft]!, b = handles[Handle.bottomRight]!;
      final pivot = (x: (a.x + b.x) / 2, y: (a.y + b.y) / 2);
      var turn =
          math.atan2(at.y - pivot.y, at.x - pivot.x) -
          math.atan2(start.y - pivot.y, start.x - pivot.x);
      // Snap the resulting angle to steps of 45 degrees.
      final matrix = object.style.transform;
      final angle = math.atan2(matrix.b, matrix.a) + turn;
      final step = (angle / (math.pi / 4)).round() * math.pi / 4;
      if ((angle - step).abs() < 0.05) turn += step - angle;
      return RotateObjects(_ids, turn, pivot);
    }
    // Resize in the object's own frame so rotated objects do not shear.
    final matrix = object.style.transform;
    final inverse = matrix.inverse();
    if (inverse == null) return null;
    final box = switch (object) {
      LeafObject(:final width, :final height) => Bounds(0, 0, width, height),
      GroupObject(:final children) =>
        children.map(boundsOf).reduce((a, b) => a.union(b)),
    };
    final left = const {Handle.topLeft, Handle.left, Handle.bottomLeft};
    final right = const {Handle.topRight, Handle.right, Handle.bottomRight};
    final top = const {Handle.topLeft, Handle.top, Handle.topRight};
    final bottom = const {Handle.bottomLeft, Handle.bottom, Handle.bottomRight};
    final anchor = (
      x: left.contains(handle)
          ? box.right
          : right.contains(handle)
          ? box.left
          : box.center.x,
      y: top.contains(handle)
          ? box.bottom
          : bottom.contains(handle)
          ? box.top
          : box.center.y,
    );
    final from = inverse.apply(start), to = inverse.apply(at);
    double factor(double a, double b, double pivot) => (a - pivot).abs() < 1e-6
        ? 1
        : math.max(0.05, (b - pivot) / (a - pivot));
    var sx = left.contains(handle) || right.contains(handle)
        ? factor(from.x, to.x, anchor.x)
        : 1.0;
    var sy = top.contains(handle) || bottom.contains(handle)
        ? factor(from.y, to.y, anchor.y)
        : 1.0;
    // Corners keep the proportions.
    if ((left.contains(handle) || right.contains(handle)) &&
        (top.contains(handle) || bottom.contains(handle))) {
      sx = sy = (sx + sy) / 2;
    }
    return ReplaceObject(
      object.withStyle(
        object.style.copyWith(
          transform: matrix * Matrix2x3.scaling(sx, sy, anchor),
        ),
      ),
    );
  }

  void _panEnd([DragEndDetails? _]) {
    final command = _command;
    _command = null;
    _start = null;
    _snap = null;
    if (command != null) {
      c.run(command);
    } else {
      c.cancelPreview();
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // A drag only redraws the canvas, not the page around it.
    return ListenableBuilder(
      listenable: Listenable.merge([c, c.previewing]),
      builder: (context, _) => LayoutBuilder(
        builder: (context, box) {
          final document = c.document;
          _scale = math.max(
            0.001,
            math.min(
              (box.maxWidth - 32) / document.width,
              (box.maxHeight - 64) / document.height,
            ),
          );
          _origin = Offset(
            (box.maxWidth - document.width * _scale) / 2,
            (box.maxHeight - document.height * _scale) / 2,
          );
          return GestureDetector(
            key: const ValueKey('canvas'),
            behavior: HitTestBehavior.opaque,
            dragStartBehavior: DragStartBehavior.down,
            onTapUp: (d) =>
                c.select(hitTest(c.document, _toCanvas(d.localPosition))),
            onLongPressStart: (d) {
              final at = _toCanvas(d.localPosition);
              final hits = [
                for (final o in c.document.objects.reversed)
                  if (containsPoint(o, at)) o,
              ];
              if (hits.isNotEmpty) widget.onPickOverlapping(hits);
            },
            onPanStart: _panStart,
            onPanUpdate: _panUpdate,
            onPanEnd: _panEnd,
            onPanCancel: _panEnd,
            child: CustomPaint(
              size: Size.infinite,
              painter: _CanvasPainter(
                renderer: widget.renderer,
                document: document,
                selection: c.selection,
                snap: _snap,
                scale: _scale,
                origin: _origin,
                accent: scheme.primary,
                dark: scheme.brightness == Brightness.dark,
                guide: scheme.error,
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Shows transparency.
void paintChecker(Canvas canvas, Rect rect, {bool dark = false}) {
  canvas.drawRect(
    rect,
    Paint()..color = dark ? const Color(0xFF3A3A3A) : const Color(0xFFFFFFFF),
  );
  const cell = 12.0;
  final paint = Paint()
    ..color = dark ? const Color(0xFF474747) : const Color(0xFFE4E4E4);
  canvas.save();
  canvas.clipRect(rect);
  for (var y = 0; y * cell < rect.height; y++) {
    for (var x = y % 2; x * cell < rect.width; x += 2) {
      canvas.drawRect(
        Rect.fromLTWH(rect.left + x * cell, rect.top + y * cell, cell, cell),
        paint,
      );
    }
  }
  canvas.restore();
}

class _CanvasPainter extends CustomPainter {
  _CanvasPainter({
    required this.renderer,
    required this.document,
    required this.selection,
    required this.snap,
    required this.scale,
    required this.origin,
    required this.accent,
    required this.dark,
    required this.guide,
  });

  final LogoRenderer renderer;
  final LogoDocument document;
  final Set<String> selection;
  final Snap? snap;
  final double scale;
  final Offset origin;
  final Color accent;
  final bool dark;
  final Color guide;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = origin & Size(document.width * scale, document.height * scale);
    paintChecker(canvas, rect, dark: dark);
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.scale(scale);
    renderer.paint(canvas, document);
    canvas.restore();

    Offset at(Point2 p) => origin + Offset(p.x, p.y) * scale;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = accent;
    for (final object in document.objects) {
      if (!selection.contains(object.id)) continue;
      final h = handlesOf(object, rotateOffset: 32 / scale);
      canvas.drawPath(
        Path()..addPolygon([
          for (final k in [
            Handle.topLeft,
            Handle.topRight,
            Handle.bottomRight,
            Handle.bottomLeft,
          ])
            at(h[k]!),
        ], true),
        line,
      );
      if (selection.length != 1) continue;
      canvas.drawLine(at(h[Handle.top]!), at(h[Handle.rotate]!), line);
      for (final p in h.values) {
        canvas.drawCircle(at(p), 6, Paint()..color = Colors.white);
        canvas.drawCircle(at(p), 6, line);
      }
    }
    final guideLine = Paint()
      ..strokeWidth = 1
      ..color = guide;
    final x = snap?.guideX, y = snap?.guideY;
    if (x != null) {
      final dx = origin.dx + x * scale;
      canvas.drawLine(Offset(dx, rect.top), Offset(dx, rect.bottom), guideLine);
    }
    if (y != null) {
      final dy = origin.dy + y * scale;
      canvas.drawLine(Offset(rect.left, dy), Offset(rect.right, dy), guideLine);
    }
  }

  @override
  bool shouldRepaint(_CanvasPainter old) => true;
}
