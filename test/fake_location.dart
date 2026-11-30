// A fake phone location for widget tests (D-02): a chosen permission answer, fix and city.
import 'package:vibra_app/features/location/data/location_source.dart';

class FakeLocationSource implements LocationSource {
  FakeLocationSource({this.access = LocationAccess.denied, this.answer = LocationAccess.granted, this.city = 'Bengaluru'});

  /// What check() says before asking.
  LocationAccess access;

  /// What the system prompt answers.
  LocationAccess answer;

  /// Bengaluru, Cubbon Park (geohash tdr1v...).
  ({double lat, double lng})? position = (lat: 12.9763, lng: 77.5929);
  String? city;

  int prompts = 0;
  final cityLookups = <({double lat, double lng})>[];
  final settingsOpened = <bool>[];

  @override
  Future<LocationAccess> check() async => access;

  @override
  Future<LocationAccess> request() async {
    prompts++;
    return access = answer;
  }

  @override
  Future<({double lat, double lng})?> coarsePosition() async => position;

  @override
  Future<String?> cityAt(double lat, double lng, String lang) async {
    cityLookups.add((lat: lat, lng: lng));
    return city;
  }

  @override
  Future<void> openSettings({required bool service}) async => settingsOpened.add(service);
}
