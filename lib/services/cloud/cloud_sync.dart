import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/modules/alarms/alarm_item.dart';
import 'package:its_time/modules/alarms/alarm_repository.dart';
import 'package:its_time/modules/goals/goal.dart';
import 'package:its_time/modules/goals/goal_repository.dart';
import 'package:its_time/modules/location_alarms/location_alarm.dart';
import 'package:its_time/modules/location_alarms/location_repository.dart';
import 'package:its_time/modules/notes/note.dart';
import 'package:its_time/modules/notes/note_repository.dart';
import 'package:its_time/modules/planner/planner_task.dart';
import 'package:its_time/modules/planner/task_repository.dart';
import 'package:its_time/modules/reminders/reminder.dart';
import 'package:its_time/modules/reminders/reminder_repository.dart';
import 'package:its_time/services/cloud/cloud_store.dart';
import 'package:its_time/services/profile_service.dart';
import 'package:its_time/services/telemetry/app_log.dart';
import 'package:its_time/services/telemetry/telemetry.dart';
import 'package:its_time/utils/app_pref_keys.dart';

/// Keys only this phone understands: file paths and ringing state.
const _deviceOnlyKeys = {
  'filePath',
  'trimmedPath',
  'snoozedUntil',
  'skipDate',
  'armedFor',
  'lastRangAt',
};

/// Removes device-only keys, at any depth (a location alarm's sound too).
Map<String, Object?> toCloud(Map<String, dynamic> json) => {
  for (final e in json.entries)
    if (!_deviceOnlyKeys.contains(e.key))
      e.key: e.value is Map<String, dynamic>
          ? toCloud(e.value as Map<String, dynamic>)
          : e.value,
};

/// A cloud document back into model JSON. Songs live only on the phone
/// that picked them, so a restored song alarm uses the default tone.
Map<String, dynamic> fromCloud(Map<String, Object?> doc) {
  Map<String, dynamic> clean(Map<String, Object?> m) {
    final out = <String, dynamic>{
      for (final e in m.entries)
        if (e.key != 'syncedAt' && e.key != 'deletedAt')
          e.key: e.value is Map
              ? clean(Map<String, Object?>.from(e.value! as Map))
              : e.value,
    };
    if (out['soundKind'] == AlarmSoundKind.file.name) {
      out['soundKind'] = AlarmSoundKind.tone.name;
      out.remove('fileName');
    }
    if (out['kind'] == AlarmSoundKind.file.name) {
      out['kind'] = AlarmSoundKind.tone.name;
      out.remove('fileName');
    }
    return out;
  }

  return clean(doc);
}

/// FNV-1a: a fingerprint that stays the same across app runs (unlike
/// `String.hashCode`), to tell what changed since the last upload.
String fingerprint(Map<String, Object?> data) {
  var h = 0x811c9dc5;
  for (final b in utf8.encode(jsonEncode(data))) {
    h ^= b;
    h = (h * 0x01000193) & 0xffffffff;
  }
  return h.toRadixString(16);
}

/// One backed-up feature: how to read, convert and restore its items.
class _Kind {
  const _Kind(this.collection, this.items, this.restore);

  final String collection;

  /// id → cloud JSON of every item on the phone now.
  final Map<String, Map<String, Object?>> Function(Ref ref) items;

  /// Puts a cloud item back on the phone (arms / schedules it).
  final Future<void> Function(Ref ref, Map<String, dynamic> json) restore;
}

Map<String, Map<String, Object?>> _map<T>(
  List<T> list,
  String Function(T) id,
  Map<String, dynamic> Function(T) json,
) => {for (final x in list) id(x): toCloud(json(x))};

