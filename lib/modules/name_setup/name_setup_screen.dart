import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/common/widgets/setup_widgets.dart';
import 'package:its_time/constant/app_utility/app_navigation.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/services/profile_service.dart';

/// Designs "NameEmpty" and "NameFilled" (setup step 1 of 3).
class NameSetupScreen extends ConsumerStatefulWidget {
  const NameSetupScreen({super.key});

  @override
  ConsumerState<NameSetupScreen> createState() => _NameSetupScreenState();
}

class _NameSetupScreenState extends ConsumerState<NameSetupScreen> {
  late final TextEditingController _controller;
  final _focus = FocusNode();

  static const _max = ProfileController.maxNameLength;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: ref.read(profileProvider).userName,
    )..addListener(() => setState(() {}));
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  String get _name => _controller.text.trim();

  Future<void> _continue() async {
    if (_name.isEmpty) return;
    await ref.read(profileProvider.notifier).setUserName(_name);
    if (mounted) AppNavigation.goToAvatar(context);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final filled = _name.isNotEmpty;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final safeBottom = MediaQuery.paddingOf(context).bottom;

    return StatusBarStyle(
      child: Scaffold(
        backgroundColor: t.bg,
        body: Column(
          children: [
            SetupTopBar(
              step: 1,
              total: 3,
              onBack: () =>
                  AppNavigation.goToOnboarding(context, initialPage: 2),
              onSkip: () => AppNavigation.goToPermissions(context),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const StepLabel(step: 1, total: 3),
                    const SizedBox(height: 10),
                    Text(
                      l10n.nameTitle,
                      style: ts(30, FontWeight.w800, t.text, height: 1.2),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      l10n.nameBody,
                      style: ts(16, FontWeight.w400, t.muted, height: 1.5),
                    ),
                    const SizedBox(height: 10 + 14),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.yourName,
                            style: ts(13, FontWeight.w700, t.text),
                          ),
                        ),
                        Text(
                          l10n.nameCounter(_controller.text.characters.length),
                          style: ts(13, FontWeight.w700, t.muted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _NameField(
                      controller: _controller,
                      focusNode: _focus,
                      hint: l10n.yourName,
                      maxLength: _max,
                      onSubmitted: _continue,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 1),
                          child: AppIcon(
                            'shield',
                            size: 16,
                            color: Color(0xFF22C55E),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.namePrivacy,
                            style: ts(
                              13,
                              FontWeight.w400,
                              t.muted,
                              height: 1.45,
                            ),
                          ),
                        ),
                      ],
                    ),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 200),
                      alignment: Alignment.topCenter,
                      child: filled
                          ? Padding(
                              padding: const EdgeInsets.only(top: 10 + 10),
                              child: HomePreviewCard(
                                name: _name,
                                leading: const TimeOfDayBadge(),
                              ),
                            )
                          : const SizedBox(width: double.infinity),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                24,
                12,
                24,
                bottomInset > 0 ? 16 : 28 + safeBottom,
              ),
              child: filled
                  ? AppButton.primary(
                      label: l10n.continueLabel,
                      trailingChevron: true,
                      onTap: _continue,
                    )
                  : AppButton.disabled(label: l10n.continueLabel),
            ),
          ],
        ),
      ),
    );
  }
}

class _NameField extends StatelessWidget {
  const _NameField({
    required this.controller,
    required this.focusNode,
    required this.hint,
    required this.maxLength,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String hint;
  final int maxLength;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final focused = focusNode.hasFocus;
    // Focus ring: 0 0 0 4 glow around a 2px primary border.
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: -4,
          top: -4,
          right: -4,
          bottom: -4,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            decoration: BoxDecoration(
              color: focused ? t.glow : Colors.transparent,
              borderRadius: BorderRadius.circular(20),
            ),
          ),
        ),
        _field(t, focused),
      ],
    );
  }

  Widget _field(AppTokens t, bool focused) {
    return Container(
      height: 56,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: t.inputBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: focused ? t.primary : t.border, width: 2),
      ),
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        autofocus: true,
        maxLength: maxLength,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => onSubmitted(),
        style: ts(18, FontWeight.w600, t.text),
        decoration: InputDecoration(
          isCollapsed: true,
          border: InputBorder.none,
          counterText: '',
          hintText: hint,
          hintStyle: ts(18, FontWeight.w500, t.faint),
        ),
      ),
    );
  }
}
