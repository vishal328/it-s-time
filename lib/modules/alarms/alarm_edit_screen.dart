import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/common/widgets/app_tab_bar.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/common/widgets/form_ui.dart';
import 'package:its_time/common/widgets/main_shell.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/modules/alarms/alarm_format.dart';
import 'package:its_time/modules/alarms/alarm_item.dart';
import 'package:its_time/modules/alarms/alarm_list_screen.dart';
import 'package:its_time/modules/alarms/alarm_repository.dart';
import 'package:its_time/modules/alarms/alarm_ring_screen.dart';
import 'package:its_time/modules/alarms/alarm_sound_screen.dart';
import 'package:its_time/modules/alarms/time_wheel.dart';
import 'package:its_time/utils/locale_formats.dart';
import 'package:its_time/services/telemetry/screen_tracking.dart';

/// Opens New alarm (or [id]'s editor). After a save outside the Alarms
/// tab, switches to it so the "Alarm set for…" toast shows there.
Future<void> openAlarmEditor(BuildContext context, {String? id}) async {
  final saved = await Navigator.of(context)
      .push<bool>(appRoute(AlarmEditScreen(alarmId: id)));
  if (saved != true || !context.mounted) return;
  final shell = MainShell.current;
  if (shell != null && shell.tab != AppTab.alarms) {
    Navigator.of(context).popUntil((r) => r.isFirst);
    shell.select(AppTab.alarms);
  }
}

/// Design "AlarmEdit": time wheel, "Rings in", repeat presets and days,
/// label, sound / vibrate / snooze, and Preview alarm.
class AlarmEditScreen extends ConsumerStatefulWidget {
  const AlarmEditScreen({super.key, this.alarmId});

  /// Null for a new alarm.
  final String? alarmId;

  @override
  ConsumerState<AlarmEditScreen> createState() => _AlarmEditScreenState();
}

class _AlarmEditScreenState extends ConsumerState<AlarmEditScreen> {
  late final AlarmItem _original;
  late final bool _isNew;
  late int _hour;
  late int _minute;
  late Set<int> _days;
  late bool _vibrate;
  late int _snooze;
  late AlarmSound _sound;
  final _label = TextEditingController();
  Timer? _tick;
  bool _labelSet = false;

  @override
  void initState() {
    super.initState();
    final repo = ref.read(alarmsProvider.notifier);
    final existing = widget.alarmId == null ? null : repo.byId(widget.alarmId!);
    _isNew = existing == null;
    _original = existing ?? repo.draft(hour: 6, minute: 30);
    _hour = _original.hour;
    _minute = _original.minute;
    _days = {..._original.days};
    _vibrate = _original.vibrate;
    _snooze = _original.snoozeMinutes;
    _sound = _original.sound;
    _tick = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_labelSet) {
      // Shown as "Alarm" until the user names it.
      _label.text = AlarmFormat.label(context.l10n, _original);
      _labelSet = true;
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    _label.dispose();
    super.dispose();
  }

  AlarmItem get _edited {
    final text = _label.text.trim();
    return _original
        .copyWith(
          hour: _hour,
          minute: _minute,
          days: _days,
          label: text == context.l10n.alarm ? '' : text,
          vibrate: _vibrate,
          snoozeMinutes: _snooze,
        )
        .withSound(_sound);
  }

  Future<void> _save() async {
    HapticFeedback.lightImpact();
    final alarm = _edited;
    await ref.read(alarmsProvider.notifier).save(alarm);
    final saved = ref.read(alarmsProvider.notifier).byId(alarm.id) ?? alarm;
    ref
        .read(alarmSavedProvider.notifier)
        .show(AlarmSavedEvent(saved, previous: _isNew ? null : _original));
    if (mounted) Navigator.of(context).pop(true);
  }

  Future<void> _pickSound() async {
    final picked = await Navigator.of(context)
        .push<AlarmSound>(appRoute(AlarmSoundScreen(initial: _sound)));
    if (picked != null && mounted) setState(() => _sound = picked);
  }

  Future<void> _pickSnooze() async {
    final l10n = context.l10n;
    final i = await showOptionsSheet(
      context,
      title: l10n.snooze,
      options: [for (final m in snoozeChoices) l10n.durationMin(m)],
      selected: snoozeChoices.indexOf(_snooze),
    );
    if (i != null && mounted) setState(() => _snooze = snoozeChoices[i]);
  }

  void _preview() {
    final alarm = _edited;
    Navigator.of(context).push(
      appRoute<void>(
        AlarmRingScreen.preview(alarm: alarm),
        fullscreenDialog: true,
      ),
    );
  }