final _kinds = <_Kind>[
  _Kind(
    CloudCollections.alarms,
    (ref) => _map(ref.read(alarmsProvider), (a) => a.id, (a) => a.toJson()),
    (ref, j) =>
        ref.read(alarmsProvider.notifier).restore(AlarmItem.fromJson(j)),
  ),
  _Kind(
    CloudCollections.locationAlarms,
    (ref) =>
        _map(ref.read(locationAlarmsProvider), (a) => a.id, (a) => a.toJson()),
    (ref, j) => ref
        .read(locationAlarmsProvider.notifier)
        .restore(LocationAlarm.fromJson(j)),
  ),
  _Kind(
    CloudCollections.reminders,
    (ref) => _map(ref.read(remindersProvider), (r) => r.id, (r) => r.toJson()),
    (ref, j) =>
        ref.read(remindersProvider.notifier).restore(Reminder.fromJson(j)),
  ),
  _Kind(
    CloudCollections.tasks,
    (ref) => _map(ref.read(tasksProvider), (t) => t.id, (t) => t.toJson()),
    (ref, j) =>
        ref.read(tasksProvider.notifier).restore(PlannerTask.fromJson(j)),
  ),
  _Kind(
    CloudCollections.notes,
    (ref) => _map(ref.read(notesProvider), (n) => n.id, (n) => n.toJson()),
    (ref, j) => ref.read(notesProvider.notifier).restore(Note.fromJson(j)),
  ),
  // After reminders: restoring a goal rebuilds its reminders.
  _Kind(
    CloudCollections.goals,
    (ref) {
      final s = ref.read(goalsProvider);
      return {
        for (final g in s.goals)
          g.id: toCloud({
            ...g.toJson(),
            'checkIns': [
              for (final c in s.checkIns)
                if (c.goalId == g.id) c.toJson(),
            ],
          }),
      };
    },
    (ref, j) => ref.read(goalsProvider.notifier).restore(Goal.fromJson(j), [
      for (final c in (j['checkIns'] as List? ?? const []))
        if (c is Map) GoalCheckIn.fromJson(Map<String, dynamic>.from(c)),
    ]),
  ),
];

final cloudSyncProvider = Provider<CloudSync>((ref) {
  final sync = CloudSync(ref);
  ref.onDispose(sync._dispose);
  return sync;
});

/// Backs up alarms, location alarms, reminders, planner tasks, notes and
/// goals (with their check-ins) to
/// `users/{uid}/...`.
///
/// The phone stays the main copy (everything works offline). Each item's
/// fingerprint is compared with the one last uploaded, so only changes are
/// sent, and changes made while the app was closed (notification buttons)
/// are caught on the next open. A failed upload is retried with backoff.
class CloudSync {
  CloudSync(this._ref);

  final Ref _ref;

  static const debounce = Duration(seconds: 3);
  static const _retries = [
    Duration(seconds: 30),
    Duration(minutes: 2),
    Duration(minutes: 10),
  ];

  Timer? _timer;
  bool _running = false;
  bool _again = false;
  int _failures = 0;
  AppLifecycleListener? _life;
  final _subs = <ProviderSubscription<Object?>>[];

  CloudStore get _store => _ref.read(cloudStoreProvider);

  bool get enabled =>
      _ref
          .read(sharedPreferencesProvider)
          .getBool(AppPrefKeys.cloudBackupEnabled) ??
      true;

  /// Called once at startup, after Firebase sign-in.
  Future<void> start() async {
    for (final p in [
      alarmsProvider,
      locationAlarmsProvider,
      remindersProvider,
      tasksProvider,
      notesProvider,
      goalsProvider,
    ]) {
      _subs.add(_ref.listen(p, (_, _) => schedule()));
    }
    _life = AppLifecycleListener(onResume: () => schedule(now: true));
    await _restoreIfEmpty();
    await syncNow();
  }

  /// Sync soon (debounced), or [now].
  void schedule({bool now = false}) {
    _timer?.cancel();
    _timer = Timer(now ? Duration.zero : debounce, syncNow);
  }

