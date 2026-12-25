import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:logomaker/data/drafts.dart';

class DiskBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) =>
      SynchronousFuture(ByteData.sublistView(File(key).readAsBytesSync()));
}

class MemoryDraftStore implements DraftStore {
  final Map<String, Draft> drafts = {};

  @override
  Future<List<Draft>> load() async => drafts.values.toList();

  @override
  Future<void> save(Draft draft) async => drafts[draft.id] = draft;

  @override
  Future<void> delete(String id) async => drafts.remove(id);
}
