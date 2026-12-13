import 'package:flutter/foundation.dart';

enum TaskPriority { low, medium, high }

@immutable
class TaskStep {
  const TaskStep({required this.id, required this.text, this.done = false});

  final String id;
  final String text;
  final bool done;

  TaskStep copyWith({String? text, bool? done}) =>
      TaskStep(id: id, text: text ?? this.text, done: done ?? this.done);

  Map<String, dynamic> toJson() => {'id': id, 'text': text, 'done': done};

  factory TaskStep.fromJson(Map<String, dynamic> j) => TaskStep(
    id: j['id'] as String,
    text: j['text'] as String? ?? '',
    done: j['done'] as bool? ?? false,
  );

  @override
  bool operator ==(Object other) =>
      other is TaskStep &&
      other.id == id &&
      other.text == text &&
      other.done == done;

  @override
  int get hashCode => Object.hash(id, text, done);
}

/// A task on the planner. Without [start] it waits in the Unscheduled tray.
@immutable
class PlannerTask {
  const PlannerTask({
    required this.id,
    required this.notificationId,
    required this.title,
    this.start,
    this.duration = const Duration(hours: 1),
    this.priority = TaskPriority.medium,
    this.steps = const [],
    this.goalId,
    this.remindBefore = defaultRemindBefore,
    this.done = false,
    this.completedAt,
  });

  static const defaultRemindBefore = Duration(minutes: 10);

  final String id;

  /// Id of its "Remind me" notification (see `NotificationIds`).
  final int notificationId;
  final String title;
  final DateTime? start;
  final Duration duration;
  final TaskPriority priority;
  final List<TaskStep> steps;
  final String? goalId;

  /// Null: no reminder. Zero: at the start.
  final Duration? remindBefore;
  final bool done;
  final DateTime? completedAt;

  DateTime? get end => start?.add(duration);
  bool get scheduled => start != null;
  int get stepsDone => steps.where((s) => s.done).length;

  /// When "Remind me" rings, if it does.
  DateTime? get remindAt => start == null || remindBefore == null
      ? null
      : start!.subtract(remindBefore!);

  PlannerTask copyWith({
    String? title,
    DateTime? Function()? start,
    Duration? duration,
    TaskPriority? priority,
    List<TaskStep>? steps,
    String? Function()? goalId,
    Duration? Function()? remindBefore,
    bool? done,
    DateTime? Function()? completedAt,
  }) => PlannerTask(
    id: id,
    notificationId: notificationId,
    title: title ?? this.title,
    start: start != null ? start() : this.start,
    duration: duration ?? this.duration,
    priority: priority ?? this.priority,
    steps: steps ?? this.steps,
    goalId: goalId != null ? goalId() : this.goalId,
    remindBefore: remindBefore != null ? remindBefore() : this.remindBefore,
    done: done ?? this.done,
    completedAt: completedAt != null ? completedAt() : this.completedAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'nid': notificationId,
    'title': title,
    if (start != null) 'start': start!.toIso8601String(),
    'durationMin': duration.inMinutes,
    'priority': priority.name,
    'steps': [for (final s in steps) s.toJson()],
    if (goalId != null) 'goalId': goalId,
    'remindBeforeMin': remindBefore?.inMinutes,
    'done': done,
    if (completedAt != null) 'completedAt': completedAt!.toIso8601String(),
  };

  factory PlannerTask.fromJson(Map<String, dynamic> j) => PlannerTask(
    id: j['id'] as String,
    notificationId: j['nid'] as int,
    title: j['title'] as String? ?? '',
    start: j['start'] == null ? null : DateTime.parse(j['start'] as String),
    duration: Duration(minutes: j['durationMin'] as int? ?? 60),
    priority:
        TaskPriority.values.asNameMap()[j['priority']] ?? TaskPriority.medium,
    steps: [
      for (final s in (j['steps'] as List? ?? const []))
        TaskStep.fromJson(s as Map<String, dynamic>),
    ],
    goalId: j['goalId'] as String?,
    remindBefore: j['remindBeforeMin'] == null
        ? null
        : Duration(minutes: j['remindBeforeMin'] as int),
    done: j['done'] as bool? ?? false,
    completedAt: j['completedAt'] == null
        ? null
        : DateTime.parse(j['completedAt'] as String),
  );

  @override
  bool operator ==(Object other) =>
      other is PlannerTask &&
      other.id == id &&
      other.notificationId == notificationId &&
      other.title == title &&
      other.start == start &&
      other.duration == duration &&
      other.priority == priority &&
      listEquals(other.steps, steps) &&
      other.goalId == goalId &&
      other.remindBefore == remindBefore &&
      other.done == done &&
      other.completedAt == completedAt;

  @override
  int get hashCode => Object.hash(
    id,
    notificationId,
    title,
    start,
    duration,
    priority,
    Object.hashAll(steps),
    goalId,
    remindBefore,
    done,
    completedAt,
  );
}
