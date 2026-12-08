// Debug builds only: "Continue with Email" asks for an email and calls POST /auth/dev-login (the server
// has the route only outside production). Reached only behind `if (kDevBuild)`.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/session.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/vibra_typography.dart';
import '../../../core/ui/vibra_button.dart';
import '../../../core/ui/vibra_sheet.dart';
import '../../../core/ui/vibra_toast.dart';
import 'welcome_screen.dart';
import '../../../core/ui/ui_state.dart';

Future<void> showDevEmailSheet(BuildContext context) =>
    showVibraSheet<void>(context, title: context.t('devLogin.title'), builder: (_) => const DevEmailForm());

class DevEmailForm extends ConsumerStatefulWidget {
  const DevEmailForm({super.key});

  @override
  ConsumerState<DevEmailForm> createState() => _DevEmailFormState();
}

class _DevEmailFormState extends ConsumerState<DevEmailForm> with UiStateMixin {
  final _email = TextEditingController();
  String? _error;
  bool _busy = false;

  static final _valid = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    if (!_valid.hasMatch(email)) {
      ui.update(() => _error = context.t('devLogin.invalid'));
      return;
    }
    ui.update(() {
      _error = null;
      _busy = true;
    });
    final navigator = Navigator.of(context);
    try {
      await ref.read(sessionProvider.notifier).devLogin(email);
      navigator.pop();
    } catch (e) {
      if (mounted) {
        VibraToast.show(context, context.t(signInErrorKey(e)));
        ui.update(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(context.t('devLogin.body'), style: VibraType.bodySmall.copyWith(color: c.muted)),
          const SizedBox(height: 16),
          TextField(
            key: const Key('dev-email'),
            controller: _email,
            autofocus: true,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            textInputAction: TextInputAction.go,
            onSubmitted: (_) => _submit(),
            style: VibraType.body.copyWith(color: c.ink),
            decoration: InputDecoration(labelText: context.t('devLogin.email'), errorText: _error),
          ),
          const SizedBox(height: 16),
          VibraButton(
            key: const Key('dev-email-submit'),
            label: context.t('devLogin.submit'),
            variant: VibraButtonVariant.gradient,
            loading: _busy,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
