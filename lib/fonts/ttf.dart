import 'dart:typed_data';

import 'package:logomaker_core/logomaker_core.dart';

/// Minimal reader for TrueType (`glyf`) fonts: outlines and advance widths.
///
/// Outlines are what the screen, PNG, SVG and PDF all draw, so the four match.
class TtfFont {
  TtfFont(ByteData data) : _d = data {
    final count = _d.getUint16(4);
    for (var i = 0; i < count; i++) {
      final at = 12 + i * 16;
      final tag = String.fromCharCodes([
        for (var j = 0; j < 4; j++) _d.getUint8(at + j),
      ]);
      _tables[tag] = _d.getUint32(at + 8);
    }
    unitsPerEm = _d.getUint16(_table('head') + 18);
    _longLoca = _d.getInt16(_table('head') + 50) == 1;
    ascender = _d.getInt16(_table('hhea') + 4);
    descender = _d.getInt16(_table('hhea') + 6);
    _hMetrics = _d.getUint16(_table('hhea') + 34);
    _glyphCount = _d.getUint16(_table('maxp') + 4);
    _readCmap();
  }

  final ByteData _d;
  final Map<String, int> _tables = {};
  late final int unitsPerEm, ascender, descender, _hMetrics, _glyphCount;
  late final bool _longLoca;
  int _cmap = 0, _format = 0;
  final Map<int, List<PathCommand>> _outlines = {};

  int _table(String tag) =>
      _tables[tag] ?? (throw FormatException('missing table $tag'));

  void _readCmap() {
    final base = _table('cmap');
    final count = _d.getUint16(base + 2);
    for (var i = 0; i < count; i++) {
      final platform = _d.getUint16(base + 4 + i * 8);
      final encoding = _d.getUint16(base + 6 + i * 8);
      final at = base + _d.getUint32(base + 8 + i * 8);
      final format = _d.getUint16(at);
      final unicode =
          platform == 0 || (platform == 3 && (encoding == 1 || encoding == 10));
      if (unicode && (format == 12 || (format == 4 && _format != 12))) {
        _cmap = at;
        _format = format;
      }
    }
    if (_format == 0) throw const FormatException('no unicode cmap');
  }

  /// Glyph index of a code point; 0 when the font has none.
  int glyphFor(int rune) {
    if (_format == 12) {
      var low = 0, high = _d.getUint32(_cmap + 12) - 1;
      while (low <= high) {
        final mid = (low + high) >> 1;
        final at = _cmap + 16 + mid * 12;
        if (rune < _d.getUint32(at)) {
          high = mid - 1;
        } else if (rune > _d.getUint32(at + 4)) {
          low = mid + 1;
        } else {
          return _d.getUint32(at + 8) + rune - _d.getUint32(at);
        }
      }
      return 0;
    }
    if (rune > 0xFFFF) return 0;
    final segments = _d.getUint16(_cmap + 6) ~/ 2;
    final ends = _cmap + 14;
    final starts = ends + segments * 2 + 2;
    final deltas = starts + segments * 2;
    final offsets = deltas + segments * 2;
    for (var i = 0; i < segments; i++) {
      if (rune > _d.getUint16(ends + i * 2)) continue;
      final start = _d.getUint16(starts + i * 2);
      if (rune < start) return 0;
      final delta = _d.getUint16(deltas + i * 2);
      final offset = _d.getUint16(offsets + i * 2);
      if (offset == 0) return (rune + delta) & 0xFFFF;
      final glyph = _d.getUint16(offsets + i * 2 + offset + (rune - start) * 2);
      return glyph == 0 ? 0 : (glyph + delta) & 0xFFFF;
    }
    return 0;
  }

  /// Advance width in font units.
  int advanceOf(int glyph) {
    final i = glyph < _hMetrics ? glyph : _hMetrics - 1;
    return _d.getUint16(_table('hmtx') + i * 4);
  }

  /// Outline in font units with y pointing up.
  List<PathCommand> outline(int glyph) => _outlines[glyph] ??= _read(glyph, 0);

  int _offset(int glyph) => _longLoca
      ? _d.getUint32(_table('loca') + glyph * 4)
      : _d.getUint16(_table('loca') + glyph * 2) * 2;

  List<PathCommand> _read(int glyph, int depth) {
    if (glyph < 0 || glyph >= _glyphCount || depth > 5) return const [];
    final start = _offset(glyph);
    if (_offset(glyph + 1) <= start) return const [];
    final at = _table('glyf') + start;
    final contours = _d.getInt16(at);
    return contours < 0
        ? _composite(at + 10, depth)
        : _simple(at + 10, contours);
  }

