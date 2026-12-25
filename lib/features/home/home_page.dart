import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logomaker_core/logomaker_core.dart';
import 'package:sanglimsoft_design/sanglimsoft_design.dart';

import '../../core/app_info.dart';
import '../../core/tr.dart';
import '../../data/drafts.dart';
import '../../library/templates.dart';
import '../../render/renderer.dart';
import '../editor/editor_page.dart';
import '../settings/settings_page.dart';
import '../thumbnail.dart';

SliverGridDelegate _grid(BuildContext context) =>
    const SliverGridDelegateWithMaxCrossAxisExtent(
      maxCrossAxisExtent: 200,
      mainAxisSpacing: SlGap.s,
      crossAxisSpacing: SlGap.s,
      childAspectRatio: 0.78,
    );

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final latest = ref.watch(draftsProvider).value?.firstOrNull;
    void blank() => openEditor(
      context,
      ref,
      LogoDocument(width: 1000, height: 1000),
      context.tr('Untitled logo', '새 로고'),
    );
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(context.tr(AppInfo.nameEn, AppInfo.nameKo)),
          actions: [
            IconButton(
              tooltip: context.tr('Settings', '설정'),
              icon: const Icon(Icons.settings_outlined),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const SettingsPage()),
              ),
            ),
          ],
          bottom: TabBar(
            tabs: [
              Tab(text: context.tr('Templates', '템플릿')),
              Tab(text: context.tr('My logos', '내 로고')),
            ],
          ),
        ),
        body: const TabBarView(children: [_Templates(), _MyLogos()]),
        bottomNavigationBar: ActionDock(
          action: ActionDot(
            icon: Icons.add,
            tooltip: context.tr('New logo', '새로 만들기'),
            onPressed: blank,
          ),
          title: context.tr('Blank canvas', '빈 캔버스'),
          onTap: blank,
          trailing: latest == null
              ? null
              : IconButton(
                  tooltip: context.tr(
                    'Continue ${latest.name}',
                    '${latest.name} 이어 하기',
                  ),
                  icon: const Icon(Icons.history),
                  onPressed: () => openEditor(
                    context,
                    ref,
                    latest.document,
                    latest.name,
                    draft: latest,
                  ),
                ),
        ),
      ),
    );
  }
}

/// Opens a new logo; it is saved as soon as it has been edited.
Future<void> openEditor(
  BuildContext context,
  WidgetRef ref,
  LogoDocument document,
  String name, {
  Draft? draft,
}) {
  final target =
      draft ??
      Draft(
        id: newDraftId(),
        name: name,
        updated: DateTime.now(),
        document: document,
      );
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => EditorPage(draft: target, isNew: draft == null),
    ),
  );
}

class _Templates extends ConsumerStatefulWidget {
  const _Templates();

  @override
  ConsumerState<_Templates> createState() => _TemplatesState();
}

class _TemplatesState extends ConsumerState<_Templates>
    with AutomaticKeepAliveClientMixin {
  String _query = '';
  String? _category;

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final renderer = ref.watch(rendererProvider);
    final language = context.isKorean ? 'ko' : 'en';
    final found = findTemplates(_query, category: _category);
    Future<LogoDocument> make(TemplateSpec spec) async {
      await renderer.fonts.ensure(spec.familiesFor(language));
      return spec.build(renderer.fonts, language);
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: TextField(
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              isDense: true,
              prefixIcon: const Icon(Icons.search),
              hintText: context.tr('Search templates', '템플릿 검색'),
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              for (final entry in <(String?, String)>[
                (null, context.tr('All', '전체')),
                for (final c in templateCategories.entries)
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
          child: found.isEmpty
              ? Center(child: Text(context.tr('No results', '결과 없음')))
              : GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  gridDelegate: _grid(context),
                  itemCount: found.length,
                  itemBuilder: (context, i) {
                    final spec = found[i];
                    final name = spec.listing.nameFor(language);
                    return _Tile(
                      key: ValueKey('${spec.id}-$language'),
                      label: name,
                      onTap: () async {
                        final document = await make(spec);
                        if (!context.mounted) return;
                        await openEditor(context, ref, document, name);
                      },
                      child: LogoThumbnail(
                        renderer: renderer,
                        source: '${spec.id}-$language',
                        build: () => make(spec),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    super.key,
    required this.label,
    required this.child,
    required this.onTap,
    this.menu,
  });

  final String label;
  final Widget child;
  final VoidCallback onTap;
  final Widget? menu;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainer,
      borderRadius: slCorners,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: child),
            SizedBox(
              height: 16 + MediaQuery.textScalerOf(context).scale(32),
              child: Row(
                children: [
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium,
                    ),
                  ),
                  ?menu,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MyLogos extends ConsumerWidget {
  const _MyLogos();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final renderer = ref.watch(rendererProvider);
    return ref
        .watch(draftsProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: Text(context.tr('Could not load logos', '로고를 불러오지 못했습니다')),
          ),
          data: (drafts) => drafts.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(
                      context.tr(
                        'Logos you edit are saved here automatically.',
                        '편집한 로고는 여기에 자동으로 저장됩니다.',
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.all(SlGap.m),
                  gridDelegate: _grid(context),
                  itemCount: drafts.length,
                  itemBuilder: (context, i) {
                    final draft = drafts[i];
                    return _Tile(
                      key: ValueKey(draft.id),
                      label: draft.name,
                      onTap: () => openEditor(
                        context,
                        ref,
                        draft.document,
                        draft.name,
                        draft: draft,
                      ),
                      menu: _DraftMenu(draft),
                      child: LogoThumbnail(
                        renderer: renderer,
                        source: draft.document,
                        build: () async => draft.document,
                      ),
                    );
                  },
                ),
        );
  }
}

class _DraftMenu extends ConsumerWidget {
  const _DraftMenu(this.draft);

  final Draft draft;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final drafts = ref.read(draftsProvider.notifier);
    return PopupMenuButton<String>(
      onSelected: (action) async {
        switch (action) {
          case 'rename':
            final name = await showDialog<String>(
              context: context,
              builder: (_) => _NameDialog(draft.name),
            );
            if (name != null && name.trim().isNotEmpty) {
              await drafts.put(draft.copyWith(name: name.trim()));
            }
          case 'copy':
            await drafts.put(draft.copyWith(id: newDraftId()));
          case 'delete':
            final yes = await showDialog<bool>(
              context: context,
              builder: (dialog) => AlertDialog(
                title: Text(context.tr('Delete this logo?', '이 로고를 삭제할까요?')),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialog, false),
                    child: Text(context.tr('Cancel', '취소')),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(dialog, true),
                    child: Text(context.tr('Delete', '삭제')),
                  ),
                ],
              ),
            );
            if (yes ?? false) await drafts.remove(draft.id);
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem(
          value: 'rename',
          child: Text(context.tr('Rename', '이름 변경')),
        ),
        PopupMenuItem(
          value: 'copy',
          child: Text(context.tr('Duplicate', '복제')),
        ),
        PopupMenuItem(value: 'delete', child: Text(context.tr('Delete', '삭제'))),
      ],
    );
  }
}

class _NameDialog extends StatefulWidget {
  const _NameDialog(this.name);

  final String name;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _controller = TextEditingController(text: widget.name);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.tr('Rename', '이름 변경')),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 60,
        onSubmitted: (v) => Navigator.pop(context, v),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.tr('Cancel', '취소')),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: Text(context.tr('Save', '저장')),
        ),
      ],
    );
  }
}
