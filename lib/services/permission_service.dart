import 'package:permission_handler/permission_handler.dart';
import 'package:permission_handler/permission_handler.dart' as ph;
import 'package:its_time/services/telemetry/analytics.dart';

class PermissionService {
  PermissionService._();

  static final PermissionService instance = PermissionService._();

  static Future<bool> request(Permission permission) async {
    final granted = await _request(permission);
    _report(permission, granted);
    return granted;
  }

  static Future<bool> _request(Permission permission) async {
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

  /// Shows the system prompt unless the permission is already granted or
  /// blocked for good (never opens the phone's Settings). Returns whether
  /// it's granted now.
  static Future<bool> requestIfAskable(Permission permission) async {
    final granted = await _requestIfAskable(permission);
    _report(permission, granted);
    return granted;
  }

  static Future<bool> _requestIfAskable(Permission permission) async {
    try {
      if (await isGranted(permission)) return true;
      if (await permission.status.isPermanentlyDenied) return false;
      final status = await permission.request();
      return status.isGranted || status.isLimited;
    } catch (_) {
      return false;
    }
  }

  static void _report(Permission permission, bool granted) =>
      Analytics.permissionResult(
        permission.toString().split('.').last,
        granted: granted,
      );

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
      return await ph.openAppSettings();
    } catch (_) {
      return false;
    }
  }
}
