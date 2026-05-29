/// Exceptions خاصة بالـ BLE
class BleException implements Exception {
  final String message;
  const BleException(this.message);

  @override
  String toString() => 'BleException: $message';
}

/// لما البلوتوث مش شغال
class BluetoothDisabledException extends BleException {
  const BluetoothDisabledException()
    : super('Bluetooth is disabled. Please enable it from settings.');
}

/// لما الصلاحيات مرفوضة
class PermissionDeniedException extends BleException {
  const PermissionDeniedException()
    : super('Bluetooth permissions denied. Please grant permissions.');
}

/// لما الاتصال فشل
class ConnectionFailedException extends BleException {
  final String deviceId;
  const ConnectionFailedException(this.deviceId)
    : super('Failed to connect to device: $deviceId');
}

/// لما الـ Service مش متلاقي
class ServiceNotFoundException extends BleException {
  final String serviceUuid;
  const ServiceNotFoundException(this.serviceUuid)
    : super('Service not found: $serviceUuid');
}
