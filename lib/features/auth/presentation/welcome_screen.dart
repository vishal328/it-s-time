// S01 Welcome / Login (prototype `welcome`): the brand gradient, six floating avatars, the wordmark,
// the sign-in buttons for the methods switched on in the remote config, and the legal line whose links
// open the config's BR-09 pages in an in-app browser. The email button exists only in debug builds,
// where it always shows.
import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/api/api_client.dart';
import '../../../core/auth/session.dart';
import '../../../core/auth/social_sign_in.dart';
import '../../../core/env.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/vibra_typography.dart';
import '../../../core/ui/liquid_glass.dart';
import '../../../core/ui/vibra_button.dart';
import '../../../core/ui/vibra_icons.dart';
import '../../../core/ui/vibra_toast.dart';
import '../../avatar/vibra_avatar.dart';
import 'dev_email_sheet.dart';
import '../../../core/ui/nav_bar_backdrop.dart';
import '../../../core/ui/ui_state.dart';

enum SignInMethod { apple, google, email }

/// Opens a legal page in an in-app browser (Safari View Controller / Custom Tabs). Tests replace it.
final legalLinkOpenerProvider = Provider<Future<bool> Function(Uri)>(
  (_) =>
      (uri) => launchUrl(uri, mode: LaunchMode.inAppBrowserView),
);

/// The translated message for a failed sign-in.
String signInErrorKey(Object error) {
  if (error is! ApiException) return 'auth.error.generic';
  return switch (error.code) {
    'OFFLINE' || 'NETWORK' => 'auth.error.offline',
    'INVALID_ID_TOKEN' => 'auth.error.invalidToken',
    'LOGIN_METHOD_DISABLED' => 'auth.error.disabled',
    'INTEGRATION_DISABLED' || 'SERVICE_UNAVAILABLE' => 'auth.error.unavailable',
    'DEVICE_BANNED' => 'auth.error.deviceBanned',
    'ACCOUNT_BANNED' => 'auth.error.banned',
    'ACCOUNT_SUSPENDED' => 'auth.error.suspended',
    'ACCOUNT_DELETED' => 'auth.error.deleted',
    _ => 'auth.error.generic',
  };
}

class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> with UiStateMixin {
  SignInMethod? _busy;

