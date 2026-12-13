import 'dart:io';

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

enum PhotoPickResult { picked, cancelled, denied, failed }

/// Picks a profile photo and keeps it in the app's documents folder.
/// The photo never leaves the phone.
class AvatarPhotoService {
  AvatarPhotoService._();

  static const _fileName = 'avatar.jpg';

  /// Edit profile picks into this file; Save moves it with [commit].
  static const draftFileName = 'avatar_draft.jpg';

  /// Picks into the documents folder as [fileName] (the profile photo by
  /// default).
  static Future<(PhotoPickResult, String?)> pick(
    ImageSource source, {
    String fileName = _fileName,
  }) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        maxWidth: 512,
        imageQuality: 85,
      );
      if (picked == null) return (PhotoPickResult.cancelled, null);
      final dir = await getApplicationDocumentsDirectory();
      final target = File('${dir.path}/$fileName');
      await File(picked.path).copy(target.path);
      // Same file name every time: drop the old image from the cache.
      await FileImage(target).evict();
      return (PhotoPickResult.picked, target.path);
    } on PlatformException catch (e) {
      final denied =
          e.code.contains('access_denied') || e.code.contains('permission');
      return (denied ? PhotoPickResult.denied : PhotoPickResult.failed, null);
    } catch (_) {
      return (PhotoPickResult.failed, null);
    }
  }

  /// Makes a picked draft the profile photo; returns its path.
  static Future<String> commit(String draftPath) async {
    final draft = File(draftPath);
    final target = File('${draft.parent.path}/$_fileName');
    await draft.rename(target.path);
    await FileImage(target).evict();
    await FileImage(draft).evict();
    return target.path;
  }

  static Future<void> delete(String? path) async {
    if (path == null) return;
    try {
      final f = File(path);
      if (await f.exists()) await f.delete();
      await FileImage(f).evict();
    } catch (_) {}
  }
}
