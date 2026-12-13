import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart' show MarkerLayer;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/common/widgets/form_ui.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/modules/alarms/alarm_format.dart';
import 'package:its_time/modules/alarms/alarm_item.dart';
import 'package:its_time/modules/alarms/alarm_sound_screen.dart';
import 'package:its_time/modules/location_alarms/location_alarm.dart';
import 'package:its_time/modules/location_alarms/location_confirm_screen.dart';
import 'package:its_time/modules/location_alarms/location_draft.dart';
import 'package:its_time/modules/location_alarms/location_flow.dart';
import 'package:its_time/modules/location_alarms/location_repository.dart';
import 'package:its_time/modules/location_alarms/location_services.dart';
import 'package:its_time/modules/location_alarms/widgets/map_widgets.dart';
import 'package:its_time/services/profile_service.dart';
import 'package:its_time/utils/locale_formats.dart';
import 'package:its_time/services/telemetry/screen_tracking.dart';
import 'package:its_time/services/telemetry/app_log.dart';

/// Asked for "Always" location once already.
const alwaysAskedKey = 'location_always_asked';

/// "Home", "Work", "Bus stop", "Station", "Other".
String placeTypeName(BuildContext context, PlaceType type) {
  final l10n = context.l10n;
  return switch (type) {
    PlaceType.busStop => l10n.placeBusStop,
    PlaceType.home => l10n.home,
    PlaceType.work => l10n.placeWork,
    PlaceType.station => l10n.placeStation,
    PlaceType.other => l10n.placeOther,
  };
}

/// "Once", "Every weekday", "Every time".
String repeatName(BuildContext context, RingRepeat r) {
  final l10n = context.l10n;
  return switch (r) {
    RingRepeat.once => l10n.repeatOnce,
    RingRepeat.weekdays => l10n.everyWeekday,
    RingRepeat.everyTime => l10n.everyTime,
  };
}

/// Design "LocationPicker" (Details): step 3 of 3, or "Edit location
/// alarm" for a saved place. Address card, name, type, arrive / leave,
/// radius, options and Save.
class LocationDetailsScreen extends ConsumerStatefulWidget {
  const LocationDetailsScreen({super.key, required this.draft});

  final LocationDraft draft;

  @override
  ConsumerState<LocationDetailsScreen> createState() =>
      _LocationDetailsScreenState();
}

class _LocationDetailsScreenState extends ConsumerState<LocationDetailsScreen> {
  late final _name = TextEditingController(text: widget.draft.name);
  bool _saving = false;

  LocationDraft get _draft => widget.draft;

  @override
  void initState() {
    super.initState();
    _draft.addListener(_changed);
  }

  @override
  void dispose() {
    _draft.removeListener(_changed);
    _name.dispose();
    super.dispose();
  }

  void _changed() {
    if (!mounted) return;
    // A new place on Confirm renames it until a name is typed.
    if (_name.text != _draft.name) _name.text = _draft.name;
    setState(() {});
  }

  void _openConfirm() => Navigator.of(context).push(
    appRoute<void>(
      LocationConfirmScreen(
        draft: _draft,
        searchBelow: false,
        detailsBelow: true,
      ),
    ),
  );

  /// To Confirm (step 2 sits under this one), or out of editing.
  void _back() => Navigator.of(context).pop();

  Future<void> _pickRepeat() async {
    final i = await showOptionsSheet(
      context,
      title: context.l10n.repeat,
      options: [for (final r in RingRepeat.values) repeatName(context, r)],
      selected: _draft.repeat.index,
    );
    if (i != null) _draft.setRepeat(RingRepeat.values[i]);
  }

  Future<void> _pickSound() async {
    final picked = await Navigator.of(context).push<AlarmSound>(
      appRoute(AlarmSoundScreen(initial: _draft.sound ?? AlarmSound.initial)),
    );
    if (picked != null) _draft.setSound(picked);
  }

  Future<void> _editNote() async {
    final note = await showNoteSheet(context, _draft.note);
    if (note != null) _draft.setNote(note);
  }

