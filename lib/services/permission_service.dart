import 'package:permission_handler/permission_handler.dart';

class PermissionService {
  PermissionService._();

  static final PermissionService instance = PermissionService._();

  static Future<bool> request(Permission permission) async {
    try {
      var status = await permission.status;
      if (await isGranted(permission)) {
        return true;
      }
      if (status.isPermanentlyDenied) {
        await openAppSettings();
        status = await permission.status;
        return await isGranted(permission);
      }
      status = await permission.request();
      if (await isGranted(permission)) {
        return true;
      }
      if (status.isPermanentlyDenied) {
        await openAppSettings();
        status = await permission.status;
        return await isGranted(permission);
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> isGranted(Permission permission) async {
    try {
      final status = await permission.status;
      return status.isGranted || status.isLimited;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> openAppSettings() async {
    try {
      return await openAppSettings();
    } catch (_) {
      return false;
    }
  }
}
