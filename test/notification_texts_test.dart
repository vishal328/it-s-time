import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:its_time/services/notification_texts.dart';
import 'package:its_time/services/profile_service.dart';

import 'test_helpers.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('ja');
    await initializeDateFormatting('en');
  });

  test('texts follow the saved language without a widget tree', () async {
    final prefs = await fakePrefs(const {'locale': 'ja'});
    final n = NotificationTexts.fromPrefs(prefs);
    expect(n.killWarningTitle, "It's Time が終了しました");
    expect(n.alarmTitle(null), '起床');
    expect(n.alarmTitle('ジム'), 'ジム');
    expect(
      n.alarmBody(DateTime(2026, 12, 5, 6, 30), use24h: false),
      '午前6:30 · タップして停止またはスヌーズ',
    );
    expect(n.snoozeAction(), 'スヌーズ 10分');
    expect(n.markDone, '完了にする');
  });

  test('English defaults', () async {
    final n = NotificationTexts.fromPrefs(
      await fakePrefs(const {'locale': 'en'}),
    );
    expect(n.killWarningTitle, "It's Time was closed");
    expect(n.snoozeAction(), 'Snooze 10 min');
    expect(n.markDone, 'Mark done');
    expect(n.reminderTitle, 'Reminder');
  });

  test(
    'provider changes when the language changes (re-schedule hook)',
    () async {
      final p = await fakePrefs(const {'locale': 'en'});
      final c = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(p)],
      );
      addTearDown(c.dispose);
      final seen = <String>[];
      c.listen(
        notificationTextsProvider,
        (_, next) => seen.add(next.code),
        fireImmediately: true,
      );
      await c.read(profileProvider.notifier).setLocale('ru');
      await Future<void>.delayed(Duration.zero);
      // Other profile changes do not re-schedule.
      await c.read(profileProvider.notifier).setUserName('Ivan');
      await Future<void>.delayed(Duration.zero);
      expect(seen, ['en', 'ru']);
      expect(c.read(notificationTextsProvider).markDone, 'Готово');
    },
  );
}
