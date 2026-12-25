import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logomaker_core/logomaker_core.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/tr.dart';
import '../../export/export.dart';
import '../../render/renderer.dart';

enum ExportFormat {
  png('png', 'image/png'),
  svg('svg', 'image/svg+xml'),
  pdf('pdf', 'application/pdf');

  const ExportFormat(this.extension, this.mime);

  final String extension;
  final String mime;
}

/// Hands a finished file to the system.
abstract class FileSink {
  /// Returns false when the user cancels.
  Future<bool> save(String name, Uint8List bytes, String mime);

  Future<void> share(String name, Uint8List bytes, String mime, Rect? origin);
}

class SystemFileSink implements FileSink {
  @override
  Future<bool> save(String name, Uint8List bytes, String mime) async =>
      await FilePicker.saveFile(fileName: name, bytes: bytes, mimeType: mime) !=
      null;

  @override
  Future<void> share(
    String name,
    Uint8List bytes,
    String mime,
    Rect? origin,
  ) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(bytes, mimeType: mime, name: name)],
        fileNameOverrides: [name],
        sharePositionOrigin: origin,
      ),
    );
  }
}

final fileSinkProvider = Provider<FileSink>((ref) => SystemFileSink());

String safeFileName(String name) {
  final clean = name.replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), ' ').trim();
  return clean.isEmpty ? 'logo' : clean;
}

class ExportSheet extends ConsumerStatefulWidget {
  const ExportSheet({super.key, required this.document, required this.name});

  final LogoDocument document;
  final String name;

  @override
  ConsumerState<ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends ConsumerState<ExportSheet> {
  ExportFormat _format = ExportFormat.png;
  int _size = 1024;
  bool _busy = false;
  String? _message;

  Future<void> _run(bool share) async {
    final renderer = ref.read(rendererProvider);
    final sink = ref.read(fileSinkProvider);
    final box = context.findRenderObject() as RenderBox?;
    final origin = box == null
        ? null
        : box.localToGlobal(Offset.zero) & box.size;
    final saved = context.tr('Saved', '저장했습니다');
    final failed = context.tr('Export failed', '내보내지 못했습니다');
    setState(() {
      _busy = true;
      _message = null;
    });
    String? message;
    try {
      final bytes = switch (_format) {
        ExportFormat.png => await exportPng(renderer, widget.document, _size),
        ExportFormat.svg => utf8.encode(
          await exportSvgText(renderer, widget.document),
        ),
        ExportFormat.pdf => await exportPdf(renderer, widget.document),
      };
      final name = '${safeFileName(widget.name)}.${_format.extension}';
      if (share) {
        await sink.share(name, bytes, _format.mime, origin);
      } else if (await sink.save(name, bytes, _format.mime)) {
        message = saved;
      }
    } catch (_) {
      message = failed;
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _message = message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final (width, height) = pngSize(widget.document, _size);
    final small = Theme.of(context).textTheme.bodySmall;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.tr('Export', '내보내기'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          SegmentedButton<ExportFormat>(
            segments: [
              for (final f in ExportFormat.values)
                ButtonSegment(value: f, label: Text(f.name.toUpperCase())),
            ],
            selected: {_format},
            onSelectionChanged: (v) => setState(() => _format = v.first),
          ),
          if (_format == ExportFormat.png) ...[
            const SizedBox(height: 12),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 1024, label: Text('1024')),
                ButtonSegment(value: 2048, label: Text('2048')),
                ButtonSegment(value: 4096, label: Text('4096')),
              ],
              selected: {_size},
              onSelectionChanged: (v) => setState(() => _size = v.first),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('$width × $height px', style: small),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            widget.document.background == null
                ? context.tr(
                    'Transparent background · no watermark',
                    '투명 배경 · 워터마크 없음',
                  )
                : context.tr(
                    'With background color · no watermark',
                    '배경색 포함 · 워터마크 없음',
                  ),
            style: small,
          ),
          const SizedBox(height: 8),
          Text(
            context.tr(
              'Check yourself that your logo is not similar to someone '
                  'else\'s trademark. This app does not guarantee that it can '
                  'be registered as a trademark.',
              '만든 로고가 다른 상표와 비슷하지 않은지는 사용자가 확인해야 합니다. '
                  '이 앱은 상표 등록 가능성을 보장하지 않습니다.',
            ),
            style: small,
          ),
          const SizedBox(height: 16),
          if (_busy)
            const Center(child: CircularProgressIndicator())
          else ...[
            FilledButton.icon(
              onPressed: () => _run(false),
              icon: const Icon(Icons.save_alt),
              label: Text(context.tr('Save file', '파일로 저장')),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => _run(true),
              icon: const Icon(Icons.ios_share),
              label: Text(context.tr('Share', '공유')),
            ),
          ],
          if (_message != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_message!, textAlign: TextAlign.center),
            ),
        ],
      ),
    );
  }
}
