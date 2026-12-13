import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:its_time/modules/location_alarms/location_alarm.dart';
import 'package:latlong2/latlong.dart';
import 'package:its_time/services/telemetry/traced_http_client.dart';

/// What a search result is, for its icon.
enum PlaceCategory {
  bus('bus'),
  train('train'),
  pin('pin');

  const PlaceCategory(this.icon);

  final String icon;

  /// From Nominatim's `category` / `type`: bus stops and stations → bus,
  /// anything rail → train, the rest → pin.
  static PlaceCategory of(String? category, String? type) {
    if ((category == 'highway' && type == 'bus_stop') ||
        (category == 'amenity' && type == 'bus_station')) {
      return bus;
    }
    if (category == 'railway' ||
        (category == 'public_transport' && type == 'station')) {
      return train;
    }
    return pin;
  }

  /// The place type the Details step starts on.
  PlaceType get placeType => switch (this) {
    bus => PlaceType.busStop,
    train => PlaceType.station,
    pin => PlaceType.other,
  };
}

/// A found place: short name ("Adajan Patiya bus stop"), the rest of the
/// address and how far it is from you (when known).
@immutable
class PlaceResult {
  const PlaceResult({
    required this.name,
    required this.address,
    required this.lat,
    required this.lon,
    this.category = PlaceCategory.pin,
    this.distanceMeters,
  });

  final String name;
  final String address;
  final double lat;
  final double lon;
  final PlaceCategory category;
  final double? distanceMeters;

  LatLng get point => LatLng(lat, lon);

  PlaceResult withDistanceFrom(LatLng? from) => PlaceResult(
    name: name,
    address: address,
    lat: lat,
    lon: lon,
    category: category,
    distanceMeters: from == null ? null : metresBetween(from, point),
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'address': address,
    'lat': lat,
    'lon': lon,
    'category': category.name,
  };

  factory PlaceResult.fromJson(Map<String, dynamic> j) => PlaceResult(
    name: j['name'] as String? ?? '',
    address: j['address'] as String? ?? '',
    lat: (j['lat'] as num).toDouble(),
    lon: (j['lon'] as num).toDouble(),
    category:
        PlaceCategory.values.asNameMap()[j['category']] ?? PlaceCategory.pin,
  );

  @override
  bool operator ==(Object other) =>
      other is PlaceResult &&
      other.name == name &&
      other.address == address &&
      other.lat == lat &&
      other.lon == lon &&
      other.category == category &&
      other.distanceMeters == distanceMeters;

  @override
  int get hashCode =>
      Object.hash(name, address, lat, lon, category, distanceMeters);
}

/// The search couldn't reach the server ("Can't search right now").
class GeocodingException implements Exception {
  const GeocodingException(this.message);

  final String message;

  @override
  String toString() => 'GeocodingException: $message';
}

/// Place search and "what's here?". Behind an interface so a paid
/// provider (or a test fake) can take Nominatim's place.
abstract class GeocodingService {
  /// Places matching [query], nearest to [near] first. [cancel] completing
  /// drops the request. Throws [GeocodingException] when offline.
  Future<List<PlaceResult>> search(
    String query, {
    required String language,
    LatLng? near,
    Future<void>? cancel,
  });

  /// The place at [point], or null when there's no address there.
  Future<PlaceResult?> reverse(LatLng point, {required String language});
}

/// OpenStreetMap Nominatim. Usage policy: a generic User-Agent (no
/// personal details) and at most 1 request a second.
class NominatimGeocodingService implements GeocodingService {
  NominatimGeocodingService({http.Client? client})
    : _client = client ?? TracedHttpClient();

  final http.Client _client;
  static const _host = 'nominatim.openstreetmap.org';
  static const _headers = {'User-Agent': 'ItsTimeApp/1.0'};
  DateTime _last = DateTime.fromMillisecondsSinceEpoch(0);

  Future<dynamic> _get(
    String path,
    Map<String, String> query, {
    Future<void>? cancel,
  }) async {
    final wait = const Duration(seconds: 1) - DateTime.now().difference(_last);
    if (wait > Duration.zero) await Future<void>.delayed(wait);
    _last = DateTime.now();
    final request = http.AbortableRequest(
      'GET',
      Uri.https(_host, path, query),
      abortTrigger: cancel,
    )..headers.addAll(_headers);
    try {
      final res = await http.Response.fromStream(
        await _client.send(request).timeout(const Duration(seconds: 10)),
      );
      if (res.statusCode != 200) {
        throw GeocodingException('HTTP ${res.statusCode}');
      }
      return jsonDecode(utf8.decode(res.bodyBytes));
    } on http.RequestAbortedException {
      rethrow;
    } on GeocodingException {
      rethrow;
    } on Object catch (e) {
      throw GeocodingException('$e');
    }
  }

  @override
  Future<List<PlaceResult>> search(
    String query, {
    required String language,
    LatLng? near,
    Future<void>? cancel,
  }) async {
    final q = query.trim();
    if (q.length < 3) return const [];
    final data = await _get('/search', {
      'q': q,
      'format': 'jsonv2',
      'addressdetails': '1',
      'limit': '8',
      if (near != null)
        'viewbox': [
          near.longitude - .5,
          near.latitude + .5,
          near.longitude + .5,
          near.latitude - .5,
        ].join(','),
      'bounded': '0',
      'accept-language': language,
    }, cancel: cancel);
    return parseSearch(data, near: near);
  }

  @override
  Future<PlaceResult?> reverse(LatLng point, {required String language}) async {
    final data = await _get('/reverse', {
      'lat': '${point.latitude}',
      'lon': '${point.longitude}',
      'format': 'jsonv2',
      'zoom': '18',
      'addressdetails': '1',
      'accept-language': language,
    });
    return parseReverse(data);
  }

