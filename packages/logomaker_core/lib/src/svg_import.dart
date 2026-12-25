import 'dart:math' as math;

import 'geometry.dart';
import 'json.dart';
import 'path_data.dart';

/// A shape taken from an SVG file.
final class ImportedPath {
  /// Creates an imported path.
  const ImportedPath(
    this.commands,
    this.transform,
    this.fill, {
    this.stroke,
    this.strokeWidth = 1,
  });

  /// Steps in the path's own coordinates.
  final List<PathCommand> commands;

  /// Combined transform of the element and its ancestors.
  final Matrix2x3 transform;

  /// ARGB fill, or null for `fill="none"`.
  final int? fill;

  /// ARGB outline color, or null; only read with `shapes`.
  final int? stroke;

  /// Outline width in the path's own coordinates.
  final double strokeWidth;
}

final _token = RegExp(
  r'<!--[\s\S]*?-->|<!\[CDATA\[[\s\S]*?\]\]>|<\?[\s\S]*?\?>'
  r'|<!DOCTYPE(?:[^>\[]|\[[^\]]*\])*>'
  r'|<(/?)([A-Za-z_][\w:.\-]*)'
  r'''((?:\s+[^\s=/<>]+\s*=\s*(?:"[^"]*"|'[^']*'))*)\s*(/?)>''',
);
final _attribute = RegExp(r'''([^\s=/<>]+)\s*=\s*(?:"([^"]*)"|'([^']*)')''');
final _entity = RegExp(r'&(#x[0-9a-fA-F]+|#\d+|amp|lt|gt|quot|apos);');

// Content under these is never drawn directly or can run code.
const _skipped = {
  'script',
  'style',
  'foreignObject',
  'defs',
  'symbol',
  'clipPath',
  'mask',
  'pattern',
  'marker',
};

String _decode(String text) => text.replaceAllMapped(_entity, (m) {
      final name = m[1]!;
      if (name.startsWith('#')) {
        final code = name.startsWith('#x')
            ? int.tryParse(name.substring(2), radix: 16)
            : int.tryParse(name.substring(1));
        return code == null || code > 0x10FFFF ? '' : String.fromCharCode(code);
      }
      return const {
        'amp': '&',
        'lt': '<',
        'gt': '>',
        'quot': '"',
        'apos': "'",
      }[name]!;
    });

