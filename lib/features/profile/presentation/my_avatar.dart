// Your own avatar, for places that show only that of your profile (the composer card, the Profile tab).
// It rebuilds when the avatar changes, not on every profile refresh, so the screens around it don't.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../avatar/vibra_avatar.dart';
import '../data/me_controller.dart';

class MyAvatar extends ConsumerWidget {
  const MyAvatar({super.key, required this.size, this.placeholder});
  final double size;

  /// Shown until your profile has loaded (an empty square of [size] when null).
  final Widget? placeholder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = ref.watch(meProvider.select((m) => m.value == null ? null : AvatarConfig.fromJson(m.value!.me.avatar.toJson()).key));
    final me = ref.read(meProvider).value?.me;
    if (key == null || me == null) return placeholder ?? SizedBox(width: size, height: size);
    return VibraAvatar(AvatarConfig.fromJson(me.avatar.toJson()), size: size);
  }
}
