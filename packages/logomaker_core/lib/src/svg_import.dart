import 'dart:math' as math;

import 'geometry.dart';
import 'json.dart';
import 'path_data.dart';

/// A `path` element taken from an SVG file.
final class ImportedPath {
  /// Creates an imported path.
  const ImportedPath(this.commands, this.transform, this.fill);

  /// Steps in the path's own coordinates.
  final List<PathCommand> commands;

  /// Combined transform of the element and its ancestors.
  final Matrix2x3 transform;

  /// ARGB fill, or null for `fill="none"`.
  final int? fill;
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

/// Extracts the `path` elements of an SVG file.
///
/// Only geometry, `transform` and solid fill colors are read. Scripts, links,
/// external references and every other element are dropped. Malformed markup
/// or path data is a [FormatException].
List<ImportedPath> importSvgPaths(String svg) {
  final result = <ImportedPath>[];
  final open = <({String name, Matrix2x3 transform, int? fill, bool hidden})>[];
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
    final fill = _fill(attributes, parent == null ? 0xFF000000 : parent.fill);
    final hidden = (parent?.hidden ?? false) || _skipped.contains(name);
    final data = attributes['d'];
    if (name == 'path' && !hidden && data != null) {
      result.add(ImportedPath(parsePathData(data), transform, fill));
    }
    if (match[4] != '/') {
      open.add(
        (name: name, transform: transform, fill: fill, hidden: hidden),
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