/// Extracts the drawable elements of an SVG file.
///
/// By default only `path` geometry, `transform` and hex fill colors are read.
/// With [shapes], basic shapes, strokes, named and `rgb()` colors, class
/// styles and gradients (as their first color) are read too. Scripts, links,
/// external references and every other element are dropped. Malformed markup
/// or path data is a [FormatException].
List<ImportedPath> importSvgPaths(String svg, {bool shapes = false}) {
  final result = <ImportedPath>[];
  final open = <({
    String name,
    Matrix2x3 transform,
    int? fill,
    int? stroke,
    double strokeWidth,
    double opacity,
    bool hidden,
  })>[];
  final classes = shapes ? _classStyles(svg) : const <String, String>{};
  final gradients = shapes ? _gradients(svg) : const <String, int>{};
  var sawRoot = false;
  var at = svg.indexOf('<');
  while (at >= 0) {
    final match = _token.matchAsPrefix(svg, at);
    if (match == null) throw FormatException('malformed markup', svg, at);
    at = svg.indexOf('<', match.end);
    final name = match[2];
    if (name == null) continue;
    if (match[1] == '/') {
      if (open.isEmpty || open.removeLast().name != name) {
        throw FormatException('unexpected </$name>');
      }
      continue;
    }
    if (open.isEmpty) {
      if (sawRoot || name != 'svg') {
        throw const FormatException('not an SVG document');
      }
      sawRoot = true;
    }
    final attributes = {
      for (final a in _attribute.allMatches(match[3]!))
        a[1]!: _decode(a[2] ?? a[3]!),
    };
    final parent = open.isEmpty ? null : open.last;
    var transform = parent?.transform ?? Matrix2x3.identity;
    final own = attributes['transform'];
    if (own != null) {
      // Composing huge factors can overflow; report that as bad input too.
      transform = guarded(() => transform * parseSvgTransform(own));
    }
    var fill = parent == null ? 0xFF000000 : parent.fill;
    var stroke = parent?.stroke;
    var strokeWidth = parent?.strokeWidth ?? 1.0;
    var opacity = parent?.opacity ?? 1.0;
    var hidden = (parent?.hidden ?? false) || _skipped.contains(name);
    var fillAlpha = 1.0, strokeAlpha = 1.0;
    if (shapes) {
      // Attributes, then class rules, then the style attribute.
      final look = {
        ...attributes,
        for (final c in (attributes['class'] ?? '').split(RegExp(r'\s+')))
          ..._declarations(classes[c] ?? ''),
        ..._declarations(attributes['style'] ?? ''),
      };
      fill = _color(look['fill'], fill, gradients);
      stroke = _color(look['stroke'], stroke, gradients);
      strokeWidth = _length(look['stroke-width']) ?? strokeWidth;
      opacity *= _fraction(look['opacity']);
      fillAlpha = _fraction(look['fill-opacity']);
      strokeAlpha = _fraction(look['stroke-opacity']);
      hidden = hidden || look['display'] == 'none';
    } else {
      fill = _fill(attributes, fill);
    }
    if (!hidden) {
      final data = name == 'path'
          ? attributes['d']
          : shapes
              ? _shapeData(name, attributes)
              : null;
      if (data != null) {
        int? faded(int? argb, double a) => argb == null
            ? null
            : (((argb >>> 24) * a * opacity).round() << 24) | (argb & 0xFFFFFF);
        result.add(
          ImportedPath(
            parsePathData(data),
            transform,
            name == 'line' ? null : faded(fill, fillAlpha),
            stroke: faded(stroke, strokeAlpha),
            strokeWidth: strokeWidth,
          ),
        );
      }
    }
    if (match[4] != '/') {
      open.add(
        (
          name: name,
          transform: transform,
          fill: fill,
          stroke: stroke,
          strokeWidth: strokeWidth,
          opacity: opacity,
          hidden: hidden,
        ),
      );
    }
  }
  if (!sawRoot || open.isNotEmpty) {
    throw const FormatException('incomplete SVG document');
  }
  return result;
}

int? _fill(Map<String, String> attributes, int? inherited) {
  final style = RegExp(r'(?:^|;)\s*fill\s*:\s*([^;]+)')
      .firstMatch(attributes['style'] ?? '');
  final value = (style?[1] ?? attributes['fill'])?.trim();
  if (value == null) return inherited;
  if (value == 'none') return null;
  final hex = RegExp(r'^#([0-9a-fA-F]{3}|[0-9a-fA-F]{6})$').firstMatch(value);
  if (hex == null) return inherited;
  var digits = hex[1]!;
  if (digits.length == 3) {
    digits = digits.split('').map((c) => '$c$c').join();
  }
  return 0xFF000000 | int.parse(digits, radix: 16);
}

const _named = {
  'black': 0xFF000000,
  'white': 0xFFFFFFFF,
  'red': 0xFFFF0000,
  'green': 0xFF008000,
  'blue': 0xFF0000FF,
  'yellow': 0xFFFFFF00,
  'orange': 0xFFFFA500,
  'purple': 0xFF800080,
  'gray': 0xFF808080,
  'grey': 0xFF808080,
  'navy': 0xFF000080,
  'teal': 0xFF008080,
};

