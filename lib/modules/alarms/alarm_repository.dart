import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/modules/alarms/alarm_engine.dart';
import 'package:its_time/modules/alarms/alarm_item.dart';
import 'package:its_time/services/notification_ids.dart';
import 'package:its_time/services/notification_texts.dart';
import 'package:its_time/services/profile_service.dart';
import 'package:its_time/utils/app_pref_keys.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:its_time/utils/safe_json.dart';
import 'package:its_time/services/telemetry/analytics.dart';
import 'package:its_time/services/telemetry/app_log.dart';
import 'package:its_time/services/telemetry/telemetry.dart';

/// The OS alarm engine. `main` overrides this with [PluginAlarmEngine].
final alarmEngineProvider = Provider<AlarmEngine>((ref) => MemoryAlarmEngine());

final alarmsProvider = NotifierProvider<AlarmRepository, List<AlarmItem>>(
  AlarmRepository.new,
);

/// Alarms, saved as JSON in prefs. Each one that is on is armed with the
/// `alarm` plugin for its next time only; after it rings (or is skipped)
/// the next time is armed. [resync] lines the plugin up with the list,
/// on start and whenever the app comes back.
class AlarmRepository extends Notifier<List<AlarmItem>> {
  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);
  AlarmEngine get _engine => ref.read(alarmEngineProvider);

  Future<void> _syncing = Future.value();

  @override
  List<AlarmItem> build() {
    // New language: notification text in it.
    ref.listen(notificationTextsProvider, (_, texts) {
      _engine.setKillWarning(texts);
      resync();
    });
    // Stopped from the notification (or by the OS): move on to the next.
    final sub = _engine.ringing.listen(_onRinging);
    ref.onDispose(sub.cancel);
    _lastRinging = _engine.ringingNow;

    final raw = ref
        .watch(sharedPreferencesProvider)
        .getString(AppPrefKeys.alarms);
    if (raw == null) return const [];
    return decodeList(raw, AlarmItem.fromJson);
  }

  AlarmItem? byId(String id) {
    for (final a in state) {
      if (a.id == id) return a;
    }
    return null;
  }

  AlarmItem? byNotificationId(int id) {
    for (final a in state) {
      if (a.notificationId == id) return a;
    }
    return null;
  }

  /// A new alarm at [hour]:[minute]: on, once, "Morning breeze".
  AlarmItem draft({required int hour, required int minute}) {
    final now = AppUtils.now();
    final sound = AlarmSound.initial;
    return AlarmItem(
      id: 'alarm${now.microsecondsSinceEpoch}',
      notificationId: NotificationIds.nextAlarmId(
        state.map((a) => a.notificationId),
      ),
      hour: hour,
      minute: minute,
      createdAt: now,
    ).withSound(sound);
  }

  /// Saves [alarm] (new or edited) on, with no snooze or skip left over.
  Future<void> save(AlarmItem alarm) {
    byId(alarm.id) == null
        ? Analytics.alarmCreated(alarm)
        : Analytics.alarmUpdated(alarm);
    return _put(
      alarm.copyWith(
        enabled: true,
        snoozedUntil: () => null,
        skipDate: () => null,
      ),
    );
  }

  Future<void> delete(String id) async {
    final alarm = byId(id);
    if (alarm != null) Analytics.alarmDeleted();
    state = [...state.where((a) => a.id != id)];
    await _persist();
    if (alarm != null) await _engine.stop(alarm.notificationId);
  }

  /// Undo for delete.
  Future<void> restore(AlarmItem alarm) => _put(alarm);

  Future<void> setEnabled(String id, bool enabled) async {
    final a = byId(id);
    if (a == null || a.enabled == enabled) return;
    Analytics.alarmToggled(on: enabled);
    await _put(
      a.copyWith(
        enabled: enabled,
        snoozedUntil: () => null,
        skipDate: () => null,
      ),
    );
  }

  /// Stop on the ring screen: done until its next time (a one-off alarm
  /// switches off).
  Future<void> stopRinging(int notificationId) async {
    final a = byNotificationId(notificationId);
    if (a != null) Analytics.alarmStopped(repeats: a.repeats);
    if (a != null) await _ringEnded(a, force: true);
    await _engine.stop(notificationId);
    await resync();
  }

  /// Snooze: rings again in the alarm's snooze length.
  Future<void> snooze(int notificationId) async {
    final a = byNotificationId(notificationId);
    if (a == null) {
      await _engine.stop(notificationId);
      return;
    }
    Analytics.alarmSnoozed(a.snoozeMinutes);
    final until = AppUtils.now().add(Duration(minutes: a.snoozeMinutes));
    await _put(a.copyWith(snoozedUntil: () => until), sync: false);
    await _engine.stop(notificationId);
    await resync();
  }

  /// "Turn off for today": skips the next time (a one-off switches off).
  Future<void> skipNext(String id) async {
    final a = byId(id);
    if (a == null) return;
    Analytics.alarmSkipped();
    if (_engine.ringingNow.contains(a.notificationId)) {
      await stopRinging(a.notificationId);
      return;
    }
    final next = a.copyWith(snoozedUntil: () => null).nextRing(AppUtils.now());
    if (!a.repeats || next == null) {
      await setEnabled(id, false);
      return;
    }
    await _put(
      a.copyWith(
        snoozedUntil: () => null,
        skipDate: () => DateTime(next.year, next.month, next.day),
      ),
    );
  }

  /// Arms every alarm that is on for its next time and disarms the rest.
  /// One-off alarms that rang while the app was closed switch off.
  Future<void> resync() => _syncing = _syncing.then(
    (_) => Telemetry.trace(
      'alarm_sync',
      _sync,
      attributes: {'alarms': '${state.length}'},
    ),
  );

  Future<void> _sync() async {
    if (!ref.mounted) return;
    try {
      final now = AppUtils.now();
      final texts = ref.read(notificationTextsProvider);
      final armed = await _engine.scheduled();
      final ringing = _engine.ringingNow;
      var changed = false;
      final next = <AlarmItem>[];
      for (var a in state) {
        final id = a.notificationId;
        if (ringing.contains(id)) {
          next.add(a);
          continue;
        }
        final snoozed = a.snoozedUntil != null && a.snoozedUntil!.isAfter(now);
        final rang =
            a.armedFor != null &&
            !a.armedFor!.isAfter(now) &&
            !armed.containsKey(id);
        if (a.enabled && rang && !snoozed) {
          // Rang (and was stopped) while we weren't looking.
          a = _afterRing(a);
          changed = true;
        } else if (a.snoozedUntil != null && !snoozed) {
          a = a.copyWith(snoozedUntil: () => null);
          changed = true;
        }
        final at = a.nextRing(now);
        try {
          if (at == null) {
            if (armed.containsKey(id)) await _engine.stop(id);
            if (a.armedFor != null) {
              a = a.copyWith(armedFor: () => null);
              changed = true;
            }
          } else {
            final settings = buildAlarmSettings(a, at, texts);
            if (armed[id] != settings) await _engine.set(settings);
            if (a.armedFor != at) {
              a = a.copyWith(armedFor: () => at);
              changed = true;
            }
          }
        } on Object catch (e, st) {
          // Tried again on the next sync (every return to the app).
          AppLog.error('Alarm ${a.id} not armed', e, st);
        }
        next.add(a);
      }
      // Deleted alarms the plugin still has.
      final ids = {for (final a in state) a.notificationId};
      for (final id in armed.keys) {
        if (NotificationIds.isAlarm(id) &&
            !ids.contains(id) &&
            !ringing.contains(id)) {
          try {
            await _engine.stop(id);
          } on Object catch (e, st) {
            AppLog.error('Old alarm $id not removed', e, st);
          }
        }
      }
      if (changed && ref.mounted) {
        state = next;
        await _persist();
      }
    } on Object catch (e, st) {
      AppLog.error('Alarms not synced', e, st);
    }
  }

  Set<int> _lastRinging = {};

  void _onRinging(Set<int> ids) {
    final ended = _lastRinging.difference(ids);
    _lastRinging = ids;
    for (final id in ended) {
      final a = byNotificationId(id);
      if (a != null) unawaited(_ringEnded(a));
    }
    if (ended.isNotEmpty) unawaited(resync());
  }

  /// It stopped ringing. Snoozed: nothing to do. Otherwise a one-off
  /// switches off; a repeating one goes on to its next time.
  Future<void> _ringEnded(AlarmItem a, {bool force = false}) async {
    final current = byId(a.id) ?? a;
    final snooze = current.snoozedUntil;
    if (!force && snooze != null && snooze.isAfter(AppUtils.now())) return;
    await _put(_afterRing(current), sync: false);
  }

  AlarmItem _afterRing(AlarmItem a) => a.copyWith(
    enabled: a.repeats ? a.enabled : false,
    snoozedUntil: () => null,
    skipDate: () => null,
    armedFor: () => null,
  );

  Future<void> _put(AlarmItem alarm, {bool sync = true}) async {
    final i = state.indexWhere((a) => a.id == alarm.id);
    state = i < 0
        ? [...state, alarm]
        : [...state.sublist(0, i), alarm, ...state.sublist(i + 1)];
    await _persist();
    if (sync) await resync();
  }

  Future<void> _persist() => _prefs.setString(
    AppPrefKeys.alarms,
    jsonEncode([for (final a in state) a.toJson()]),
  );
}

/// Alarm ids ringing now.
final ringingAlarmIdsProvider = StreamProvider<Set<int>>((ref) async* {
  final engine = ref.watch(alarmEngineProvider);
  yield engine.ringingNow;
  yield* engine.ringing;
});

/// The alarm that rings next and when, or null with none on.
@immutable
class NextAlarm {
  const NextAlarm(this.alarm, this.at);

  final AlarmItem alarm;
  final DateTime at;
}

NextAlarm? nextAlarmOf(List<AlarmItem> alarms, DateTime now) {
  NextAlarm? best;
  for (final a in alarms) {
    final at = a.nextRing(now);
    if (at != null && (best == null || at.isBefore(best.at))) {
      best = NextAlarm(a, at);
    }
  }
  return best;
}