  List<PathCommand> _composite(int at, int depth) {
    final out = <PathCommand>[];
    var flags = 0;
    do {
      flags = _d.getUint16(at);
      final glyph = _d.getUint16(at + 2);
      at += 4;
      var dx = 0.0, dy = 0.0;
      if (flags & 1 != 0) {
        if (flags & 2 != 0) {
          dx = _d.getInt16(at).toDouble();
          dy = _d.getInt16(at + 2).toDouble();
        }
        at += 4;
      } else {
        if (flags & 2 != 0) {
          dx = _d.getInt8(at).toDouble();
          dy = _d.getInt8(at + 1).toDouble();
        }
        at += 2;
      }
      double fixed(int p) => _d.getInt16(p) / 16384;
      var a = 1.0, b = 0.0, c = 0.0, d = 1.0;
      if (flags & 8 != 0) {
        a = d = fixed(at);
        at += 2;
      } else if (flags & 64 != 0) {
        a = fixed(at);
        d = fixed(at + 2);
        at += 4;
      } else if (flags & 128 != 0) {
        a = fixed(at);
        b = fixed(at + 2);
        c = fixed(at + 4);
        d = fixed(at + 6);
        at += 8;
      }
      Point2 map(Point2 p) =>
          (x: a * p.x + c * p.y + dx, y: b * p.x + d * p.y + dy);
      for (final command in _read(glyph, depth + 1)) {
        out.add(mapCommand(command, map));
      }
    } while (flags & 32 != 0);
    return out;
  }

  List<PathCommand> _simple(int at, int contours) {
    final ends = [for (var i = 0; i < contours; i++) _d.getUint16(at + i * 2)];
    if (ends.isEmpty) return const [];
    var p = at + contours * 2;
    p += 2 + _d.getUint16(p);
    final count = ends.last + 1;
    final flags = <int>[];
    while (flags.length < count) {
      final flag = _d.getUint8(p++);
      flags.add(flag);
      if (flag & 8 != 0) {
        for (var n = _d.getUint8(p++); n > 0; n--) {
          flags.add(flag);
        }
      }
    }
    List<double> axis(int short, int same) {
      var value = 0;
      return [
        for (final flag in flags)
          (() {
            if (flag & short != 0) {
              final step = _d.getUint8(p++);
              value += flag & same != 0 ? step : -step;
            } else if (flag & same == 0) {
              value += _d.getInt16(p);
              p += 2;
            }
            return value.toDouble();
          })(),
      ];
    }

    final xs = axis(2, 16);
    final ys = axis(4, 32);
    final out = <PathCommand>[];
    var first = 0;
    for (final end in ends) {
      _contour(out, [
        for (var i = first; i <= end; i++)
          (point: (x: xs[i], y: ys[i]), on: flags[i] & 1 != 0),
      ]);
      first = end + 1;
    }
    return out;
  }

  void _contour(List<PathCommand> out, List<({Point2 point, bool on})> points) {
    if (points.length < 2) return;
    Point2 mid(Point2 a, Point2 b) => (x: (a.x + b.x) / 2, y: (a.y + b.y) / 2);
    final at = points.indexWhere((p) => p.on);
    final Point2 start;
    final List<({Point2 point, bool on})> rest;
    if (at >= 0) {
      start = points[at].point;
      rest = [...points.skip(at + 1), ...points.take(at)];
    } else {
      start = mid(points.first.point, points.last.point);
      rest = points;
    }
    out.add(MoveTo(start));
    Point2? control;
    for (final p in rest) {
      if (p.on) {
        out.add(control == null ? LineTo(p.point) : QuadTo(control, p.point));
        control = null;
      } else {
        if (control != null) out.add(QuadTo(control, mid(control, p.point)));
        control = p.point;
      }
    }
    if (control != null) out.add(QuadTo(control, start));
    out.add(const ClosePath());
  }
}

/// [command] with every point passed through [map]; arc radii are kept, so
/// arcs may only be moved, not scaled or turned.
PathCommand mapCommand(PathCommand command, Point2 Function(Point2) map) =>
    switch (command) {
      MoveTo(:final to) => MoveTo(map(to)),
      LineTo(:final to) => LineTo(map(to)),
      QuadTo(:final control, :final to) => QuadTo(map(control), map(to)),
      CubicTo(:final control1, :final control2, :final to) => CubicTo(
        map(control1),
        map(control2),
        map(to),
      ),
      ArcTo() => ArcTo(
        command.rx,
        command.ry,
        command.rotation,
        map(command.to),
        largeArc: command.largeArc,
        sweep: command.sweep,
      ),
      ClosePath() => command,
    };
