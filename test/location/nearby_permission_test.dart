// D-02: "Allow location?" before the system prompt; only a 5-character geohash and the city are
// sent (city named from the cell centre); refusals keep Worldwide and say so.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/location/geohash.dart';
import 'package:vibra_app/core/router/router.dart';
import 'package:vibra_app/features/location/data/location_source.dart';

import '../fake_location.dart';
import '../helpers.dart';
import '../profile/profile_test.dart' show FakeProfile, tapKey;

Future<FakeProfile> openLocation(WidgetTester tester, FakeLocationSource location, {FakeProfile? server}) async {
  final s = server ?? FakeProfile();
  final app = await pumpVibraApp(tester, server: s.call, location: location);
  app.container.read(routerProvider).push(Routes.devLocation);
  await settle(tester);
  return s;
}

void main() {
  setUp(() {
    final view = TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.physicalSize = const Size(1170, 2532);
    view.devicePixelRatio = 3;
  });
  tearDown(() {
    final view = TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.resetPhysicalSize();
    view.resetDevicePixelRatio();
  });

  testWidgets('explains first, then asks, then sends only the geohash and city', (tester) async {
    final location = FakeLocationSource();
    final server = await openLocation(tester, location);
    expect(find.text('Not shared (Worldwide)'), findsOneWidget);

    await tapKey(tester, 'dev-location-share');
    expect(find.byKey(const Key('allow-location')), findsOneWidget);
    expect(find.text('Allow location?'), findsOneWidget);
    expect(find.text('We only use your city to show people nearby. Your exact location is never shown.'), findsOneWidget);
    expect(location.prompts, 0, reason: 'no system prompt before the explanation');

    await tapKey(tester, 'allow-location-allow');
    expect(location.prompts, 1);
    expect(server.writes, ['PUT /me/location']);
    expect(server.bodies.single, {'geohash': 'tdr1v', 'city': 'Bengaluru'});
    // The city is looked up at the cell centre, not where the phone is.
    final centre = geohashCenter('tdr1v');
    expect(location.cityLookups.single, (lat: centre.lat, lng: centre.lng));
    expect(find.text('tdr1v'), findsOneWidget);
    expect(find.text('Bengaluru'), findsOneWidget);
    expect(find.text('Showing people near Bengaluru'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2)); // the toast goes
  });

  testWidgets('Not now: no system prompt, nothing sent, Worldwide stays', (tester) async {
    final location = FakeLocationSource();
    final server = await openLocation(tester, location);
    await tapKey(tester, 'dev-location-share');
    await tapKey(tester, 'allow-location-not-now');
    expect(location.prompts, 0);
    expect(server.writes, isEmpty);
    expect(find.text("No problem, you'll keep seeing people worldwide."), findsOneWidget);
    expect(find.text('Not shared (Worldwide)'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2)); // the toast goes
  });

  testWidgets('refused at the system prompt: nothing sent, Worldwide stays', (tester) async {
    final location = FakeLocationSource(answer: LocationAccess.denied);
    final server = await openLocation(tester, location);
    await tapKey(tester, 'dev-location-share');
    await tapKey(tester, 'allow-location-allow');
    expect(location.prompts, 1);
    expect(server.writes, isEmpty);
    expect(find.text("No problem, you'll keep seeing people worldwide."), findsOneWidget);
    await tester.pump(const Duration(seconds: 2)); // the toast goes
  });

  testWidgets('blocked for good: the modal offers Settings instead of a prompt', (tester) async {
    final location = FakeLocationSource(access: LocationAccess.deniedForever);
    final server = await openLocation(tester, location);
    await tapKey(tester, 'dev-location-share');
    expect(find.text('Open settings'), findsOneWidget);
    await tapKey(tester, 'allow-location-allow');
    expect(location.settingsOpened, [false]);
    expect(location.prompts, 0);
    expect(server.writes, isEmpty);
    await tester.pump(const Duration(seconds: 2)); // the toast goes
  });

  testWidgets('location switched off on the phone: Settings opens the location switch', (tester) async {
    final location = FakeLocationSource(access: LocationAccess.serviceOff);
    await openLocation(tester, location);
    await tapKey(tester, 'dev-location-share');
    await tapKey(tester, 'allow-location-allow');
    expect(location.settingsOpened, [true]);
    await tester.pump(const Duration(seconds: 2)); // the toast goes
  });

  testWidgets('already allowed: no modal; Stop sharing clears it', (tester) async {
    final location = FakeLocationSource(access: LocationAccess.granted, city: null);
    final server = await openLocation(tester, location);
    await tapKey(tester, 'dev-location-share');
    expect(find.byKey(const Key('allow-location')), findsNothing);
    expect(server.bodies.single, {'geohash': 'tdr1v', 'city': null});
    expect(find.text('Showing people nearby'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2)); // the toast goes
    await tapKey(tester, 'dev-location-stop');
    expect(server.writes, ['PUT /me/location', 'DELETE /me/location']);
    expect(find.text('Not shared (Worldwide)'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2)); // the toast goes
  });

  testWidgets('no fix or no server: says so and stays Worldwide', (tester) async {
    final location = FakeLocationSource(access: LocationAccess.granted)..position = null;
    final server = await openLocation(tester, location);
    await tapKey(tester, 'dev-location-share');
    expect(server.writes, isEmpty);
    expect(find.text("We couldn't find your city. You'll keep seeing people worldwide."), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    location.position = (lat: 12.9763, lng: 77.5929);
    server.offline = true;
    await tapKey(tester, 'dev-location-share');
    expect(find.text("We couldn't find your city. You'll keep seeing people worldwide."), findsOneWidget);
    expect(find.text('Not shared (Worldwide)'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2)); // the toast goes
  });
}
