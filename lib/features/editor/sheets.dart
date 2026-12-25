import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:logomaker_core/logomaker_core.dart' hide Align;

import '../../core/tr.dart';
import '../../fonts/catalog.dart';
import '../../fonts/font_book.dart';
import '../../library/shapes_library.dart';
import '../../render/renderer.dart';
import '../../render/text_layout.dart';

Future<T?> showPanel<T>(BuildContext context, Widget child) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: child,
      ),
    );

/// Adds or changes a line of text. Returns the new object.
class TextSheet extends StatefulWidget {
  const TextSheet({
    super.key,
    required this.fonts,
    required this.id,
    this.initial,
    this.defaultColor = 0xFF111111,
  });

  final FontBook fonts;
  final String id;
  final TextObject? initial;
  final int defaultColor;

  @override
  State<TextSheet> createState() => _TextSheetState();
}

class _TextSheetState extends State<TextSheet> {
  late final _text = TextEditingController(text: widget.initial?.text);
  late String _family = widget.initial?.fontFamily ?? 'Poppins-Bold';
  late double _size = widget.initial?.fontSize ?? 120;
  late double _spacing = widget.initial?.letterSpacing ?? 0;
  late bool _curved = widget.initial?.curve != null;
  late double _radius = widget.initial?.curve?.radius ?? 320;
  late bool _below = widget.initial?.curve?.below ?? false;
  bool _busy = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _done() async {
    final text = _text.text.replaceAll('\n', ' ');
    if (text.trim().isEmpty || _busy) return;
    _busy = true;
    await widget.fonts.ensure([_family]);
    if (!mounted) return;
    Navigator.pop(
      context,
      makeText(
        widget.fonts,
        id: widget.id,
        text: text,
        family: _family,
        size: _size,
        spacing: _spacing,
        radius: _curved ? _radius : null,
        below: _below,
        style: widget.initial?.style ?? Style(fill: widget.defaultColor),
      ),
    );
  }

  Widget _slider(
    String label,
    double value,
    double min,
    double max,
    ValueChanged<double> onChanged,
  ) => Row(
    children: [
      SizedBox(width: 72, child: Text(label)),
      Expanded(
        child: Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          onChanged: (v) => setState(() => onChanged(v)),
        ),
      ),
      SizedBox(width: 40, child: Text('${value.round()}')),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final missing = missingCharacters(widget.fonts, _text.text, _family);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _text,
            autofocus: widget.initial == null,
            maxLength: 80,
            decoration: InputDecoration(
              labelText: context.tr('Text', '글자'),
              border: const OutlineInputBorder(),
              errorText: missing.isEmpty
                  ? null
                  : context.tr(
                      'This font cannot draw: $missing',
                      '이 글꼴로 그릴 수 없는 문자: $missing',
                    ),
              errorMaxLines: 3,
            ),
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _done(),
          ),
          OutlinedButton.icon(
            icon: const Icon(Icons.font_download_outlined),
            label: Text(fontLabel(_family)),
            onPressed: () async {
              final picked = await showPanel<String>(
                context,
                FontList(fonts: widget.fonts, sample: _text.text),
              );
              if (picked != null) setState(() => _family = picked);
            },
          ),
          _slider(context.tr('Size', '크기'), _size, 20, 400, (v) => _size = v),
          _slider(
            context.tr('Spacing', '자간'),
            _spacing,
            -20,
            80,
            (v) => _spacing = v,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(context.tr('Curved text', '곡선 배치')),
            value: _curved,
            onChanged: (v) => setState(() => _curved = v),
          ),
          if (_curved) ...[
            _slider(
              context.tr('Radius', '반지름'),
              _radius,
              80,
              1200,
              (v) => _radius = v,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(context.tr('Bottom of the circle', '원의 아래쪽')),
              value: _below,
              onChanged: (v) => setState(() => _below = v),
            ),
          ],
          FilledButton(
            onPressed: _done,
            child: Text(
              widget.initial == null
                  ? context.tr('Add', '추가')
                  : context.tr('Apply', '적용'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Every bundled font, each name drawn in its own outlines.
class FontList extends StatelessWidget {
  const FontList({super.key, required this.fonts, required this.sample});

  final FontBook fonts;
  final String sample;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurface;
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.7,
      child: ListView.builder(
        itemCount: fontFamilies.length,
        itemExtent: 72,
        itemBuilder: (context, i) {
          final family = fontFamilies[i];
          final label = fontLabel(family);
          return ListTile(
            title: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall,
            ),
            subtitle: SizedBox(
              height: 36,
              child: FutureBuilder(
                future: fonts.ensure([family]),
                builder: (context, snapshot) =>
                    snapshot.connectionState != ConnectionState.done
                    ? const SizedBox.shrink()
                    : CustomPaint(
                        size: Size.infinite,
                        painter: _SamplePainter(
                          layoutText(
                            fonts,
                            text: sample.trim().isEmpty ? label : sample,
                            family: family,
                            size: 28,
                          ),
                          color,
                        ),
                      ),
              ),
            ),
            onTap: () => Navigator.pop(context, family),
          );
        },
      ),
    );
  }
}

class _SamplePainter extends CustomPainter {
  _SamplePainter(this.shape, this.color);

  final TextShape shape;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final k = math.min(
      1.0,
      math.min(size.width / shape.width, size.height / shape.height),
    );
    canvas.scale(k);
    canvas.drawPath(toUiPath(shape.commands), Paint()..color = color);
  }

  @override
  bool shouldRepaint(_SamplePainter old) => old.shape != shape;
}

/// Picks one of the built-in shapes and icons.
class IconSheet extends StatefulWidget {
  const IconSheet({super.key});