  /// Uploads what changed and marks what was deleted.
  Future<void> syncNow() async {
    if (!enabled || !_store.available) return;
    if (_running) {
      _again = true;
      return;
    }
    _running = true;
    try {
      await Telemetry.trace('cloud_sync', _pushAll);
      _failures = 0;
    } on Object catch (e, st) {
      AppLog.error('Cloud sync failed', e, st);
      final wait = _retries[_failures.clamp(0, _retries.length - 1)];
      _failures++;
      _timer?.cancel();
      _timer = Timer(wait, syncNow);
    } finally {
      _running = false;
      if (_again) {
        _again = false;
        schedule(now: true);
      }
    }
  }

  Future<void> _pushAll() async {
    final synced = _readSynced();
    var sent = 0;
    for (final kind in _kinds) {
      final local = kind.items(_ref);
      final prefix = '${kind.collection}/';
      for (final MapEntry(key: id, value: data) in local.entries) {
        final key = '$prefix$id';
        final fp = fingerprint(data);
        if (synced[key] == fp) continue;
        await _store.putItem(kind.collection, id, data);
        synced[key] = fp;
        sent++;
        await _writeSynced(synced);
      }
      final gone = [
        for (final key in synced.keys)
          if (key.startsWith(prefix) &&
              !local.containsKey(key.substring(prefix.length)))
            key,
      ];
      for (final key in gone) {
        await _store.deleteItem(kind.collection, key.substring(prefix.length));
        synced.remove(key);
        sent++;
        await _writeSynced(synced);
      }
    }
    if (sent > 0) AppLog.info('Cloud sync: $sent change(s) sent');
  }

  /// A phone with nothing on it (reinstall) gets the cloud copy back.
  /// Runs once per install.
  Future<void> _restoreIfEmpty() async {
    final prefs = _ref.read(sharedPreferencesProvider);
    if (prefs.getBool(AppPrefKeys.cloudRestoreChecked) ?? false) return;
    if (!enabled || !_store.available) return;
    try {
      final synced = _readSynced();
      var restored = 0;
      for (final kind in _kinds) {
        if (kind.items(_ref).isNotEmpty) continue;
        for (final doc in await _store.items(kind.collection)) {
          final json = fromCloud(doc);
          final id = json['id'];
          if (id is! String) continue;
          try {
            await kind.restore(_ref, json);
            synced['${kind.collection}/$id'] = fingerprint(
              kind.items(_ref)[id] ?? const {},
            );
            restored++;
          } on Object catch (e, st) {
            AppLog.error('Cloud restore skipped an item', e, st);
          }
        }
      }
      await _writeSynced(synced);
      await prefs.setBool(AppPrefKeys.cloudRestoreChecked, true);
      if (restored > 0) {
        AppLog.info('Cloud restore: $restored item(s)');
        Telemetry.event('cloud_restored', {'items': restored});
      }
    } on Object catch (e, st) {
      // Tried again on the next start.
      AppLog.error('Cloud restore failed', e, st);
    }
  }

  /// Turns backup on or off. Off deletes the cloud copy.
  Future<void> setEnabled(bool on) async {
    final prefs = _ref.read(sharedPreferencesProvider);
    if (!on) {
      await _store.deleteAll();
      await prefs.remove(AppPrefKeys.cloudSynced);
    }
    await prefs.setBool(AppPrefKeys.cloudBackupEnabled, on);
    Telemetry.event('cloud_backup', {'on': on});
    if (on) schedule(now: true);
  }

  Map<String, String> _readSynced() {
    final raw = _ref
        .read(sharedPreferencesProvider)
        .getString(AppPrefKeys.cloudSynced);
    if (raw == null) return {};
    try {
      return Map<String, String>.from(jsonDecode(raw) as Map);
    } on Object {
      return {};
    }
  }

  Future<void> _writeSynced(Map<String, String> synced) => _ref
      .read(sharedPreferencesProvider)
      .setString(AppPrefKeys.cloudSynced, jsonEncode(synced));

  void _dispose() {
    _timer?.cancel();
    _life?.dispose();
    for (final s in _subs) {
      s.close();
    }
  }
}
