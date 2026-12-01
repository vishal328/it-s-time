import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/l10n/l10n.dart';
import 'package:vibra_app/core/theme/app_colors.dart';
import 'package:vibra_app/core/ui/empty_state.dart';
import 'package:vibra_app/core/ui/vibra_button.dart';
import 'package:vibra_app/core/ui/vibra_chips.dart';
import 'package:vibra_app/core/ui/vibra_icons.dart';
import 'package:vibra_app/core/ui/vibra_loader.dart';
import 'package:vibra_app/core/ui/vibra_sheet.dart';
import 'package:vibra_app/core/ui/vibra_tab_bar.dart';
import 'package:vibra_app/core/ui/vibra_toast.dart';

import '../helpers.dart';

BoxDecoration _decorationOf(WidgetTester tester, Finder f) =>
    tester.widget<Container>(find.descendant(of: f, matching: find.byType(Container)).first).decoration! as BoxDecoration;

void main() {
  testWidgets('buttons: prototype sizes, colours, disabled and loading', (tester) async {
    var taps = 0;
    await tester.pumpWidget(themed(Column(children: [
      VibraButton(key: const Key('primary'), label: 'Continue', onPressed: () => taps++),
      VibraButton(key: const Key('ghost'), label: 'Chat', variant: VibraButtonVariant.ghost, onPressed: () {}),
      const VibraButton(key: Key('off'), label: 'Off', onPressed: null),
      VibraButton(key: const Key('busy'), label: 'Busy', loading: true, onPressed: () => taps++),
      VibraButton(key: const Key('sm'), label: 'Follow', small: true, onPressed: () {}),
    ])));
    final c = AppColors.light;
    expect(tester.getSize(find.byKey(const Key('primary'))).height, 52);
    expect(_decorationOf(tester, find.byKey(const Key('primary'))).color, c.primary);
    expect(_decorationOf(tester, find.byKey(const Key('primary'))).borderRadius, BorderRadius.circular(16));
    expect(_decorationOf(tester, find.byKey(const Key('ghost'))).color, c.lav2);
    expect(tester.getSize(find.byKey(const Key('sm'))).height, 38);
    expect(tester.widget<Opacity>(find.descendant(of: find.byKey(const Key('off')), matching: find.byType(Opacity))).opacity, .4);
    expect(find.descendant(of: find.byKey(const Key('busy')), matching: find.byType(VibraDots)), findsOneWidget);

    await tester.tap(find.byKey(const Key('primary')));
    await tester.tap(find.byKey(const Key('busy')));
    expect(taps, 1);
  });

  testWidgets('chips: selected primary, soft lavender, count badge', (tester) async {
    await tester.pumpWidget(themed(const Column(children: [
      VibraChip(key: Key('off'), label: 'All'),
      VibraChip(key: Key('on'), label: 'Online', selected: true, count: 12),
      VibraChip(key: Key('soft'), label: 'Music', selected: true, soft: true),
    ])));
    final c = AppColors.light;
    expect(_decorationOf(tester, find.byKey(const Key('off'))).color, c.card);
    expect(_decorationOf(tester, find.byKey(const Key('on'))).color, c.primary);
    expect(_decorationOf(tester, find.byKey(const Key('soft'))).color, c.lav2);
    expect(tester.getSize(find.byKey(const Key('on'))).height, 36);
    expect(find.text('12'), findsOneWidget);
  });

  testWidgets('tag chips hug their label', (tester) async {
    await tester.pumpWidget(themed(const Wrap(children: [VibraTagChip(key: Key('t'), label: 'Music')])));
    final size = tester.getSize(find.byKey(const Key('t')));
    expect(size.height, 38);
    expect(size.width, lessThan(150));
  });

  testWidgets('tab bar: fits its tabs plus the bottom inset, selected tab in a lavender pill, badge, taps', (tester) async {
    var index = 0;
    await tester.pumpWidget(themed(StatefulBuilder(
      builder: (_, setState) => Align(
        alignment: Alignment.bottomCenter,
        child: VibraTabBar(
          currentIndex: index,
          onTap: (i) => setState(() => index = i),
          tabs: const [
            VibraTab(label: 'Home', icon: VIcon(VIcons.home)),
            VibraTab(label: 'Chat', icon: VIcon(VIcons.chat), badge: 3),
          ],
        ),
      ),
    )));
    final plain = tester.getSize(find.byType(VibraTabBar)).height;
    expect(plain, 6 + VibraTabBar.pillHeight + 10);
    expect(find.text('3'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Chat'));
    await tester.pumpAndSettle();
    expect(index, 1);
    expect(tester.getSemantics(find.bySemanticsLabel('Chat')), isSemantics(isSelected: true, isButton: true));

    // A gesture bar / home indicator adds its full height, so the labels stay clear of it.
    await tester.pumpWidget(themed(MediaQuery(
      data: const MediaQueryData(padding: EdgeInsets.only(bottom: 24)),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: VibraTabBar(currentIndex: 0, onTap: (_) {}, tabs: const [VibraTab(label: 'Home', icon: VIcon(VIcons.home))]),
      ),
    )));
    expect(tester.getSize(find.byType(VibraTabBar)).height, plain + 24);
  });

  testWidgets('every empty state has its illustration and strings', (tester) async {
    final en = L10n.forLocale(const Locale('en'));
    for (final id in EmptyStateIds.all) {
      expect(en.has('empty.$id.title'), isTrue, reason: id);
      expect(en.has('empty.$id.body'), isTrue, reason: id);
    }
    await tester.pumpWidget(themed(const EmptyState('chats-none')));
    expect(find.text('No chats here'), findsOneWidget);
    expect(find.text('Find someone on Discover and say hi.'), findsOneWidget);
  });

  testWidgets('sheet opens with grab handle and options; toast shows then hides', (tester) async {
    await tester.pumpWidget(themed(Builder(
      builder: (context) => Column(children: [
        TextButton(
          onPressed: () => showVibraSheet<void>(context, title: 'Options', builder: (ctx) => VibraSheetOption(label: 'Mute', onTap: () => Navigator.pop(ctx))),
          child: const Text('sheet'),
        ),
        TextButton(onPressed: () => VibraToast.show(context, 'Saved'), child: const Text('toast')),
      ]),
    )));
    await tester.tap(find.text('sheet'));
    await tester.pumpAndSettle();
    expect(find.text('Options'), findsOneWidget);
    await tester.tap(find.text('Mute'));
    await tester.pumpAndSettle();
    expect(find.text('Options'), findsNothing);

    await tester.tap(find.text('toast'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Saved'), findsOneWidget);
    // Drawn on the root overlay: it must not fall back to the no-Material style (yellow, underlined).
    final saved = tester.renderObject<RenderParagraph>(find.text('Saved')).text.style!;
    expect(saved.decoration, isNot(TextDecoration.underline));
    expect(saved.decorationStyle, isNot(TextDecorationStyle.double));
    await tester.pump(VibraToast.duration);
    expect(find.text('Saved'), findsNothing);
  });

  test('strings fill placeholders and fall back to the key', () {
    final en = L10n.forLocale(const Locale('fr'));
    expect(en.locale.languageCode, 'en');
    expect(en.t('update.versions', {'current': '1.0.0', 'minimum': '1.2.0'}), 'Your version 1.0.0 · needed 1.2.0');
    expect(en.t('missing.key'), 'missing.key');
  });
}
