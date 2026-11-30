import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/auth/session.dart';
import 'package:vibra_app/core/providers.dart';
import 'package:vibra_app/core/router/router.dart';
import 'package:vibra_app/core/storage/secure_store.dart';

const done = Session.signedIn(StoredUser(id: 'u', onboardingStep: 'done'));
const avatar = Session.signedIn(StoredUser(id: 'u', onboardingStep: 'avatar'));

String? go(String location, {LaunchStatus launch = LaunchStatus.ready, Session session = done}) =>
    redirectFor(launch: launch, session: session, location: location);

void main() {
  test('the launch gate comes first', () {
    expect(go('/welcome', launch: LaunchStatus.loading), Routes.launch);
    expect(go('/', launch: LaunchStatus.maintenance), Routes.maintenance);
    expect(go('/', launch: LaunchStatus.updateRequired), Routes.update);
    expect(go('/update', launch: LaunchStatus.updateRequired), isNull);
  });

  test('waits on the splash until the session is known', () {
    expect(go('/launch', session: Session.unknown), isNull);
    expect(go('/', session: Session.unknown), Routes.launch);
  });

  test('signed out: Welcome, from anywhere', () {
    for (final l in ['/launch', '/', '/onboarding/details', '/dev/push']) {
      expect(go(l, session: Session.signedOut), Routes.welcome, reason: l);
    }
    expect(go('/welcome', session: Session.signedOut), isNull);
  });

  test('signed in and onboarded: Home from the entry screens, else stays', () {
    expect(go('/launch'), Routes.home);
    expect(go('/welcome'), Routes.home);
    expect(go('/'), isNull);
    expect(go('/dev/push'), isNull);
  });

  test('signed in, onboarding unfinished: that step first', () {
    expect(go('/launch', session: avatar), '/onboarding/avatar');
    expect(go('/welcome', session: avatar), '/onboarding/avatar');
    expect(go('/', session: avatar), '/onboarding/avatar');
    expect(go('/onboarding/avatar', session: avatar), isNull);
    // Developer screens stay reachable in dev builds.
    expect(go('/dev/session', session: avatar), isNull);
    // No skipping ahead; earlier steps stay open.
    expect(go('/onboarding/vibe', session: avatar), '/onboarding/avatar');
    expect(go('/onboarding/details', session: avatar), isNull);
    expect(go('/onboarding/permissions', session: avatar), '/onboarding/avatar');
    expect(go('/me/avatar', session: avatar), isNull);
  });

  test('onboarding done: the notifications step is open, other steps go Home', () {
    expect(go('/onboarding/permissions'), isNull);
    expect(go('/onboarding/details'), Routes.home);
  });
}