  void _toggleDay(int d) {
    HapticFeedback.selectionClick();
    setState(() {
      _days = _days.contains(d) ? ({..._days}..remove(d)) : {..._days, d};
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final now = AppUtils.now();
    final draft = _original.copyWith(
      hour: _hour,
      minute: _minute,
      days: _days,
      enabled: true,
      snoozedUntil: () => null,
      skipDate: () => null,
    );
    final at = draft.nextRing(now);
    final preset = AlarmPreset.of(_days);
    final probe = LocaleFormats.time(context, DateTime(2024, 1, 1, 9));

    return StatusBarStyle(
      child: Scaffold(
        backgroundColor: t.bg,
        body: Column(
          children: [
            ScreenHeader(
              title: _isNew ? l10n.newAlarm : l10n.editAlarm,
              onBack: () => Navigator.of(context).pop(),
              trailing: SaveTextButton(label: l10n.save, onTap: _save),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  16,
                  6,
                  16,
                  24 + MediaQuery.paddingOf(context).bottom,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12,
                  children: [
                    AppCard(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: TimeWheel(
                        hour: _hour,
                        minute: _minute,
                        use24h: LocaleFormats.use24h(context),
                        am: l10n.timeAm,
                        pm: l10n.timePm,
                        periodFirst: probe.periodFirst,
                        onChanged: (h, m) => setState(() {
                          _hour = h;
                          _minute = m;
                        }),
                      ),
                    ),
                    if (at != null)
                      Semantics(
                        liveRegion: true,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          spacing: 6,
                          children: [
                            AppIcon('clock', size: 16, color: t.tintText),
                            Flexible(
                              child: Text(
                                l10n.ringsInText(
                                  AlarmFormat.left(l10n, now, at),
                                ),
                                textAlign: TextAlign.center,
                                style: ts(14, FontWeight.w600, t.tintText),
                              ),
                            ),
                          ],
                        ),
                      ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final (p, label) in [
                          (AlarmPreset.once, l10n.repeatOnce),
                          (AlarmPreset.weekdays, l10n.daysWeekdays),
                          (AlarmPreset.everyDay, l10n.everyDay),
                        ])
                          AppChip(
                            label: label,
                            selected: preset == p,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _days = {...p.days});
                            },
                          ),
                      ],
                    ),
                    DaySquares(days: _days, onToggle: _toggleDay),
                    LabeledField(
                      label: l10n.fieldLabel,
                      gap: 6,
                      child: FormInput(controller: _label),
                    ),
                    AppCard(
                      clip: true,
                      child: Column(
                        children: [
                          SettingRow(
                            icon: 'music',
                            label: l10n.sound,
                            value: AlarmFormat.soundName(l10n, _sound),
                            onTap: _pickSound,
                          ),
                          const AppDivider(),
                          SettingRow(
                            icon: 'vibrate',
                            label: l10n.vibrate,
                            trailing: AppSwitch(
                              value: _vibrate,
                              label: l10n.vibrate,
                              onChanged: (v) => setState(() => _vibrate = v),
                            ),
                          ),
                          const AppDivider(),
                          SettingRow(
                            icon: 'snooze',
                            label: l10n.snooze,
                            value: l10n.durationMin(_snooze),
                            onTap: _pickSnooze,
                          ),
                        ],
                      ),
                    ),
                    AppButton.secondary(
                      label: l10n.previewAlarm,
                      leadingIcon: 'play',
                      height: 50,
                      onTap: _preview,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Seven 40×40 day squares, radius 13, 14/700, spread across the row:
/// selected primary with a white letter, the rest surface with a border.
class DaySquares extends StatelessWidget {
  const DaySquares({super.key, required this.days, required this.onToggle});

  final Set<int> days;
  final ValueChanged<int> onToggle;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final letters = AlarmFormat.dayLetters(context);
    final names = AlarmFormat.dayNames(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (var d = 1; d <= 7; d++)
          Semantics(
            button: true,
            selected: days.contains(d),
            label: names[d - 1],
            excludeSemantics: true,
            child: GestureDetector(
              onTap: () => onToggle(d),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: days.contains(d) ? t.primary : t.surface,
                  borderRadius: BorderRadius.circular(13),
                  border: days.contains(d) ? null : Border.all(color: t.border),
                ),
                child: Text(
                  letters[d - 1],
                  style: ts(
                    14,
                    FontWeight.w700,
                    days.contains(d) ? t.onPrimary : t.text,
                    height: 1,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
