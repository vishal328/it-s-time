// S04 · Show your vibe: the admin's onboarding categories as chips (with a count), the category's tags
// as tag chips, "n/max selected", and "Continue · N tags" (disabled until the minimum). Skip appears
// only when no minimum is set.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/generated/vibra_api.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/vibra_typography.dart';
import '../../../core/ui/vibra_button.dart';
import '../../../core/ui/vibra_chips.dart';
import '../../../core/ui/vibra_loader.dart';
import '../../../core/ui/vibra_toast.dart';
import '../../tags/data/tag_catalog_repository.dart';
import '../data/onboarding_controller.dart';
import 'onboarding_shell.dart';
import '../../../core/ui/ui_state.dart';
import '../../../core/ui/vibra_icons.dart';

class TagsStepScreen extends ConsumerStatefulWidget {
  const TagsStepScreen({super.key, required this.state});
  final OnboardingState state;

  @override
  ConsumerState<TagsStepScreen> createState() => _TagsStepScreenState();
}

class _TagsStepScreenState extends ConsumerState<TagsStepScreen> with UiStateMixin {
  Set<int>? _picked;
  String? _category;
  bool _busy = false;

  void _toggle(CatalogCategory cat, CatalogTag tag) {
    final picked = _picked!;
    if (picked.contains(tag.id)) {
      ui.update(() => picked.remove(tag.id));
      return;
    }
    final inCat = cat.tags.where((t) => picked.contains(t.id)).length;
    if (inCat >= cat.maxPerUser) {
      VibraToast.show(context, context.t('onboarding.tags.max', {'max': '${cat.maxPerUser}'}));
      return;
    }
    ui.update(() => picked.add(tag.id));
  }

  Future<void> _save() async {
    ui.update(() => _busy = true);
    try {
      await ref.read(onboardingProvider.notifier).saveTags(_picked!.toList()..sort());
      if (mounted) context.go('/onboarding/vibe');
    } catch (e) {
      if (!mounted) return;
      VibraToast.show(context, context.t(onboardingErrorKey(e), {'min': '${widget.state.settings.minTags}'}));
      ui.update(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final catalog = ref.watch(tagCatalogProvider);
    final cats = catalog.value?.onboarding ?? const <CatalogCategory>[];
    if (cats.isNotEmpty && _picked == null) {
      final onboardingIds = {for (final cat in cats) ...cat.tags.map((t) => t.id)};
      _picked = widget.state.tagIds.where(onboardingIds.contains).toSet();
    }
    final current = cats.where((x) => x.key == _category).firstOrNull ?? cats.firstOrNull;
    final picked = _picked ?? const <int>{};
    final minTags = widget.state.settings.minTags;
    final count = picked.length;

    return OnboardingShell(
      step: 3,
      onBack: () => context.go('/onboarding/avatar'),
      footer: [
        VibraButton(
          key: const Key('ob-tags-continue'),
          label: context.t('onboarding.tags.continue', {'n': '$count'}),
          variant: VibraButtonVariant.gradient,
          loading: _busy,
          onPressed: _picked == null || count < minTags ? null : _save,
        ),
        if (minTags == 0)
          VibraButton(
            key: const Key('ob-tags-skip'),
            label: context.t('onboarding.tags.skip'),
            variant: VibraButtonVariant.white,
            onPressed: _picked == null || _busy ? null : _save,
          ),
      ],
      children: [
        OnboardingTitle(context.t('onboarding.tags.title'), context.t('onboarding.tags.body'), icon: VIcons.tag),
        if (catalog.isLoading && cats.isEmpty)
          const Padding(padding: EdgeInsets.only(top: 40), child: Center(child: VibraLoader()))
        else if (cats.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 24),
            child: VibraButton(
              label: context.t('common.retry'),
              variant: VibraButtonVariant.ghost,
              onPressed: () => ref.invalidate(tagCatalogProvider),
            ),
          )
        else ...[
          // .chips with margin 16 -20 14 and padding 2 20: edge to edge (OverflowBox spans the 20 px sides).
          Padding(
              padding: const EdgeInsets.only(top: 16, bottom: 14),
              child: SizedBox(
                height: 40,
                child: OverflowBox(
                  maxWidth: MediaQuery.sizeOf(context).width,
                  child: VibraChipRow(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
                    children: [
                      for (final cat in cats)
                        VibraChip(
                          key: Key('ob-cat-${cat.key}'),
                          label: '${cat.emoji} ${cat.shortName}',
                          selected: cat.key == current?.key,
                          count: _countIn(cat, picked),
                          onTap: () => ui.update(() => _category = cat.key),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          if (current != null) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                context.t('onboarding.tags.selected', {
                  'n': '${current.tags.where((t) => picked.contains(t.id)).length}',
                  'max': '${current.maxPerUser}',
                }),
                style: VibraType.bodySmall.copyWith(color: c.muted, fontWeight: FontWeight.w700),
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final tag in current.tags)
                  VibraTagChip(
                    key: Key('ob-tag-${tag.id}'),
                    label: tag.label,
                    selected: picked.contains(tag.id),
                    onTap: () => _toggle(current, tag),
                  ),
              ],
            ),
          ],
        ],
      ],
    );
  }
}

/// Picked tags in [cat], or null to show no badge.
int? _countIn(CatalogCategory cat, Set<int> picked) {
  final n = cat.tags.where((t) => picked.contains(t.id)).length;
  return n > 0 ? n : null;
}
