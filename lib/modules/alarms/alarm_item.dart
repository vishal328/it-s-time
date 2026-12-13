import 'dart:convert';

import 'package:flutter/foundation.dart';

/// Where an alarm's sound comes from.
enum AlarmSoundKind {
  /// The phone's own alarm sound. Alarms saved before sounds existed.
  system,

  /// A tone bundled with the app ([BuiltInTone]).
  tone,

  /// A song the user picked, copied into the app's documents folder.
  file,
}

/// "Once", "Weekdays", "Every day": the quick choices above the day squares.
enum AlarmPreset {
  once({}),
  weekdays({1, 2, 3, 4, 5}),
  everyDay({1, 2, 3, 4, 5, 6, 7});

  const AlarmPreset(this.days);

  /// ISO weekdays (1 = Monday … 7 = Sunday) the preset selects.
  final Set<int> days;

  /// The preset these [days] match, if any.
  static AlarmPreset? of(Set<int> days) {
    for (final p in values) {
      if (setEquals(p.days, days)) return p;
    }
    return null;
  }
}

/// Snooze lengths offered on New alarm.
const snoozeChoices = [5, 10, 15, 20];

/// A clock alarm. Repeats on [days] (ISO weekdays); rings once when empty.
@immutable
class AlarmItem {
  const AlarmItem({
    required this.id,
    required this.notificationId,
    required this.hour,
    required this.minute,
    this.days = const {},
    this.label = '',
    this.enabled = true,
    this.vibrate = true,
    this.snoozeMinutes = 5,
    this.soundKind = AlarmSoundKind.system,
    this.toneId,
    this.filePath,
    this.fileName,
    this.fileDurationMs,
    this.startMs = 0,
    this.trimmedPath,
    this.volume = 0.75,
    this.fadeIn = true,
    this.snoozedUntil,
    this.skipDate,
    this.armedFor,
    required this.createdAt,
  });

  final String id;

  /// The `alarm` plugin's id (200 000 – 299 999).
  final int notificationId;
  final int hour;
  final int minute;
  final Set<int> days;

  /// The user's name for it; empty shows "Alarm".
  final String label;
  final bool enabled;
  final bool vibrate;
  final int snoozeMinutes;

  final AlarmSoundKind soundKind;

  /// [BuiltInTone.id] when [soundKind] is [AlarmSoundKind.tone].
  final String? toneId;

  /// Copied song, relative to the app's documents folder (the `alarm`
  /// plugin resolves it there; the absolute path changes between iOS
  /// app updates).
  final String? filePath;

  /// The song's name as picked, e.g. "Morning vibes.mp3".
  final String? fileName;
  final int? fileDurationMs;

  /// "Start from the best part", in ms from the song's start.
  final int startMs;

  /// Copy of the song starting at [startMs], relative like [filePath].
  /// Null when [startMs] is 0 or trimming isn't available.
  final String? trimmedPath;

  /// Alarm volume, 0–1.
  final double volume;

  /// "Get louder slowly": fade in over 30 s.
  final bool fadeIn;

  /// Snoozed: rings again at this time instead of the next occurrence.
  final DateTime? snoozedUntil;

  /// "Turn off for today": the day (midnight) whose occurrence is skipped.
  final DateTime? skipDate;

  /// The time last handed to the `alarm` plugin, so a one-off alarm that
  /// rang while the app was closed can be switched off on the next start.
  final DateTime? armedFor;

  final DateTime createdAt;

  bool get repeats => days.isNotEmpty;

  /// The path the `alarm` plugin should play: the trimmed copy when there
  /// is one, else the song.
  String? get playPath => trimmedPath ?? filePath;

  /// The next time this rings after [now], or null when it's off.
  DateTime? nextRing(DateTime now) {
    if (!enabled) return null;
    final snooze = snoozedUntil;
    if (snooze != null && snooze.isAfter(now)) return snooze;
    final today = DateTime(now.year, now.month, now.day);
    for (var i = 0; i <= 7; i++) {
      final day = DateTime(today.year, today.month, today.day + i);
      final at = DateTime(day.year, day.month, day.day, hour, minute);
      if (!at.isAfter(now)) continue;
      if (repeats && !days.contains(day.weekday)) continue;
      if (repeats && _sameDay(skipDate, day)) continue;
      return at;
    }
    return null;
  }

