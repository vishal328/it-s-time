import 'dart:async';

import 'package:its_time/modules/compass/compass_sources.dart';

class FakeLocation implements CompassLocation {
  FakeLocation({this.allowed = true, this.grantOnRequest = true});

  bool allowed;
  bool grantOnRequest;
  int requests = 0;
  LatLng position = const LatLng(21.1702, 72.8311);

  @override
  Future<bool> hasPermission() async => allowed;

  @override
  Future<bool> requestPermission() async {
    requests++;
    allowed = grantOnRequest;
    return allowed;
  }

  @override
  Future<LatLng?> lastKnown() async => allowed ? position : null;

  @override
  Future<LatLng?> current() async => allowed ? position : null;
}

StreamController<CompassReading> fakeCompass() =>
    StreamController<CompassReading>.broadcast();
