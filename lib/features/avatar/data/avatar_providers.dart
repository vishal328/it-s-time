import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../vibra_avatar.dart';
import 'avatar_parts_repository.dart';

final avatarPartsRepositoryProvider = Provider<AvatarPartsRepository>(
  (ref) => AvatarPartsRepository(api: ref.watch(apiProvider), db: ref.watch(databaseProvider)),
);

/// The parts catalog, loaded once per app run (ETag keeps it cheap).
final avatarPartsProvider = FutureProvider<AvatarParts>((ref) => ref.watch(avatarPartsRepositoryProvider).load());

/// The signed-in user's saved avatar (GET /me/avatar). Invalidate after saving.
final myAvatarProvider = FutureProvider<AvatarConfig>((ref) async {
  final res = await ref.watch(apiProvider).avatar.getMyAvatar();
  return AvatarConfig.fromJson(res.data!.toJson());
});
