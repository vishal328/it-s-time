// D-04: S06 against a fake Discover server that filters, pages 20 at a time and counts from the
// same list. Done when: closing the filter sheet without "Show" changes nothing, and the button's
// number always matches the list.
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/features/discover/presentation/discover_screen.dart';
import 'package:vibra_app/features/home/home_shell.dart';
import 'package:vibra_app/features/profile/presentation/my_profile_screen.dart';
import 'package:vibra_app/features/profile/presentation/user_profile_screen.dart';
import 'package:vibra_app/features/location/data/location_source.dart';

import '../fake_location.dart';
import '../fake_realtime.dart';
import '../helpers.dart';
import '../profile/profile_test.dart' show FakeProfile, tapKey;

const _avatar = {'body': 'blob', 'color': '#B9A3F5', 'eyes': 'dots', 'mouth': 'smile', 'top': 'none', 'extra': 'none', 'bg': '#EDE7FF'};

class FakeDiscover {
  FakeDiscover({int people = 45}) {
    for (var i = 0; i < people; i++) {
      all.add({
        'id': '00000000-0000-4000-8000-${(1000 + i).toString().padLeft(12, '0')}',
        'handle': 'p$i',
        'displayName': 'Person $i',
        'verified': i < 3,
        'age': 20 + i % 20,
        'gender': i.isEven ? 'woman' : 'man',
        'country': i % 3 == 0 ? {'code': 'JP', 'name': 'Japan', 'flag': '🇯🇵'} : {'code': 'IN', 'name': 'India', 'flag': '🇮🇳'},
        'city': 'Bengaluru',
        'bio': 'Bio of $i',
        'vibe': i == 1 ? {'key': 'deep-talks', 'emoji': '🌙', 'label': 'Deep Talks'} : null,
        'avatar': _avatar,
        'online': i < 5,
        'commonTagCount': i == 0 ? 3 : (i == 2 ? 1 : 0),
        'isNew': false,
      });
    }
  }

  final all = <Map<String, Object?>>[];
  final calls = <String>[];

  /// List query values arrive as dio ListParams (repeated keys).
  static List<String> qList(Object? v) => switch (v) {
    ListParam<Object?>(:final value) => value.map((x) => '$x').toList(),
    List<Object?>() => v.map((x) => '$x').toList(),
    _ => const [],
  };

  List<Map<String, Object?>> _filtered(Map<String, dynamic> q) {
    final genders = qList(q['genders']);
    final countries = qList(q['countries']);
    final maxAge = q['maxAge'] as int?;
    final minAge = q['minAge'] as int?;
    return all.where((p) {
      if (genders.isNotEmpty && !genders.contains(p['gender'])) return false;
      if (countries.isNotEmpty && !countries.contains((p['country']! as Map)['code'])) return false;
      if (maxAge != null && (p['age']! as int) > maxAge) return false;
      if (minAge != null && (p['age']! as int) < minAge) return false;
      if (q['online'] == true && p['online'] != true) return false;
      if (q['verified'] == true && p['verified'] != true) return false;
      return true;
    }).toList();
  }

  /// R-02: today's picks (none by default).
  List<Map<String, Object?>> picks = [];

  FakeResponse call(RequestOptions o) {
    if (o.path.endsWith('/me/picks')) {
      calls.add('picks');
      return FakeResponse(200, {'day': '2026-12-08', 'items': picks});
    }
    final q = o.queryParameters;
    final list = _filtered(q);
    if (o.path.endsWith('/discover/count')) {
      calls.add('count${q['online'] == true ? ' online' : ''} ${_describe(q)}');
      return FakeResponse(200, {'count': list.length});
    }
    calls.add('page ${q['cursor'] ?? 0} ${_describe(q)}');
    final from = int.tryParse(q['cursor'] as String? ?? '0') ?? 0;
    final page = list.skip(from).take(20).toList();
    final next = from + 20 < list.length ? '${from + 20}' : null;
    return FakeResponse(200, {'items': page, 'nextCursor': next, 'count': list.length});
  }

  static String _describe(Map<String, dynamic> q) => [
    for (final k in ['genders', 'countries'])
      if (qList(q[k]).isNotEmpty) '$k=${qList(q[k])}',
    for (final k in ['minAge', 'maxAge', 'nearby', 'verified'])
      if (q[k] != null) '$k=${q[k]}',
  ].join('&');
}

