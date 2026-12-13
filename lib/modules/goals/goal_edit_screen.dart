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
import 'package:its_time/utils/locale_formats.dart';

/// Design "GoalEdit": goal, type, days, icon, "Remind me" and "Track my
/// streak". Pops with the deleted goal after "Delete goal".
class GoalEditScreen extends ConsumerStatefulWidget {
  const GoalEditScreen({super.key, this.goalId});

  final String? goalId;

  @override
  ConsumerState<GoalEditScreen> createState() => _GoalEditScreenState();
}

class _GoalEditScreenState extends ConsumerState<GoalEditScreen> {
  late final Goal _original;
  late final bool _isNew;
  late final TextEditingController _title;
  late GoalType _type;
  late GoalKind _kind;
  late Set<int> _weekdays;
  late int _timesAWeek;
  late DateTime _date;
  late String _icon;
  int? _remindAt;
  late bool _trackStreak;

  @override
  void initState() {
    super.initState();
    final repo = ref.read(goalsProvider.notifier);
    final existing = widget.goalId == null ? null : repo.byId(widget.goalId!);
    _isNew = existing == null;
    _original = existing ?? repo.draft();
    _title = TextEditingController(text: _original.title)
      ..addListener(() => setState(() {}));
    _type = _original.type;
    _kind = _original.kind;
    _weekdays = {..._original.weekdays};
    _timesAWeek = _original.type == GoalType.weeklyTarget
        ? _original.target
        : 5;
    final now = AppUtils.now();
    _date = _original.date ?? DateTime(now.year, now.month, now.day);
    _icon = _original.icon;
    _remindAt = _original.remindAtMinutes;
    _trackStreak = _original.trackStreak;
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  (int, String)? get _countable => parseCount(_title.text);

  bool get _canSave =>
      _title.text.trim().isNotEmpty &&
      (_type != GoalType.dailyHabit || _weekdays.isNotEmpty);

  Goal _edited() {
    final code = Localizations.localeOf(context).languageCode;
    final count = _kind == GoalKind.count ? _countable : null;
    final kind = _kind == GoalKind.count && count == null
        ? GoalKind.check
        : _kind;
    return _original.copyWith(
      title: _title.text.trim(),
      type: _type,
      kind: kind,
      weekdays: _weekdays,
      target: switch (_type) {
        GoalType.weeklyTarget => _timesAWeek,
        _ => count?.$1 ?? 1,
      },
      unit: count?.$2 ?? '',
      unitOne: count == null ? '' : singularUnit(count.$2, code),
      icon: _icon,
      remindAtMinutes: () => _remindAt,
      trackStreak: _trackStreak,
      date: () => _type == GoalType.oneTime ? _date : null,
    );
  }

  Future<void> _save() async {
    if (!_canSave) return;
    await ref.read(goalsProvider.notifier).save(_edited());
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    await ref.read(goalsProvider.notifier).delete(_original.id);
    if (mounted) Navigator.of(context).pop(_original);
  }

  Future<void> _pickRemind() async {
    final l10n = context.l10n;
    final choice = await showOptionsSheet(
      context,
      title: l10n.remindMe,
      options: [l10n.setTime, l10n.off],
      selected: _remindAt == null ? 1 : null,
    );
    if (!mounted || choice == null) return;
    if (choice == 1) {
      setState(() => _remindAt = null);
      return;
    }
    final use24h = LocaleFormats.use24h(context);
    final initial = _remindAt ?? 19 * 60 + 30;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: initial ~/ 60, minute: initial % 60),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: use24h),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() => _remindAt = picked.hour * 60 + picked.minute);
    }
  }

  Future<void> _pickDate() async {
    final now = AppUtils.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _date.isBefore(today) ? today : _date,
      firstDate: today,
      lastDate: DateTime(today.year + 5, 12, 31),
    );
    if (picked != null) setState(() => _date = picked);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final code = Localizations.localeOf(context).languageCode;
    final countable = _countable;
    final remindTime = _remindAt == null
        ? null
        : DateTime(2000, 1, 1, _remindAt! ~/ 60, _remindAt! % 60);

    final form = <Widget>[
      LabeledField(
        label: l10n.whatsYourGoal,
        gap: 6,
        child: FormInput(controller: _title, autofocus: _isNew),
      ),
      if (countable != null && _type == GoalType.dailyHabit)
        Align(
          alignment: Alignment.centerLeft,
          child: AppChip(
            label: l10n.countIt(countable.$1, countable.$2),
            icon: 'plus',
            selected: _kind == GoalKind.count,
            onTap: () => setState(
              () => _kind = _kind == GoalKind.count
                  ? GoalKind.check
                  : GoalKind.count,
            ),
          ),
        ),
      LabeledField(
        label: l10n.goalType,
        child: Segmented<GoalType>(
          options: [
            (GoalType.dailyHabit, l10n.dailyHabit),
            (GoalType.weeklyTarget, l10n.weeklyTarget),
            (GoalType.oneTime, l10n.oneTime),
          ],
          selected: _type,
          onChanged: (v) => setState(() => _type = v),
        ),
      ),
      switch (_type) {
        GoalType.dailyHabit => LabeledField(
          label: l10n.whichDays,
          child: _DayPicker(
            selected: _weekdays,
            code: code,
            onToggle: (d) => setState(
              () => _weekdays.contains(d)
                  ? _weekdays.remove(d)
                  : _weekdays.add(d),
            ),
          ),
        ),
        GoalType.weeklyTarget => AppCard(
          child: _StepperRow(
            label: l10n.timesAWeek,
            value: _timesAWeek,
            onChanged: (v) => setState(() => _timesAWeek = v.clamp(1, 7)),
          ),
        ),
        GoalType.oneTime => PickerCard(
          icon: 'calendar',
          label: l10n.date,
          value: switch (code) {
            'en' => DateFormat('EEE, d MMM', code),
            _ => DateFormat.MMMEd(code),
          }.format(_date),
          onTap: _pickDate,
        ),
      },
      LabeledField(
        label: l10n.goalIcon,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final icon in GoalIcons.all)
              _IconChoice(
                icon: icon,
                selected: _icon == icon,
                onTap: () => setState(() => _icon = icon),
              ),
          ],
        ),
      ),
      AppCard(
        clip: true,
        child: Column(
          children: [
            SettingRow(
              icon: 'bell',
              label: l10n.remindMe,
              value: remindTime == null
                  ? l10n.off
                  : LocaleFormats.formatTime(context, remindTime),
              onTap: _pickRemind,
            ),
            const AppDivider(),
            SettingRow(
              icon: 'flame',
              label: l10n.trackStreak,
              trailing: AppSwitch(
                value: _trackStreak,
                label: l10n.trackStreak,
                onChanged: (v) => setState(() => _trackStreak = v),
              ),
            ),
          ],
        ),
      ),
      if (_remindAt != null)
        Row(
          spacing: 8,
          children: [
            AppIcon('info', size: 16, color: t.muted),
            Expanded(
              child: Text(
                l10n.goalReminderInfo,
                style: ts(13, FontWeight.w400, t.muted),
              ),
            ),
          ],
        ),
    ];

    return StatusBarStyle(
      child: Scaffold(
        backgroundColor: t.bg,
        body: Column(
          children: [
            ScreenHeader(
              title: _isNew ? l10n.newGoal : l10n.editGoal,
              onBack: () => Navigator.of(context).pop(),
              trailing: SaveTextButton(
                label: l10n.save,
                onTap: _canSave ? _save : null,
              ),
            ),
            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 14,
                        children: form,
                      ),
                    ),
                  ),
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 12,
                        children: [
                          if (!_isNew)
                            DangerTextButton(
                              label: l10n.deleteGoal,
                              onTap: _delete,
                            ),
                          if (_canSave)
                            AppButton.primary(
                              label: l10n.saveGoal,
                              leadingIcon: 'check',
                              onTap: _save,
                            )
                          else
                            AppButton.disabled(
                              label: l10n.saveGoal,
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

/// 7 squares 40x40, radius 13, 14/700, spaced between. Selected primary.
class _DayPicker extends StatelessWidget {
  const _DayPicker({
    required this.selected,
    required this.code,
    required this.onToggle,
  });

  final Set<int> selected;
  final String code;
  final ValueChanged<int> onToggle;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    // 1 Jan 2024 was a Monday.
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (var d = 1; d <= 7; d++)
          Semantics(
            button: true,
            selected: selected.contains(d),
            label: DateFormat.EEEE(code).format(DateTime(2024, 1, d)),
            excludeSemantics: true,
            child: GestureDetector(
              onTap: () => onToggle(d),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected.contains(d) ? t.primary : t.surface,
                  borderRadius: BorderRadius.circular(13),
                  border: selected.contains(d)
                      ? null
                      : Border.all(color: t.border),
                ),
                child: Text(
                  DateFormat('EEEEE', code).format(DateTime(2024, 1, d)),
                  style: ts(
                    14,
                    FontWeight.w700,
                    selected.contains(d) ? t.onPrimary : t.text,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Icon tile 46x46 (radius 15); selected has a 2.5 px outline in its
/// colour, 2 px out.
class _IconChoice extends StatelessWidget {
  const _IconChoice({
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = GoalIcons.colorOf(icon);
    return Semantics(
      button: true,
      selected: selected,
      label: icon,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 46,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: c.withAlpha(0x22),
                borderRadius: BorderRadius.circular(15),
              ),
              child: AppIcon(icon, size: 22, color: c),
            ),
            // Outline 2.5 px wide, 2 px outside the tile.
            if (selected)
              Positioned(
                left: -4.5,
                top: -4.5,
                right: -4.5,
                bottom: -4.5,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(19.5),
                      border: Border.all(color: c, width: 2.5),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// "Times a week" with − and + (setting row style).
class _StepperRow extends StatelessWidget {
  const _StepperRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    Widget button(String icon, String semantics, int delta) => Semantics(
      button: true,
      label: semantics,
      excludeSemantics: true,
      child: Material(
        color: t.tint,
        borderRadius: BorderRadius.circular(11),
        child: InkWell(
          borderRadius: BorderRadius.circular(11),
          onTap: () => onChanged(value + delta),
          child: SizedBox.square(
            dimension: 36,
            child: Center(child: AppIcon(icon, size: 18, color: t.tintText)),
          ),
        ),
      ),
    );
    return Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        spacing: 14,
        children: [
          const IconTile(icon: 'repeat', size: 36, radius: 11, iconSize: 18),
          Expanded(child: Text(label, style: ts(16, FontWeight.w600, t.text))),
          button('minus', l10n.decrease, -1),
          SizedBox(
            width: 20,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: ts(16, FontWeight.w700, t.text),
            ),
          ),
          button('plus', l10n.increase, 1),
        ],
      ),
    );
  }
}