  Future<void> _signIn(SignInMethod method) async {
    final session = ref.read(sessionProvider.notifier);
    if (method == SignInMethod.email) {
      // Compile-time constant: the sheet is not in staging or production builds.
      if (kDevBuild) await showDevEmailSheet(context);
      return;
    }
    ui.update(() => _busy = method);
    try {
      // Success changes the session; the router then opens onboarding or Home.
      await (method == SignInMethod.google ? session.signInWithGoogle() : session.signInWithApple());
    } catch (e) {
      // The toast stays generic; the reason (SDK code, missing setting) goes to the debug log and, for
      // Google/Apple setup failures, to Sentry (the reason only: no account details).
      debugPrint('Sign-in with ${method.name} failed: $e');
      if (e is SocialSignInException) unawaited(Sentry.captureException(e));
      if (mounted) VibraToast.show(context, context.t(signInErrorKey(e)));
    } finally {
      if (mounted) ui.update(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final login = ref.watch(launchStateProvider.select((s) => s.config?.config.login));
    final env = ref.watch(envProvider);
    final methods = [
      // Sign in with Apple only on iPhone (and Mac): Apple requires it next to Google there; Android
      // offers Google alone.
      if ((login?.apple ?? true) && isApple(context)) SignInMethod.apple,
      if (login?.google ?? true) SignInMethod.google,
      // Debug builds always offer email login (the server has POST /auth/dev-login outside production),
      // whatever the remote config says; release builds never include it.
      if (kDevBuild && env.isDev) SignInMethod.email,
    ];
    final busy = _busy != null;

    Widget button(SignInMethod m) => switch (m) {
      SignInMethod.apple => VibraButton(
        key: const Key('welcome-apple'),
        label: context.t('welcome.apple'),
        variant: VibraButtonVariant.dark,
        icon: const VIcon(VIcons.apple, size: 19),
        loading: _busy == m,
        onPressed: busy ? null : () => _signIn(m),
      ),
      SignInMethod.google => VibraButton(
        key: const Key('welcome-google'),
        label: context.t('welcome.google'),
        variant: VibraButtonVariant.white,
        icon: SvgPicture.asset('assets/brand/google-g.svg', width: 18, height: 18),
        loading: _busy == m,
        onPressed: busy ? null : () => _signIn(m),
      ),
      SignInMethod.email => VibraButton(
        key: const Key('welcome-email'),
        label: context.t('welcome.email'),
        icon: const VIcon(VIcons.mail, size: 20),
        variant: VibraButtonVariant.glass,
        onPressed: busy ? null : () => _signIn(m),
      ),
    };

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      // Full bleed: the gradient runs under the navigation bar too.
      child: NavBarColor(
        color: Colors.transparent,
        child: Scaffold(
          body: DecoratedBox(
            decoration: const BoxDecoration(gradient: AppColors.gradient),
            child: SafeArea(
              bottom: false,
              child: LayoutBuilder(
                builder: (context, box) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: box.maxHeight),
                    child: IntrinsicHeight(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(24, 0, 24, 34 + MediaQuery.paddingOf(context).bottom * .5),
                        child: DefaultTextStyle(
                          style: VibraType.bodyLarge.copyWith(color: c.onPrimary),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const FloatingAvatars(),
                              // .logo: 46 px / 800; the brand wordmark in its place.
                              Padding(
                                padding: const EdgeInsets.only(top: 9, bottom: 12),
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: SvgPicture.asset('assets/brand/vibra-wordmark-white.svg', height: 37, semanticsLabel: 'Vibra'),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(context.t('welcome.tagline'), style: VibraType.lead.copyWith(color: c.onPrimary)),
                              const SizedBox(height: 6),
                              Opacity(opacity: .8, child: Text(context.t('welcome.subline'))),
                              const SizedBox(height: 22),
                              const Spacer(),
                              if (methods.isEmpty)
                                Text(context.t('welcome.noMethods'), textAlign: TextAlign.center)
                              else
                                for (final (i, m) in methods.indexed) ...[if (i > 0) const SizedBox(height: 10), button(m)],
                              const SizedBox(height: 14),
                              const _LegalLine(),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// .float-avs: six avatars at the prototype's positions and sizes, bouncing 8 px every 3 s with their
/// own delays. Still when the system asks for reduced motion.
class FloatingAvatars extends StatefulWidget {
  const FloatingAvatars({super.key});

  /// [x, y, size, delay s] from the prototype.
  static const spots = [
    (10.0, 30.0, 96.0, 0.0),
    (230.0, 10.0, 84.0, .6),
    (120.0, 110.0, 130.0, .3),
    (10.0, 200.0, 76.0, 1.0),
    (250.0, 170.0, 100.0, 1.4),
    (150.0, 250.0, 62.0, .9),
  ];

  @override
  State<FloatingAvatars> createState() => _FloatingAvatarsState();
}

class _FloatingAvatarsState extends State<FloatingAvatars> with SingleTickerProviderStateMixin, UiStateMixin {
  late final _bounce = AnimationController(vsync: this, duration: const Duration(seconds: 3));
  final _avatars = [for (var i = 0; i < FloatingAvatars.spots.length; i++) AvatarConfig.prototypeSeeded(i + 40)];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _bounce.stop();
    } else if (!_bounce.isAnimating) {
      _bounce.repeat();
    }
  }

  @override
  void dispose() {
    _bounce.dispose();
    super.dispose();
  }

  /// translateY for keyframes 0%,100% → 0 and 50% → -8 px, ease-in-out on each half.
  static double offset(double t) {
    final half = t < .5 ? t * 2 : (1 - t) * 2;
    return -8 * Curves.easeInOut.transform(half.clamp(0, 1));
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 320,
      child: AnimatedBuilder(
        animation: _bounce,
        builder: (context, _) => Stack(
          clipBehavior: Clip.none,
          children: [
            for (final (i, (x, y, size, delay)) in FloatingAvatars.spots.indexed)
              Positioned(
                left: x,
                top: y,
                child: Transform.translate(
                  offset: Offset(0, offset(((_bounce.value * 3 - delay) % 3 + 3) % 3 / 3)),
                  child: DecoratedBox(
                    decoration: const BoxDecoration(shape: BoxShape.circle, boxShadow: [AppColors.welcomeAvatarShadow]),
                    child: VibraAvatar(_avatars[i], size: size),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// "By continuing you agree to our Terms, Privacy & Community Guidelines. 18+ only."
class _LegalLine extends ConsumerStatefulWidget {
  const _LegalLine();

  @override
  ConsumerState<_LegalLine> createState() => _LegalLineState();
}

class _LegalLineState extends ConsumerState<_LegalLine> with UiStateMixin {
  final _taps = List.generate(3, (_) => TapGestureRecognizer());

  @override
  void dispose() {
    for (final t in _taps) {
      t.dispose();
    }
    super.dispose();
  }

  Future<void> _open(String? url) async {
    final uri = url == null ? null : Uri.tryParse(url);
    var ok = false;
    if (uri != null && uri.scheme == 'https') {
      try {
        ok = await ref.read(legalLinkOpenerProvider)(uri);
      } catch (_) {
        ok = false;
      }
    }
    if (!ok && mounted) VibraToast.show(context, context.t('auth.error.link'));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final legal = ref.watch(launchStateProvider.select((s) => s.config?.config.legal));
    final links = [
      ('welcome.legal.terms', legal?.termsUrl),
      ('welcome.legal.privacy', legal?.privacyUrl),
      ('welcome.legal.guidelines', legal?.guidelinesUrl),
    ];
    final style = VibraType.caption.copyWith(color: c.onPrimary, fontWeight: FontWeight.w400);
    TextSpan link(int i) => TextSpan(
      text: context.t(links[i].$1),
      style: style.copyWith(decoration: TextDecoration.underline, decorationColor: c.onPrimary),
      recognizer: _taps[i]..onTap = () => _open(links[i].$2),
    );
    return Opacity(
      opacity: .85,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: context.t('welcome.legal.before')),
            link(0),
            TextSpan(text: context.t('welcome.legal.comma')),
            link(1),
            TextSpan(text: context.t('welcome.legal.and')),
            link(2),
            TextSpan(text: context.t('welcome.legal.after')),
          ],
        ),
        textAlign: TextAlign.center,
        style: style,
      ),
    );
  }
}
