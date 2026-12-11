// S04 · Show your vibe: every onboarding category (the admin's order) as its own section, one under the
// other, so nothing hides off screen: a heading with the emoji and "n/max" once you pick there, the
// first tags (plus any you picked) and "Show all N". One counter, in the button: "Pick 2 more" while
// under the minimum, then "Continue · N tags". Skip appears only when no minimum is set.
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
import '../../../core/sound/vibra_sound.dart';

class TagsStepScreen extends ConsumerStatefulWidget {
  const TagsStepScreen({super.key, required this.state});
  final OnboardingState state;

  @override
  ConsumerState<TagsStepScreen> createState() => _TagsStepScreenState();
}

class _TagsStepScreenState extends ConsumerState<TagsStepScreen> with UiStateMixin {
  Set<int>? _picked;

  /// Categories opened with "Show all".
  final _open = <String>{};
  bool _busy = false;

  /// Tags a closed section shows (picked ones always show too).
  static const _preview = 8;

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
    final catalog = ref.watch(tagCatalogProvider);
    final cats = catalog.value?.onboarding ?? const <CatalogCategory>[];
    if (cats.isNotEmpty && _picked == null) {
      final onboardingIds = {for (final cat in cats) ...cat.tags.map((t) => t.id)};
      _picked = widget.state.tagIds.where(onboardingIds.contains).toSet();
    }
    final picked = _picked ?? const <int>{};
    final minTags = widget.state.settings.minTags;
    final count = picked.length;
    final short = minTags - count;

    return OnboardingShell(
      step: 3,
      onBack: () => context.go('/onboarding/avatar'),
      footer: [
        // Your picks, wherever you have scrolled to: newest first; tap one to take it off.
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          child: count == 0 ? const SizedBox(width: double.infinity) : _pickedRow(context, cats, picked),
        ),
        VibraButton(
          key: const Key('ob-tags-continue'),
          label: _picked != null && short > 0
              ? context.t('onboarding.tags.pickMore', {'n': '$short'})
              : context.t('onboarding.tags.continue', {'n': '$count'}),
          variant: VibraButtonVariant.gradient,
          loading: _busy,
          onPressed: _picked == null || short > 0 ? null : _save,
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
          const Padding(
            padding: EdgeInsets.only(top: 40),
            child: Center(child: VibraLoader()),
          )
        else if (cats.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 24),
            child: VibraButton(
              label: context.t('common.retry'),
              variant: VibraButtonVariant.ghost,
              onPressed: () => ref.invalidate(tagCatalogProvider),
            ),
          )
        else
          for (final cat in cats) _section(context, cat, picked),
      ],
    );
  }

  Widget _pickedRow(BuildContext context, List<CatalogCategory> cats, Set<int> picked) {
    final c = context.colors;
    final byId = {
      for (final cat in cats)
        for (final t in cat.tags) t.id: (cat, t),
    };
    final ids = picked.toList().reversed.where(byId.containsKey).toList();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SizedBox(
        height: 34,
        child: OverflowBox(
          maxWidth: MediaQuery.sizeOf(context).width,
          child: ListView.separated(
            key: const Key('ob-picked'),
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: ids.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (context, i) {
              final (cat, tag) = byId[ids[i]]!;
              return Semantics(
                button: true,
                label: '${tag.label}, ${context.t('common.remove')}',
                excludeSemantics: true,
                child: GestureDetector(
                  key: Key('ob-picked-${tag.id}'),
                  onTap: () {
                    Feel.tick();
                    _toggle(cat, tag);
                  },
                  child: Container(
                    padding: const EdgeInsetsDirectional.fromSTEB(12, 0, 8, 0),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: c.lav2, borderRadius: BorderRadius.circular(999)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          tag.label,
                          style: VibraType.label.copyWith(color: c.primaryText, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(width: 4),
                        VIcon(VIcons.close, size: 14, color: c.primaryText),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _section(BuildContext context, CatalogCategory cat, Set<int> picked) {
    final c = context.colors;
    final n = cat.tags.where((t) => picked.contains(t.id)).length;
    final open = _open.contains(cat.key);
    final more = cat.tags.length > _preview;
    final shown = open || !more
        ? cat.tags
        : [
            for (final (i, t) in cat.tags.indexed)
              if (i < _preview || picked.contains(t.id)) t,
          ];
    return Padding(
      key: Key('ob-cat-${cat.key}'),
      padding: const EdgeInsets.only(top: 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(cat.emoji, style: VibraType.bodyLarge),
              const SizedBox(width: 8),
              Expanded(
                child: Text(cat.shortName, style: VibraType.titleSmall.copyWith(color: c.ink)),
              ),
              AnimatedOpacity(
                duration: const Duration(milliseconds: 200),
                opacity: n > 0 ? 1 : 0,
                child: Text(
                  context.t('onboarding.tags.selected', {'n': '$n', 'max': '${cat.maxPerUser}'}),
                  key: Key('ob-cat-count-${cat.key}'),
                  style: VibraType.bodySmall.copyWith(color: c.primaryText, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final tag in shown)
                  VibraTagChip(
                    key: Key('ob-tag-${tag.id}'),
                    label: tag.label,
                    selected: picked.contains(tag.id),
                    onTap: () => _toggle(cat, tag),
                  ),
                if (more)
                  Semantics(
                    button: true,
                    child: GestureDetector(
                      key: Key('ob-more-${cat.key}'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => ui.update(() => open ? _open.remove(cat.key) : _open.add(cat.key)),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
                        child: Text(
                          open ? context.t('onboarding.tags.showLess') : context.t('onboarding.tags.showAll', {'n': '${cat.tags.length}'}),
                          style: VibraType.label.copyWith(color: c.primaryText, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
