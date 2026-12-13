import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/modules/location_alarms/geocoding_service.dart';
import 'package:its_time/modules/location_alarms/location_alarm.dart';
import 'package:its_time/modules/location_alarms/location_confirm_screen.dart';
import 'package:its_time/modules/location_alarms/location_details_screen.dart';
import 'package:its_time/modules/location_alarms/location_draft.dart';
import 'package:its_time/modules/location_alarms/location_list_screen.dart';
import 'package:its_time/modules/location_alarms/location_repository.dart';
import 'package:its_time/modules/location_alarms/location_search_screen.dart';
import 'package:its_time/modules/location_alarms/location_tracking_screen.dart';
import 'package:its_time/services/telemetry/screen_tracking.dart';

/// Moving through "Add a place": Find the place → Confirm → Details, and
/// editing a saved place.
abstract final class LocationFlow {
  static Future<void> _push(BuildContext context, Widget screen) =>
      Navigator.of(context).push(appRoute<void>(screen));

  /// New location alarm: Find the place, with [type] picked when a Quick
  /// add chip started it. A Home or Work you saved before opens Confirm at
  /// that spot instead.
  static Future<void> start(BuildContext context, {PlaceType? type}) {
    final draft = _begin(context, LocationDraft(type: type));
    if (type == PlaceType.home || type == PlaceType.work) {
      for (final a in ProviderScope.containerOf(
        context,
        listen: false,
      ).read(locationAlarmsProvider)) {
        if (a.placeType != type) continue;
        draft
          ..setPlace(
            PlaceResult(
              name: a.name,
              address: a.address,
              lat: a.latitude,
              lon: a.longitude,
            ),
          )
          ..setName(a.name);
        return _push(
          context,
          LocationConfirmScreen(draft: draft, searchBelow: false),
        );
      }
    }
    return _push(context, LocationSearchScreen(draft: draft));
  }

  /// Edit [alarm]: straight to Details with its values.
  static Future<void> edit(BuildContext context, LocationAlarm alarm) {
    final draft = _begin(context, LocationDraft.edit(alarm));
    return _push(context, LocationDetailsScreen(draft: draft));
  }

  /// Search picked a place: Confirm.
  static Future<void> toConfirm(BuildContext context, LocationDraft draft) =>
      _push(context, LocationConfirmScreen(draft: draft));

  /// Confirm → Details.
  static Future<void> toDetails(BuildContext context, LocationDraft draft) =>
      _push(context, LocationDetailsScreen(draft: draft));

  /// Back to the screen the flow started from, then the list if that
  /// wasn't it.
  static void finish(BuildContext context, LocationDraft draft) {
    final nav = Navigator.of(context);
    final origin = draft.origin;
    if (origin != null && origin.isActive) {
      nav.popUntil((r) => r == origin);
    } else {
      nav.popUntil((r) => r.isFirst);
    }
    if (!draft.fromList) {
      nav.push(appRoute<void>(const LocationListScreen()));
    }
  }

  static LocationDraft _begin(BuildContext context, LocationDraft draft) =>
      draft
        ..origin = ModalRoute.of(context)
        ..fromList =
            context.findAncestorWidgetOfExactType<LocationListScreen>() != null;

  /// On the way: the tracking screen for [alarm].
  static Future<void> track(BuildContext context, LocationAlarm alarm) =>
      _push(context, LocationTrackingScreen(alarmId: alarm.id));
}
