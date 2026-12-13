import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its_time/common/widgets/app_tab_bar.dart';
import 'package:its_time/common/widgets/main_shell.dart';
import 'package:its_time/modules/alarms/alarm_repository.dart';
import 'package:its_time/modules/compass/compass_sources.dart';
import 'package:its_time/modules/notes/note.dart';
import 'package:its_time/modules/notes/note_repository.dart';
import 'package:its_time/modules/stopwatch/stopwatch_screen.dart';
import 'package:its_time/services/telemetry/screen_registry.dart';
import 'package:its_time/services/telemetry/screen_tracking.dart';
import 'package:its_time/services/telemetry/telemetry.dart';

import 'alarms/sample_alarms.dart';
import 'compass/compass_fakes.dart';
import 'test_helpers.dart';

void main() {
  late List<(String, Map<String, Object>)> sent;

  setUp(() {
    registerScreenNames();
    Telemetry.resetForTest();
    sent = [];
    Telemetry.sink = (name, params) => sent.add((name, params));
  });
  tearDown(Telemetry.resetForTest);

  List<String> screens() => [
    for (final (n, p) in sent)
      if (n == 'screen_view') p['screen_name']! as String,
  ];

  test('params: bools become 0/1, nulls are dropped, text is capped', () {
    Telemetry.event('x', {'on': true, 'off': false, 'gone': null, 'n': 3});
    Telemetry.event('y', {'long': 'a' * 150});
    expect(sent[0].$2, {'on': 1, 'off': 0, 'n': 3});
    expect((sent[1].$2['long']! as String).length, 100);
  });

  test('screen names come from the registry, not class names', () {
    expect(ScreenNames.of(const StopwatchScreen()), 'stopwatch');
    expect(ScreenNames.of(const MainShell()), ScreenNames.shell);
  });

  testWidgets('pushed screens and tabs are logged as screen views', (
    tester,
  ) async {
    await setPhoneSize(tester);
    await pumpScreen(
      tester,
      const MainShell(),
      prefs: {'locale': 'en', 'user_name': 'Aarav'},
      overrides: [
        compassStreamProvider.overrideWithValue(null),
        compassLocationProvider.overrideWithValue(FakeLocation()),
      ],
    );
    expect(screens(), ['home']);

    MainShell.current!.select(AppTab.alarms);
    await tester.pumpAndSettle();
    expect(screens().last, 'alarm_list');

    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(appRoute<void>(const StopwatchScreen()));
    await tester.pumpAndSettle();
    expect(screens().last, 'stopwatch');
  });

  testWidgets('actions send events without anything the user typed', (
    tester,
  ) async {
    final c = await pumpScreen(tester, const SizedBox());
    final alarm = sampleAlarms.first.copyWith(label: 'Secret meeting');
    await c.read(alarmsProvider.notifier).save(alarm);
    await c
        .read(notesProvider.notifier)
        .save(
          Note(
            id: 'n1',
            title: 'Private',
            body: 'My diary',
            createdAt: DateTime(2026),
            updatedAt: DateTime(2026),
          ),
        );
    final names = [for (final (n, _) in sent) n];
    expect(names, containsAll(['alarm_created', 'note_created']));
    final all = sent.map((e) => '${e.$2}').join();
    expect(all, isNot(contains('Secret')));
    expect(all, isNot(contains('Private')));
    expect(all, isNot(contains('diary')));
    expect(sent.firstWhere((e) => e.$1 == 'alarm_created').$2['has_label'], 1);
  });
}
