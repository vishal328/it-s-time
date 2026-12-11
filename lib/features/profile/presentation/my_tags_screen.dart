// S31 · My tags (prototype `tags`): every category as a card (emoji, name, "🔒 Private · N tags",
// a count when you have some), then one category's tags with "N/10 selected". Private categories
// carry the note with a link to show or hide them on your profile. Changes save when you leave the
// category (Done or Back), offline too.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/vibra_typography.dart';
import '../../../core/ui/vibra_button.dart';
import '../../../core/ui/vibra_chips.dart';
import '../../../core/ui/vibra_icons.dart';
import '../../../core/ui/vibra_loader.dart';
import '../../../core/ui/vibra_sheet.dart';
import '../../../core/ui/vibra_sub_header.dart';
import '../../../core/ui/vibra_toast.dart';
import '../../tags/data/tag_catalog_repository.dart';
import '../data/me_controller.dart';
import '../../../core/ui/ui_state.dart';
import '../../../core/ui/icon_text.dart';

class MyTagsScreen extends ConsumerWidget {
  const MyTagsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final me = ref.watch(meProvider).value?.me;
    final catalog = ref.watch(tagCatalogProvider).value;
    final mine = (me?.tagIds ?? const <int>[]).toSet();
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            VibraSubHeader(
              title: context.t('profile.myTags'),
              onBack: () => context.pop(),
              trailing: Text(
                context.t('profile.selected', {'n': '${mine.length}'}),
                key: const Key('my-tags-count'),
                style: VibraType.label.copyWith(color: c.muted),
              ),
            ),
            if (me == null || catalog == null)
              const Expanded(child: Center(child: VibraLoader()))
            else
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.only(bottom: 40),
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                      child: Text(
                        context.t('profile.tagsIntro', {'max': '10'}),
                        style: VibraType.label.copyWith(color: c.muted, fontWeight: FontWeight.w500),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: GridView.count(
                        crossAxisCount: 2,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 1.45,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        children: [
                          for (final cat in catalog.categories)
                            _CategoryBox(cat: cat, count: cat.tags.where((t) => mine.contains(t.id)).length),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CategoryBox extends StatelessWidget {
  const _CategoryBox({required this.cat, required this.count});
  final CatalogCategory cat;
  final int count;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return GestureDetector(
      key: Key('cat-${cat.key}'),
      onTap: () => context.push('/profile/tags/${cat.key}'),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: count > 0 ? c.softBorder : Colors.transparent, width: 2),
          boxShadow: [BoxShadow(color: c.shadow, blurRadius: 14, offset: const Offset(0, 2))],
        ),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(cat.emoji, style: VibraType.titleMedium),
                const SizedBox(height: 6),
                Text(
                  cat.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: VibraType.label.copyWith(color: c.ink, fontWeight: FontWeight.w800, height: 1.2),
                ),
                const Spacer(),
                if (cat.isPrivate)
                  IconText(
                    VIcons.lock,
                    context.t('profile.privateCount', {'n': '${cat.tags.length}'}),
                    style: VibraType.caption.copyWith(color: c.muted),
                  )
                else
                  Text(context.t('profile.tagCount', {'n': '${cat.tags.length}'}), style: VibraType.caption.copyWith(color: c.muted)),
              ],
            ),
            if (count > 0)
              Positioned(
                top: 0,
                right: 0,
                child: Container(
                  constraints: const BoxConstraints(minWidth: 22),
                  height: 22,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: c.primary, borderRadius: BorderRadius.circular(9)),
                  child: Text(
                    '$count',
                    style: VibraType.micro.copyWith(color: c.onPrimary, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class CategoryTagsScreen extends ConsumerStatefulWidget {
  const CategoryTagsScreen({super.key, required this.categoryKey});
  final String categoryKey;

  @override
  ConsumerState<CategoryTagsScreen> createState() => _CategoryTagsScreenState();
}

class _CategoryTagsScreenState extends ConsumerState<CategoryTagsScreen> with UiStateMixin {
  Set<int>? _picked;
  Set<int> _start = {};

  Future<void> _leave() async {
    final picked = _picked;
    final me = ref.read(meProvider).value?.me;
    final cat = ref.read(tagCatalogProvider).value?.categories.where((x) => x.key == widget.categoryKey).firstOrNull;
    if (picked != null && me != null && cat != null && (picked.length != _start.length || !picked.containsAll(_start))) {
      final others = me.tagIds.where((id) => !cat.tags.any((t) => t.id == id));
      await ref.read(meProvider.notifier).setTags([...others, ...picked]..sort());
    }
    if (mounted) context.pop();
  }

  void _toggle(CatalogCategory cat, int id) {
    final p = _picked!;
    if (p.contains(id)) {
      ui.update(() => p.remove(id));
    } else if (p.length >= cat.maxPerUser) {
      VibraToast.show(context, context.t('onboarding.tags.max', {'max': '${cat.maxPerUser}'}));
    } else {
      ui.update(() => p.add(id));
    }
  }

  Future<void> _visibility(CatalogCategory cat) => showVibraSheet<void>(
    context,
    title: context.t('profile.visibility.title'),
    builder: (_) => _VisibilitySwitch(cat: cat),
  );

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final me = ref.watch(meProvider).value?.me;
    final cat = ref.watch(tagCatalogProvider).value?.categories.where((x) => x.key == widget.categoryKey).firstOrNull;
    if (me != null && cat != null && _picked == null) {
      _picked = me.tagIds.where((id) => cat.tags.any((t) => t.id == id)).toSet();
      _start = {..._picked!};
    }
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        backgroundColor: c.bg,
        body: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              VibraSubHeader(
                title: cat == null ? '' : '${cat.emoji} ${cat.name}',
                onBack: _leave,
                actionLabel: context.t('profile.done'),
                onAction: _leave,
              ),
              if (cat == null || _picked == null)
                const Expanded(child: Center(child: VibraLoader()))
              else
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.only(bottom: 40),
                    children: [
                      if (cat.isPrivate)
                        Container(
                          key: const Key('private-note'),
                          margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(color: c.privateNoteBg, borderRadius: BorderRadius.circular(16)),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              VIcon(VIcons.lock, size: 18, color: c.privateNoteText),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Wrap(
                                  children: [
                                    Text(context.t('profile.privateNote'), style: VibraType.bodySmall.copyWith(color: c.privateNoteText)),
                                    GestureDetector(
                                      key: const Key('visibility-link'),
                                      onTap: () => _visibility(cat),
                                      child: Text(
                                        context.t('profile.visibilityLink'),
                                        style: VibraType.bodySmall.copyWith(color: c.primary, fontWeight: FontWeight.w800),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.t('onboarding.tags.selected', {'n': '${_picked!.length}', 'max': '${cat.maxPerUser}'}),
                              style: VibraType.bodySmall.copyWith(color: c.muted, fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final t in cat.tags)
                                  VibraTagChip(
                                    key: Key('tag-${t.id}'),
                                    label: t.label,
                                    selected: _picked!.contains(t.id),
                                    onTap: () => _toggle(cat, t.id),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Show Identity on profile": the private category's visibility (S-02's Privacy screen will list all).
class _VisibilitySwitch extends ConsumerWidget {
  const _VisibilitySwitch({required this.cat});
  final CatalogCategory cat;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final on = ref.watch(meProvider).value?.me.privateTagsVisible[cat.key] ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: c.privateNoteBg, borderRadius: BorderRadius.circular(11)),
              alignment: Alignment.center,
              child: Text(cat.emoji, style: VibraType.headline),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(context.t('profile.visibility.show', {'name': cat.name}), style: VibraType.bodyStrong.copyWith(color: c.ink)),
            ),
            Switch.adaptive(
              key: const Key('visibility-switch'),
              value: on,
              activeTrackColor: c.primary,
              onChanged: (v) => ref.read(meProvider.notifier).setVisibility(cat.key, v),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(context.t('profile.visibility.body'), style: VibraType.caption.copyWith(color: c.muted)),
        const SizedBox(height: 16),
        VibraButton(label: context.t('profile.done'), variant: VibraButtonVariant.gradient, onPressed: () => Navigator.of(context).pop()),
      ],
    );
  }
}
