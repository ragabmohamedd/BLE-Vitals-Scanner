/// Converts raw BLE bytes into display values.
class DataParser {
  DataParser._();

  /// Picks the best parser based on characteristic UUID and byte layout.
  static double parseAuto(List<int> bytes, {String? characteristicId}) {
    if (bytes.isEmpty) return 0;

    final hint = characteristicId?.toLowerCase() ?? '';

    if (hint.contains('2a37')) {
      return parseHeartRate(bytes).toDouble();
    }

    if (hint.contains('2a6d')) {
      // PLX SpO2 spot-check — simplified: use byte 1 if present
      if (bytes.length >= 2) return bytes[1].toDouble();
    }

    if (bytes.length >= 2) {
      final bigEndian = ((bytes[0] << 8) | bytes[1]) / 10.0;
      final littleEndian = ((bytes[1] << 8) | bytes[0]) / 10.0;

      if (bigEndian > 0 && bigEndian < 10000) return bigEndian;
      if (littleEndian > 0 && littleEndian < 10000) return littleEndian;

      // uint16 little-endian raw (common for sensors)
      final u16Le = bytes[0] | (bytes[1] << 8);
      if (u16Le > 0 && u16Le < 10000) return u16Le.toDouble();

      final u16Be = (bytes[0] << 8) | bytes[1];
      if (u16Be > 0 && u16Be < 10000) return u16Be.toDouble();
    }

    // Heart-rate style: flags + uint8 (even without UUID hint)
    if (bytes.length >= 2 && bytes[0] <= 0x1F) {
      final hr = parseHeartRate(bytes);
      if (hr > 0) return hr.toDouble();
    }

    if (bytes.length == 1 && bytes[0] > 0) return bytes[0].toDouble();

    for (var i = bytes.length - 1; i >= 0; i--) {
      if (bytes[i] > 0) return bytes[i].toDouble();
    }

    return bytes[0].toDouble();
  }

  /// Bluetooth SIG Heart Rate Measurement (0x2A37).
  static int parseHeartRate(List<int> bytes) {
    if (bytes.isEmpty) return 0;
    final flags = bytes[0];
    if ((flags & 0x01) == 0) {
      return bytes.length > 1 ? bytes[1] : 0;
    }
    if (bytes.length >= 3) {
      return bytes[1] | (bytes[2] << 8);
    }
    return 0;
  }

  static String parseToHex(List<int> bytes) {
    if (bytes.isEmpty) return '(empty)';
    return bytes
        .map((b) => '0x${b.toRadixString(16).padLeft(2, '0').toUpperCase()}')
        .join(' ');
  }
}
