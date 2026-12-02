// Every country (GET /catalog/countries) in the app's language, ETag-cached in Drift.
import 'dart:convert';
import 'dart:ui' show PlatformDispatcher;

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/generated/vibra_api.dart';
import '../../../core/l10n/language.dart';
import '../../../core/providers.dart';

class CountryItem {
  const CountryItem(this.code, this.name, this.flag);
  final String code, name, flag;
  Map<String, Object?> toJson() => {'code': code, 'name': name, 'flag': flag};
}

GetCountriesLang countriesLanguage([String? code]) {
  final c = code ?? PlatformDispatcher.instance.locale.languageCode;
  final mapped = c == 'tl' ? 'fil' : c;
  return GetCountriesLang.values.firstWhere((l) => l.value == mapped, orElse: () => GetCountriesLang.en);
}

final countriesProvider = FutureProvider<List<CountryItem>>((ref) async {
  final api = ref.watch(apiProvider);
  final db = ref.watch(databaseProvider);
  final lang = countriesLanguage(ref.watch(appLanguageProvider).value ?? deviceLanguage());
  final key = 'catalog.countries.${lang.value}';
  final raw = await db.readSetting(key);
  Map<String, Object?>? cached;
  try {
    cached = raw == null ? null : jsonDecode(raw) as Map<String, Object?>;
  } on FormatException catch (_) {
    cached = null;
  }
  List<CountryItem> parse(Object? items) => [
    for (final c in (items as List? ?? const []).cast<Map>()) CountryItem(c['code'] as String, c['name'] as String, c['flag'] as String),
  ];
  try {
    final res = await api.catalog.getCountries(
      lang: lang,
      options: Options(extra: {kSkipAuth: true}, headers: {if (cached?['etag'] != null) 'If-None-Match': cached!['etag']}),
    );
    final items = res.data!.toJson()['items'];
    await db.writeSetting(key, jsonEncode({'etag': res.headers.value('etag'), 'items': items}));
    return parse(items);
  } on DioException catch (_) {
    return parse(cached?['items']);
  }
});
