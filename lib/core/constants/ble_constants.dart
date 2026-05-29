/// BLE-related constants.
class BleConstants {
  BleConstants._();

  static const String vitalsServiceUuid =
      '12345678-1234-1234-1234-123456789abc';

  static const String vitalsCharacteristicUuid =
      'abcdefab-cdef-abcd-efab-cdefabcdefab';

  static const String heartRateServiceUuid =
      '0000180d-0000-1000-8000-00805f9b34fb';

  static const String heartRateMeasurementUuid =
      '00002a37-0000-1000-8000-00805f9b34fb';

  static const Duration connectionTimeout = Duration(seconds: 15);
  static const Duration scanTimeout = Duration(seconds: 30);
  static const Duration postScanDelay = Duration(milliseconds: 150);
  static const Duration readPollInterval = Duration(milliseconds: 500);

  static const int minRssiThreshold = -95;
}
