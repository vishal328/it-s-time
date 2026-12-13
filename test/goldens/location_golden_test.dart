@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its_time/modules/location_alarms/geocoding_service.dart';
import 'package:its_time/modules/location_alarms/location_arrived_screen.dart';
import 'package:its_time/modules/location_alarms/location_confirm_screen.dart';
import 'package:its_time/modules/location_alarms/location_details_screen.dart';
import 'package:its_time/modules/location_alarms/location_draft.dart';
import 'package:its_time/modules/location_alarms/location_list_screen.dart';
import 'package:its_time/modules/location_alarms/location_search_screen.dart';
import 'package:its_time/modules/location_alarms/location_tracking_screen.dart';
import 'package:its_time/modules/location_alarms/map_type_sheet.dart';

import '../location/sample_location.dart';
import '../reminders/sample_reminders.dart' as r;
import '../test_helpers.dart';
import 'golden_helpers.dart';

const _results = [
  adajanStop,
  PlaceResult(
    name: 'Adajan Gam',
    address: 'Adajan, Surat, Gujarat 395009',
    lat: 21.2003,
    lon: 72.7951,
    category: PlaceCategory.pin,
  ),
  PlaceResult(
    name: 'Adajan bus depot',
    address: 'LP Savani Road, Adajan, Surat',
    lat: 21.1921,
    lon: 72.7880,
    category: PlaceCategory.bus,
  ),
];

/// "Location alarm" row: List, Search, Confirm, Details, Map type, Tracking
/// and Arrived, light and dark (map tiles are blank).
/// Update with `flutter test --update-goldens --tags golden`.
void main() {
  final screens = <String, Widget Function()>{
    'LocationList': () => const LocationListScreen(),
    'LocationSearch': () =>
        LocationSearchScreen(draft: LocationDraft(), initialText: 'Adajan'),
    'LocationConfirm': () =>
        LocationConfirmScreen(draft: LocationDraft()..setPlace(adajanStop)),
    'LocationDetails': () =>
        LocationDetailsScreen(draft: LocationDraft()..setPlace(adajanStop)),
    'LocationMapType': () => const Scaffold(
      body: Align(alignment: Alignment.bottomCenter, child: MapTypeSheet()),
    ),
    'LocationTracking': () =>
        LocationTrackingScreen(alarmId: sampleLocationAlarms.first.id),
    'LocationArrived': () => LocationArrivedScreen(
      alarm: sampleLocationAlarms.first,
      at: DateTime(2026, 12, 5, 8, 12),
    ),
  };
  for (final dark in [false, true]) {
    for (final e in screens.entries) {
      final name = '${dark ? 'dark_' : ''}${e.key}';
      testWidgets(name, (tester) async {
        r.useClock(locationNow);
        enableShadows();
        await setPhoneSize(tester);
        await pumpScreen(
          tester,
          stillAnimations(e.value()),
          prefs: locationPrefs(),
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
          overrides: locationOverrides(
            geocoding: FakeGeocoding(results: _results, here: adajanStop),
          ),
        );
        await tester.pump(const Duration(seconds: 1));
        await settleAssets(tester);
        await expectGolden(tester, 'files/$name.png');
      });
    }
  }
}
