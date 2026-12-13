import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/common/widgets/form_ui.dart';
import 'package:its_time/common/widgets/planner_ui.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/modules/goals/goal.dart';
import 'package:its_time/modules/goals/goal_repository.dart';
import 'package:its_time/modules/planner/agenda.dart';
import 'package:its_time/modules/planner/planner_task.dart';
import 'package:its_time/modules/planner/task_repository.dart';
import 'package:its_time/utils/locale_formats.dart';

/// Design "TaskAdd": task, day and start, duration, priority, steps and
/// "Remind me". Pops with the deleted task after "Delete task".
class TaskEditScreen extends ConsumerStatefulWidget {
  const TaskEditScreen({
    super.key,
    this.taskId,
    this.day,
    this.pickStart = false,
  });

  /// Null for a new task.
  final String? taskId;

  /// Day for a new task (the planner's selected day).
  final DateTime? day;

  /// Opened from the Unscheduled tray: ask for a start time right away.
  final bool pickStart;

  @override
  ConsumerState<TaskEditScreen> createState() => _TaskEditScreenState();
}

class _TaskEditScreenState extends ConsumerState<TaskEditScreen> {
  static const _presets = [
    Duration(minutes: 30),
    Duration(hours: 1),
    Duration(hours: 1, minutes: 30),
  ];
  static const _remindOptions = <Duration?>[
    null,
    Duration.zero,
    Duration(minutes: 5),
    Duration(minutes: 10),
    Duration(minutes: 15),
    Duration(minutes: 30),
    Duration(hours: 1),
  ];

  late final PlannerTask _original;
  late final bool _isNew;
  late final TextEditingController _title;
  late DateTime _day;
  TimeOfDay? _time;
  late Duration _duration;
  late TaskPriority _priority;
  late List<TaskStep> _steps;
  final _stepControllers = <String, TextEditingController>{};
  final _stepFocus = <String, FocusNode>{};
  late Duration? _remindBefore;
  String? _goalId;

