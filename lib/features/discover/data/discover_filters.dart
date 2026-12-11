// S06 filters (prototype DEFAULT_FILTERS): location (Worldwide, Nearby or countries), Show me,
// orientation and the age range [minAge] to [maxAge]. Saved per user, so Discover opens as it was left.
import 'package:flutter/foundation.dart';

/// "Show me" options (prototype GENDER_OPTS), as the API names them.
const showMeOptions = ['man', 'woman', 'trans-woman', 'trans-man', 'non-binary'];

/// Orientations in the filter (prototype ORIENT_LIST): sexuality tag keys.
const orientationOptions = ['straight', 'gay', 'lesbian', 'bisexual', 'pansexual', 'asexual', 'queer'];

const discoverMinAge = 18;

/// The age slider's top; there it means "and older".
const discoverAgeCap = 60;
const discoverDefaultMaxAge = 40;

@immutable
class DiscoverFilters {
  const DiscoverFilters({
    this.nearby = false,
    this.countries = const [],
    this.genders = const [],
    this.orientations = const [],
    this.minAge = discoverMinAge,
    this.maxAge = discoverDefaultMaxAge,
    this.verified = false,
  });

  final bool nearby;
  final List<String> countries;
  final List<String> genders;
  final List<String> orientations;

  /// The youngest shown (18 means no lower limit beyond the app's own).
  final int minAge;
  final int maxAge;

  /// G-03: Verified only.
  final bool verified;

  static const initial = DiscoverFilters();

  /// The number on the filter button (prototype activeFilters()).
  int get activeCount =>
      genders.length +
      orientations.length +
      countries.length +
      (nearby ? 1 : 0) +
      // The age range counts once, whichever end moved.
      (minAge != discoverMinAge || maxAge != discoverDefaultMaxAge ? 1 : 0) +
      (verified ? 1 : 0);

  DiscoverFilters copyWith({
    bool? nearby,
    List<String>? countries,
    List<String>? genders,
    List<String>? orientations,
    int? minAge,
    int? maxAge,
    bool? verified,
  }) => DiscoverFilters(
    nearby: nearby ?? this.nearby,
    countries: countries ?? this.countries,
    genders: genders ?? this.genders,
    orientations: orientations ?? this.orientations,
    minAge: minAge ?? this.minAge,
    maxAge: maxAge ?? this.maxAge,
    verified: verified ?? this.verified,
  );

  /// Worldwide: no Nearby, no countries.
  DiscoverFilters worldwide() => copyWith(nearby: false, countries: const []);

  /// Nearby and countries exclude each other (prototype).
  DiscoverFilters withNearby(bool on) => copyWith(nearby: on, countries: on ? const [] : countries);

  DiscoverFilters toggleCountry(String code) => copyWith(nearby: false, countries: _toggle(countries, code));
  DiscoverFilters toggleGender(String g) => copyWith(genders: _toggle(genders, g));
  DiscoverFilters toggleOrientation(String o) => copyWith(orientations: _toggle(orientations, o));

  static List<String> _toggle(List<String> list, String v) => list.contains(v) ? (list.where((x) => x != v).toList()) : [...list, v];

  /// The max age the API gets: none at the cap ("60+").
  int? get maxAgeQuery => maxAge >= discoverAgeCap ? null : maxAge;

  /// The min age the API gets: none at 18 (everyone in the app is 18+).
  int? get minAgeQuery => minAge > discoverMinAge ? minAge : null;

  Map<String, Object?> toJson() => {
    'nearby': nearby,
    'countries': countries,
    'genders': genders,
    'orientations': orientations,
    'minAge': minAge,
    'maxAge': maxAge,
    'verified': verified,
  };

  /// Unknown or broken saved values fall back to the defaults.
  factory DiscoverFilters.fromJson(Map<String, Object?> json) {
    List<String> strings(Object? v, [List<String>? allowed]) =>
        v is List ? v.whereType<String>().where((x) => allowed == null || allowed.contains(x)).toList() : const [];
    final age = json['maxAge'];
    final maxAge = age is int && age >= discoverMinAge && age <= discoverAgeCap ? age : discoverDefaultMaxAge;
    final low = json['minAge'];
    return DiscoverFilters(
      nearby: json['nearby'] == true,
      countries: strings(json['countries']),
      genders: strings(json['genders'], showMeOptions),
      orientations: strings(json['orientations'], orientationOptions),
      minAge: low is int && low >= discoverMinAge && low <= maxAge ? low : discoverMinAge,
      maxAge: maxAge,
      verified: json['verified'] == true,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is DiscoverFilters &&
      other.nearby == nearby &&
      other.minAge == minAge &&
      other.maxAge == maxAge &&
      other.verified == verified &&
      listEquals(other.countries, countries) &&
      listEquals(other.genders, genders) &&
      listEquals(other.orientations, orientations);

  @override
  int get hashCode =>
      Object.hash(nearby, minAge, maxAge, verified, Object.hashAll(countries), Object.hashAll(genders), Object.hashAll(orientations));
}
