import 'dart:math' as math;

import 'package:logomaker_core/logomaker_core.dart';

/// A self-drawn shape or icon in a 100 by 100 box.
typedef LibraryIcon = ({String id, String category, String tags, String path});

const iconCategories = {
  'basic': ('Basic', '기본'),
  'star': ('Stars & seals', '별·인장'),
  'frame': ('Frames', '테두리'),
  'nature': ('Nature', '자연'),
  'deco': ('Ornaments', '장식'),
  'object': ('Objects', '사물'),
};

// Drawing helpers. Solid parts run clockwise, holes counter-clockwise.

String _n(double v) {
  final s = v.toStringAsFixed(2);
  return s.endsWith('.00') ? s.substring(0, s.length - 3) : s;
}

String _poly(List<Point2> points, {bool hole = false}) {
  var area = 0.0;
  for (var i = 0; i < points.length; i++) {
    final a = points[i], b = points[(i + 1) % points.length];
    area += a.x * b.y - b.x * a.y;
  }
  final list = (area < 0) == hole ? points : points.reversed.toList();
  return 'M${list.map((p) => '${_n(p.x)} ${_n(p.y)}').join(' L')} Z';
}

/// Polygon from a flat x, y list.
String _p(List<num> v, {bool hole = false}) => _poly([
  for (var i = 0; i < v.length; i += 2)
    (x: v[i].toDouble(), y: v[i + 1].toDouble()),
], hole: hole);

String _rect(double x, double y, double w, double h, {bool hole = false}) =>
    _p([x, y, x + w, y, x + w, y + h, x, y + h], hole: hole);

String _oval(double cx, double cy, double rx, double ry, {bool hole = false}) {
  final s = hole ? 0 : 1;
  return 'M${_n(cx - rx)} ${_n(cy)} '
      'A${_n(rx)} ${_n(ry)} 0 0 $s ${_n(cx + rx)} ${_n(cy)} '
      'A${_n(rx)} ${_n(ry)} 0 0 $s ${_n(cx - rx)} ${_n(cy)} Z';
}

String _c(double cx, double cy, double r, {bool hole = false}) =>
    _oval(cx, cy, r, r, hole: hole);

Point2 _at(double turn, double r, [double cx = 50, double cy = 50]) => (
  x: cx + r * math.cos(turn * 2 * math.pi - math.pi / 2),
  y: cy + r * math.sin(turn * 2 * math.pi - math.pi / 2),
);

List<Point2> _ngon(int sides, double r, [double offset = 0]) => [
  for (var i = 0; i < sides; i++) _at((i + offset) / sides, r),
];

List<Point2> _star(int points, double outer, double inner) => [
  for (var i = 0; i < points * 2; i++)
    _at(i / (points * 2), i.isEven ? outer : inner),
];

List<Point2> _scaled(List<Point2> points, double k) => [
  for (final p in points) (x: 50 + (p.x - 50) * k, y: 50 + (p.y - 50) * k),
];

String _ringOf(List<Point2> points, double k) =>
    '${_poly(points)} ${_poly(_scaled(points, k), hole: true)}';

List<Point2> _heart() {
  final raw = <Point2>[
    for (var i = 0; i < 60; i++)
      (() {
        final t = i / 60 * 2 * math.pi;
        return (
          x: 50 + 3 * 16 * math.pow(math.sin(t), 3).toDouble(),
          y:
              46 -
              3 *
                  (13 * math.cos(t) -
                      5 * math.cos(2 * t) -
                      2 * math.cos(3 * t) -
                      math.cos(4 * t)),
        );
      })(),
  ];
  return raw;
}