  Future<void> _delete() async {
    final editing = _draft.editing;
    if (editing == null) return;
    final ok = await showDeleteLocationSheet(context);
    if (ok != true || !mounted) return;
    await ref.read(locationAlarmsProvider.notifier).delete(editing.id);
    if (!mounted) return;
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    LocationFlow.finish(context, _draft);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.locationAlarmDeleted),
          action: SnackBarAction(
            label: l10n.undo,
            onPressed: () =>
                ref.read(locationAlarmsProvider.notifier).restore(editing),
          ),
        ),
      );
  }

  Future<void> _save() async {
    if (_saving || _draft.name.trim().isEmpty || _draft.point == null) return;
    setState(() => _saving = true);
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await askLocationForAlarms(context, ref);
      if (!mounted) return;
      final repo = ref.read(locationAlarmsProvider.notifier);
      final base = _draft.editing ?? repo.draft(_draft.point!);
      await repo.save(_draft.applyTo(base));
      final place = _draft.place;
      if (place != null) {
        await ref.read(recentPlacesProvider.notifier).add(place);
      }
      ref.read(locationTrackerProvider.notifier).refresh();
      ref.invalidate(locationAccessProvider);
    } on Object catch (e, st) {
      AppLog.error('Location alarm not saved', e, st);
      if (mounted) setState(() => _saving = false);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.couldNotSave)));
      return;
    }
    if (!mounted) return;
    LocationFlow.finish(context, _draft);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.locationAlarmSaved)));
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final d = _draft;
    final pad = MediaQuery.paddingOf(context);
    final canSave = d.name.trim().isNotEmpty && !_saving;
    return StatusBarStyle(
      child: Scaffold(
        backgroundColor: t.bg,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StepHeader(
              step: 3,
              title: l10n.stepAlarmDetails,
              editTitle: d.isEdit ? l10n.editLocationAlarm : null,
              onBack: _back,
              trailing: d.isEdit
                  ? TextButton(
                      onPressed: _delete,
                      child: Text(
                        l10n.delete,
                        style: ts(15, FontWeight.w700, t.danger),
                      ),
                    )
                  : null,
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                children: [
                  _AddressCard(draft: d, onTap: _openConfirm),
                  const SizedBox(height: 14),
                  LabeledField(
                    label: l10n.placeName,
                    gap: 6,
                    child: FormInput(
                      controller: _name,
                      maxLength: 40,
                      onChanged: d.setName,
                    ),
                  ),
                  const SizedBox(height: 14),
                  LabeledField(
                    label: l10n.goalType,
                    child: _TypePicker(
                      selected: d.placeType,
                      onPick: d.setType,
                    ),
                  ),
                  const SizedBox(height: 14),
                  LabeledField(
                    label: l10n.ringMe,
                    child: _TriggerSegments(
                      selected: d.trigger,
                      onPick: d.setTrigger,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _RadiusField(radius: d.radius, onChanged: d.setRadius),
                  const SizedBox(height: 14),
                  AppCard(
                    child: Column(
                      children: [
                        SettingRow(
                          icon: 'repeat',
                          label: l10n.repeat,
                          value: repeatName(context, d.repeat),
                          onTap: _pickRepeat,
                        ),
                        const AppDivider(),
                        SettingRow(
                          icon: 'music',
                          label: l10n.sound,
                          value: AlarmFormat.soundName(
                            l10n,
                            d.sound ?? AlarmSound.initial,
                          ),
                          onTap: _pickSound,
                        ),
                        const AppDivider(),
                        SettingRow(
                          icon: 'vibrate',
                          label: l10n.vibrate,
                          trailing: AppSwitch(
                            value: d.vibrate,
                            onChanged: d.setVibrate,
                            label: l10n.vibrate,
                          ),
                        ),
                        const AppDivider(),
                        SettingRow(
                          icon: 'note',
                          label: l10n.note,
                          value: d.note.isEmpty ? l10n.addANote : d.note,
                          onTap: _editNote,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: EdgeInsets.fromLTRB(16, 10, 16, 26 + pad.bottom),
              decoration: BoxDecoration(
                color: t.bg,
                border: Border(top: BorderSide(color: t.border)),
              ),
              child: canSave
                  ? AppButton.primary(
                      label: l10n.saveLocationAlarm,
                      leadingIcon: 'check',
                      onTap: _save,
                    )
                  : AppButton.disabled(
                      label: l10n.saveLocationAlarm,
                      leadingIcon: 'check',
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Whether location is allowed, for the list's warning pill.
final locationAccessProvider = FutureProvider<LocationAccess>(
  (ref) => ref.watch(locationSourceProvider).access(),
);

/// Before the first save: "while in use", then the background
/// explanation and "Always" (once), then notifications (Android 13+).
/// The alarm is saved either way.
Future<void> askLocationForAlarms(BuildContext context, WidgetRef ref) async {
  final source = ref.read(locationSourceProvider);
  var access = await source.access();
  if (access == LocationAccess.denied) {
    access = await source.requestWhenInUse();
  }
  final prefs = ref.read(sharedPreferencesProvider);
  if (access == LocationAccess.whenInUse &&
      !(prefs.getBool(alwaysAskedKey) ?? false) &&
      context.mounted) {
    await prefs.setBool(alwaysAskedKey, true);
    if (!context.mounted) return;
    final go = await showBackgroundLocationSheet(context);
    if (go == true) await source.requestAlways();
  }
  await source.requestNotifications();
}

/// Why "Always" is asked next.
Future<bool?> showBackgroundLocationSheet(BuildContext context) =>
    showModalBottomSheet<bool>(
      context: context,
      backgroundColor: context.tokens.surface,
      barrierColor: context.tokens.scrim,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        final t = context.tokens;
        final l10n = context.l10n;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                const Center(
                  child: IconTile(icon: 'locate', size: 56, radius: 18),
                ),
                Text(
                  l10n.alwaysLocationTitle,
                  textAlign: TextAlign.center,
                  style: ts(18, FontWeight.w700, t.text),
                ),
                Text(
                  l10n.backgroundLocationBody,
                  textAlign: TextAlign.center,
                  style: ts(14, FontWeight.w400, t.muted, height: 1.5),
                ),
                const SizedBox(height: 4),
                AppButton.primary(
                  label: l10n.continueLabel,
                  onTap: () => Navigator.of(context).pop(true),
                ),
                AppButton.ghost(
                  label: l10n.notNow,
                  onTap: () => Navigator.of(context).pop(false),
                ),
              ],
            ),
          ),
        );
      },
    );

/// "Delete this location alarm?" with Delete and Cancel.
Future<bool?> showDeleteLocationSheet(BuildContext context) =>
    showModalBottomSheet<bool>(
      context: context,
      backgroundColor: context.tokens.surface,
      barrierColor: context.tokens.scrim,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        final t = context.tokens;
        final l10n = context.l10n;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                Text(
                  l10n.deleteLocationAlarmTitle,
                  textAlign: TextAlign.center,
                  style: ts(18, FontWeight.w700, t.text),
                ),
                Text(
                  l10n.deleteLocationAlarmBody,
                  textAlign: TextAlign.center,
                  style: ts(14, FontWeight.w400, t.muted, height: 1.5),
                ),
                const SizedBox(height: 4),
                DangerTextButton(
                  label: l10n.delete,
                  onTap: () => Navigator.of(context).pop(true),
                ),
                AppButton.ghost(
                  label: l10n.cancel,
                  onTap: () => Navigator.of(context).pop(false),
                ),
              ],
            ),
          ),
        );
      },
    );

/// The note, up to 80 characters; null when closed without Done.
Future<String?> showNoteSheet(BuildContext context, String note) =>
    showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.tokens.bg,
      barrierColor: context.tokens.scrim,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _NoteSheet(note: note),
    );