int? _color(String? raw, int? inherited, Map<String, int> gradients) {
  final value = raw?.trim().toLowerCase();
  if (value == null) return inherited;
  if (value == 'none' || value == 'transparent') return null;
  final url = RegExp(r'url\(\s*["\x27]?#([^)"\x27]+)').firstMatch(raw!);
  if (url != null) return gradients[url[1]] ?? inherited;
  final rgb =
      RegExp(r'^rgb\(\s*(\d+)[\s,]+(\d+)[\s,]+(\d+)\s*\)$').firstMatch(value);
  if (rgb != null) {
    var argb = 0xFF;
    for (var i = 1; i <= 3; i++) {
      argb = (argb << 8) | math.min(255, int.parse(rgb[i]!));
    }
    return argb;
  }
  return _named[value] ?? _fill({'fill': value}, inherited);
}

double? _length(String? value) {
  if (value == null) return null;
  final n = double.tryParse(value.trim().replaceFirst(RegExp(r'px$'), ''));
  return n == null || !n.isFinite || n < 0 ? null : n;
}

double _fraction(String? value) => math.min(1, _length(value) ?? 1);

Map<String, String> _declarations(String css) => {
      for (final part in css.split(';'))
        if (part.contains(':'))
          part.substring(0, part.indexOf(':')).trim():
              part.substring(part.indexOf(':') + 1).trim(),
    };

/// `.name { ... }` rules of the embedded style sheets.
Map<String, String> _classStyles(String svg) {
  final result = <String, String>{};
  for (final sheet
      in RegExp(r'<style\b[^>]*>([\s\S]*?)</style>').allMatches(svg)) {
    final css = sheet[1]!.replaceAll(RegExp(r'<!\[CDATA\[|\]\]>'), '');
    for (final rule in RegExp(r'([^{}]+)\{([^{}]*)\}').allMatches(css)) {
      for (final selector in rule[1]!.split(',')) {
        final name = selector.trim();
        if (!name.startsWith('.')) continue;
        final key = name.substring(1);
        result[key] = '${result[key] ?? ''};${rule[2]}';
      }
    }
  }
  return result;
}

/// The first stop color of each gradient, which stands in for it.
Map<String, int> _gradients(String svg) {
  final result = <String, int>{};
  final links = <String, String>{};
  final gradient = RegExp(
    r'<(linearGradient|radialGradient)\b([^>]*?)(?:/>|>([\s\S]*?)</\1>)',
  );
  for (final match in gradient.allMatches(svg)) {
    final head = match[2]!;
    final id = RegExp(r'\bid\s*=\s*["\x27]([^"\x27]+)').firstMatch(head)?[1];
    if (id == null) continue;
    final stop = RegExp(r'stop-color\s*[:=]\s*["\x27]?\s*([^"\x27;>/]+)')
        .firstMatch(match[3] ?? '');
    final color = _color(stop?[1], null, const {});
    if (color != null) {
      result[id] = color;
    } else {
      final link = RegExp(r'href\s*=\s*["\x27]#([^"\x27]+)').firstMatch(head);
      if (link != null) links[id] = link[1]!;
    }
  }
  for (final entry in links.entries) {
    final color = result[entry.value];
    if (color != null) result[entry.key] = color;
  }
  return result;
}

