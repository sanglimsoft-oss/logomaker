import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logomaker_core/logomaker_core.dart';
import 'package:path_provider/path_provider.dart';

class Draft {
  Draft({
    required this.id,
    required this.name,
    required this.updated,
    required this.document,
  });

  factory Draft.decode(String text) {
    final map = jsonDecode(text) as Map<String, Object?>;
    return Draft(
      id: map['id']! as String,
      name: map['name']! as String,
      updated: DateTime.parse(map['updated']! as String),
      document: LogoDocument.fromJson(map['logo']),
    );
  }

  final String id;
  final String name;
  final DateTime updated;
  final LogoDocument document;

  String encode() => jsonEncode({
    'id': id,
    'name': name,
    'updated': updated.toIso8601String(),
    'logo': document.toJson(),
  });

  Draft copyWith({String? id, String? name, LogoDocument? document}) => Draft(
    id: id ?? this.id,
    name: name ?? this.name,
    updated: DateTime.now(),
    document: document ?? this.document,
  );
}

abstract class DraftStore {
  Future<List<Draft>> load();
  Future<void> save(Draft draft);
  Future<void> delete(String id);
}

/// One JSON file per logo in the app's private folder.
class FileDraftStore implements DraftStore {
  FileDraftStore([this._directory]);

  Directory? _directory;
  Future<void> _queue = Future.value();

  Future<Directory> _dir() async {
    final dir = _directory ??= Directory(
      '${(await getApplicationDocumentsDirectory()).path}/logos',
    );
    await dir.create(recursive: true);
    return dir;
  }

  @override
  Future<List<Draft>> load() async {
    await _queue;
    return _readDrafts((await _dir()).path);
  }

  // Writes run one after another so an older save cannot overwrite a newer one.
  Future<void> _enqueue(Future<void> Function() job) {
    final next = _queue.then((_) => job());
    _queue = next.catchError((Object _) {});
    return next;
  }

  @override
  Future<void> save(Draft draft) => _enqueue(() async {
    final path = '${(await _dir()).path}/${draft.id}.json';
    final temp = File('$path.tmp');
    // Embedded pictures make the text large; encode those off the UI thread.
    final text = _hasImage(draft.document.objects)
        ? await compute(_encode, draft)
        : draft.encode();
    await temp.writeAsString(text, flush: true);
    await temp.rename(path);
  });

  @override
  Future<void> delete(String id) => _enqueue(() async {
    final file = File('${(await _dir()).path}/$id.json');
    if (await file.exists()) await file.delete();
  });
}

// Embedded pictures make the files large; read them all off the UI thread.
// Top level, so that the isolate captures nothing but the path.
Future<List<Draft>> _readDrafts(String path) => Isolate.run(() {
  final drafts = <Draft>[];
  for (final file in Directory(path).listSync()) {
    if (file is! File || !file.path.endsWith('.json')) continue;
    try {
      drafts.add(Draft.decode(file.readAsStringSync()));
    } catch (_) {
      // A damaged file must not hide the other logos.
    }
  }
  drafts.sort((a, b) => b.updated.compareTo(a.updated));
  return drafts;
});

String _encode(Draft draft) => draft.encode();

bool _hasImage(Iterable<LogoObject> objects) => objects.any(
  (o) => o is ImageObject || (o is GroupObject && _hasImage(o.children)),
);

final draftStoreProvider = Provider<DraftStore>((ref) => FileDraftStore());

class DraftsController extends AsyncNotifier<List<Draft>> {
  DraftStore get _store => ref.read(draftStoreProvider);

  @override
  Future<List<Draft>> build() => _store.load();

  // A save from the editor can start before the list was ever loaded; the
  // late load result must not replace the newer state.
  Future<void> _loaded() async {
    if (!state.isLoading) return;
    try {
      await future;
    } catch (_) {
      // The list is shown as failed; the save itself still counts.
    }
  }

  Future<void> put(Draft draft) async {
    await _store.save(draft);
    await _loaded();
    state = AsyncData([
      draft,
      for (final d in state.value ?? const <Draft>[])
        if (d.id != draft.id) d,
    ]);
  }

  Future<void> remove(String id) async {
    await _store.delete(id);
    await _loaded();
    state = AsyncData([
      for (final d in state.value ?? const <Draft>[])
        if (d.id != id) d,
    ]);
  }
}

final draftsProvider = AsyncNotifierProvider<DraftsController, List<Draft>>(
  DraftsController.new,
);

String newDraftId() => 'logo${DateTime.now().microsecondsSinceEpoch}';
