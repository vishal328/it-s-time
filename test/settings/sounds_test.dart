// UI sounds: each kind of action plays its own sound (a like pops, taking it back ticks, a swipe ticks,
// setting a vibe is a success), and Settings > Sounds turns them all off and stays off after a restart.
// Under flutter test nothing plays; VibraSound.played records what would have.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/router/router.dart';
import 'package:vibra_app/core/sound/vibra_sound.dart';
import 'package:vibra_app/core/ui/vibra_toggle.dart';

import '../explore/explore_test.dart';
import '../helpers.dart';
import '../profile/profile_test.dart' show FakeProfile, openProfile, tapKey;
import 'account_test.dart' show tapSetting;

void main() {
  setUp(() {
    VibraSound.played.clear();
    VibraSound.enabled = true;
  });

  testWidgets('a like pops, taking it back is a quiet tick', (tester) async {
    final posts = FakePosts();
    posts.feeds['for-you'] = [postJson('a', text: 'like me', likes: 4)];
    await openExplore(tester, posts);
    VibraSound.played.clear();
    await tapKey(tester, 'post-like-a');
    expect(VibraSound.played, [UiSound.pop]);
    await tapKey(tester, 'post-like-a');
    expect(VibraSound.played, [UiSound.pop, UiSound.tick]);
  });

  testWidgets('swiping the vibe cards ticks; setting the vibe plays the success sound', (tester) async {
    await openProfile(tester);
    await tapKey(tester, 'profile-vibe');
    VibraSound.played.clear();
    await tester.drag(find.byKey(const Key('vibe-carousel')), const Offset(-300, 0));
    await settle(tester);
    expect(VibraSound.played, contains(UiSound.tick));
    VibraSound.played.clear();
    await tapKey(tester, 'vibe-set');
    expect(VibraSound.played, [UiSound.success]);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('Settings > Sounds: off silences every sound and survives a restart', (tester) async {
    final server = FakeProfile();
    final db = memoryDb();
    final app = await pumpVibraApp(tester, db: db, server: server.call);
    await settle(tester);
    app.container.read(routerProvider).push(Routes.profile);
    await settle(tester);
    await tapKey(tester, 'profile-settings');
    await tester.scrollUntilVisible(find.byKey(const Key('settings-sounds')), 200);
    await settle(tester);
    expect(find.text('Sounds'), findsOneWidget);
    expect(tester.widget<VibraToggle>(find.byKey(const Key('settings-sounds-toggle'))).value, isTrue);

    await tapSetting(tester, 'settings-sounds-toggle');
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await settle(tester);
    expect(tester.widget<VibraToggle>(find.byKey(const Key('settings-sounds-toggle'))).value, isFalse);
    expect(VibraSound.enabled, isFalse);
    VibraSound.played.clear();
    await tapSetting(tester, 'settings-sounds-toggle');
    // Switching them back on is heard: the tick plays after the change.
    expect(VibraSound.played, [UiSound.tick]);
    await tapSetting(tester, 'settings-sounds');
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await settle(tester);
    expect(VibraSound.enabled, isFalse);

    // Saved on the phone: a restart keeps them off.
    VibraSound.enabled = true;
    await tester.pumpWidget(const SizedBox());
    final again = await pumpVibraApp(tester, db: db, server: server.call);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await settle(tester);
    again.container.read(routerProvider).push(Routes.profile);
    await settle(tester);
    await tapKey(tester, 'profile-settings');
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await settle(tester);
    expect(VibraSound.enabled, isFalse);
    expect(tester.widget<VibraToggle>(find.byKey(const Key('settings-sounds-toggle'), skipOffstage: false)).value, isFalse);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });
}
