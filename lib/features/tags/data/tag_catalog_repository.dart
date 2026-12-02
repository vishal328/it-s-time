// The tag catalog (GET /catalog/tags) in the app's language: fetched with the cached ETag, kept in
// Drift (app_settings), so onboarding and My tags open instantly and work offline.
import 'dart:convert';
import 'dart:ui' show PlatformDispatcher;

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/generated/vibra_api.dart';
import '../../../core/db/app_database.dart';
import '../../../core/l10n/language.dart';
import '../../../core/providers.dart';

class CatalogTag {
  const CatalogTag({required this.id, required this.key, required this.label});
  final int id;
  final String key;
  final String label;
}

class CatalogCategory {
  const CatalogCategory({
    required this.key,
    required this.name,
    required this.emoji,
    required this.isPrivate,
    required this.maxPerUser,
    required this.inOnboarding,
    required this.onboardingOrder,
    required this.tags,
  });
  final String key, name, emoji;
  final bool isPrivate, inOnboarding;
  final int maxPerUser;
  final int? onboardingOrder;
  final List<CatalogTag> tags;

  /// "Needs – What I'm Looking For" → "Needs" (the prototype's short chip label).
  String get shortName => name.split(' –').first;
}

class TagCatalogData {
  const TagCatalogData(this.categories);
  final List<CatalogCategory> categories;

  factory TagCatalogData.fromJson(Map<String, Object?> json) => TagCatalogData([
    for (final c in (json['categories'] as List).cast<Map<String, Object?>>())
      CatalogCategory(
        key: c['key']! as String,
        name: c['name']! as String,
        emoji: c['emoji']! as String,
        isPrivate: c['isPrivate'] == true,
        maxPerUser: (c['maxPerUser'] as num?)?.toInt() ?? 10,
        inOnboarding: c['inOnboarding'] == true,
        onboardingOrder: (c['onboardingOrder'] as num?)?.toInt(),
        tags: [
          for (final t in (c['tags'] as List).cast<Map<String, Object?>>())
            CatalogTag(id: (t['id']! as num).toInt(), key: t['key']! as String, label: t['label']! as String),
        ],
      ),
  ]);

  /// The categories onboarding (S04) shows, in the admin's onboarding order.
  List<CatalogCategory> get onboarding =>
      categories.where((c) => c.inOnboarding).toList()..sort((a, b) => (a.onboardingOrder ?? 0).compareTo(b.onboardingOrder ?? 0));

  CatalogCategory? categoryOf(int tagId) {
    for (final c in categories) {
      if (c.tags.any((t) => t.id == tagId)) return c;
    }
    return null;
  }
}

/// The catalog language for [languageCode] (default: the phone's language) when Vibra has it, else English.
GetTagCatalogLang catalogLanguage([String? languageCode]) {
  final code = languageCode ?? PlatformDispatcher.instance.locale.languageCode;
  final mapped = code == 'tl' ? 'fil' : code;
  return GetTagCatalogLang.values.firstWhere((l) => l.value == mapped, orElse: () => GetTagCatalogLang.en);
}

class TagCatalogRepository {
  TagCatalogRepository({required this.api, required this.db});
  final VibraApi api;
  final AppDatabase db;

  Future<TagCatalogData?> load(GetTagCatalogLang lang) async {
    final key = 'catalog.tags.${lang.value}';
    final raw = await db.readSetting(key);
    Map<String, Object?>? cached;
    try {
      cached = raw == null ? null : jsonDecode(raw) as Map<String, Object?>;
    } catch (_) {
      cached = null;
    }
    try {
      final res = await api.catalog.getTagCatalog(
        lang: lang,
        options: Options(
          extra: {kSkipAuth: true},
          headers: {if (cached?['etag'] != null) 'If-None-Match': cached!['etag']},
        ),
      );
      final body = res.data!.toJson();
      await db.writeSetting(key, jsonEncode({'etag': res.headers.value('etag'), 'body': body}));
      return TagCatalogData.fromJson(body);
    } on DioException catch (_) {
      // 304 (unchanged) or offline: the saved copy.
      final body = cached?['body'];
      return body is Map ? TagCatalogData.fromJson(body.cast<String, Object?>()) : null;
    }
  }
}

final tagCatalogRepositoryProvider = Provider<TagCatalogRepository>(
  (ref) => TagCatalogRepository(api: ref.watch(apiProvider), db: ref.watch(databaseProvider)),
);

/// Null only when the API was never reached and nothing is saved. In the language chosen in Settings
/// (S-07), so the tags switch with the rest of the app.
final tagCatalogProvider = FutureProvider<TagCatalogData?>(
  (ref) => ref.watch(tagCatalogRepositoryProvider).load(catalogLanguage(ref.watch(appLanguageProvider).value ?? deviceLanguage())),
);
