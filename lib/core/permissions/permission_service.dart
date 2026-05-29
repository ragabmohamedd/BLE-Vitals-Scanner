import 'package:permission_handler/permission_handler.dart';

/// Handles Android Bluetooth and location permissions.
class PermissionService {
  const PermissionService();

  static const List<Permission> _blePermissions = [
    Permission.bluetooth,
    Permission.bluetoothScan,
    Permission.bluetoothConnect,
    Permission.locationWhenInUse,
  ];

  Future<bool> hasBlePermissions() async {
    for (final permission in _blePermissions) {
      final status = await permission.status;
      if (!status.isGranted) return false;
    }
    return true;
  }

  Future<PermissionRequestResult> requestBlePermissions() async {
    final statuses = await _blePermissions.request();

    final denied = statuses.entries
        .where((e) => !e.value.isGranted)
        .map((e) => e.key)
        .toList();

    if (denied.isEmpty) {
      return const PermissionRequestResult(granted: true);
    }

    final permanentlyDenied = denied.any(
      (p) => statuses[p]?.isPermanentlyDenied ?? false,
    );

    return PermissionRequestResult(
      granted: false,
      permanentlyDenied: permanentlyDenied,
      deniedPermissions: denied,
    );
  }

  Future<bool> openSettings() => openAppSettings();
}

class PermissionRequestResult {
  final bool granted;
  final bool permanentlyDenied;
  final List<Permission> deniedPermissions;

  const PermissionRequestResult({
    required this.granted,
    this.permanentlyDenied = false,
    this.deniedPermissions = const [],
  });
}