  AlarmItem copyWith({
    int? hour,
    int? minute,
    Set<int>? days,
    String? label,
    bool? enabled,
    bool? vibrate,
    int? snoozeMinutes,
    AlarmSoundKind? soundKind,
    String? toneId,
    String? filePath,
    String? fileName,
    int? fileDurationMs,
    int? startMs,
    String? Function()? trimmedPath,
    double? volume,
    bool? fadeIn,
    DateTime? Function()? snoozedUntil,
    DateTime? Function()? skipDate,
    DateTime? Function()? armedFor,
  }) => AlarmItem(
    id: id,
    notificationId: notificationId,
    hour: hour ?? this.hour,
    minute: minute ?? this.minute,
    days: days ?? this.days,
    label: label ?? this.label,
    enabled: enabled ?? this.enabled,
    vibrate: vibrate ?? this.vibrate,
    snoozeMinutes: snoozeMinutes ?? this.snoozeMinutes,
    soundKind: soundKind ?? this.soundKind,
    toneId: toneId ?? this.toneId,
    filePath: filePath ?? this.filePath,
    fileName: fileName ?? this.fileName,
    fileDurationMs: fileDurationMs ?? this.fileDurationMs,
    startMs: startMs ?? this.startMs,
    trimmedPath: trimmedPath != null ? trimmedPath() : this.trimmedPath,
    volume: volume ?? this.volume,
    fadeIn: fadeIn ?? this.fadeIn,
    snoozedUntil: snoozedUntil != null ? snoozedUntil() : this.snoozedUntil,
    skipDate: skipDate != null ? skipDate() : this.skipDate,
    armedFor: armedFor != null ? armedFor() : this.armedFor,
    createdAt: createdAt,
  );

  /// This alarm with [sound]'s choice (kind, tone or song, start point).
  AlarmItem withSound(AlarmSound sound) => AlarmItem(
    id: id,
    notificationId: notificationId,
    hour: hour,
    minute: minute,
    days: days,
    label: label,
    enabled: enabled,
    vibrate: vibrate,
    snoozeMinutes: snoozeMinutes,
    soundKind: sound.kind,
    toneId: sound.toneId,
    filePath: sound.filePath,
    fileName: sound.fileName,
    fileDurationMs: sound.durationMs,
    startMs: sound.startMs,
    trimmedPath: sound.trimmedPath,
    volume: sound.volume,
    fadeIn: sound.fadeIn,
    snoozedUntil: snoozedUntil,
    skipDate: skipDate,
    armedFor: armedFor,
    createdAt: createdAt,
  );

  /// The sound part of this alarm, for the Alarm sound screen.
  AlarmSound get sound => AlarmSound(
    kind: soundKind,
    toneId: toneId,
    filePath: filePath,
    fileName: fileName,
    durationMs: fileDurationMs,
    startMs: startMs,
    trimmedPath: trimmedPath,
    volume: volume,
    fadeIn: fadeIn,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'notificationId': notificationId,
    'hour': hour,
    'minute': minute,
    'days': (days.toList()..sort()),
    'label': label,
    'enabled': enabled,
    'vibrate': vibrate,
    'snoozeMinutes': snoozeMinutes,
    'soundKind': soundKind.name,
    'toneId': ?toneId,
    'filePath': ?filePath,
    'fileName': ?fileName,
    'fileDurationMs': ?fileDurationMs,
    'startMs': startMs,
    'trimmedPath': ?trimmedPath,
    'volume': volume,
    'fadeIn': fadeIn,
    'snoozedUntil': ?snoozedUntil?.toIso8601String(),
    'skipDate': ?skipDate?.toIso8601String(),
    'armedFor': ?armedFor?.toIso8601String(),
    'createdAt': createdAt.toIso8601String(),
  };

