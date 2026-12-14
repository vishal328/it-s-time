// S02 · Basic details: display name, date of birth (empty until picked; private), gender identity and
// who they are interested in (Discover's starting "Show me").
// Continue turns on once all three are in, and the line above it says what is still missing. Done on
// the keyboard opens the birthday wheel; Back asks before it signs you out.
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/generated/vibra_api.dart';
import '../../../core/auth/session.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/vibra_typography.dart';
import '../../../core/ui/vibra_button.dart';
import '../../../core/ui/vibra_chips.dart';
import '../../../core/ui/vibra_text_field.dart';
import '../../../core/ui/vibra_toast.dart';
import '../data/onboarding_controller.dart';
import '../../../core/providers.dart';
import 'onboarding_shell.dart';
import '../../../core/ui/ui_state.dart';
import '../../../core/ui/icon_text.dart';
import '../../../core/ui/vibra_icons.dart';
import '../../../core/ui/vibra_sheet.dart';

const _genders = [
  (OnboardingDetailsStepGender.woman, 'onboarding.gender.woman'),
  (OnboardingDetailsStepGender.man, 'onboarding.gender.man'),
  (OnboardingDetailsStepGender.transWoman, 'onboarding.gender.transWoman'),
  (OnboardingDetailsStepGender.transMan, 'onboarding.gender.transMan'),
  (OnboardingDetailsStepGender.nonBinary, 'onboarding.gender.nonBinary'),
  (OnboardingDetailsStepGender.preferNotToSay, 'onboarding.gender.preferNotToSay'),
];

/// "Interested in": the Discover "Show me" genders on offer (admin's discover.genderOptions), in order.
const showMeGenders = ['woman', 'man', 'trans-woman', 'trans-man', 'non-binary'];

class DetailsScreen extends ConsumerStatefulWidget {
  const DetailsScreen({super.key, required this.state});
  final OnboardingState state;

  @override
  ConsumerState<DetailsScreen> createState() => _DetailsScreenState();
}

class _DetailsScreenState extends ConsumerState<DetailsScreen> with UiStateMixin {
  late final _name = TextEditingController(text: widget.state.details.displayName ?? '');
  late DateTime? _dob = widget.state.details.dateOfBirth == null ? null : DateTime.parse(widget.state.details.dateOfBirth!);
  late OnboardingDetailsStepGender? _gender = widget.state.details.gender == null
      ? null
      : OnboardingDetailsStepGender.fromJson(widget.state.details.gender!.toJson());
  /// Who they are interested in: genders, empty for everyone, null until picked.
  late Set<String>? _showMe = widget.state.details.showMe?.map((g) => g.toJson()).toSet();