class _NoteSheet extends StatefulWidget {
  const _NoteSheet({required this.note});

  final String note;

  @override
  State<_NoteSheet> createState() => _NoteSheetState();
}

class _NoteSheetState extends State<_NoteSheet> {
  late final _text = TextEditingController(text: widget.note);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        20 +
            MediaQuery.viewInsetsOf(context).bottom +
            MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Text(l10n.note, style: ts(18, FontWeight.w700, t.text)),
          FormInput(controller: _text, autofocus: true, maxLength: 80),
          AppButton.primary(
            label: l10n.doneAction,
            leadingIcon: 'check',
            onTap: () => Navigator.of(context).pop(_text.text),
          ),
        ],
      ),
    );
  }
}

/// Mini map (120) with the ring at the chosen radius, then `pin`, the
/// name, the address and "Change".
class _AddressCard extends StatelessWidget {
  const _AddressCard({required this.draft, required this.onTap});

  final LocationDraft draft;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final p = draft.point!;
    final name = draft.placeName.isEmpty ? draft.name : draft.placeName;
    final r = BorderRadius.circular(20);
    return Semantics(
      button: true,
      label: '$name, ${draft.address}, ${l10n.change}',
      excludeSemantics: true,
      child: Material(
        color: t.surface,
        shape: RoundedRectangleBorder(
          borderRadius: r,
          side: BorderSide(color: t.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 120,
                child: IgnorePointer(
                  child: PlaceMap(
                    key: ValueKey(p),
                    center: p,
                    zoom: zoomForRadius(p.latitude, 300, pixels: 40),
                    children: [
                      RingLayer(rings: [Ring(p, draft.radius.toDouble())]),
                      MarkerLayer(markers: [pinMarker(p, scale: .8)]),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  spacing: 10,
                  children: [
                    AppIcon('pin', size: 20, color: t.tintText),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ts(14, FontWeight.w800, t.text),
                          ),
                          if (draft.address.isNotEmpty)
                            Text(
                              draft.address,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ts(12, FontWeight.w400, t.muted),
                            ),
                        ],
                      ),
                    ),
                    Text(
                      l10n.change,
                      style: ts(13, FontWeight.w800, t.tintText),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Five types spaced evenly, 58 wide: box 46 (radius 15) and label 11/700.
class _TypePicker extends StatelessWidget {
  const _TypePicker({required this.selected, required this.onPick});

  final PlaceType selected;
  final ValueChanged<PlaceType> onPick;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (final type in PlaceType.values)
          Semantics(
            button: true,
            selected: type == selected,
            label: placeTypeName(context, type),
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onPick(type),
              child: SizedBox(
                width: 58,
                child: Column(
                  spacing: 6,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      width: 46,
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: type == selected ? type.color : t.surface2,
                        borderRadius: BorderRadius.circular(15),
                        boxShadow: type == selected
                            ? [
                                BoxShadow(color: t.bg, spreadRadius: 3),
                                BoxShadow(color: type.color, spreadRadius: 5),
                              ].reversed.toList()
                            : null,
                      ),
                      child: AppIcon(
                        type.icon,
                        size: 22,
                        color: type == selected ? Colors.white : t.muted,
                      ),
                    ),
                    Text(
                      placeTypeName(context, type),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: ts(
                        11,
                        FontWeight.w700,
                        type == selected ? t.text : t.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// "When I arrive" `login` / "When I leave" `logout`: surface2, radius
/// 14, padding 4; segments 40 high, radius 11.
class _TriggerSegments extends StatelessWidget {
  const _TriggerSegments({required this.selected, required this.onPick});

  final RingTrigger selected;
  final ValueChanged<RingTrigger> onPick;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    Widget seg(RingTrigger v, String icon, String label) {
      final on = v == selected;
      final fg = on ? t.text : t.muted;
      return Expanded(
        child: Semantics(
          button: true,
          selected: on,
          label: label,
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onPick(v),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              height: 40,
              decoration: BoxDecoration(
                color: on ? t.surface : null,
                borderRadius: BorderRadius.circular(11),
                boxShadow: on
                    ? const [
                        BoxShadow(
                          color: Color(0x1A000000),
                          offset: Offset(0, 1),
                          blurRadius: 4,
                        ),
                      ]
                    : null,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 6,
                children: [
                  AppIcon(icon, size: 16, color: fg),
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
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: t.surface2,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          seg(RingTrigger.arrive, 'login', l10n.whenIArrive),
          seg(RingTrigger.leave, 'logout', l10n.whenILeave),
        ],
      ),
    );
  }
}

/// "Within" with the value, the slider (100 m – 2 km, steps of 50 m) and
/// the chips.
class _RadiusField extends StatelessWidget {
  const _RadiusField({required this.radius, required this.onChanged});

  final int radius;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    String text(int m) => LocaleFormats.distanceOf(context, m.toDouble());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(
              child: Text(
                l10n.withinLabel,
                style: ts(14, FontWeight.w700, t.text),
              ),
            ),
            Text(text(radius), style: ts(15, FontWeight.w800, t.tintText)),
          ],
        ),
        RadiusSlider(
          value: radius,
          label: l10n.withinLabel,
          valueText: text,
          onChanged: onChanged,
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(
            spacing: 6,
            children: [
              for (final r in LocationAlarm.radiusChoices)
                AppChip(
                  label: text(r),
                  selected: r == radius,
                  onTap: () => onChanged(r),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Track 6 (surface2) with a primary fill and a 24 white thumb with a 3
/// primary border. 100 – 2000 m in steps of 50.
class RadiusSlider extends StatelessWidget {
  const RadiusSlider({
    super.key,
    required this.value,
    required this.label,
    required this.valueText,
    required this.onChanged,
  });

  final int value;
  final String label;
  final String Function(int) valueText;
  final ValueChanged<int> onChanged;

  static const _min = LocationAlarm.minRadius;
  static const _max = LocationAlarm.maxRadius;
  static const _step = 50;

  int _snap(double v) =>
      ((v / _step).round() * _step).clamp(_min, _max).toInt();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final f = (value - _min) / (_max - _min);
    return Semantics(
      slider: true,
      label: label,
      value: valueText(value),
      increasedValue: valueText(_snap(value + _step.toDouble())),
      decreasedValue: valueText(_snap(value - _step.toDouble())),
      onIncrease: () => onChanged(_snap(value + _step.toDouble())),
      onDecrease: () => onChanged(_snap(value - _step.toDouble())),
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth;
          void at(double x) {
            final v = _min + (x / w).clamp(0.0, 1.0) * (_max - _min);
            final snapped = _snap(v);
            if (snapped != value) {
              HapticFeedback.selectionClick();
              onChanged(snapped);
            }
          }

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => at(d.localPosition.dx),
            onHorizontalDragStart: (d) => at(d.localPosition.dx),
            onHorizontalDragUpdate: (d) => at(d.localPosition.dx),
            child: SizedBox(
              height: 24,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.centerLeft,
                children: [
                  Container(
                    height: 6,
                    decoration: BoxDecoration(
                      color: t.surface2,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  Container(
                    width: w * f,
                    height: 6,
                    decoration: BoxDecoration(
                      color: t.primary,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  Positioned(
                    left: w * f - 12,
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: t.primary, width: 3),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x33000000),
                            offset: Offset(0, 2),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