  /// Search JSON → results, nearest first when [near] is known.
  static List<PlaceResult> parseSearch(Object? data, {LatLng? near}) {
    if (data is! List) return const [];
    final found = [
      for (final j in data.whereType<Map<String, dynamic>>())
        ?_place(j, shortAddress: true)?.withDistanceFrom(near),
    ];
    if (near != null) {
      // Stable: Nominatim's order breaks ties.
      final indexed = found.indexed.toList()
        ..sort((a, b) {
          final d = a.$2.distanceMeters!.compareTo(b.$2.distanceMeters!);
          return d != 0 ? d : a.$1.compareTo(b.$1);
        });
      return [for (final (_, p) in indexed) p];
    }
    return found;
  }

  /// Reverse JSON → the place, with the full address.
  static PlaceResult? parseReverse(Object? data) {
    if (data is! Map<String, dynamic> || data['error'] != null) return null;
    return _place(data, shortAddress: false);
  }

  static PlaceResult? _place(
    Map<String, dynamic> j, {
    required bool shortAddress,
  }) {
    final lat = double.tryParse('${j['lat']}');
    final lon = double.tryParse('${j['lon']}');
    if (lat == null || lon == null) return null;
    final parts = (j['display_name'] as String? ?? '')
        .split(',')
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();
    final address = j['address'];
    final country = address is Map ? address['country'] as String? : null;
    if (country != null && parts.isNotEmpty && parts.last == country) {
      parts.removeLast();
    }
    final named = j['name'] as String?;
    final name = (named != null && named.trim().isNotEmpty)
        ? named.trim()
        : (parts.isEmpty ? '' : parts.first);
    var rest = parts.where((p) => p != name).toList();
    if (shortAddress) rest = rest.take(3).toList();
    return PlaceResult(
      name: name,
      address: _joinPostcode(rest),
      lat: lat,
      lon: lon,
      category: PlaceCategory.of(
        j['category'] as String?,
        j['type'] as String?,
      ),
    );
  }

  /// "Gujarat, 395009" → "Gujarat 395009", as addresses are written.
  static String _joinPostcode(List<String> parts) {
    final out = <String>[];
    for (final p in parts) {
      if (out.isNotEmpty && RegExp(r'^\d[\d\s-]*$').hasMatch(p)) {
        out[out.length - 1] = '${out.last} $p';
      } else {
        out.add(p);
      }
    }
    return out.join(', ');
  }
}

final geocodingServiceProvider = Provider<GeocodingService>(
  (ref) => NominatimGeocodingService(),
);

/// Where a search is.
enum SearchPhase { idle, loading, done, error }

/// Search-as-you-type over a [GeocodingService]: waits 400 ms after the
/// last key, needs 3 characters, remembers the last 30 queries and drops
/// the request in flight when the text changes.
class PlaceSearcher extends ChangeNotifier {
  PlaceSearcher(
    this._service, {
    required this.language,
    this.near,
    this.debounce = const Duration(milliseconds: 400),
  });

  final GeocodingService _service;
  final String language;
  final Duration debounce;

  /// Your last known position: nearby results first, and distances.
  LatLng? near;

  static const minChars = 3;
  static const cacheSize = 30;

  final _cache = <String, List<PlaceResult>>{};
  Timer? _timer;
  Completer<void>? _cancel;
  String _query = '';
  var _disposed = false;

  SearchPhase phase = SearchPhase.idle;
  List<PlaceResult> results = const [];

  String get query => _query;

  /// The text changed.
  void update(String text) {
    final q = text.trim();
    if (q == _query && phase != SearchPhase.error) return;
    _query = q;
    _timer?.cancel();
    _abort();
    if (q.length < minChars) {
      _set(SearchPhase.idle, const []);
      return;
    }
    final cached = _cache[q.toLowerCase()];
    if (cached != null) {
      _set(SearchPhase.done, cached);
      return;
    }
    _set(SearchPhase.loading, results);
    _timer = Timer(debounce, () => _run(q));
  }

  /// Try the same text again (after an error).
  void retry() {
    final q = _query;
    _query = '';
    update(q);
  }

  Future<void> _run(String q) async {
    final cancel = _cancel = Completer<void>();
    try {
      final found = await _service.search(
        q,
        language: language,
        near: near,
        cancel: cancel.future,
      );
      if (_disposed || cancel.isCompleted || q != _query) return;
      _cancel = null;
      _cache[q.toLowerCase()] = found;
      while (_cache.length > cacheSize) {
        _cache.remove(_cache.keys.first);
      }
      _set(SearchPhase.done, found);
    } on Object {
      if (_disposed || cancel.isCompleted || q != _query) return;
      _cancel = null;
      _set(SearchPhase.error, const []);
    }
  }

  void _abort() {
    final c = _cancel;
    if (c != null && !c.isCompleted) c.complete();
    _cancel = null;
  }

  void _set(SearchPhase p, List<PlaceResult> r) {
    phase = p;
    results = r;
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _abort();
    super.dispose();
  }
}

/// The part of [name] that matches [query] (case ignored), as
/// (before, match, after); null when it doesn't contain it.
(String, String, String)? matchParts(String name, String query) {
  final q = query.trim();
  if (q.isEmpty) return null;
  final i = name.toLowerCase().indexOf(q.toLowerCase());
  if (i < 0) return null;
  return (
    name.substring(0, i),
    name.substring(i, i + q.length),
    name.substring(i + q.length),
  );
}
