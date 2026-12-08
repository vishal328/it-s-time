// S02 · Basic details: display name, date of birth (empty until picked; private), gender identity.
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
import 'onboarding_shell.dart';
import '../../../core/ui/ui_state.dart';
import '../../../core/ui/icon_text.dart';
import '../../../core/ui/vibra_icons.dart';
import '../../../core/ui/vibra_sheet.dart';

const _genders = [
  (OnboardingDetailsStepGender.woman, 'onboarding.gender.woman'),
  (OnboardingDetailsStepGender.man, 'onboarding.gender.man'),
  (OnboardingDetailsStepGender.nonBinary, 'onboarding.gender.nonBinary'),
  (OnboardingDetailsStepGender.preferNotToSay, 'onboarding.gender.preferNotToSay'),
];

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
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// A wheel in a sheet: three quick scrolls instead of a calendar, with the age shown as it changes.
  Future<void> _pickDob() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final now = DateTime.now();
    final picked = await showVibraSheet<DateTime>(
      context,
      title: context.t('onboarding.dob'),
      builder: (_) => _DobWheel(initial: _dob ?? DateTime(now.year - 20, now.month, now.day)),
    );
    // Closing the sheet hands focus back to the name field; keep the keyboard down.
    FocusManager.instance.primaryFocus?.unfocus();
    if (picked != null) ui.update(() => _dob = picked);
  }

  String _iso(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _continue() async {
    final name = _name.text.trim();
    String? problem;
    if (name.isEmpty) {
      problem = 'onboarding.error.noName';
    } else if (_dob == null) {
      problem = 'onboarding.error.noDob';
    } else if (_gender == null) {
      problem = 'onboarding.error.noGender';
    }
    if (problem != null) {
      VibraToast.show(context, context.t(problem));
      return;
    }
    ui.update(() => _busy = true);
    try {
      await ref.read(onboardingProvider.notifier).saveDetails(displayName: name, dateOfBirth: _iso(_dob!), gender: _gender!);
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
    final c = context.colors;
    final dob = _dob == null ? null : MaterialLocalizations.of(context).formatShortDate(_dob!);
    return OnboardingShell(
      step: 1,
      // Back from the first step: leave onboarding (sign out), as the prototype goes back to Welcome.
      onBack: () => ref.read(sessionProvider.notifier).signOut(),
      footer: [
        VibraButton(
          key: const Key('ob-continue'),
          label: context.t('onboarding.continue'),
          variant: VibraButtonVariant.gradient,
          loading: _busy,
          onPressed: _continue,
        ),
      ],
      children: [
        OnboardingTitle(context.t('onboarding.details.title'), context.t('onboarding.details.body'), icon: VIcons.sparkle),
        VibraFieldLabel(context.t('onboarding.name')),
        VibraTextField(
          key: const Key('ob-name'),
          controller: _name,
          hint: context.t('onboarding.nameHint'),
          maxLength: 30,
          textInputAction: TextInputAction.done,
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
        const SizedBox(height: 16),
        IconText(
          VIcons.lock,
          context.t('onboarding.details.privacy'),
          style: VibraType.caption.copyWith(color: c.muted, fontWeight: FontWeight.w400),
        ),
      ],
    );
  }
}

/// The date-of-birth wheel: day, month and year in the phone's order, the age under it, and Done.
class _DobWheel extends StatefulWidget {
  const _DobWheel({required this.initial});
  final DateTime initial;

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
          child: Text(
            context.t('onboarding.dobAge', {'age': '$_age'}),
            key: ValueKey(_age),
            textAlign: TextAlign.center,
            style: VibraType.label.copyWith(color: c.primaryText),
          ),
        ),
        const SizedBox(height: 16),
        VibraButton(
          key: const Key('ob-dob-done'),
          label: context.t('onboarding.dobDone'),
          variant: VibraButtonVariant.gradient,
          onPressed: () => Navigator.of(context).pop(_value),
        ),
      ],
    );
  }
}
