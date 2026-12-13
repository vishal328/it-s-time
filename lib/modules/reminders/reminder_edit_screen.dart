import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/common/widgets/form_ui.dart';
import 'package:its_time/common/widgets/planner_ui.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/modules/reminders/reminder.dart';
import 'package:its_time/modules/reminders/reminder_repository.dart';
import 'package:its_time/utils/locale_formats.dart';

/// Design "ReminderEdit": title, details, when, date and time, repeat.
/// Pops with the deleted [Reminder] after "Delete reminder", so the list
/// can offer Undo.
class ReminderEditScreen extends ConsumerStatefulWidget {
  const ReminderEditScreen({super.key, this.reminderId});

  /// Null for a new reminder.
  final String? reminderId;

  @override
  ConsumerState<ReminderEditScreen> createState() => _ReminderEditScreenState();
}

class _ReminderEditScreenState extends ConsumerState<ReminderEditScreen> {
  late final Reminder _original;
  late final bool _isNew;
  late final TextEditingController _title;
  late final TextEditingController _details;
  final _titleFocus = FocusNode();
  late DateTime _date; // day only
  late TimeOfDay _time;
  late ReminderRepeat _repeat;

  @override
  void initState() {
    super.initState();
    final repo = ref.read(remindersProvider.notifier);
    final existing = widget.reminderId == null
        ? null
        : repo.byId(widget.reminderId!);
    _isNew = existing == null;
    _original = existing ?? repo.draft();
    _title = TextEditingController(text: _original.title)
      ..addListener(() => setState(() {}));
    _details = TextEditingController(text: _original.details);
    _titleFocus.addListener(() => setState(() {}));
    final at = _original.at;
    _date = DateTime(at.year, at.month, at.day);
    _time = TimeOfDay(hour: at.hour, minute: at.minute);
    _repeat = _original.repeat;
  }

  @override
  void dispose() {
    _title.dispose();
    _details.dispose();
    _titleFocus.dispose();
    super.dispose();
  }

  DateTime get _at =>
      DateTime(_date.year, _date.month, _date.day, _time.hour, _time.minute);

  bool get _isPast =>
      _repeat == ReminderRepeat.once && !_at.isAfter(AppUtils.now());

  bool get _canSave => _title.text.trim().isNotEmpty && !_isPast;

  DateTime get _today {
    final n = AppUtils.now();
    return DateTime(n.year, n.month, n.day);
  }

  /// "Sat, 5 Dec".
  String _shortDate(String code) => switch (code) {
    'en' => DateFormat('EEE, d MMM', code),
    _ => DateFormat.MMMEd(code),
  }.format(_date);

  Future<void> _save() async {
    if (!_canSave) return;
    final edited = _original.copyWith(
      title: _title.text.trim(),
      details: _details.text.trim(),
      at: _at,
      repeat: _repeat,
      // A new time makes a finished reminder active again.
      done: _at != _original.at ? false : null,
      completedAt: _at != _original.at ? () => null : null,
    );
    await ref.read(remindersProvider.notifier).save(edited);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    await ref.read(remindersProvider.notifier).delete(_original.id);
    if (mounted) Navigator.of(context).pop(_original);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date.isBefore(_today) ? _today : _date,
      firstDate: _today,
      lastDate: DateTime(_today.year + 5, 12, 31),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final use24h = LocaleFormats.use24h(context);
    final picked = await showTimePicker(
      context: context,
      initialTime: _time,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: use24h),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _time = picked);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final code = Localizations.localeOf(context).languageCode;
    final tomorrow = _today.add(const Duration(days: 1));
    final isToday = _date == _today;
    final isTomorrow = _date == tomorrow;

    return StatusBarStyle(
      child: Scaffold(
        backgroundColor: t.bg,
        body: Column(
          children: [
            ScreenHeader(
              title: _isNew ? l10n.newReminder : l10n.editReminder,
              onBack: () => Navigator.of(context).pop(),
              trailing: SaveTextButton(
                label: l10n.save,
                onTap: _canSave ? _save : null,
              ),
            ),
            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 14,
                        children: [
                          LabeledField(
                            label: l10n.reminderWhat,
                            gap: 6,
                            child: FormInput(
                              controller: _title,
                              focusNode: _titleFocus,
                              autofocus: _isNew,
                            ),
                          ),
                          LabeledField(
                            label: l10n.details,
                            gap: 6,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 6,
                              children: [
                                FormInput(controller: _details, lines: 2),
                                Text(
                                  l10n.optional,
                                  style: ts(12, FontWeight.w400, t.muted),
                                ),
                              ],
                            ),
                          ),
                          LabeledField(
                            label: l10n.when,
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                AppChip(
                                  label: l10n.today,
                                  selected: isToday,
                                  onTap: () => setState(() => _date = _today),
                                ),
                                AppChip(
                                  label: l10n.tomorrow,
                                  selected: isTomorrow,
                                  onTap: () => setState(() => _date = tomorrow),
                                ),
                                AppChip(
                                  label: !isToday && !isTomorrow
                                      ? _shortDate(code)
                                      : l10n.pickDate,
                                  selected: !isToday && !isTomorrow,
                                  onTap: _pickDate,
                                ),
                              ],
                            ),
                          ),
                          Row(
                            spacing: 10,
                            children: [
                              Expanded(
                                child: PickerCard(
                                  icon: 'calendar',
                                  label: l10n.date,
                                  value: _shortDate(code),
                                  onTap: _pickDate,
                                ),
                              ),
                              Expanded(
                                child: PickerCard(
                                  icon: 'clock',
                                  label: l10n.time,
                                  value: LocaleFormats.formatTime(context, _at),
                                  onTap: _pickTime,
                                ),
                              ),
                            ],
                          ),
                          LabeledField(
                            label: l10n.repeat,
                            child: Segmented<ReminderRepeat>(
                              options: [
                                (ReminderRepeat.once, l10n.repeatOnce),
                                (ReminderRepeat.daily, l10n.repeatDaily),
                                (ReminderRepeat.weekly, l10n.repeatWeekly),
                              ],
                              selected: _repeat,
                              onChanged: (v) => setState(() => _repeat = v),
                            ),
                          ),
                          if (_isPast)
                            Text(
                              l10n.timePassed,
                              style: ts(13, FontWeight.w400, t.danger),
                            ),
                          const Spacer(),
                          if (!_isNew)
                            DangerTextButton(
                              label: l10n.deleteReminder,
                              onTap: _delete,
                            ),
                          if (_canSave)
                            AppButton.primary(
                              label: l10n.saveReminder,
                              leadingIcon: 'check',
                              onTap: _save,
                            )
                          else
                            AppButton.disabled(
                              label: l10n.saveReminder,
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