List<LibraryIcon> _build() {
  final out = <LibraryIcon>[];
  void add(String id, String category, String tags, String path) =>
      out.add((id: id, category: category, tags: tags, path: path));

  // Polygons, plain, turned and as rings.
  for (var n = 3; n <= 12; n++) {
    const tags = 'polygon 다각형 도형';
    add('polygon$n', 'basic', tags, _poly(_ngon(n, 50)));
    add('polygon$n-turn', 'basic', tags, _poly(_ngon(n, 50, 0.5)));
    add(
      'polygon$n-ring',
      'frame',
      '$tags frame 테두리',
      _ringOf(_ngon(n, 50), 0.82),
    );
    add(
      'polygon$n-thin',
      'frame',
      '$tags thin line 선',
      _ringOf(_ngon(n, 50), 0.93),
    );
    add(
      'polygon$n-double',
      'frame',
      '$tags double 이중',
      '${_ringOf(_ngon(n, 50), 0.9)} ${_ringOf(_ngon(n, 40), 0.92)}',
    );
  }
  // Stars.
  for (var n = 4; n <= 12; n++) {
    for (final (name, inner) in [
      ('sharp', 18.0),
      ('mid', 28.0),
      ('soft', 38.0),
    ]) {
      add('star$n-$name', 'star', 'star 별', _poly(_star(n, 50, inner)));
    }
    add(
      'star$n-ring',
      'star',
      'star outline 별 테두리',
      _ringOf(_star(n, 50, 28), 0.75),
    );
  }
  for (final n in [12, 16, 20, 24, 32, 40]) {
    add('seal$n', 'star', 'seal badge 인장 배지', _poly(_star(n, 50, 43)));
    add(
      'seal$n-ring',
      'star',
      'seal badge frame 인장 배지 테두리',
      '${_poly(_star(n, 50, 43))} ${_c(50, 50, 34, hole: true)}',
    );
    add('burst$n', 'star', 'burst sun 햇살 폭발', _poly(_star(n, 50, 30)));
  }
  for (var n = 8; n <= 24; n += 2) {
    add(
      'rays$n',
      'deco',
      'sunburst rays 햇살 광선',
      [
        for (var i = 0; i < n; i++)
          _poly([
            _at(i / n - 0.12 / n, 24),
            _at(i / n - 0.25 / n, 50),
            _at(i / n + 0.25 / n, 50),
            _at(i / n + 0.12 / n, 24),
          ]),
      ].join(' '),
    );
  }
  for (var n = 3; n <= 12; n++) {
    add(
      'flower$n',
      'nature',
      'flower 꽃',
      [
        for (var i = 0; i < n; i++)
          _c(_at(i / n, 29).x, _at(i / n, 29).y, math.min(20, 90 / n + 5)),
        _c(50, 50, 20),
      ].join(' '),
    );
    add(
      'petal$n',
      'nature',
      'flower petal blossom 꽃잎',
      [
        for (var i = 0; i < n; i++)
          _poly([
            _at(0, 4),
            _at((i - 0.35) / n, 32),
            _at(i / n, 50),
            _at((i + 0.35) / n, 32),
          ]),
      ].join(' '),
    );
    add(
      'dots$n',
      'deco',
      'dots circle 점 원',
      [
        for (var i = 0; i < n; i++)
          _c(_at(i / n, 40).x, _at(i / n, 40).y, math.min(10, 45 / n + 3)),
      ].join(' '),
    );
  }
  for (var n = 6; n <= 16; n++) {
    add(
      'gear$n',
      'object',
      'gear cog setting 톱니 기계',
      '${_poly([
        for (var i = 0; i < n; i++) ...[_at((i - 0.3) / n, 38), _at((i - 0.18) / n, 50), _at((i + 0.18) / n, 50), _at((i + 0.3) / n, 38)],
      ])} ${_c(50, 50, 16, hole: true)}',
    );
  }
  // Circles, rectangles, frames.
  add('circle', 'basic', 'circle 원', _c(50, 50, 50));
  add('oval', 'basic', 'oval ellipse 타원', _oval(50, 50, 50, 34));
  for (final (i, w) in [2.0, 5.0, 9.0, 16.0].indexed) {
    add(
      'ring$i',
      'frame',
      'ring circle 고리 원',
      '${_c(50, 50, 50)} ${_c(50, 50, 50 - w, hole: true)}',
    );
    add(
      'oval-ring$i',
      'frame',
      'ring oval 타원 테두리',
      '${_oval(50, 50, 50, 34)} ${_oval(50, 50, 50 - w, 34 - w, hole: true)}',
    );
    add(
      'box$i',
      'frame',
      'frame square 사각 테두리',
      '${_rect(0, 0, 100, 100)} ${_rect(w, w, 100 - 2 * w, 100 - 2 * w, hole: true)}',
    );
    add(
      'circle-double$i',
      'frame',
      'double ring 이중 원',
      '${_c(50, 50, 50)} ${_c(50, 50, 50 - w, hole: true)} '
          '${_c(50, 50, 47 - w)} ${_c(50, 50, 45 - w, hole: true)}',
    );
  }
  for (final r in [6.0, 12.0, 22.0, 35.0]) {
    final path = rectanglePath(100, 100, radius: r);
    add('rounded${r.toInt()}', 'basic', 'rounded square 둥근 사각', path);
    add(
      'rounded-wide${r.toInt()}',
      'basic',
      'rounded bar 둥근 막대',
      rectanglePath(100, 50, radius: r),
    );
  }
  for (final h in [100.0, 60.0, 40.0, 20.0, 8.0, 3.0]) {
    add(
      'bar${h.toInt()}',
      'basic',
      'rectangle line 사각 선',
      _rect(0, 50 - h / 2, 100, h),
    );
  }
  add(
    'diamond-tall',
    'basic',
    'diamond 마름모',
    _p([50, 0, 82, 50, 50, 100, 18, 50]),
  );
  add(
    'diamond-wide',
    'basic',
    'diamond 마름모',
    _p([50, 18, 100, 50, 50, 82, 0, 50]),
  );
  add(
    'triangle-right',
    'basic',
    'triangle 직각 삼각형',
    _p([0, 0, 100, 100, 0, 100]),
  );
  add(
    'trapezoid',
    'basic',
    'trapezoid 사다리꼴',
    _p([22, 18, 78, 18, 100, 82, 0, 82]),
  );
  add(
    'parallelogram',
    'basic',
    'slant 평행사변형',
    _p([22, 18, 100, 18, 78, 82, 0, 82]),
  );
  add('semicircle', 'basic', 'half 반원', 'M0 75 A50 50 0 0 1 100 75 Z');
  add(
    'quarter',
    'basic',
    'quarter 사분원',
    'M0 100 L0 0 A100 100 0 0 1 100 100 Z',
  );
  add(
    'arch',
    'basic',
    'arch door 아치 문',
    'M10 100 L10 45 A40 40 0 0 1 90 45 L90 100 Z',
  );
  add(
    'arch-frame',
    'frame',
    'arch frame 아치 테두리',
    'M10 100 L10 45 A40 40 0 0 1 90 45 L90 100 Z '
        'M84 94 L84 45 A34 34 0 0 0 16 45 L16 94 Z',
  );

  // Shields, ribbons, banners.
  final shield = shieldPath(100, 100);
  add('shield', 'frame', 'shield 방패', shield);
  add(
    'shield-ring',
    'frame',
    'shield frame 방패 테두리',
    '$shield M8 8 L8 50 C8 70 28 82 50 92 C72 82 92 70 92 50 L92 8 Z',
  );
  add(
    'shield-round',
    'frame',
    'shield 방패',
    'M50 0 L95 15 C95 60 80 85 50 100 C20 85 5 60 5 15 Z',
  );
  add(
    'shield-point',
    'frame',
    'shield 방패',
    _p([0, 0, 100, 0, 100, 60, 50, 100, 0, 60]),
  );
  add(
    'shield-crest',
    'frame',
    'shield crest 방패 문장',
    'M0 10 Q25 18 50 0 Q75 18 100 10 L94 60 Q86 86 50 100 Q14 86 6 60 Z',
  );
  add('ribbon', 'deco', 'ribbon banner 리본 띠', ribbonPath(100, 34));
  add(
    'ribbon-deep',
    'deco',
    'ribbon banner 리본 띠',
    ribbonPath(100, 26, notch: 0.25),
  );
  add(
    'ribbon-arch',
    'deco',
    'ribbon banner 곡선 리본',
    'M0 45 Q50 10 100 45 L92 58 L100 71 Q50 36 0 71 L8 58 Z',
  );
  add(
    'ribbon-fold',
    'deco',
    'ribbon fold 접힌 리본',
    '${_p([16, 30, 84, 30, 84, 60, 16, 60])} ${_p([0, 45, 14, 45, 14, 75, 0, 75, 8, 60])} '
        '${_p([86, 45, 100, 45, 92, 60, 100, 75, 86, 75])}',
  );
  add('pennant', 'deco', 'pennant flag 깃발', _p([0, 10, 100, 50, 0, 90]));
  add(
    'bookmark',
    'deco',
    'bookmark 책갈피',
    _p([22, 0, 78, 0, 78, 100, 50, 76, 22, 100]),
  );
  add(
    'tag',
    'object',
    'tag price label 태그 가격',
    '${_p([0, 0, 55, 0, 100, 50, 55, 100, 0, 100])} ${_c(20, 50, 8, hole: true)}',
  );

  // Arrows and chevrons in four directions.
  final arrows = {
    'arrow': _p([0, 38, 60, 38, 60, 15, 100, 50, 60, 85, 60, 62, 0, 62]),
    'arrow-thin': _p([
      0,
      46,
      70,
      46,
      60,
      28,
      68,
      24,
      100,
      50,
      68,
      76,
      60,
      72,
      70,
      54,
      0,
      54,
    ]),
    'chevron': _p([20, 0, 70, 0, 100, 50, 70, 100, 20, 100, 50, 50]),
    'chevron-thin': _p([30, 0, 45, 0, 75, 50, 45, 100, 30, 100, 60, 50]),
    'triangle-arrow': _p([15, 0, 95, 50, 15, 100]),
    'double-chevron':
        '${_p([5, 10, 25, 10, 55, 50, 25, 90, 5, 90, 35, 50])} '
        '${_p([45, 10, 65, 10, 95, 50, 65, 90, 45, 90, 75, 50])}',
  };
  for (final entry in arrows.entries) {
    final commands = parsePathData(entry.value);
    for (var turn = 0; turn < 4; turn++) {
      final m = Matrix2x3.rotation(turn * math.pi / 2, (x: 50, y: 50));
      add(
        '${entry.key}-$turn',
        'deco',
        'arrow chevron 화살표',
        formatPathData([
          for (final c in commands)
            switch (c) {
              MoveTo(:final to) => MoveTo(m.apply(to)),
              LineTo(:final to) => LineTo(m.apply(to)),
              _ => c,
            },
        ]),
      );
    }
  }

  // Waves, zigzags, stripes and grids.
  for (var n = 1; n <= 4; n++) {
    final w = 100 / (n * 2);
    final wave = StringBuffer('M0 45');
    for (var i = 0; i < n * 2; i++) {
      wave.write(
        ' Q${_n(w * i + w / 2)} ${i.isEven ? 25 : 65} ${_n(w * (i + 1))} 45',
      );
    }
    wave.write(' L100 57');
    for (var i = n * 2 - 1; i >= 0; i--) {
      wave.write(
        ' Q${_n(w * i + w / 2)} ${i.isEven ? 37 : 77} ${_n(w * i)} 57',
      );
    }
    add('wave$n', 'nature', 'wave water sea 물결 바다', '$wave Z');
    add(
      'zigzag$n',
      'deco',
      'zigzag 지그재그',
      _p([
        for (var i = 0; i <= n * 2; i++) ...[w * i, i.isEven ? 56 : 32],
        for (var i = n * 2; i >= 0; i--) ...[w * i, i.isEven ? 68 : 44],
      ]),
    );
    add(
      'stripes$n',
      'deco',
      'stripes lines 줄무늬',
      [for (var i = 0; i <= n; i++) _rect(0, i * 90 / n, 100, 40 / (n + 1))]
          .join(' '),
    );
    add(
      'grid${n + 1}',
      'deco',
      'grid dots 격자 점',
      [
        for (var x = 0; x <= n; x++)
          for (var y = 0; y <= n; y++)
            _c(15 + x * 70 / n, 15 + y * 70 / n, 22 / (n + 1) + 2),
      ].join(' '),
    );
    add(
      'tiles${n + 1}',
      'deco',
      'tiles checker 타일 체크',
      [
        for (var x = 0; x <= n; x++)
          for (var y = 0; y <= n; y++)
            if ((x + y).isEven)
              _rect(
                x * 100 / (n + 1),
                y * 100 / (n + 1),
                100 / (n + 1),
                100 / (n + 1),
              ),
      ].join(' '),
    );
  }
  for (var w = 8; w <= 32; w += 8) {
    final d = w.toDouble();
    add(
      'plus$w',
      'basic',
      'plus cross 십자 더하기 병원',
      _p([
        50 - d,
        0,
        50 + d,
        0,
        50 + d,
        50 - d,
        100,
        50 - d,
        100,
        50 + d,
        50 + d,
        50 + d,
        50 + d,
        100,
        50 - d,
        100,
        50 - d,
        50 + d,
        0,
        50 + d,
        0,
        50 - d,
        50 - d,
        50 - d,
      ]),
    );
    add(
      'moon$w',
      'nature',
      'moon crescent night 달 초승달 밤',
      'M50 0 A50 50 0 1 0 50 100 A${50 + w} ${50 + w} 0 0 1 50 0 Z',
    );
  }

  // Hearts, drops, leaves, sky.
  final heart = _heart();
  add('heart', 'nature', 'heart love 하트 사랑', _poly(heart));
  add('heart-ring', 'nature', 'heart outline 하트 테두리', _ringOf(heart, 0.78));
  add('heart-thin', 'nature', 'heart line 하트 선', _ringOf(heart, 0.9));
  const drop =
      'M50 0 C65 28 82 46 82 66 A32 32 0 0 1 18 66 C18 46 35 28 50 0 Z';
  add('drop', 'nature', 'drop water oil 물방울', drop);
  add(
    'flame',
    'nature',
    'fire flame 불 불꽃',
    'M52 0 C58 24 84 36 84 64 C84 86 68 100 50 100 C30 100 16 86 16 66 C16 50 26 40 32 30 C34 44 40 48 46 50 C38 30 46 12 52 0 Z',
  );
  const leaf = 'M10 90 C10 40 40 10 90 10 C90 60 60 90 10 90 Z';
  add('leaf', 'nature', 'leaf eco green 잎 친환경', leaf);
  add(
    'leaf-vein',
    'nature',
    'leaf vein 잎맥',
    '$leaf ${_p([16, 82, 70, 26, 74, 30, 18, 86], hole: true)}',
  );
  add(
    'leaf-pair',
    'nature',
    'leaves sprout 새싹 잎',
    'M48 70 C20 70 2 52 2 24 C30 24 48 42 48 70 Z M52 70 C52 42 70 24 98 24 C98 52 80 70 52 70 Z ${_rect(47, 62, 6, 38)}',
  );
  add(
    'laurel',
    'deco',
    'laurel wreath award 월계수 상',
    [
      for (var side in [-1, 1])
        for (var i = 1; i < 8; i++)
          _poly([
            _at(0.5 + side * i / 18, 36),
            _at(0.5 + side * (i + 0.1) / 18, 49),
            _at(0.5 + side * (i + 1.1) / 18, 46),
            _at(0.5 + side * (i + 0.6) / 18, 40),
          ]),
    ].join(' '),
  );
  add(
    'tree-pine',
    'nature',
    'tree pine forest 나무 숲',
    '${_p([50, 0, 74, 30, 62, 30, 84, 58, 68, 58, 92, 84, 8, 84, 32, 58, 16, 58, 38, 30, 26, 30])} ${_rect(44, 84, 12, 16)}',
  );
  add(
    'tree-round',
    'nature',
    'tree 나무',
    '${_c(50, 34, 32)} ${_c(28, 48, 20)} ${_c(72, 48, 20)} ${_rect(45, 56, 10, 44)}',
  );
  add(
    'mountain',
    'nature',
    'mountain 산 등산',
    _p([0, 85, 36, 25, 52, 52, 68, 34, 100, 85]),
  );
  add(
    'mountain-snow',
    'nature',
    'mountain snow 설산',
    '${_p([0, 90, 50, 10, 100, 90])} ${_p([50, 20, 66, 46, 58, 42, 50, 50, 42, 42, 34, 46], hole: true)}',
  );
  add(
    'sun',
    'nature',
    'sun day 해 태양',
    [
      _c(50, 50, 22),
      for (var i = 0; i < 8; i++)
        _poly([_at(i / 8 - 0.025, 30), _at(i / 8, 50), _at(i / 8 + 0.025, 30)]),
    ].join(' '),
  );
  add(
    'sunrise',
    'nature',
    'sunrise 일출',
    'M20 68 A30 30 0 0 1 80 68 Z ${_rect(0, 74, 100, 6)} ${_rect(15, 86, 70, 6)}',
  );
  add(
    'cloud',
    'nature',
    'cloud weather 구름',
    '${_c(30, 62, 20)} ${_c(52, 48, 26)} ${_c(74, 62, 20)} ${_rect(30, 62, 44, 20)}',
  );
  add(
    'snowflake',
    'nature',
    'snow winter 눈 겨울',
    [
      for (var i = 0; i < 6; i++)
        _poly([
          _at(i / 6 - 0.2, 4),
          _at(i / 6 - 0.012, 50),
          _at(i / 6 + 0.012, 50),
          _at(i / 6 + 0.2, 4),
        ]),
    ].join(' '),
  );
  add(
    'bolt',
    'nature',
    'lightning energy 번개 전기',
    _p([58, 0, 18, 56, 44, 56, 36, 100, 82, 40, 54, 40]),
  );
  add(
    'paw',
    'nature',
    'paw pet dog cat 발바닥 반려동물',
    '${_oval(50, 70, 26, 22)} ${_oval(17, 46, 11, 15)} ${_oval(37, 22, 11, 15)} ${_oval(63, 22, 11, 15)} ${_oval(83, 46, 11, 15)}',
  );
  add(
    'fish',
    'nature',
    'fish seafood 물고기',
    '${_oval(42, 50, 36, 24)} ${_p([70, 50, 100, 28, 100, 72])}',
  );

  // Everyday objects.
  void object(String id, String tags, String path) =>
      add(id, 'object', tags, path);
  object(
    'cup',
    'coffee cafe cup 커피 카페 컵',
    '${_p([12, 30, 72, 30, 66, 78, 54, 86, 30, 86, 18, 78])} M70 38 C100 34 100 70 68 68 L69 60 C88 62 88 44 70 46 Z ${_rect(6, 90, 72, 7)} ${_rect(28, 4, 6, 18)} ${_rect(48, 4, 6, 18)}',
  );
  object(
    'bread',
    'bread bakery 빵 베이커리',
    'M10 46 C10 8 90 8 90 46 C90 54 84 56 82 58 L82 88 L18 88 L18 58 C16 56 10 54 10 46 Z',
  );
  object(
    'cupcake',
    'cupcake dessert cake 케이크 디저트',
    '${_c(32, 44, 18)} ${_c(50, 32, 22)} ${_c(68, 44, 18)} ${_p([18, 54, 82, 54, 72, 96, 28, 96])} ${_c(50, 9, 6)}',
  );
  object(
    'fork-knife',
    'restaurant food fork knife 식당 음식',
    '${_p([20, 4, 26, 4, 26, 30, 30, 30, 30, 4, 36, 4, 36, 30, 40, 30, 40, 4, 46, 4, 46, 38, 37, 46, 38, 96, 28, 96, 29, 46, 20, 38])} M64 96 L63 58 L55 54 C55 24 66 4 76 4 L74 96 Z',
  );
  object(
    'house',
    'house home real estate 집 부동산',
    '${_p([50, 6, 98, 48, 84, 48, 84, 94, 16, 94, 16, 48, 2, 48])} ${_rect(40, 62, 20, 32, hole: true)}',
  );
  object(
    'building',
    'building office company 건물 회사',
    [
      _rect(18, 8, 64, 88),
      for (var x = 0; x < 3; x++)
        for (var y = 0; y < 4; y++)
          _rect(27 + x * 18, 18 + y * 17, 10, 10, hole: true),
    ].join(' '),
  );
  object(
    'camera',
    'camera photo 카메라 사진',
    '${_p([4, 26, 28, 26, 36, 14, 64, 14, 72, 26, 96, 26, 96, 86, 4, 86])} ${_c(50, 56, 21, hole: true)} ${_c(50, 56, 12)}',
  );
  object(
    'note',
    'music note 음악 음표',
    '${_oval(24, 82, 18, 13)} ${_oval(74, 72, 18, 13)} ${_p([34, 18, 92, 4, 92, 72, 84, 72, 84, 24, 42, 34, 42, 82, 34, 82])}',
  );
  object(
    'headphones',
    'headphones audio 헤드폰 음악',
    'M10 60 A40 46 0 0 1 90 60 L82 60 A32 38 0 0 0 18 60 Z ${_rect(8, 56, 20, 34)} ${_rect(72, 56, 20, 34)}',
  );
  object(
    'book',
    'book education school 책 교육 학원',
    '${_p([2, 18, 28, 14, 47, 24, 47, 90, 28, 80, 2, 84])} ${_p([98, 18, 72, 14, 53, 24, 53, 90, 72, 80, 98, 84])}',
  );
  object(
    'pencil',
    'pencil write design 연필 디자인',
    '${_p([64, 8, 92, 36, 40, 88, 12, 60])} ${_p([10, 66, 34, 90, 4, 96])}',
  );
  object(
    'cap',
    'graduation school academy 학사모 학교',
    '${_p([50, 14, 100, 38, 50, 62, 0, 38])} ${_p([22, 56, 50, 70, 78, 56, 78, 80, 50, 90, 22, 80])} ${_rect(90, 42, 4, 34)}',
  );
  object(
    'bulb',
    'idea light bulb 전구 아이디어',
    '${_c(50, 38, 32)} ${_rect(36, 64, 28, 12)} ${_rect(36, 80, 28, 7)} ${_rect(42, 90, 16, 8)}',
  );
  object(
    'wrench',
    'wrench repair 공구 수리',
    'M30 6 C10 10 2 34 16 48 C24 56 34 56 40 54 L76 92 C84 100 100 84 92 76 L54 40 C58 26 52 10 38 6 L38 26 L28 32 L18 26 L18 8 Z',
  );
  object(
    'hammer',
    'hammer build construction 망치 건설 공사',
    '${_p([16, 22, 38, 6, 72, 8, 82, 22, 68, 28, 60, 22, 52, 34, 34, 34])} ${_rect(40, 34, 12, 62)}',
  );
  object(
    'broom',
    'clean broom 청소 빗자루',
    '${_rect(46, 0, 8, 52)} ${_p([34, 52, 66, 52, 84, 100, 68, 90, 56, 100, 46, 90, 32, 100, 16, 92])}',
  );
  object(
    'sparkle',
    'sparkle clean shine 반짝 청결',
    'M50 0 Q56 44 100 50 Q56 56 50 100 Q44 56 0 50 Q44 44 50 0 Z',
  );
  object(
    'dumbbell',
    'gym fitness dumbbell 헬스 운동',
    '${_rect(22, 44, 56, 12)} ${_rect(14, 22, 12, 56)} ${_rect(74, 22, 12, 56)} ${_rect(2, 34, 9, 32)} ${_rect(89, 34, 9, 32)}',
  );
  object(
    'ball',
    'ball sports soccer 공 축구 스포츠',
    '${_c(50, 50, 48)} ${_c(50, 50, 40, hole: true)} ${_poly(_ngon(5, 18))} ${[
      for (var i = 0; i < 5; i++) _p([_at(i / 5, 18).x, _at(i / 5, 18).y, _at(i / 5 - 0.012, 42).x, _at(i / 5 - 0.012, 42).y, _at(i / 5 + 0.012, 42).x, _at(i / 5 + 0.012, 42).y]),
    ].join(' ')}',
  );
  object(
    'scissors',
    'scissors hair salon 가위 미용',
    '${_c(22, 76, 18)} ${_c(22, 76, 9, hole: true)} ${_c(78, 76, 18)} ${_c(78, 76, 9, hole: true)} ${_p([30, 62, 72, 4, 78, 12, 42, 70])} ${_p([70, 62, 28, 4, 22, 12, 58, 70])}',
  );
  object(
    'comb',
    'comb hair beauty 빗 미용',
    [
      _rect(4, 30, 92, 18),
      for (var i = 0; i < 11; i++) _rect(6 + i * 8.4, 48, 4, 24),
    ].join(' '),
  );
  object(
    'crown',
    'crown king premium 왕관 고급',
    '${_p([6, 76, 2, 24, 28, 48, 50, 10, 72, 48, 98, 24, 94, 76])} ${_rect(6, 82, 88, 10)}',
  );
  object(
    'gem',
    'gem jewel diamond 보석 주얼리',
    _p([24, 10, 76, 10, 98, 36, 50, 94, 2, 36]),
  );
  object(
    'gem-line',
    'gem jewel 보석 선',
    '${_p([24, 10, 76, 10, 98, 36, 50, 94, 2, 36])} ${_p([29, 18, 12, 37, 50, 82, 88, 37, 71, 18], hole: true)}',
  );
  object(
    'shirt',
    'shirt fashion clothes 옷 패션',
    'M32 8 Q50 24 68 8 L98 26 L86 46 L74 40 L74 94 L26 94 L26 40 L14 46 L2 26 Z',
  );
  object(
    'hanger',
    'hanger fashion shop 옷걸이 의류',
    'M46 30 C34 8 66 2 64 20 L57 20 C58 12 46 14 52 28 L98 68 L94 76 L6 76 L2 68 Z M50 36 L12 69 L88 69 Z',
  );
  object(
    'bag',
    'bag shop store 가방 상점 쇼핑',
    '${_p([16, 32, 84, 32, 92, 96, 8, 96])} M32 32 C32 -2 68 -2 68 32 L60 32 C60 9 40 9 40 32 Z',
  );
  object(
    'cart',
    'cart shopping market 장바구니 마트',
    '${_p([2, 8, 18, 8, 24, 22, 96, 22, 84, 62, 32, 62, 34, 70, 86, 70, 86, 78, 26, 78, 12, 16, 2, 16])} ${_c(36, 88, 8)} ${_c(76, 88, 8)}',
  );
  object(
    'gift',
    'gift present 선물',
    '${_rect(8, 28, 84, 18)} ${_rect(14, 50, 32, 46)} ${_rect(54, 50, 32, 46)} ${_oval(35, 17, 15, 9)} ${_oval(65, 17, 15, 9)}',
  );
  object(
    'plane',
    'plane travel flight 비행기 여행',
    _p([
      50,
      2,
      57,
      12,
      57,
      36,
      98,
      62,
      98,
      72,
      57,
      58,
      56,
      80,
      68,
      90,
      68,
      98,
      50,
      92,
      32,
      98,
      32,
      90,
      44,
      80,
      43,
      58,
      2,
      72,
      2,
      62,
      43,
      36,
      43,
      12,
    ]),
  );
  object(
    'pin',
    'pin map location 위치 지도',
    'M50 100 C30 72 16 58 16 36 A34 34 0 0 1 84 36 C84 58 70 72 50 100 Z ${_c(50, 36, 13, hole: true)}',
  );
  object(
    'compass',
    'compass travel 나침반 탐험',
    '${_c(50, 50, 50)} ${_c(50, 50, 43, hole: true)} ${_p([50, 14, 59, 50, 41, 50])} ${_p([50, 86, 41, 50, 59, 50])}',
  );
  object(
    'anchor',
    'anchor sea marine 닻 해양',
    '${_c(50, 14, 12)} ${_c(50, 14, 5, hole: true)} ${_rect(46, 25, 8, 68)} ${_rect(30, 36, 40, 8)} M4 56 L16 54 C22 76 36 84 50 85 C64 84 78 76 84 54 L96 56 C90 84 70 96 50 98 C30 96 10 84 4 56 Z',
  );
  object(
    'car',
    'car auto 자동차 정비',
    '${_p([16, 30, 30, 18, 70, 18, 84, 30, 96, 48, 96, 72, 4, 72, 4, 48])} ${_p([22, 44, 32, 28, 68, 28, 78, 44], hole: true)} ${_rect(12, 72, 16, 12)} ${_rect(72, 72, 16, 12)}',
  );
  object(
    'truck',
    'truck delivery 트럭 배송',
    '${_rect(2, 24, 58, 48)} ${_p([64, 40, 84, 40, 98, 56, 98, 72, 64, 72])} ${_c(20, 76, 11)} ${_c(78, 76, 11)}',
  );
  object(
    'phone',
    'phone call 전화 휴대폰',
    '${rectanglePath(100, 100, radius: 20)} ${_rect(30, 14, 40, 62, hole: true)} ${_c(50, 87, 5, hole: true)}',
  );
  object(
    'monitor',
    'computer tech screen 컴퓨터 기술',
    '${_rect(4, 10, 92, 62)} ${_rect(12, 18, 76, 46, hole: true)} ${_rect(42, 72, 16, 16)} ${_rect(26, 88, 48, 7)}',
  );
  object(
    'code',
    'code developer software 코드 개발',
    '${_p([30, 20, 38, 28, 16, 50, 38, 72, 30, 80, 0, 50])} ${_p([70, 20, 100, 50, 70, 80, 62, 72, 84, 50, 62, 28])} ${_p([56, 12, 64, 14, 44, 88, 36, 86])}',
  );
  object(
    'chip',
    'chip cpu tech 칩 반도체',
    [
      _rect(22, 22, 56, 56),
      _rect(36, 36, 28, 28, hole: true),
      for (var i = 0; i < 4; i++) ...[
        _rect(28 + i * 13, 6, 6, 16),
        _rect(28 + i * 13, 78, 6, 16),
        _rect(6, 28 + i * 13, 16, 6),
        _rect(78, 28 + i * 13, 16, 6),
      ],
    ].join(' '),
  );
  object(
    'chart',
    'chart finance growth 그래프 금융 성장',
    '${_rect(8, 60, 18, 36)} ${_rect(40, 40, 18, 56)} ${_rect(72, 14, 18, 82)}',
  );
  object(
    'scale',
    'scale law justice 저울 법률',
    '${_rect(47, 8, 6, 82)} ${_rect(14, 16, 72, 6)} ${_rect(28, 90, 44, 7)} M2 56 L34 56 C32 74 4 74 2 56 Z M66 56 L98 56 C96 74 68 74 66 56 Z ${_p([17, 20, 19, 20, 34, 56, 30, 56, 18, 28, 6, 56, 2, 56])} ${_p([81, 20, 83, 20, 98, 56, 94, 56, 82, 28, 70, 56, 66, 56])}',
  );
  object(
    'column',
    'column classic bank law 기둥 은행',
    [
      _p([50, 2, 98, 24, 2, 24]),
      _rect(8, 28, 84, 8),
      for (var i = 0; i < 4; i++) _rect(14 + i * 21, 40, 10, 42),
      _rect(6, 86, 88, 10),
    ].join(' '),
  );
  object(
    'briefcase',
    'business work 서류가방 비즈니스',
    '${_rect(4, 30, 92, 62)} M32 30 L32 12 L68 12 L68 30 L60 30 L60 20 L40 20 L40 30 Z ${_rect(4, 54, 92, 5, hole: true)}',
  );
  object(
    'key',
    'key security 열쇠 보안',
    '${_c(28, 50, 26)} ${_c(22, 50, 9, hole: true)} ${_p([50, 44, 98, 44, 98, 56, 92, 56, 92, 70, 82, 70, 82, 56, 74, 56, 74, 66, 66, 66, 66, 56, 50, 56])}',
  );
  object(
    'lock',
    'lock security 자물쇠 보안',
    '${_rect(14, 44, 72, 52)} ${_c(50, 66, 8, hole: true)} M26 44 L26 30 C26 -4 74 -4 74 30 L74 44 L64 44 L64 30 C64 9 36 9 36 30 L36 44 Z',
  );
  object(
    'health',
    'health medical clinic 병원 건강',
    '${_c(50, 50, 50)} ${_p([40, 18, 60, 18, 60, 40, 82, 40, 82, 60, 60, 60, 60, 82, 40, 82, 40, 60, 18, 60, 18, 40, 40, 40], hole: true)}',
  );
  object(
    'pulse',
    'pulse heart rate health 맥박 건강',
    _p([
      0,
      47,
      26,
      47,
      36,
      16,
      50,
      70,
      60,
      36,
      68,
      53,
      100,
      53,
      100,
      60,
      64,
      60,
      60,
      52,
      49,
      92,
      36,
      36,
      31,
      54,
      0,
      54,
    ]),
  );
  object(
    'tooth',
    'tooth dental 치아 치과',
    'M50 18 C68 2 96 8 92 38 C90 56 82 62 78 92 C74 104 64 96 62 76 C60 62 40 62 38 76 C36 96 26 104 22 92 C18 62 10 56 8 38 C4 8 32 2 50 18 Z',
  );
  object(
    'globe',
    'globe world global 지구 세계',
    '${_c(50, 50, 50)} ${_c(50, 50, 43, hole: true)} ${_oval(50, 50, 22, 46)} ${_oval(50, 50, 15, 42, hole: true)} ${_rect(4, 46, 92, 7)}',
  );
  object(
    'bubble',
    'chat speech talk 말풍선 대화',
    'M10 8 L90 8 L90 68 L44 68 L22 94 L26 68 L10 68 Z',
  );
  object(
    'bubble-round',
    'chat speech talk 말풍선',
    '${_oval(50, 44, 48, 36)} ${_p([22, 66, 14, 96, 46, 76])}',
  );
  object(
    'mail',
    'mail letter 편지 메일',
    '${_p([4, 22, 50, 56, 96, 22, 96, 18, 4, 18])} ${_p([4, 30, 50, 64, 96, 30, 96, 84, 4, 84])}',
  );
  object(
    'play',
    'play video media 재생 영상',
    '${_c(50, 50, 50)} ${_p([38, 28, 76, 50, 38, 72], hole: true)}',
  );
  object(
    'mic',
    'mic voice podcast 마이크 방송',
    'M34 22 A16 16 0 0 1 66 22 L66 50 A16 16 0 0 1 34 50 Z M20 46 L28 46 C28 76 72 76 72 46 L80 46 C80 68 68 79 54 81 L54 92 L70 92 L70 98 L30 98 L30 92 L46 92 L46 81 C32 79 20 68 20 46 Z',
  );
  object(
    'palette',
    'art paint palette 미술 그림',
    '${_c(50, 50, 48)} ${_c(68, 70, 13, hole: true)} ${_c(30, 34, 8, hole: true)} ${_c(56, 24, 8, hole: true)} ${_c(76, 42, 8, hole: true)} ${_c(28, 64, 8, hole: true)}',
  );
  object(
    'brush',
    'brush paint 붓 페인트 인테리어',
    '${_rect(18, 6, 64, 30)} ${_rect(18, 40, 64, 12)} ${_p([40, 52, 60, 52, 56, 96, 44, 96])}',
  );
  return out;
}

final List<LibraryIcon> libraryIcons = List.unmodifiable(_build());

final Map<String, LibraryIcon> iconsById = {
  for (final icon in libraryIcons) icon.id: icon,
};

List<LibraryIcon> searchIcons(String query, {String? category}) {
  final words = query.toLowerCase().split(RegExp(r'\s+'))
    ..removeWhere((w) => w.isEmpty);
  return [
    for (final icon in libraryIcons)
      if (category == null || icon.category == category)
        if (words.every((w) => icon.id.contains(w) || icon.tags.contains(w)))
          icon,
  ];
}