Future<({FakeDiscover discover, FakeProfile profile})> openDiscover(
  WidgetTester tester, {
  FakeDiscover? discover,
  FakeProfile? profile,
  FakeLocationSource? location,
}) async {
  final d = discover ?? FakeDiscover();
  final p = profile ?? FakeProfile();
  // The socket reports the same people online as the list (both come from the server's presence).
  final realtime = FakeRealtimeTransport()
    ..online.addAll([
      for (final x in d.all)
        if (x['online'] == true) x['id']! as String,
    ]);
  await pumpVibraApp(tester, server: p.call, discover: d.call, location: location, realtime: realtime);
  await settle(tester);
  return (discover: d, profile: p);
}

int rows(WidgetTester tester) => find
    .byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('discover-row-'))
    .evaluate()
    .length;

Finder filterBadge() => find.descendant(of: find.byKey(const Key('discover-filter')), matching: find.byType(Text));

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

  testWidgets('Home opens on S06: active now, the people, the vibe button, and the Profile tab', (tester) async {
    final r = await openDiscover(tester);
    expect(find.byType(HomeShell), findsOneWidget);
    expect(find.byType(DiscoverScreen), findsOneWidget);
    expect(find.text('Discover'), findsOneWidget);
    expect(find.text('5 active now'), findsOneWidget);
    expect(find.text('Person 0, 20'), findsOneWidget);
    expect(find.textContaining('3 tags in common'), findsOneWidget);
    expect(find.textContaining('1 tag in common'), findsOneWidget);
    expect(find.textContaining('Deep Talks', findRichText: true), findsOneWidget); // the vibe before the bio
    expect(find.text('Bio of 0'), findsOneWidget);
    expect(find.byKey(const Key('gender-f')), findsWidgets);
    // One page request and one "active now" count on open: no duplicates.
    expect(r.discover.calls.where((c) => c.startsWith('page')), hasLength(1));
    expect(r.discover.calls.where((c) => c.startsWith('count online')), hasLength(1));

    await tapKey(tester, 'discover-vibe');
    expect(find.text('Set your vibe'), findsWidgets);
    Navigator.of(tester.element(find.byType(DiscoverScreen))).pop();
    await settle(tester);

    await tester.tap(find.bySemanticsLabel('Profile'));
    await settle(tester);
    expect(find.byType(MyProfileScreen).hitTestable(), findsOneWidget);
  });

  testWidgets('the next page loads when the list nears its end, and a row opens the profile', (tester) async {
    final r = await openDiscover(tester);
    expect(rows(tester), 20);
    await tester.drag(find.byKey(const Key('discover-list')), const Offset(0, -3000));
    await settle(tester);
    expect(r.discover.calls.where((c) => c.startsWith('page 20')), hasLength(1));
    await tester.drag(find.byKey(const Key('discover-list')), const Offset(0, -6000));
    await settle(tester);
    expect(r.discover.calls.where((c) => c.startsWith('page 40')), hasLength(1));
    expect(rows(tester), 45);

    await tapKey(tester, 'discover-row-00000000-0000-4000-8000-000000001044');
    await settle(tester);
    expect(find.byType(UserProfileScreen), findsOneWidget);
    // Back to Discover (this fake server has no profiles: S07's retry ends with it).
    Navigator.of(tester.element(find.byType(UserProfileScreen))).pop();
    await settle(tester);
    expect(find.byType(UserProfileScreen), findsNothing);
  });

  testWidgets("R-02: Today's picks shows over the list, opens a profile, and steps aside with filters", (tester) async {
    final d = FakeDiscover();
    d.picks = [d.all[0], d.all[2]];
    await openDiscover(tester, discover: d);
    // One slim row over the list: the title and their faces.
    expect(find.byKey(const Key('today-picks')), findsOneWidget);
    expect(find.text("Today's picks"), findsOneWidget);
    expect(tester.getSize(find.byKey(const Key('today-picks'))).height, lessThan(70));
    expect(find.text('3 tags'), findsNothing);
    expect(d.calls.where((c) => c == 'picks'), hasLength(1));

    // Pull to refresh reloads the picks with the list.
    await tester.fling(find.byKey(const Key('discover-list')), const Offset(0, 400), 1000);
    await settle(tester, frames: 40);
    expect(d.calls.where((c) => c == 'picks'), hasLength(2));

    // Tapping it lists them with their tags in common; a person opens their profile.
    await tapKey(tester, 'today-picks');
    expect(find.text('3 tags'), findsOneWidget);
    expect(find.text('1 tag'), findsOneWidget);
    await tapKey(tester, 'pick-${d.all[2]['id']}');
    await settle(tester);
    expect(find.byType(UserProfileScreen), findsOneWidget);
    Navigator.of(tester.element(find.byType(UserProfileScreen))).pop();
    await settle(tester);
  });

  testWidgets('R-02: no picks today, no card', (tester) async {
    await openDiscover(tester);
    expect(find.byKey(const Key('today-picks')), findsNothing);
    expect(find.text('Person 0, 20'), findsOneWidget);
  });

  testWidgets('closing the sheet without Show leaves the list and the badge as they were', (tester) async {
    final r = await openDiscover(tester);
    final before = r.discover.calls.where((c) => c.startsWith('page')).length;
    await tapKey(tester, 'discover-filter');
    await tapKey(tester, 'filter-gender-woman');
    // The count follows the draft (debounced)...
    await tester.pump(const Duration(milliseconds: 400));
    await settle(tester);
    expect(find.text('Show 23 people'), findsOneWidget);
    // ...but closing the sheet throws the draft away.
    await tester.tapAt(const Offset(20, 40));
    await settle(tester);
    expect(find.text('Show 23 people'), findsNothing);
    expect(r.discover.calls.where((c) => c.startsWith('page')).length, before);
    expect(rows(tester), 20);
    expect(filterBadge(), findsNothing);
    expect(find.byKey(const Key('discover-clear')), findsNothing);
  });

  testWidgets('the button number always matches the list it shows', (tester) async {
    final r = await openDiscover(tester);
    await tapKey(tester, 'discover-filter');
    for (final key in ['filter-gender-woman', 'filter-gender-man', 'filter-gender-woman']) {
      await tapKey(tester, key);
    }
    // While counting the button waits; then it shows the fresh number.
    await tester.pump(const Duration(milliseconds: 400));
    await settle(tester);
    final label = find.textContaining(RegExp(r'^Show \d+ people$'));
    final n = int.parse(RegExp(r'\d+').firstMatch((tester.widget<Text>(label)).data!)!.group(0)!);
    expect(n, 22); // men only (the second tap on Women took it off)
    await tapKey(tester, 'filter-show');
    // Every page of the list: as many people as the button said.
    for (var i = 0; i < 3; i++) {
      await tester.drag(find.byKey(const Key('discover-list')), const Offset(0, -6000));
      await settle(tester);
    }
    expect(rows(tester), n);
    expect(r.discover.calls.last, contains('genders=[man]'));
    // Badge 1 and the chips with Clear.
    expect(tester.widget<Text>(filterBadge()).data, '1');
    expect(find.text('Men'), findsOneWidget);
  });

  testWidgets('the age range has two ends: raising the youngest asks for minAge and labels both', (tester) async {
    final r = await openDiscover(tester);
    await tapKey(tester, 'discover-filter');
    final slider = find.byKey(const Key('filter-age'));
    await tester.ensureVisible(slider);
    await settle(tester);
    // Grab the left (youngest) end and pull it right.
    final box = tester.getRect(slider);
    final g = await tester.startGesture(Offset(box.left + 24, box.center.dy));
    await g.moveBy(const Offset(60, 0));
    await g.moveBy(const Offset(60, 0));
    await g.up();
    await settle(tester);
    final label = tester.widget<Text>(find.byKey(const Key('filter-age-label'))).data!;
    expect(label, isNot(startsWith('AGE: 18 –')));
    expect(label, endsWith('– 40'));
    expect(r.discover.calls.where((c) => c.startsWith('count minAge=')), isNotEmpty);
  });

  testWidgets('the age slider recounts too, and Clear puts everything back', (tester) async {
    final r = await openDiscover(tester);
    await tapKey(tester, 'discover-filter');
    final slider = find.byKey(const Key('filter-age'));
    await tester.ensureVisible(slider);
    await tester.drag(slider, const Offset(-2000, 0));
    await tester.pump(const Duration(milliseconds: 400));
    await settle(tester);
    expect(find.text('AGE: 18 – 18'), findsOneWidget);
    expect(r.discover.calls.where((c) => c.startsWith('count maxAge=18')), isNotEmpty);
    await tapKey(tester, 'filter-show');
    expect(rows(tester), 0);
    expect(find.text('No one found'), findsOneWidget);

    await tapKey(tester, 'discover-clear-filter');
    expect(rows(tester), 20);
    expect(filterBadge(), findsNothing);
  });

  testWidgets('Nearby asks for location first; refused keeps Worldwide', (tester) async {
    final location = FakeLocationSource(answer: LocationAccess.denied);
    await openDiscover(tester, location: location);
    await tapKey(tester, 'discover-filter');
    await tapKey(tester, 'filter-nearby');
    expect(find.text('Allow location?'), findsOneWidget);
    await tapKey(tester, 'allow-location-allow');
    expect(location.prompts, 1);
    expect(find.text("No problem, you'll keep seeing people worldwide."), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    // Still Worldwide in the draft.
    final worldwide = tester.widget<Widget>(find.byKey(const Key('filter-worldwide')));
    expect((worldwide as dynamic).selected, isTrue);
  });

  testWidgets('Nearby with location allowed: the chip and the city on each row', (tester) async {
    final location = FakeLocationSource(access: LocationAccess.granted);
    final r = await openDiscover(tester, location: location);
    await tapKey(tester, 'discover-filter');
    await tapKey(tester, 'filter-nearby');
    await tester.pump(const Duration(milliseconds: 400));
    await settle(tester);
    await tapKey(tester, 'filter-show');
    await tester.pump(const Duration(seconds: 2));
    expect(r.discover.calls.last, contains('nearby=true'));
    expect(find.textContaining('Nearby'), findsWidgets);
    expect(find.textContaining('Bengaluru'), findsWidgets);
  });

  testWidgets('Show saves the filters for this user', (tester) async {
    final db = memoryDb();
    await pumpVibraApp(tester, server: FakeProfile().call, discover: FakeDiscover().call, db: db);
    await settle(tester);
    await tapKey(tester, 'discover-filter');
    await tapKey(tester, 'filter-gender-woman');
    await tester.pump(const Duration(milliseconds: 400));
    await settle(tester);
    await tapKey(tester, 'filter-show');
    final saved = await db.readSetting('discover.filters.${testUser.id}');
    expect(saved, contains('"genders":["woman"]'));
  });

  testWidgets('saved filters: Discover opens as it was left, with one request', (tester) async {
    final db = memoryDb();
    await db.writeSetting('discover.filters.${testUser.id}', '{"genders":["woman"],"maxAge":30}');
    final d = FakeDiscover();
    await pumpVibraApp(tester, server: FakeProfile().call, discover: d.call, db: db);
    await settle(tester);
    expect(d.calls.where((c) => c.startsWith('page')).toList(), ['page 0 genders=[woman]&maxAge=30']);
    expect(find.text('Women'), findsOneWidget);
    expect(find.text('18–30'), findsOneWidget);
  });

  testWidgets('the sheet offers only the options the admin turned on (System → Discover)', (tester) async {
    final profile = FakeProfile();
    final d = FakeDiscover();
    await pumpVibraApp(
      tester,
      server: (o) => isPath(o, 'config') ? FakeResponse(200, publicConfig(discoverGenders: const ['man', 'woman'])) : profile.call(o),
      discover: d.call,
    );
    await settle(tester);
    await tapKey(tester, 'discover-filter');
    expect(find.byKey(const Key('filter-gender-woman')), findsOneWidget);
    expect(find.byKey(const Key('filter-gender-trans-man')), findsNothing);
    expect(find.byKey(const Key('filter-gender-non-binary')), findsNothing);
    await tester.pump(const Duration(milliseconds: 400));
    await settle(tester);
  });

  testWidgets('no tags yet: the "Add tags" hint opens My tags', (tester) async {
    final profile = FakeProfile()..me['tagIds'] = <int>[];
    await openDiscover(tester, profile: profile, discover: FakeDiscover(people: 3));
    expect(find.textContaining('Add tags to get better matches'), findsOneWidget);
  });

  testWidgets('new visitors show on the Profile tab', (tester) async {
    final profile = FakeProfile()..me['newVisitors'] = 4;
    await openDiscover(tester, profile: profile);
    expect(find.descendant(of: find.byType(HomeShell), matching: find.text('4')), findsWidgets);
  });

  testWidgets('G-03: verified people show the badge; Verified only asks the server for them', (tester) async {
    final r = await openDiscover(tester);
    expect(find.byKey(const Key('verified-badge')), findsNWidgets(3));
    await tapKey(tester, 'discover-filter');
    await tester.ensureVisible(find.byKey(const Key('filter-verified')));
    await tapKey(tester, 'filter-verified');
    await tester.pump(const Duration(milliseconds: 400));
    await settle(tester);
    expect(find.text('Show 3 people'), findsOneWidget);
    await tapKey(tester, 'filter-show');
    expect(r.discover.calls, contains('page 0 maxAge=40&verified=true'));
    expect(rows(tester), 3);
    expect(find.text('Verified only'), findsWidgets); // the applied-filter chip
  });
}
