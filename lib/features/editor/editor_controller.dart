import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:logomaker_core/logomaker_core.dart';

/// Replaces the top-level object with the same id.
class ReplaceObject extends LogoCommand {
  const ReplaceObject(this.object);

  final LogoObject object;

  @override
  LogoDocument apply(LogoDocument document) => document.copyWith(
    objects: [for (final o in document.objects) o.id == object.id ? object : o],
  );
}

/// Replaces several top-level objects at once.
class ReplaceObjects extends LogoCommand {
  const ReplaceObjects(this.objects);

  final List<LogoObject> objects;

  @override
  LogoDocument apply(LogoDocument document) {
    if (objects.isEmpty) return document;
    final byId = {for (final o in objects) o.id: o};
    return document.copyWith(
      objects: [for (final o in document.objects) byId[o.id] ?? o],
    );
  }
}

/// Changes the canvas itself.
class SetCanvas extends LogoCommand {
  const SetCanvas({this.width, this.height, this.background});

  final double? width;
  final double? height;
  final int? Function()? background;

  @override
  LogoDocument apply(LogoDocument document) =>
      document.copyWith(width: width, height: height, background: background);
}

/// Applies [change] to every drawable leaf, so groups can be recolored.
LogoObject restyle(LogoObject object, Style Function(Style) change) =>
    object is GroupObject
    ? GroupObject(
        id: object.id,
        style: object.style,
        children: [for (final c in object.children) restyle(c, change)],
      )
    : object.withStyle(change(object.style));

/// The editing session: history, selection, gesture preview and autosave.
class EditorController extends ChangeNotifier {
  EditorController(
    LogoDocument document, {
    required this.onSave,
    this.onSaveError,
  }) : _history = LogoHistory(document);

  final LogoHistory _history;
  final Future<void> Function(LogoDocument) onSave;

  /// Called when an automatic save fails.
  final VoidCallback? onSaveError;
  Set<String> selection = {};
  bool multiSelect = false;
  LogoDocument? _preview;

  /// Ticks while a gesture is previewed; listeners of this session are only
  /// told about recorded changes and the selection.
  final ValueNotifier<int> previewing = ValueNotifier(0);
  Timer? _timer;
  bool _dirty = false;
  int _counter = 0;

  LogoDocument get document => _preview ?? _history.document;
  bool get canUndo => _history.canUndo;
  bool get canRedo => _history.canRedo;

  List<LogoObject> get selected => pickObjects(document, selection);
  LogoObject? get single => selection.length == 1 ? selected.firstOrNull : null;

  String newId() {
    final used = <String>{};
    void walk(LogoObject o) {
      used.add(o.id);
      if (o is GroupObject) o.children.forEach(walk);
    }

    document.objects.forEach(walk);
    String id;
    do {
      id = 'o${_counter++}';
    } while (used.contains(id));
    return id;
  }

  void run(LogoCommand command) {
    _preview = null;
    final before = _history.document;
    _history.apply(command);
    if (!identical(before, _history.document)) _changed();
    _prune();
    notifyListeners();
  }

  void add(LogoObject object) {
    selection = {object.id};
    run(AddObject(object));
  }

  /// Shows the result of [command] without recording it.
  void preview(LogoCommand command) {
    _preview = command.apply(_history.document);
    previewing.value++;
  }

  void cancelPreview() {
    _preview = null;
    previewing.value++;
  }

  void undo() {
    _history.undo();
    _changed();
    _prune();
    notifyListeners();
  }

  void redo() {
    _history.redo();
    _changed();
    _prune();
    notifyListeners();
  }

  void select(String? id) {
    if (id == null) {
      if (!multiSelect) selection = {};
    } else if (multiSelect) {
      selection = selection.contains(id)
          ? ({...selection}..remove(id))
          : {...selection, id};
    } else {
      selection = {id};
    }
    notifyListeners();
  }

  void toggleMultiSelect() {
    multiSelect = !multiSelect;
    if (!multiSelect && selection.length > 1) selection = {selection.last};
    notifyListeners();
  }

  void _prune() {
    final ids = {for (final o in _history.document.objects) o.id};
    selection = selection.intersection(ids);
  }

  void _changed() {
    _dirty = true;
    _timer?.cancel();
    _timer = Timer(
      const Duration(milliseconds: 600),
      () => unawaited(flush().catchError((Object _) => onSaveError?.call())),
    );
  }

  /// Saves now if anything changed.
  Future<void> flush() async {
    _timer?.cancel();
    if (!_dirty) return;
    _dirty = false;
    try {
      await onSave(_history.document);
    } catch (_) {
      _dirty = true;
      rethrow;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    previewing.dispose();
    super.dispose();
  }
}