  /// Everyone, or one gender more or less (the last one off: not picked yet).
  void _toggleShowMe(String? gender) => ui.update(() {
    if (gender == null) {
      _showMe = {};
      return;
    }
    final next = {...?_showMe};
    if (!next.remove(gender)) next.add(gender);
    _showMe = next.isEmpty ? null : next;
  });
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    // Continue and its hint follow what is typed.
    _name.addListener(_changed);
  }

  void _changed() => ui.update(() {});

  @override
  void dispose() {
    _name.removeListener(_changed);
    _name.dispose();
    super.dispose();
  }

  /// The first thing still missing (its hint key), or null when the step is complete.
  String? get _missing => _name.text.trim().isEmpty
      ? 'onboarding.error.noName'
      : _dob == null
      ? 'onboarding.error.noDob'
      : _gender == null
      ? 'onboarding.error.noGender'
      : _showMe == null
      ? 'onboarding.error.noShowMe'
      : null;

  /// Back from the first step signs out, so it asks first.
  Future<void> _leave() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final c = context.colors;
    final sure = await showVibraSheet<bool>(
      context,
      title: context.t('onboarding.leave.title'),
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 18),
            child: Text(sheet.t('onboarding.leave.body'), style: VibraType.body.copyWith(color: c.muted)),
          ),
          VibraButton(
            key: const Key('ob-leave-stay'),
            label: sheet.t('onboarding.leave.stay'),
            variant: VibraButtonVariant.gradient,
            onPressed: () => Navigator.of(sheet).pop(false),
          ),
          const SizedBox(height: 8),
          VibraButton(
            key: const Key('ob-leave-confirm'),
            label: sheet.t('onboarding.leave.ok'),
            variant: VibraButtonVariant.white,
            onPressed: () => Navigator.of(sheet).pop(true),
          ),
        ],
      ),
    );
    if (sure == true) await ref.read(sessionProvider.notifier).signOut();
  }

  /// A wheel in a sheet: three quick scrolls instead of a calendar, with the age shown as it changes.
  Future<void> _pickDob() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final now = DateTime.now();
    final picked = await showVibraSheet<DateTime>(
      context,
      title: context.t('onboarding.dob'),
      builder: (_) => _DobWheel(initial: _dob ?? DateTime(now.year - 20, now.month, now.day), minAge: widget.state.settings.minAge),
    );
    // Closing the sheet hands focus back to the name field; keep the keyboard down.
    FocusManager.instance.primaryFocus?.unfocus();
    if (picked != null) ui.update(() => _dob = picked);
  }

  String _iso(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _continue() async {
    final name = _name.text.trim();
    if (_missing != null) return;
    ui.update(() => _busy = true);
    try {
      await ref
          .read(onboardingProvider.notifier)
          .saveDetails(
            displayName: name,
            dateOfBirth: _iso(_dob!),
            gender: _gender!,
            showMe: _showMe!.toList(),
          );
      if (mounted) context.go('/onboarding/avatar');
    } catch (e) {
      if (!mounted) return;
      final minAge = widget.state.settings.minAge;
      VibraToast.show(context, context.t(onboardingErrorKey(e), {'age': '$minAge'}));
      ui.update(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final adminGenders = ref.watch(configProvider.select((v) => v.value?.config.discover.genderOptions));
    final offered = [for (final g in showMeGenders) if (adminGenders == null || adminGenders.contains(g)) g];
    final c = context.colors;
    final dob = _dob == null ? null : MaterialLocalizations.of(context).formatShortDate(_dob!);
    final missing = _missing;
    return OnboardingShell(
      step: 1,
      // Back from the first step leaves onboarding (sign out), after asking.
      onBack: _leave,
      footer: [
        // What is still needed, while Continue is off.
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: missing == null
              ? const SizedBox(width: double.infinity)
              : Padding(
                  key: ValueKey(missing),
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    context.t(missing),
                    key: const Key('ob-details-need'),
                    textAlign: TextAlign.center,
                    style: VibraType.label.copyWith(color: c.muted),
                  ),
                ),
        ),
        VibraButton(
          key: const Key('ob-continue'),
          label: context.t('onboarding.continue'),
          variant: VibraButtonVariant.gradient,
          loading: _busy,
          onPressed: missing == null ? _continue : null,
        ),
      ],
      children: [
        OnboardingTitle(context.t('onboarding.details.title'), context.t('onboarding.details.intro'), icon: VIcons.sparkle),
        VibraFieldLabel(context.t('onboarding.name')),
        VibraTextField(
          key: const Key('ob-name'),
          controller: _name,
          hint: context.t('onboarding.nameHint'),
          maxLength: 30,
          textInputAction: _dob == null ? TextInputAction.next : TextInputAction.done,
          // Done on the keyboard moves on to the birthday.
          onSubmitted: (_) => _dob == null ? _pickDob() : FocusManager.instance.primaryFocus?.unfocus(),
        ),
        VibraFieldLabel(context.t('onboarding.dob')),
        VibraPickerField(key: const Key('ob-dob'), value: dob, hint: context.t('onboarding.dobHint'), onTap: _pickDob),
        VibraFieldLabel(context.t('onboarding.gender')),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (g, key) in _genders)
              VibraChip(
                key: Key('ob-gender-${g.toJson()}'),
                label: context.t(key),
                soft: true,
                selected: _gender == g,
                onTap: () => ui.update(() => _gender = g),
              ),
          ],
        ),
        VibraFieldLabel(context.t('onboarding.showMe')),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            // Every gender admin offers in Discover, several at once; or everyone.
            for (final g in offered)
              VibraChip(
                key: Key('ob-showme-$g'),
                label: context.t('filter.gender.$g'),
                soft: true,
                selected: _showMe?.contains(g) ?? false,
                onTap: () => _toggleShowMe(g),
              ),
            VibraChip(
              key: const Key('ob-showme-everyone'),
              label: context.t('onboarding.showMe.everyone'),
              soft: true,
              selected: _showMe?.isEmpty ?? false,
              onTap: () => _toggleShowMe(null),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          context.t('onboarding.showMe.note'),
          style: VibraType.caption.copyWith(color: c.muted, fontWeight: FontWeight.w400),
        ),
        const SizedBox(height: 16),
        IconText(
          VIcons.lock,
          context.t('onboarding.details.privacyAge', {'age': '${widget.state.settings.minAge}'}),
          style: VibraType.caption.copyWith(color: c.muted, fontWeight: FontWeight.w400),
        ),
      ],
    );
  }
}