  @override
  State<IconSheet> createState() => _IconSheetState();
}

class _IconSheetState extends State<IconSheet> {
  String _query = '';
  String? _category;

  @override
  Widget build(BuildContext context) {
    final found = searchIcons(_query, category: _category);
    final color = Theme.of(context).colorScheme.onSurface;
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.7,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                isDense: true,
                prefixIcon: const Icon(Icons.search),
                hintText: context.tr('Search shapes', '도형 검색'),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                for (final entry in <(String?, String)>[
                  (null, context.tr('All', '전체')),
                  for (final c in iconCategories.entries)
                    (c.key, context.tr(c.value.$1, c.value.$2)),
                ])
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: Text(entry.$2),
                      selected: _category == entry.$1,
                      onSelected: (_) => setState(() => _category = entry.$1),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 76,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
              ),
              itemCount: found.length,
              itemBuilder: (context, i) => Semantics(
                button: true,
                label: found[i].id,
                child: InkWell(
                  onTap: () => Navigator.pop(context, found[i]),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: CustomPaint(
                      painter: _IconPainter(found[i].path, color),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _IconPainter extends CustomPainter {
  _IconPainter(this.data, this.color);

  final String data;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.shortestSide / 100);
    canvas.drawPath(toUiPath(parsePathData(data)), Paint()..color = color);
  }

  @override
  bool shouldRepaint(_IconPainter old) =>
      old.data != data || old.color != color;
}

const _swatches = [
  0xFF000000,
  0xFFFFFFFF,
  0xFF4A4A4A,
  0xFF9B9B9B,
  0xFFE8E4DC,
  0xFF14213D,
  0xFF1D4E89,
  0xFF1F7A8C,
  0xFF3D8B73,
  0xFF2F5233,
  0xFF9A7B28,
  0xFFC98A14,
  0xFFD07A2D,
  0xFFB5452C,
  0xFFA8321F,
  0xFF9A3B5B,
  0xFF6C4A8C,
  0xFF3B2A20,
];

/// Named two-color pairs that read well together.
const palettes = [
  (0xFF14213D, 0xFFFCA311, 0xFFF4F2EC),
  (0xFF2F3E2E, 0xFFB4586B, 0xFFFAF4F1),
  (0xFF10243E, 0xFF1F7A8C, 0xFFEEF3F6),
  (0xFF3B2A20, 0xFFB5793D, 0xFFF5EFE6),
  (0xFF191919, 0xFFD24A1F, 0xFFF1F1EF),
];

String hexOf(int argb) =>
    '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

/// A color result; [color] null means no paint.
typedef ColorChoice = ({int? color});

class ColorSheet extends StatefulWidget {
  const ColorSheet({
    super.key,
    required this.title,
    required this.current,
    this.allowNone = true,
    this.used = const [],
  });

  final String title;
  final int? current;
  final bool allowNone;

  /// Colors already in the logo, used for suggestions.
  final List<int> used;

  @override
  State<ColorSheet> createState() => _ColorSheetState();
}

class _ColorSheetState extends State<ColorSheet> {
  late Hsl _hsl = toHsl(widget.current ?? 0xFF1F7A8C);
  late final _hex = TextEditingController(
    text: widget.current == null ? '' : hexOf(widget.current!),
  );

  @override
  void dispose() {
    _hex.dispose();
    super.dispose();
  }

  void _pick(int? color) => Navigator.pop<ColorChoice>(context, (color: color));

  Widget _dots(String label, Iterable<int> colors) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 8),
        child: Text(label),
      ),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final color in colors)
            Semantics(
              button: true,
              label: hexOf(color),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => _pick(color),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Color(color),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outline,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final color = fromHsl(_hsl);
    final base = widget.used.isNotEmpty ? widget.used.first : color;
    Widget slider(double value, double max, Hsl Function(double) change) =>
        Slider(
          value: value.clamp(0, max),
          max: max,
          onChanged: (v) => setState(() {
            _hsl = change(v);
            _hex.text = hexOf(fromHsl(_hsl));
          }),
        );
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.title, style: Theme.of(context).textTheme.titleMedium),
          if (widget.allowNone)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => _pick(null),
                icon: const Icon(Icons.format_color_reset_outlined),
                label: Text(context.tr('None', '없음')),
              ),
            ),
          _dots(context.tr('Colors', '색상'), _swatches),
          _dots(context.tr('Goes with your logo', '어울리는 색'), {
            for (final h in Harmony.values) ...harmonyColors(base, h),
          }),
          for (final (i, p) in palettes.indexed)
            _dots('${context.tr('Palette', '팔레트')} ${i + 1}', [
              p.$1,
              p.$2,
              p.$3,
            ]),
          const SizedBox(height: 12),
          Text(context.tr('Hue · saturation · lightness', '색조 · 채도 · 밝기')),
          slider(_hsl.h, 359, (v) => (h: v, s: _hsl.s, l: _hsl.l)),
          slider(_hsl.s, 1, (v) => (h: _hsl.h, s: v, l: _hsl.l)),
          slider(_hsl.l, 1, (v) => (h: _hsl.h, s: _hsl.s, l: v)),
          Row(
            children: [
              Container(width: 48, height: 48, color: Color(color)),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _hex,
                  decoration: const InputDecoration(labelText: 'HEX'),
                  onChanged: (text) {
                    final digits = text.replaceAll('#', '').trim();
                    final value = int.tryParse(digits, radix: 16);
                    if (digits.length == 6 && value != null) {
                      setState(() => _hsl = toHsl(0xFF000000 | value));
                    }
                  },
                ),
              ),
              const SizedBox(width: 12),
              FilledButton(
                onPressed: () => _pick(color),
                child: Text(context.tr('Use', '적용')),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