/// Path data of a basic shape element, or null when it draws nothing.
String? _shapeData(String name, Map<String, String> a) {
  double n(String key) =>
      double.tryParse(
          (a[key] ?? '0').trim().replaceFirst(RegExp(r'px$'), '')) ??
      double.nan;
  switch (name) {
    case 'rect':
      final x = n('x'), y = n('y'), w = n('width'), h = n('height');
      if (!(w > 0 && h > 0 && (x + y + w + h).isFinite)) return null;
      final rx = math.min(_length(a['rx'] ?? a['ry']) ?? 0, w / 2);
      final ry = math.min(_length(a['ry'] ?? a['rx']) ?? 0, h / 2);
      if (rx == 0 || ry == 0) return 'M$x $y h$w v$h h${-w} Z';
      // Cubic corners keep the control points inside the box.
      final kx = rx * 0.4477, ky = ry * 0.4477;
      return 'M${x + rx} $y H${x + w - rx} '
          'C${x + w - kx} $y ${x + w} ${y + ky} ${x + w} ${y + ry} '
          'V${y + h - ry} '
          'C${x + w} ${y + h - ky} ${x + w - kx} ${y + h} ${x + w - rx} ${y + h} '
          'H${x + rx} '
          'C${x + kx} ${y + h} $x ${y + h - ky} $x ${y + h - ry} '
          'V${y + ry} '
          'C$x ${y + ky} ${x + kx} $y ${x + rx} $y Z';
    case 'circle' || 'ellipse':
      final x = n('cx'), y = n('cy');
      final rx = n(name == 'circle' ? 'r' : 'rx');
      final ry = n(name == 'circle' ? 'r' : 'ry');
      if (!(rx > 0 && ry > 0 && (x + y + rx + ry).isFinite)) return null;
      final kx = rx * 0.5523, ky = ry * 0.5523;
      return 'M${x + rx} $y '
          'C${x + rx} ${y + ky} ${x + kx} ${y + ry} $x ${y + ry} '
          'C${x - kx} ${y + ry} ${x - rx} ${y + ky} ${x - rx} $y '
          'C${x - rx} ${y - ky} ${x - kx} ${y - ry} $x ${y - ry} '
          'C${x + kx} ${y - ry} ${x + rx} ${y - ky} ${x + rx} $y Z';
    case 'line':
      final v = [n('x1'), n('y1'), n('x2'), n('y2')];
      if (!v.every((e) => e.isFinite)) return null;
      return 'M${v[0]} ${v[1]} L${v[2]} ${v[3]}';
    case 'polygon' || 'polyline':
      final v = [
        for (final part in (a['points'] ?? '').trim().split(RegExp(r'[\s,]+')))
          double.tryParse(part) ?? double.nan,
      ];
      if (v.length < 4 || !v.every((e) => e.isFinite)) return null;
      final points = [
        for (var i = 0; i + 1 < v.length; i += 2) '${v[i]} ${v[i + 1]}',
      ];
      return 'M${points.join(' L')}${name == 'polygon' ? ' Z' : ''}';
    default:
      return null;
  }
}

/// Parses the value of an SVG `transform` attribute.
Matrix2x3 parseSvgTransform(String value) {
  final call = RegExp(r'[\s,]*([A-Za-z]+)\s*\(([^()]*)\)');
  var result = Matrix2x3.identity;
  var at = 0;
  final text = value.trim();
  while (at < text.length) {
    final match = call.matchAsPrefix(text, at);
    if (match == null) throw FormatException('bad transform', value);
    at = match.end;
    final v = [
      for (final part in match[2]!.trim().split(RegExp(r'[\s,]+')))
        double.parse(part),
    ];
    if (!v.every((n) => n.isFinite)) {
      throw FormatException('bad transform', value);
    }
    double radians(double degrees) => degrees * math.pi / 180;
    final step = switch ((match[1], v.length)) {
      ('matrix', 6) => Matrix2x3(v[0], v[1], v[2], v[3], v[4], v[5]),
      ('translate', 1 || 2) =>
        Matrix2x3.translation(v[0], v.length > 1 ? v[1] : 0),
      ('scale', 1 || 2) => Matrix2x3.scaling(v[0], v.length > 1 ? v[1] : v[0]),
      ('rotate', 1) => Matrix2x3.rotation(radians(v[0])),
      ('rotate', 3) => Matrix2x3.rotation(radians(v[0]), (x: v[1], y: v[2])),
      ('skewX', 1) => Matrix2x3(1, 0, math.tan(radians(v[0])), 1, 0, 0),
      ('skewY', 1) => Matrix2x3(1, math.tan(radians(v[0])), 0, 1, 0, 0),
      _ => throw FormatException('bad transform', value),
    };
    result = result * step;
  }
  return result;
}
