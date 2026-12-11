// Save a photo to the phone's gallery and share it with other apps. Native, no plugin (channel
// "vibra/photo" in MainActivity.kt / AppDelegate.swift): Android writes to MediaStore (Pictures/Vibra)
// and shares through the app's FileProvider; iOS adds to Photos and opens the share sheet.
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

class PhotoActionException implements Exception {
  const PhotoActionException(this.code);

  /// NO_ACCESS (photos permission refused), DOWNLOAD (the photo could not be fetched), FAILED.
  final String code;

  @override
  String toString() => 'PhotoActionException($code)';
}

abstract interface class PhotoActions {
  /// Adds the photo at [path] to the gallery.
  Future<void> save(String path);

  /// Opens the system share sheet with the photo at [path].
  Future<void> share(String path);

  /// A local copy of the photo in the cache under [key]: from [localPath] when it is still on the phone
  /// (just sent), else [url] downloaded once.
  Future<String> file({required String key, String? localPath, String? url});
}

class PlatformPhotoActions implements PhotoActions {
  PlatformPhotoActions({Dio? http}) : _http = http ?? Dio();
  static const _channel = MethodChannel('vibra/photo');
  final Dio _http;

  @override
  Future<void> save(String path) => _call('save', path);

  @override
  Future<void> share(String path) => _call('share', path);

  Future<void> _call(String method, String path) async {
    try {
      await _channel.invokeMethod<void>(method, {'path': path, 'mime': _mime(path)});
    } on PlatformException catch (e) {
      throw PhotoActionException(e.code == 'NO_ACCESS' ? 'NO_ACCESS' : 'FAILED');
    }
  }

  @override
  Future<String> file({required String key, String? localPath, String? url}) async {
    final local = localPath != null && File(localPath).existsSync() ? File(localPath) : null;
    if (local == null && url == null) throw const PhotoActionException('DOWNLOAD');
    // Always under the cache's shared/ folder: the only one Android's share provider exposes.
    final dir = Directory('${(await getTemporaryDirectory()).path}/shared');
    await dir.create(recursive: true);
    final ext = _ext(local?.path ?? url!);
    final safe = key.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    final target = File('${dir.path}/vibra-$safe.$ext');
    if (target.existsSync() && target.lengthSync() > 0) return target.path;
    if (local != null) return (await local.copy(target.path)).path;
    try {
      // A plain request: the signed storage URL needs no token.
      await _http.download(url!, target.path);
      return target.path;
    } on DioException catch (_) {
      if (target.existsSync()) target.deleteSync();
      throw const PhotoActionException('DOWNLOAD');
    }
  }

  static String _ext(String url) {
    final path = Uri.tryParse(url)?.path.toLowerCase() ?? '';
    for (final e in ['jpg', 'jpeg', 'png', 'webp']) {
      if (path.endsWith('.$e')) return e == 'jpeg' ? 'jpg' : e;
    }
    return 'webp';
  }

  static String _mime(String path) => switch (path.split('.').last.toLowerCase()) {
    'jpg' || 'jpeg' => 'image/jpeg',
    'png' => 'image/png',
    _ => 'image/webp',
  };
}

final photoActionsProvider = Provider<PhotoActions>((_) => PlatformPhotoActions());