  @override
  void initState() {
    super.initState();
    final repo = ref.read(tasksProvider.notifier);
    final existing = widget.taskId == null ? null : repo.byId(widget.taskId!);
    _isNew = existing == null;
    _original = existing ?? repo.draft(day: widget.day);
    _title = TextEditingController(text: _original.title)
      ..addListener(() => setState(() {}));
    final start = _original.start;
    final fallbackDay = widget.day ?? AppUtils.now();
    _day = dayOf(start ?? fallbackDay);
    _time = start == null
        ? null
        : TimeOfDay(hour: start.hour, minute: start.minute);
    _duration = _original.duration;
    _priority = _original.priority;
    _steps = [..._original.steps];
    for (final s in _steps) {
      _stepControllers[s.id] = TextEditingController(text: s.text);
      _stepFocus[s.id] = FocusNode();
    }
    _remindBefore = _original.remindBefore;
    _goalId = _original.goalId;
    if (widget.pickStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _pickStart());
    }
  }

  @override
  void dispose() {
    _title.dispose();
    for (final c in _stepControllers.values) {
      c.dispose();
    }
    for (final f in _stepFocus.values) {
      f.dispose();
    }
    super.dispose();
  }

  bool get _canSave => _title.text.trim().isNotEmpty;

  DateTime? get _start => _time == null
      ? null
      : DateTime(_day.year, _day.month, _day.day, _time!.hour, _time!.minute);

  PlannerTask _edited() => _original.copyWith(
    title: _title.text.trim(),
    start: () => _start,
    duration: _duration,
    priority: _priority,
    steps: [
      for (final s in _steps)
        if (_stepControllers[s.id]!.text.trim().isNotEmpty)
          s.copyWith(text: _stepControllers[s.id]!.text.trim()),
    ],
    remindBefore: () => _remindBefore,
    goalId: () => _goalId,
  );

  Future<void> _save() async {
    if (!_canSave) return;
    await ref.read(tasksProvider.notifier).save(_edited());
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    await ref.read(tasksProvider.notifier).delete(_original.id);
    if (mounted) Navigator.of(context).pop(_original);
  }

  Future<void> _pickDay() async {
    final today = dayOf(AppUtils.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: _day.isBefore(today) ? _day : today,
      lastDate: DateTime(today.year + 5, 12, 31),
    );
    if (picked != null) setState(() => _day = picked);
  }

  /// "Set a time" or "No time" (unscheduled).
  Future<void> _pickStart() async {
    final l10n = context.l10n;
    final choice = await showOptionsSheet(
      context,
      title: l10n.starts,
      options: [l10n.setTime, l10n.noTime],
      selected: _time == null ? 1 : null,
    );
    if (!mounted || choice == null) return;
    if (choice == 1) {
      setState(() => _time = null);
      return;
    }
    final use24h = LocaleFormats.use24h(context);
    final picked = await showTimePicker(
      context: context,
      initialTime:
          _time ?? TimeOfDay.fromDateTime(_original.start ?? AppUtils.now()),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: use24h),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _time = picked);
  }

  Future<void> _pickCustomDuration() async {
    final t = context.tokens;
    var value = _duration;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: t.surface,
      barrierColor: t.scrim,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                context.l10n.duration,
                style: ts(18, FontWeight.w700, t.text),
              ),
              SizedBox(
                height: 180,
                child: CupertinoTimerPicker(
                  mode: CupertinoTimerPickerMode.hm,
                  minuteInterval: 5,
                  initialTimerDuration: Duration(
                    minutes: (_duration.inMinutes ~/ 5) * 5,
                  ),
                  onTimerDurationChanged: (d) => value = d,
                ),
              ),
              AppButton.primary(
                label: context.l10n.save,
                onTap: () => Navigator.pop(context, true),
              ),
            ],
          ),
        ),
      ),
    );
    if (ok == true && value >= const Duration(minutes: 5)) {
      setState(() => _duration = value);
    }
  }

  String _remindLabel(Duration? d) {
    final l10n = context.l10n;
    if (d == null) return l10n.none;
    if (d == Duration.zero) return l10n.remindAtStart;
    return l10n.remindBefore(LocaleFormats.duration(l10n, d));
  }

  Future<void> _pickRemind() async {
    final choice = await showOptionsSheet(
      context,
      title: context.l10n.remindMe,
      options: [for (final d in _remindOptions) _remindLabel(d)],
      selected: _remindOptions.indexOf(_remindBefore),
    );
    if (choice != null) setState(() => _remindBefore = _remindOptions[choice]);
  }

  Future<void> _pickGoal(List<Goal> goals) async {
    final l10n = context.l10n;
    final choice = await showOptionsSheet(
      context,
      title: l10n.partOfGoal,
      options: [l10n.none, for (final g in goals) g.title],
      selected: _goalId == null
          ? 0
          : goals.indexWhere((g) => g.id == _goalId) + 1,
    );
    if (choice != null) {
      setState(() => _goalId = choice == 0 ? null : goals[choice - 1].id);
    }
  }

  void _addStep() {
    final id =
        AppUtils.now().microsecondsSinceEpoch.toString() +
        _steps.length.toString();
    setState(() {
      _steps.add(TaskStep(id: id, text: ''));
      _stepControllers[id] = TextEditingController();
      _stepFocus[id] = FocusNode();
    });
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _stepFocus[id]?.requestFocus(),
    );
  }

  void _removeStep(TaskStep s) {
    setState(() => _steps.removeWhere((x) => x.id == s.id));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _stepControllers.remove(s.id)?.dispose();
      _stepFocus.remove(s.id)?.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final code = Localizations.localeOf(context).languageCode;
    final isPreset = _presets.contains(_duration);
    final goals = ref.watch(goalsProvider).active;

    return StatusBarStyle(
      child: Scaffold(
        backgroundColor: t.bg,
        body: Column(
          children: [
            ScreenHeader(
              title: _isNew ? l10n.newTask : l10n.editTask,
              onBack: () => Navigator.of(context).pop(),
              trailing: SaveTextButton(
                label: l10n.save,
                onTap: _canSave ? _save : null,
              ),
            ),
            Expanded(
              child: CustomScrollView(
                slivers: [
                  // The form scrolls; only the buttons fill the rest, so the
                  // reorderable steps list never has to report its height.
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 12,
                        children: [
                          LabeledField(
                            label: l10n.taskField,
                            gap: 6,
                            child: FormInput(
                              controller: _title,
                              autofocus: _isNew && !widget.pickStart,
                            ),
                          ),
                          Row(
                            spacing: 10,
                            children: [
                              Expanded(
                                child: PickerCard(
                                  icon: 'calendar',
                                  label: l10n.day,
                                  value: switch (code) {
                                    'en' => DateFormat('EEE, d MMM', code),
                                    _ => DateFormat.MMMEd(code),
                                  }.format(_day),
                                  onTap: _pickDay,
                                ),
                              ),
                              Expanded(
                                child: PickerCard(
                                  icon: 'clock',
                                  label: l10n.starts,
                                  value: _start == null
                                      ? l10n.noTime
                                      : LocaleFormats.formatTime(
                                          context,
                                          _start!,
                                        ),
                                  onTap: _pickStart,
                                ),
                              ),
                            ],
                          ),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final d in _presets)
                                AppChip(
                                  label: LocaleFormats.duration(l10n, d),
                                  selected: _duration == d,
                                  onTap: () => setState(() => _duration = d),
                                ),
                              AppChip(
                                label: isPreset
                                    ? l10n.custom
                                    : LocaleFormats.duration(l10n, _duration),
                                selected: !isPreset,
                                onTap: _pickCustomDuration,
                              ),
                            ],
                          ),
                          LabeledField(
                            label: l10n.priority,
                            child: Row(
                              spacing: 8,
                              children: [
                                for (final (p, label, color) in [
                                  (
                                    TaskPriority.low,
                                    l10n.priorityLow,
                                    AgendaColors.low,
                                  ),
                                  (
                                    TaskPriority.medium,
                                    l10n.priorityMedium,
                                    AgendaColors.priorityMedium,
                                  ),
                                  (
                                    TaskPriority.high,
                                    l10n.priorityHigh,
                                    AgendaColors.high,
                                  ),
                                ])
                                  Expanded(
                                    child: _PriorityOption(
                                      label: label,
                                      color: color,
                                      selected: _priority == p,
                                      onTap: () =>
                                          setState(() => _priority = p),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          LabeledField(
                            label: l10n.steps,
                            child: _StepsCard(
                              steps: _steps,
                              controllers: _stepControllers,
                              focus: _stepFocus,
                              onToggle: (s) => setState(() {
                                final i = _steps.indexOf(s);
                                _steps[i] = s.copyWith(done: !s.done);
                              }),
                              onRemove: _removeStep,
                              onReorder: (from, to) => setState(
                                () => _steps.insert(to, _steps.removeAt(from)),
                              ),
                              onAdd: _addStep,
                            ),
                          ),
                          AppCard(
                            clip: true,
                            child: Column(
                              children: [
                                // Hidden until there's a goal to pick.
                                if (goals.isNotEmpty) ...[
                                  SettingRow(
                                    icon: 'target',
                                    label: l10n.partOfGoal,
                                    value:
                                        goals
                                            .where((g) => g.id == _goalId)
                                            .firstOrNull
                                            ?.title ??
                                        l10n.none,
                                    onTap: () => _pickGoal(goals),
                                  ),
                                  const AppDivider(),
                                ],
                                SettingRow(
                                  icon: 'bell',
                                  label: l10n.remindMe,
                                  value: _remindLabel(_remindBefore),
                                  onTap: _pickRemind,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 12,
                        children: [
                          if (!_isNew)
                            DangerTextButton(
                              label: l10n.deleteTask,
                              onTap: _delete,
                            ),
                          if (_canSave)
                            AppButton.primary(
                              label: _isNew
                                  ? l10n.addToPlanner
                                  : l10n.saveChanges,
                              leadingIcon: 'check',
                              onTap: _save,
                            )
                          else
                            AppButton.disabled(
                              label: _isNew
                                  ? l10n.addToPlanner
                                  : l10n.saveChanges,
                              leadingIcon: 'check',
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Priority option: height 40, radius 12, 14/700 with an 8 px dot.
/// Selected: filled with its colour, white dot and text.
class _PriorityOption extends StatelessWidget {
  const _PriorityOption({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final fg = selected ? Colors.white : t.text;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: 40,
          decoration: BoxDecoration(
            color: selected ? color : t.surface,
            borderRadius: BorderRadius.circular(12),
            border: selected ? null : Border.all(color: t.border),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 6,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: selected ? Colors.white : color,
                  shape: BoxShape.circle,
                ),
              ),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ts(14, FontWeight.w700, fg),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Steps in a card: rows padding 10 14, tick box + text 15, dividers,
/// then "Add a step". Long-press to reorder, swipe to delete.
class _StepsCard extends StatelessWidget {
  const _StepsCard({
    required this.steps,
    required this.controllers,
    required this.focus,
    required this.onToggle,
    required this.onRemove,
    required this.onReorder,
    required this.onAdd,
  });

  final List<TaskStep> steps;
  final Map<String, TextEditingController> controllers;
  final Map<String, FocusNode> focus;
  final ValueChanged<TaskStep> onToggle;
  final ValueChanged<TaskStep> onRemove;
  final void Function(int from, int to) onReorder;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    return AppCard(
      clip: true,
      child: Column(
        children: [
          ReorderableListView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            onReorderItem: onReorder,
            proxyDecorator: (child, _, _) =>
                Material(color: t.surface, elevation: 4, child: child),
            children: [
              for (var i = 0; i < steps.length; i++)
                ReorderableDelayedDragStartListener(
                  key: ValueKey(steps[i].id),
                  index: i,
                  child: Dismissible(
                    key: ValueKey('d${steps[i].id}'),
                    direction: DismissDirection.endToStart,
                    onDismissed: (_) => onRemove(steps[i]),
                    background: Container(
                      color: t.dangerTint,
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: AppIcon('trash', size: 20, color: t.danger),
                    ),
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          child: Row(
                            spacing: 10,
                            children: [
                              CheckCircle(
                                done: steps[i].done,
                                label: steps[i].done
                                    ? l10n.markNotDone
                                    : l10n.markDone,
                                onTap: () => onToggle(steps[i]),
                              ),
                              Expanded(
                                child: TextField(
                                  controller: controllers[steps[i].id],
                                  focusNode: focus[steps[i].id],
                                  textCapitalization:
                                      TextCapitalization.sentences,
                                  textInputAction: TextInputAction.done,
                                  style:
                                      ts(
                                        15,
                                        FontWeight.w400,
                                        steps[i].done ? t.muted : t.text,
                                      ).copyWith(
                                        decoration: steps[i].done
                                            ? TextDecoration.lineThrough
                                            : null,
                                        decorationColor: t.muted,
                                      ),
                                  decoration: const InputDecoration(
                                    isCollapsed: true,
                                    border: InputBorder.none,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const AppDivider(),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          Semantics(
            button: true,
            child: InkWell(
              onTap: onAdd,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Row(
                  spacing: 10,
                  children: [
                    AppIcon(
                      'plus',
                      size: 18,
                      color: t.tintText,
                      strokeWidth: 2.5,
                    ),
                    Text(
                      l10n.addStep,
                      style: ts(15, FontWeight.w700, t.tintText),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
