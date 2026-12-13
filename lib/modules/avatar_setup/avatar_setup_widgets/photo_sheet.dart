import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:its_time/services/avatar_photo_service.dart';
import 'package:its_time/services/permission_service.dart';
import 'package:its_time/services/profile_service.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';

enum PhotoSheetAction { camera, gallery, remove }

/// What the photo sheet ended with: [remove], or a photo picked into
/// [path]. Null from [pickFromPhotoSheet] means nothing changed.
typedef PhotoSheetResult = ({bool remove, String? path});

/// Shows the photo sheet and, for camera or gallery, picks the photo into
/// [fileName] (the profile photo by default). A denied permission shows a
/// SnackBar with "Open settings".
Future<PhotoSheetResult?> pickFromPhotoSheet(
  BuildContext context, {
  String? title,
  String? fileName,
}) async {
  final action = await showPhotoSheet(context, title: title);
  if (action == null || !context.mounted) return null;
  if (action == PhotoSheetAction.remove) return (remove: true, path: null);
  final source = action == PhotoSheetAction.camera
      ? ImageSource.camera
      : ImageSource.gallery;
  final (result, path) = fileName == null
      ? await AvatarPhotoService.pick(source)
      : await AvatarPhotoService.pick(source, fileName: fileName);
  if (result == PhotoPickResult.denied && context.mounted) {
    final l10n = context.l10n;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.photoPermissionDenied),
        action: SnackBarAction(
          label: l10n.openSettings,
          onPressed: PermissionService.openAppSettings,
        ),
      ),
    );
  }
  return result == PhotoPickResult.picked ? (remove: false, path: path) : null;
}

/// Photo sheet that saves straight to the profile (first-run Avatar step,
/// Settings → Profile picture).
Future<void> changeProfilePhoto(
  BuildContext context,
  WidgetRef ref, {
  String? title,
}) async {
  final r = await pickFromPhotoSheet(context, title: title);
  if (r == null) return;
  final profile = ref.read(profileProvider.notifier);
  if (r.remove) {
    await AvatarPhotoService.delete(ref.read(profileProvider).avatarPhotoPath);
    await profile.clearAvatar();
  } else {
    await profile.setPhoto(r.path!);
  }
}

/// "Add a photo" bottom sheet (design "AvatarPhoto"); Edit profile passes
/// "Change picture" as [title] (design "ProfilePhoto").
Future<PhotoSheetAction?> showPhotoSheet(
  BuildContext context, {
  String? title,
}) {
  final t = context.tokens;
  return showModalBottomSheet<PhotoSheetAction>(
    context: context,
    backgroundColor: t.surface,
    barrierColor: t.scrim,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => _PhotoSheet(title: title),
  );
}

class _PhotoSheet extends StatelessWidget {
  const _PhotoSheet({this.title});

  final String? title;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        10,
        20,
        30 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 5,
              decoration: BoxDecoration(
                color: t.border,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title ?? l10n.addPhoto,
                  style: ts(20, FontWeight.w800, t.text),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.photoPrivacy,
                  style: ts(14, FontWeight.w400, t.muted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          _SheetRow(
            icon: 'camera',
            title: l10n.takePhoto,
            subtitle: l10n.takePhotoSub,
            onTap: () => Navigator.pop(context, PhotoSheetAction.camera),
          ),
          _SheetRow(
            icon: 'image',
            title: l10n.chooseGallery,
            subtitle: l10n.chooseGallerySub,
            onTap: () => Navigator.pop(context, PhotoSheetAction.gallery),
          ),
          _SheetRow(
            icon: 'trash',
            title: l10n.removePicture,
            subtitle: l10n.removePictureSub,
            danger: true,
            onTap: () => Navigator.pop(context, PhotoSheetAction.remove),
          ),
          const SizedBox(height: 8),
          AppButton.secondary(
            label: l10n.cancel,
            height: 50,
            onTap: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}

class _SheetRow extends StatelessWidget {
  const _SheetRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.danger = false,
  });

  final String icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        child: Row(
          children: [
            IconTile(
              icon: icon,
              size: 44,
              radius: 14,
              background: danger ? t.dangerTint : null,
              iconColor: danger ? t.danger : null,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: ts(16, FontWeight.w700, danger ? t.danger : t.text),
                  ),
                  Text(subtitle, style: ts(13, FontWeight.w400, t.muted)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
