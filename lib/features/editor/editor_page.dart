import 'dart:async';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart' hide Align;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logomaker_core/logomaker_core.dart';
import 'package:sanglimsoft_design/sanglimsoft_design.dart';

import '../../core/tr.dart';
import '../../data/drafts.dart';
import '../../export/import.dart';
import '../../library/shapes_library.dart';
import '../../render/renderer.dart';
import 'canvas_view.dart';
import 'editor_controller.dart';
import 'export_sheet.dart';
import 'sheets.dart';

class EditorPage extends ConsumerStatefulWidget {
  const EditorPage({super.key, required this.draft, this.isNew = false});

  final Draft draft;
  final bool isNew;

  @override
  ConsumerState<EditorPage> createState() => _EditorPageState();
}

class _EditorPageState extends ConsumerState<EditorPage> {
  late final EditorController _c;
  late final AppLifecycleListener _lifecycle;
  late final LogoRenderer _renderer;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    final drafts = ref.read(draftsProvider.notifier);
    _renderer = ref.read(rendererProvider);
    _c = EditorController(
      widget.draft.document,
      onSave: (document) =>
          drafts.put(widget.draft.copyWith(document: document)),
      onSaveError: _saveFailed,
    );
    _lifecycle = AppLifecycleListener(onInactive: _flush);
    // A picture that cannot be decoded is left out; the logo stays editable.
    _renderer
        .prepare(widget.draft.document)
        .catchError((Object _) {})
        .whenComplete(() {
          if (!mounted) return;
          setState(() => _ready = true);
          // A logo opened from a template is kept even without edits.
          if (widget.isNew && widget.draft.document.objects.isNotEmpty) {
            unawaited(
              drafts.put(widget.draft).catchError((Object _) => _saveFailed()),
            );
          }
        });
  }

  void _saveFailed() {
    if (mounted) _say(context.tr('Could not save', '저장하지 못했습니다'));
  }

  void _flush() {
    unawaited(_c.flush().catchError((Object _) => _saveFailed()));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _c.dispose();
    super.dispose();
  }

  void _say(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _editText([TextObject? initial]) async {
    final dark =
        _c.document.background != null &&
        toHsl(_c.document.background!).l < 0.35;
    final result = await showPanel<TextObject>(
      context,
      TextSheet(
        fonts: _renderer.fonts,
        id: initial?.id ?? _c.newId(),
        initial: initial,
        defaultColor: dark ? 0xFFFFFFFF : 0xFF111111,
      ),
    );
    if (result == null || !mounted) return;
    final document = _c.document;
    if (initial == null) {
      _c.add(
        result.withStyle(
          result.style.copyWith(
            transform: Matrix2x3.translation(
              (document.width - result.width) / 2,
              (document.height - result.height) / 2,
            ),
          ),
        ),
      );
    } else {
      // Keep the middle of the text where it was.
      final m = initial.style.transform;
      final shift = Matrix2x3.translation(
        (initial.width - result.width) / 2,
        (initial.height - result.height) / 2,
      );
      _c.run(
        ReplaceObject(
          result.withStyle(result.style.copyWith(transform: m * shift)),
        ),
      );
    }
  }

  Future<void> _addShape() async {
    final icon = await showPanel<LibraryIcon>(context, const IconSheet());
    if (icon == null) return;
    final document = _c.document;
    _c.add(
      PathObject(
        id: _c.newId(),
        icon: icon.id,
        pathData: icon.path,
        width: 100,
        height: 100,
        style: Style(
          fill: 0xFF1F7A8C,
          transform:
              fitCenter(document, 100, 100) *
              Matrix2x3.scaling(0.6, 0.6, (x: 50, y: 50)),
        ),
      ),
    );
  }

  Future<void> _addImage() async {
    final error = context.tr(
      'Could not read this file. Use PNG, JPEG, WebP or a simple SVG.',
      '파일을 읽지 못했습니다. PNG, JPEG, WebP 또는 단순한 SVG를 사용하세요.',
    );
    final photos = await showPanel<bool>(
      context,
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: Text(context.tr('From photos', '사진에서')),
            onTap: () => Navigator.pop(context, true),
          ),
          ListTile(
            leading: const Icon(Icons.folder_open),
            title: Text(context.tr('From files (PNG, SVG)', '파일에서 (PNG, SVG)')),
            onTap: () => Navigator.pop(context, false),
          ),
        ],
      ),
    );
    if (photos == null) return;
    try {
      final file = await FilePicker.pickFile(
        type: photos ? FileType.image : FileType.custom,
        allowedExtensions: photos
            ? null
            : const ['png', 'jpg', 'jpeg', 'webp', 'svg'],
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (bytes.length > 20 << 20) throw const FormatException('too large');
      final LogoObject object;
      if (file.name.toLowerCase().endsWith('.svg')) {
        object = importSvg(
          utf8.decode(bytes, allowMalformed: true),
          _c.newId(),
          _c.document,
        );
      } else {
        object = await importImage(bytes, _c.newId(), _c.document);
      }
      await _renderer.prepare(
        _c.document.copyWith(objects: [..._c.document.objects, object]),
      );
      if (mounted) _c.add(object);
    } catch (_) {
      if (mounted) _say(error);
    }
  }

  List<int> get _usedColors {
    final colors = <int>{};
    void walk(LogoObject o) {
      if (o is GroupObject) {
        o.children.forEach(walk);
      } else if (o.style.fill != null) {
        colors.add(o.style.fill!);
      }
    }

    _c.document.objects.forEach(walk);
    return colors.toList();
  }

  Future<ColorChoice?> _color(String title, int? current, {bool none = true}) =>
      showPanel<ColorChoice>(
        context,
        ColorSheet(
          title: title,
          current: current,
          allowNone: none,
          used: _usedColors,
        ),
      );

  // One command, so a multi-selection is undone in one step.
  void _restyle(Style Function(Style) change) =>
      _c.run(ReplaceObjects([for (final o in _c.selected) restyle(o, change)]));

  Future<void> _fill() async {
    final first = _c.selected.firstOrNull;
    final choice = await _color(
      context.tr('Fill color', '채우기 색'),
      first?.style.fill,
    );
    if (choice == null) return;
    _restyle((s) => s.copyWith(fill: () => choice.color));
  }

  Future<void> _outline() async {
    final first = _c.selected.firstOrNull;
    final choice = await _color(
      context.tr('Outline color', '외곽선 색'),
      first?.style.outline?.color,
    );
    if (choice == null) return;
    final color = choice.color;
    _restyle(
      (s) => s.copyWith(
        outline: () =>
            color == null ? null : Outline(color, s.outline?.width ?? 3),
      ),
    );
  }

  Future<void> _adjust() =>
      showPanel<void>(context, _AdjustSheet(controller: _c, restyle: _restyle));

  Future<void> _canvasSettings() async {
    await showPanel<void>(
      context,
      ListenableBuilder(
        listenable: _c,
        builder: (context, _) => SingleChildScrollView(
          child: Column(
            children: [
              for (final (label, w, h) in const [
                ('1 : 1', 1000.0, 1000.0),
                ('4 : 3', 1200.0, 900.0),
                ('16 : 9', 1600.0, 900.0),
                ('3 : 1', 1500.0, 500.0),
                ('9 : 16', 900.0, 1600.0),
              ])
                ListTile(
                  title: Text(label),
                  trailing: _c.document.width == w && _c.document.height == h
                      ? const Icon(Icons.check)
                      : null,
                  onTap: () => _c.run(SetCanvas(width: w, height: h)),
                ),
              ListTile(
                leading: const Icon(Icons.format_color_fill),
                title: Text(context.tr('Background', '배경')),
                subtitle: Text(
                  _c.document.background == null
                      ? context.tr('Transparent', '투명')
                      : hexOf(_c.document.background!),
                ),
                onTap: () async {
                  final choice = await _color(
                    context.tr('Background', '배경'),
                    _c.document.background,
                  );
                  if (choice != null) {
                    _c.run(SetCanvas(background: () => choice.color));
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _describe(LogoObject o) => switch (o) {
    TextObject() => o.text,
    PathObject() => context.tr('Shape', '도형'),
    ImageObject() => context.tr('Image', '이미지'),
    GroupObject() => context.tr('Group', '묶음'),
  };

  /// Lists objects top first, to reach ones hidden behind others.
  Future<void> _layers(List<LogoObject> objects) async {
    final picked = await showPanel<String>(
      context,
      ListView(
        shrinkWrap: true,
        children: [
          for (final o in objects)
            ListTile(
              leading: Icon(switch (o) {
                TextObject() => Icons.title,
                PathObject() => Icons.category_outlined,
                ImageObject() => Icons.image_outlined,
                GroupObject() => Icons.folder_outlined,
              }),
              title: Text(
                _describe(o),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              selected: _c.selection.contains(o.id),
              onTap: () => Navigator.pop(context, o.id),
            ),
        ],
      ),
    );
    if (picked != null) _c.select(picked);
  }

  Widget _tool(IconData icon, String label, VoidCallback? onTap) => InkWell(
    onTap: onTap,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 64, minHeight: 56),
      child: Opacity(
        opacity: onTap == null ? 0.38 : 1,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon),
              Text(label, style: Theme.of(context).textTheme.labelSmall),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _bar(List<Widget> children) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(horizontal: 4),
    child: Row(children: children),
  );

  Widget _selectionBar() {
    final ids = _c.selection;
    final single = _c.single;
    final any = ids.isNotEmpty;
    void align(Align a) =>
        _c.run(AlignObjects(ids, a, toCanvas: ids.length == 1));
    return _bar([
      if (single is TextObject)
        _tool(
          Icons.edit_outlined,
          context.tr('Edit', '편집'),
          () => _editText(single),
        ),
      _tool(
        Icons.format_color_fill,
        context.tr('Fill', '색'),
        any ? _fill : null,
      ),
      _tool(
        Icons.border_color_outlined,
        context.tr('Outline', '외곽선'),
        any ? _outline : null,
      ),
      _tool(Icons.tune, context.tr('Adjust', '조절'), any ? _adjust : null),
      _tool(
        Icons.copy,
        context.tr('Duplicate', '복제'),
        any
            ? () {
                final before = {for (final o in _c.document.objects) o.id};
                _c.run(Duplicate(ids, (_) => _c.newId(), dx: 20, dy: 20));
                _c.selection = {
                  for (final o in _c.document.objects)
                    if (!before.contains(o.id)) o.id,
                };
                setState(() {});
              }
            : null,
      ),
      _tool(
        Icons.delete_outline,
        context.tr('Delete', '삭제'),
        any ? () => _c.run(Delete(ids)) : null,
      ),
      _tool(
        Icons.flip_to_front,
        context.tr('Forward', '앞으로'),
        single == null
            ? null
            : () => _c.run(Reorder(single.id, ZOrder.forward)),
      ),
      _tool(
        Icons.flip_to_back,
        context.tr('Backward', '뒤로'),
        single == null
            ? null
            : () => _c.run(Reorder(single.id, ZOrder.backward)),
      ),
      for (final (a, icon, en, ko) in const [
        (Align.left, Icons.align_horizontal_left, 'Left', '왼쪽'),
        (Align.center, Icons.align_horizontal_center, 'Center', '가로 중앙'),
        (Align.right, Icons.align_horizontal_right, 'Right', '오른쪽'),
        (Align.top, Icons.align_vertical_top, 'Top', '위'),
        (Align.middle, Icons.align_vertical_center, 'Middle', '세로 중앙'),
        (Align.bottom, Icons.align_vertical_bottom, 'Bottom', '아래'),
      ])
        _tool(icon, context.tr(en, ko), any ? () => align(a) : null),
      _tool(
        Icons.horizontal_distribute,
        context.tr('Space across', '가로 분배'),
        ids.length < 3 ? null : () => _c.run(Distribute(ids)),
      ),
      _tool(
        Icons.vertical_distribute,
        context.tr('Space down', '세로 분배'),
        ids.length < 3 ? null : () => _c.run(Distribute(ids, vertical: true)),
      ),
      _tool(
        Icons.link,
        context.tr('Group', '묶기'),
        ids.length < 2
            ? null
            : () {
                final id = _c.newId();
                _c.run(Group(ids, id));
                _c.selection = {id};
                setState(() {});
              },
      ),
      _tool(
        Icons.link_off,
        context.tr('Ungroup', '풀기'),
        single is GroupObject ? () => _c.run(Ungroup(single.id)) : null,
      ),
    ]);
  }

  void _export() => showPanel<void>(
    context,
    ExportSheet(document: _c.document, name: widget.draft.name),
  );

  /// The six ways to add to or look into the logo.
  Widget _tools() {
    Widget tile(
      IconData icon,
      String label,
      VoidCallback? onTap, {
      bool selected = false,
    }) => Opacity(
      opacity: onTap == null ? 0.38 : 1,
      child: SlTile(icon: icon, label: label, selected: selected, onTap: onTap),
    );
    return GridView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(SlGap.m, SlGap.s, SlGap.m, 0),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisExtent: 60 + MediaQuery.textScalerOf(context).scale(28),
        mainAxisSpacing: SlGap.s,
        crossAxisSpacing: SlGap.s,
      ),
      children: [
        tile(Icons.title, context.tr('Text', '글자'), _editText),
        tile(Icons.category_outlined, context.tr('Shapes', '도형'), _addShape),
        tile(Icons.image_outlined, context.tr('Image', '이미지'), _addImage),
        tile(Icons.aspect_ratio, context.tr('Canvas', '캔버스'), _canvasSettings),
        tile(
          Icons.layers_outlined,
          context.tr('Layers', '레이어'),
          _c.document.objects.isEmpty
              ? null
              : () => _layers(_c.document.objects.reversed.toList()),
        ),
        tile(
          _c.multiSelect ? Icons.check_box : Icons.check_box_outline_blank,
          context.tr('Multi-select', '여러 개'),
          _c.toggleMultiSelect,
          selected: _c.multiSelect,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _flush();
      },
      child: ListenableBuilder(
        listenable: _c,
        builder: (context, _) => Scaffold(
          appBar: AppBar(
            titleSpacing: 0,
            title: Text(widget.draft.name, overflow: TextOverflow.ellipsis),
            actions: [
              IconButton(
                tooltip: context.tr('Undo', '실행 취소'),
                onPressed: _c.canUndo ? _c.undo : null,
                icon: const Icon(Icons.undo),
              ),
              IconButton(
                tooltip: context.tr('Redo', '다시 실행'),
                onPressed: _c.canRedo ? _c.redo : null,
                icon: const Icon(Icons.redo),
              ),
            ],
          ),
          body: !_ready
              ? const Center(child: CircularProgressIndicator())
              : LayoutBuilder(
                  builder: (context, box) => Column(
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: SlGap.m,
                          ),
                          child: Material(
                            color: Theme.of(context)
                                .colorScheme
                                .surfaceContainer,
                            borderRadius: slCorners,
                            clipBehavior: Clip.antiAlias,
                            child: CanvasView(
                              controller: _c,
                              renderer: _renderer,
                              onPickOverlapping: _layers,
                            ),
                          ),
                        ),
                      ),
                      // Large text scrolls the tools instead of hiding the
                      // canvas.
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: box.maxHeight * 0.6,
                        ),
                        child: SingleChildScrollView(
                          child: Column(
                            children: [
                              if (_c.selection.isNotEmpty) _selectionBar(),
                              _tools(),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
          bottomNavigationBar: ActionDock(
            action: ActionDot(
              icon: Icons.ios_share,
              tooltip: context.tr('Export', '내보내기'),
              onPressed: _ready ? _export : null,
            ),
            title: context.tr('Export', '내보내기'),
            caption: 'PNG · SVG · PDF',
            onTap: _ready ? _export : null,
          ),
        ),
      ),
    );
  }
}

/// Opacity, outline width, angle and fine position.
class _AdjustSheet extends StatefulWidget {
  const _AdjustSheet({required this.controller, required this.restyle});

  final EditorController controller;
  final void Function(Style Function(Style)) restyle;

  @override
  State<_AdjustSheet> createState() => _AdjustSheetState();
}

class _AdjustSheetState extends State<_AdjustSheet> {
  late double _opacity =
      widget.controller.selected.firstOrNull?.style.opacity ?? 1;
  late double _width =
      widget.controller.selected.firstOrNull?.style.outline?.width ?? 3;

  void _nudge(double dx, double dy) {
    final c = widget.controller;
    c.run(MoveObjects(c.selection, dx, dy));
  }

  void _transform(double turn, double scale) {
    final c = widget.controller;
    final box = selectionBounds(c.document, c.selection);
    if (box == null) return;
    if (turn != 0) c.run(RotateObjects(c.selection, turn, box.center));
    if (scale != 1) {
      c.run(ScaleObjects(c.selection, scale, scale, box.center));
    }
  }

  void _flip(double sx, double sy) {
    final c = widget.controller;
    final box = selectionBounds(c.document, c.selection);
    if (box == null) return;
    c.run(ScaleObjects(c.selection, sx, sy, box.center));
  }

  @override
  Widget build(BuildContext context) {
    Widget button(IconData icon, String tooltip, VoidCallback onTap) =>
        IconButton.outlined(
          tooltip: tooltip,
          onPressed: onTap,
          icon: Icon(icon),
        );
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(context.tr('Opacity', '불투명도')),
          Slider(
            value: _opacity,
            onChanged: (v) => setState(() => _opacity = v),
            onChangeEnd: (v) => widget.restyle((s) => s.copyWith(opacity: v)),
          ),
          Text(context.tr('Outline width', '외곽선 두께')),
          Slider(
            value: _width.clamp(0.5, 40),
            min: 0.5,
            max: 40,
            onChanged: (v) => setState(() => _width = v),
            onChangeEnd: (v) => widget.restyle(
              (s) => s.outline == null
                  ? s.copyWith(outline: () => Outline(0xFF000000, v))
                  : s.copyWith(outline: () => Outline(s.outline!.color, v)),
            ),
          ),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              button(
                Icons.arrow_back,
                context.tr('Left', '왼쪽'),
                () => _nudge(-2, 0),
              ),
              button(
                Icons.arrow_upward,
                context.tr('Up', '위'),
                () => _nudge(0, -2),
              ),
              button(
                Icons.arrow_downward,
                context.tr('Down', '아래'),
                () => _nudge(0, 2),
              ),
              button(
                Icons.arrow_forward,
                context.tr('Right', '오른쪽'),
                () => _nudge(2, 0),
              ),
              button(
                Icons.rotate_left,
                context.tr('Turn left', '왼쪽 회전'),
                () => _transform(-0.2617993877991494, 1),
              ),
              button(
                Icons.rotate_right,
                context.tr('Turn right', '오른쪽 회전'),
                () => _transform(0.2617993877991494, 1),
              ),
              button(
                Icons.flip,
                context.tr('Flip left to right', '좌우 뒤집기'),
                () => _flip(-1, 1),
              ),
              button(
                Icons.swap_vert,
                context.tr('Flip top to bottom', '상하 뒤집기'),
                () => _flip(1, -1),
              ),
              button(
                Icons.zoom_out,
                context.tr('Smaller', '작게'),
                () => _transform(0, 0.9),
              ),
              button(
                Icons.zoom_in,
                context.tr('Larger', '크게'),
                () => _transform(0, 1.1),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