  /// Alarms saved before sounds existed load with the system sound.
  factory AlarmItem.fromJson(Map<String, dynamic> j) {
    DateTime? date(String key) {
      final v = j[key];
      return v is String ? DateTime.tryParse(v) : null;
    }

    return AlarmItem(
      id: j['id'] as String,
      notificationId: j['notificationId'] as int,
      hour: j['hour'] as int,
      minute: j['minute'] as int,
      days: {for (final d in (j['days'] as List? ?? const [])) d as int},
      label: j['label'] as String? ?? '',
      enabled: j['enabled'] as bool? ?? true,
      vibrate: j['vibrate'] as bool? ?? true,
      snoozeMinutes: j['snoozeMinutes'] as int? ?? 5,
      soundKind:
          AlarmSoundKind.values.asNameMap()[j['soundKind']] ??
          AlarmSoundKind.system,
      toneId: j['toneId'] as String?,
      filePath: j['filePath'] as String?,
      fileName: j['fileName'] as String?,
      fileDurationMs: j['fileDurationMs'] as int?,
      startMs: j['startMs'] as int? ?? 0,
      trimmedPath: j['trimmedPath'] as String?,
      volume: (j['volume'] as num?)?.toDouble() ?? 0.75,
      fadeIn: j['fadeIn'] as bool? ?? true,
      snoozedUntil: date('snoozedUntil'),
      skipDate: date('skipDate'),
      armedFor: date('armedFor'),
      createdAt: date('createdAt') ?? DateTime(2026),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AlarmItem && jsonEncode(other.toJson()) == jsonEncode(toJson());

  @override
  int get hashCode => jsonEncode(toJson()).hashCode;
}

/// The sound chosen on the Alarm sound screen.
@immutable
class AlarmSound {
  const AlarmSound({
    this.kind = AlarmSoundKind.system,
    this.toneId,
    this.filePath,
    this.fileName,
    this.durationMs,
    this.startMs = 0,
    this.trimmedPath,
    this.volume = 0.75,
    this.fadeIn = true,
  });

  /// New alarms start on the first built-in tone.
  static const initial = AlarmSound(
    kind: AlarmSoundKind.tone,
    toneId: BuiltInTone.morningBreezeId,
  );

  final AlarmSoundKind kind;
  final String? toneId;
  final String? filePath;
  final String? fileName;
  final int? durationMs;
  final int startMs;
  final String? trimmedPath;
  final double volume;
  final bool fadeIn;

  AlarmSound copyWith({
    int? startMs,
    String? Function()? trimmedPath,
    double? volume,
    bool? fadeIn,
  }) => AlarmSound(
    kind: kind,
    toneId: toneId,
    filePath: filePath,
    fileName: fileName,
    durationMs: durationMs,
    startMs: startMs ?? this.startMs,
    trimmedPath: trimmedPath != null ? trimmedPath() : this.trimmedPath,
    volume: volume ?? this.volume,
    fadeIn: fadeIn ?? this.fadeIn,
  );

  /// [tone] with this sound's volume and fade.
  AlarmSound withTone(BuiltInTone tone) => AlarmSound(
    kind: AlarmSoundKind.tone,
    toneId: tone.id,
    volume: volume,
    fadeIn: fadeIn,
  );

  /// [song] with this sound's volume and fade.
  AlarmSound withSong(RecentSong song) => AlarmSound(
    kind: AlarmSoundKind.file,
    filePath: song.path,
    fileName: song.name,
    durationMs: song.durationMs,
    startMs: song.startMs,
    trimmedPath: song.trimmedPath,
    volume: volume,
    fadeIn: fadeIn,
  );

  @override
  bool operator ==(Object other) =>
      other is AlarmSound &&
      other.kind == kind &&
      other.toneId == toneId &&
      other.filePath == filePath &&
      other.fileName == fileName &&
      other.durationMs == durationMs &&
      other.startMs == startMs &&
      other.trimmedPath == trimmedPath &&
      other.volume == volume &&
      other.fadeIn == fadeIn;

  @override
  int get hashCode => Object.hash(
    kind,
    toneId,
    filePath,
    fileName,
    durationMs,
    startMs,
    trimmedPath,
    volume,
    fadeIn,
  );
}

/// A tone bundled in `assets/tones/`.
@immutable
class BuiltInTone {
  const BuiltInTone._(this.id, this.icon);

  static const morningBreezeId = 'morning_breeze';

  static const morningBreeze = BuiltInTone._(morningBreezeId, 'wind');
  static const softBells = BuiltInTone._('soft_bells', 'bell');
  static const classicBeep = BuiltInTone._('classic_beep', 'alarm');

  static const all = [morningBreeze, softBells, classicBeep];

  final String id;
  final String icon;

  /// Flutter asset path, which the `alarm` plugin also accepts.
  String get asset => 'assets/tones/$id.mp3';

  static BuiltInTone? byId(String? id) {
    for (final t in all) {
      if (t.id == id) return t;
    }
    return null;
  }
}

/// A song picked before, for the "Your music" list (newest first, 5 kept).
@immutable
class RecentSong {
  const RecentSong({
    required this.path,
    required this.name,
    this.durationMs,
    this.startMs = 0,
    this.trimmedPath,
  });

  /// Relative to the documents folder.
  final String path;
  final String name;
  final int? durationMs;
  final int startMs;
  final String? trimmedPath;

  RecentSong copyWith({int? startMs, String? Function()? trimmedPath}) =>
      RecentSong(
        path: path,
        name: name,
        durationMs: durationMs,
        startMs: startMs ?? this.startMs,
        trimmedPath: trimmedPath != null ? trimmedPath() : this.trimmedPath,
      );

  Map<String, dynamic> toJson() => {
    'path': path,
    'name': name,
    'durationMs': ?durationMs,
    'startMs': startMs,
    'trimmedPath': ?trimmedPath,
  };

  factory RecentSong.fromJson(Map<String, dynamic> j) => RecentSong(
    path: j['path'] as String,
    name: j['name'] as String,
    durationMs: j['durationMs'] as int?,
    startMs: j['startMs'] as int? ?? 0,
    trimmedPath: j['trimmedPath'] as String?,
  );

  @override
  bool operator ==(Object other) =>
      other is RecentSong && mapEquals(other.toJson(), toJson());

  @override
  int get hashCode => Object.hashAll(toJson().values.map((v) => '$v'));
}

bool _sameDay(DateTime? a, DateTime b) =>
    a != null && a.year == b.year && a.month == b.month && a.day == b.day;

/// Time between [now] and [at], for "Rings in 9 h 32 min". Counted in
/// whole minutes, rounding up, so an alarm 9 h 31 min 20 s away reads
/// "9 h 32 min" like a phone clock.
Duration ringsInDuration(DateTime now, DateTime at) {
  final secs = at.difference(now).inSeconds;
  if (secs <= 0) return Duration.zero;
  return Duration(minutes: (secs + 59) ~/ 60);
}
