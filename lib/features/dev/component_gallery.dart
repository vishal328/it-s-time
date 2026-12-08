// Debug builds only: every shared widget, to compare with the prototype side by side (390 x 844).
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/vibra_typography.dart';
import '../../core/ui/empty_state.dart';
import '../../core/ui/vibra_button.dart';
import '../../core/ui/vibra_card.dart';
import '../../core/ui/vibra_chips.dart';
import '../../core/ui/vibra_icons.dart';
import '../../core/ui/vibra_loader.dart';
import '../../core/ui/vibra_sheet.dart';
import '../../core/ui/vibra_tab_bar.dart';
import '../../core/ui/vibra_toast.dart';
import '../../core/ui/ui_state.dart';

class ComponentGallery extends StatefulWidget {
  const ComponentGallery({super.key});

  @override
  State<ComponentGallery> createState() => _ComponentGalleryState();
}

class _ComponentGalleryState extends State<ComponentGallery> with UiStateMixin {
  int _tab = 0;
  int _chip = 0;
  String _segment = 'forYou';

  Widget _section(String title, Widget child) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: VibraType.overline.copyWith(color: c.muted)),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.bg,
      bottomNavigationBar: VibraTabBar(
        currentIndex: _tab,
        onTap: (i) => ui.update(() => _tab = i),
        tabs: [
          VibraTab(label: context.t('tab.home'), icon: const VIcon(VIcons.home, size: 23)),
          VibraTab(label: context.t('tab.explore'), icon: const VIcon(VIcons.compass, size: 23)),
          VibraTab(label: context.t('tab.chat'), icon: const VIcon(VIcons.chat, size: 23), badge: 3),
          VibraTab(label: context.t('tab.profile'), icon: const VIcon(VIcons.user, size: 23)),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Text(context.t('gallery.title'), style: VibraType.titleLarge.copyWith(color: c.ink)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: VibraButton(
                label: context.t('mediaTest.open'),
                variant: VibraButtonVariant.ghost,
                icon: const VIcon(VIcons.image),
                onPressed: () => context.push('/dev/media'),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: VibraButton(
                label: context.t('pushTest.title'),
                variant: VibraButtonVariant.ghost,
                icon: const VIcon(VIcons.bell),
                onPressed: () => context.push('/dev/push'),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: VibraButton(
                key: const Key('gallery-session'),
                label: context.t('devSession.title'),
                variant: VibraButtonVariant.ghost,
                icon: const VIcon(VIcons.user),
                onPressed: () => context.push('/dev/session'),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: VibraButton(
                key: const Key('gallery-profile'),
                label: context.t('profile.myProfile'),
                variant: VibraButtonVariant.ghost,
                icon: const VIcon(VIcons.user),
                onPressed: () => context.push('/profile'),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: VibraButton(
                label: context.t('studio.title'),
                variant: VibraButtonVariant.ghost,
                icon: const VIcon(VIcons.smile),
                onPressed: () => context.push('/me/avatar'),
              ),
            ),
            _section(
              context.t('gallery.buttons'),
              Column(
                children: [
                  VibraButton(label: context.t('gallery.sample.continue'), onPressed: () {}),
                  const SizedBox(height: 10),
                  VibraButton(label: context.t('gallery.sample.continue'), variant: VibraButtonVariant.gradient, onPressed: () {}),
                  const SizedBox(height: 10),
                  VibraButton(
                    label: context.t('gallery.sample.chat'),
                    variant: VibraButtonVariant.ghost,
                    icon: const VIcon(VIcons.chat),
                    onPressed: () {},
                  ),
                  const SizedBox(height: 10),
                  VibraButton(label: context.t('gallery.sample.follow'), variant: VibraButtonVariant.white, onPressed: () {}),
                  const SizedBox(height: 10),
                  VibraButton(label: context.t('gallery.sample.dark'), variant: VibraButtonVariant.dark, onPressed: () {}),
                  const SizedBox(height: 10),
                  VibraButton(label: context.t('gallery.sample.continue'), loading: true, onPressed: () {}),
                  const SizedBox(height: 10),
                  VibraButton(label: context.t('gallery.sample.disabled'), onPressed: null),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      VibraButton(label: context.t('gallery.sample.follow'), small: true, onPressed: () {}),
                      const SizedBox(width: 8),
                      VibraButton(
                        label: context.t('gallery.sample.chat'),
                        small: true,
                        variant: VibraButtonVariant.ghost,
                        onPressed: () {},
                      ),
                    ],
                  ),
                ],
              ),
            ),
            _section(
              context.t('gallery.chips'),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  VibraChipRow(
                    children: [
                      for (final (i, k) in [(0, 'all'), (1, 'online'), (2, 'nearby')].indexed.map((e) => e.$2))
                        VibraChip(
                          label: context.t('gallery.sample.$k'),
                          selected: _chip == i,
                          count: i == 1 ? 12 : null,
                          onTap: () => ui.update(() => _chip = i),
                        ),
                      VibraChip(label: context.t('gallery.sample.music'), selected: true, soft: true, onTap: () {}),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      VibraTag(label: context.t('gallery.sample.music')),
                      VibraTag(label: context.t('gallery.sample.travel'), common: true),
                      VibraTag(label: context.t('gallery.sample.music'), small: true),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      VibraTagChip(label: context.t('gallery.sample.music'), selected: true, onTap: () {}),
                      VibraTagChip(label: context.t('gallery.sample.travel'), onTap: () {}),
                    ],
                  ),
                ],
              ),
            ),
            _section(
              context.t('gallery.segment'),
              VibraSegment<String>(
                options: [
                  ('forYou', context.t('gallery.sample.forYou')),
                  ('following', context.t('gallery.sample.following')),
                  ('latest', context.t('gallery.sample.latest')),
                ],
                selected: _segment,
                onChanged: (v) => ui.update(() => _segment = v),
              ),
            ),
            _section(
              context.t('gallery.card'),
              VibraCard(
                child: Text(context.t('gallery.sample.cardBody'), style: VibraType.body.copyWith(color: c.ink)),
              ),
            ),
            _section(
              context.t('gallery.sheet'),
              VibraButton(
                label: context.t('gallery.sample.openSheet'),
                variant: VibraButtonVariant.white,
                onPressed: () => showVibraSheet<void>(
                  context,
                  title: context.t('gallery.sample.sheetTitle'),
                  builder: (ctx) => Column(
                    children: [
                      VibraSheetOption(
                        label: ctx.t('gallery.sample.mute'),
                        trailing: const VIcon(VIcons.bellOff),
                        onTap: () => Navigator.pop(ctx),
                      ),
                      VibraSheetOption(label: ctx.t('gallery.sample.report'), danger: true, onTap: () => Navigator.pop(ctx)),
                    ],
                  ),
                ),
              ),
            ),
            _section(
              context.t('gallery.toast'),
              VibraButton(
                label: context.t('gallery.sample.showToast'),
                variant: VibraButtonVariant.white,
                onPressed: () => VibraToast.show(context, context.t('gallery.sample.toast'), icon: VIcons.sparkle),
              ),
            ),
            _section(
              context.t('gallery.loaders'),
              const Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [VibraLoader(), VibraDots()]),
            ),
            _section(context.t('gallery.empty'), const VibraCard(child: EmptyState('chats-none'))),
          ],
        ),
      ),
    );
  }
}
