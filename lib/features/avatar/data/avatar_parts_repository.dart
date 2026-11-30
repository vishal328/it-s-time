// The avatar options the app may offer (GET /catalog/avatar-parts): fetched with the cached ETag,
// kept in Drift (app_settings), and the full engine set as the last resort offline.
import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/generated/vibra_api.dart';
import '../../../core/db/app_database.dart';
import '../vibra_avatar.dart';

/// The Studio's parts, in the tab order of the prototype (AV_LABELS).
const avatarPartOrder = ['body', 'color', 'eyes', 'mouth', 'top', 'extra', 'bg'];

class AvatarOption {
  const AvatarOption(this.value, {this.premium = false});
  final String value;

  /// VIP only: shown locked until VIP exists (phase 2).
  final bool premium;
}

class AvatarParts {
  const AvatarParts(this.parts);
  final Map<String, List<AvatarOption>> parts;

  factory AvatarParts.fromJson(Map<String, Object?> json) => AvatarParts({
    for (final part in avatarPartOrder)
      part: [
        for (final o in (json[part] as List<Object?>? ?? const []).cast<Map<String, Object?>>())
          // Only values this engine can draw.
          if (VibraAvatarKit.options[part]!.contains(o['value']))
            AvatarOption(o['value']! as String, premium: o['premium'] == true),
      ],
  });

  /// Every engine option, all free (never reached the API yet).
  static final fallback = AvatarParts({
    for (final part in avatarPartOrder) part: [for (final v in VibraAvatarKit.options[part]!) AvatarOption(v)],
  });

  /// What Randomize may pick: shown and free.
  Map<String, List<String>> get free => {
    for (final e in parts.entries) e.key: [for (final o in e.value) if (!o.premium) o.value],
  };
}

class AvatarPartsRepository {
  AvatarPartsRepository({required this.api, required this.db});
  final VibraApi api;
  final AppDatabase db;

  static const _key = 'catalog.avatar_parts';

  Future<AvatarParts> load() async {
    final raw = await db.readSetting(_key);
    Map<String, Object?>? cached;
    try {
      cached = raw == null ? null : jsonDecode(raw) as Map<String, Object?>;
    } catch (_) {
      cached = null;
    }
    AvatarParts? fromCache() =>
        cached == null ? null : AvatarParts.fromJson((cached['parts'] as Map).cast<String, Object?>());
    try {
      final res = await api.catalog.getAvatarParts(
        options: Options(
          extra: {kSkipAuth: true},
          headers: {if (cached?['etag'] != null) 'If-None-Match': cached!['etag']},
        ),
      );
      final parts = res.data!.parts.toJson();
      await db.writeSetting(_key, jsonEncode({'etag': res.headers.value('etag'), 'parts': parts}));
      return AvatarParts.fromJson(parts);
    } on DioException catch (_) {
      // 304 (unchanged) or offline: the saved copy, else everything the engine has.
      return fromCache() ?? AvatarParts.fallback;
    }
  }
}
