import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/modules/avatar_setup/buddies.dart';
import 'package:its_time/services/profile_service.dart';

/// The user's picture as a circle: name initial, buddy or photo.
class ProfileAvatar extends ConsumerWidget {
  const ProfileAvatar({
    super.key,
    required this.size,
    this.buddyFraction = 64 / 120,
    this.initialFontSize,
    this.profile,
  });

  final double size;

  /// Buddy picture size as a fraction of [size].
  final double buddyFraction;

  /// Defaults to 56/120 of [size].
  final double? initialFontSize;

  /// Shows this instead of the saved profile (e.g. an unsaved draft).
  final ProfileState? profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ProfileState p = profile ?? ref.watch(profileProvider);
    final t = context.tokens;
    final buddy = Buddy.byId(p.avatarBuddy);
    final photo = p.avatarPhotoPath;

    Widget child;
    Color bg = t.tint;
    if (p.avatarKind == AvatarKind.photo && photo != null) {
      child = Image.file(
        File(photo),
        key: ValueKey('${p.photoVersion}'),
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _initial(p, t),
      );
    } else if (p.avatarKind == AvatarKind.buddy && buddy != null) {
      bg = buddy.background(t.isDark);
      child = Center(
        child: Image.asset(
          AppAssets.avatar(buddy.id),
          width: size * buddyFraction,
          height: size * buddyFraction,
          fit: BoxFit.contain,
        ),
      );
    } else {
      child = _initial(p, t);
    }

    return ClipOval(
      child: Container(width: size, height: size, color: bg, child: child),
    );
  }

  Widget _initial(ProfileState p, AppTokens t) => Center(
    child: p.initial.isEmpty
        ? AppIcon('camera', size: size * 0.33, color: t.tintText)
        : Text(
            p.initial,
            style: ts(
              initialFontSize ?? size * 56 / 120,
              FontWeight.w800,
              t.tintText,
              height: 1,
            ),
          ),
  );
}
