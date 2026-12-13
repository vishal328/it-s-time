import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/services/profile_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The map's look, picked on the Map type sheet.
enum MapType { standard, satellite, terrain, transit }

/// Where a map type's tiles come from and the credit they need.
@immutable
class MapTypeConfig {
  const MapTypeConfig({
    required this.url,
    required this.attribution,
    this.maxZoom = 19,
    this.darkFilter = false,
  });

  final String url;

  /// Required by the tile licences: always shown on the map.
  final String attribution;
  final int maxZoom;

  /// Turned dark (inverted, hue turned back) in dark mode.
  final bool darkFilter;

  static const appId = 'com.its.time';

  static MapTypeConfig of(MapType type) => switch (type) {
    MapType.standard => const MapTypeConfig(
      url: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      attribution: '© OpenStreetMap contributors',
      darkFilter: true,
    ),
    MapType.satellite => const MapTypeConfig(
      url: 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
      attribution: 'Imagery © Esri, Maxar',
    ),
    MapType.terrain => const MapTypeConfig(
      url: 'https://tile.opentopomap.org/{z}/{x}/{y}.png',
      attribution: '© OpenTopoMap (CC-BY-SA)',
      maxZoom: 17,
    ),
    MapType.transit => const MapTypeConfig(
      url: 'https://tile.memomaps.de/tilegen/{z}/{x}/{y}.png',
      attribution: '© OpenStreetMap · Transport layer',
    ),
  };
}

/// The Map type sheet's choices, kept in prefs.
@immutable
class MapSettings {
  const MapSettings({
    this.type = MapType.standard,
    this.showPlaces = true,
    this.showRings = true,
    this.followMe = false,
  });

  final MapType type;

  /// Other location alarms as small pins.
  final bool showPlaces;

  /// Their ring circles too.
  final bool showRings;

  /// Tracking: keep the map centred on you.
  final bool followMe;

  MapSettings copyWith({
    MapType? type,
    bool? showPlaces,
    bool? showRings,
    bool? followMe,
  }) => MapSettings(
    type: type ?? this.type,
    showPlaces: showPlaces ?? this.showPlaces,
    showRings: showRings ?? this.showRings,
    followMe: followMe ?? this.followMe,
  );

  @override
  bool operator ==(Object other) =>
      other is MapSettings &&
      other.type == type &&
      other.showPlaces == showPlaces &&
      other.showRings == showRings &&
      other.followMe == followMe;

  @override
  int get hashCode => Object.hash(type, showPlaces, showRings, followMe);
}

final mapSettingsProvider =
    NotifierProvider<MapSettingsController, MapSettings>(
      MapSettingsController.new,
    );

class MapSettingsController extends Notifier<MapSettings> {
  static const typeKey = 'location.mapType';
  static const placesKey = 'location.showPlaces';
  static const ringsKey = 'location.showRings';
  static const followKey = 'location.followMe';

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  MapSettings build() {
    final p = ref.watch(sharedPreferencesProvider);
    return MapSettings(
      type:
          MapType.values.asNameMap()[p.getString(typeKey)] ?? MapType.standard,
      showPlaces: p.getBool(placesKey) ?? true,
      showRings: p.getBool(ringsKey) ?? true,
      followMe: p.getBool(followKey) ?? false,
    );
  }

  Future<void> setType(MapType type) async {
    state = state.copyWith(type: type);
    await _prefs.setString(typeKey, type.name);
  }

  Future<void> setShowPlaces(bool v) async {
    state = state.copyWith(showPlaces: v);
    await _prefs.setBool(placesKey, v);
  }

  Future<void> setShowRings(bool v) async {
    state = state.copyWith(showRings: v);
    await _prefs.setBool(ringsKey, v);
  }

  Future<void> setFollowMe(bool v) async {
    state = state.copyWith(followMe: v);
    await _prefs.setBool(followKey, v);
  }
}

/// Makes the tile layer for a map type. Tests swap in a blank one (no
/// network).
typedef MapTilesBuilder = Widget Function(MapTypeConfig config);

final mapTilesProvider = Provider<MapTilesBuilder>(
  (ref) =>
      (config) => TileLayer(
        urlTemplate: config.url,
        maxNativeZoom: config.maxZoom,
        maxZoom: 19,
        userAgentPackageName: MapTypeConfig.appId,
      ),
);

/// Inverts the light OSM tiles and turns the hue back, so they read as the
/// design's dark map (navy land, dark roads).
const darkMapFilter = ColorFilter.matrix([
  -0.574, -1.43, -0.144, 0, 255, //
  -0.426, -1.57, -0.144, 0, 255, //
  -0.426, -1.43, 0.856, 0, 255, //
  0, 0, 0, 1, 0,
]);

/// The tiles of [type], dark-filtered for Standard in dark mode.
class MapTiles extends ConsumerWidget {
  const MapTiles({super.key, required this.type, this.opacity = 1});

  final MapType type;
  final double opacity;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = MapTypeConfig.of(type);
    Widget tiles = ref.watch(mapTilesProvider)(config);
    final dark = Theme.of(context).brightness == Brightness.dark;
    if (dark && config.darkFilter) {
      tiles = ColorFiltered(colorFilter: darkMapFilter, child: tiles);
    }
    if (opacity < 1) tiles = Opacity(opacity: opacity, child: tiles);
    return tiles;
  }
}