/// The date-of-birth wheel: day, month and year in the phone's order, the age under it, and Done.
class _DobWheel extends StatefulWidget {
  const _DobWheel({required this.initial, required this.minAge});
  final DateTime initial;

  /// The youngest age allowed (the config's); below it the wheel warns and Done is off.
  final int minAge;

  @override
  State<_DobWheel> createState() => _DobWheelState();
}

class _DobWheelState extends State<_DobWheel> with UiStateMixin {
  late DateTime _value = widget.initial;

  int get _age {
    final now = DateTime.now();
    var a = now.year - _value.year;
    if (now.month < _value.month || (now.month == _value.month && now.day < _value.day)) a--;
    return a;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final now = DateTime.now();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 200,
          child: CupertinoTheme(
            data: CupertinoThemeData(
              brightness: Theme.of(context).brightness,
              textTheme: CupertinoTextThemeData(dateTimePickerTextStyle: VibraType.titleSmall.copyWith(color: c.ink)),
            ),
            child: CupertinoDatePicker(
              key: const Key('ob-dob-wheel'),
              mode: CupertinoDatePickerMode.date,
              initialDateTime: widget.initial,
              minimumYear: now.year - 100,
              maximumDate: now,
              onDateTimeChanged: (d) => ui.update(() => _value = d),
            ),
          ),
        ),
        const SizedBox(height: 8),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          transitionBuilder: (child, a) => FadeTransition(
            opacity: a,
            child: ScaleTransition(scale: Tween(begin: .9, end: 1.0).animate(a), child: child),
          ),
          // Under the minimum, say so here (it was a cheerful "You're 17" and Done went on).
          child: Text(
            _age < widget.minAge
                ? context.t('onboarding.error.underage', {'age': '${widget.minAge}'})
                : context.t('onboarding.dobAge', {'age': '$_age'}),
            key: ValueKey(_age < widget.minAge ? 'under' : _age),
            textAlign: TextAlign.center,
            style: VibraType.label.copyWith(color: _age < widget.minAge ? c.danger : c.primaryText),
          ),
        ),
        const SizedBox(height: 16),
        VibraButton(
          key: const Key('ob-dob-done'),
          label: context.t('onboarding.dobDone'),
          variant: VibraButtonVariant.gradient,
          onPressed: _age < widget.minAge ? null : () => Navigator.of(context).pop(_value),
        ),
      ],
    );
  }
}
