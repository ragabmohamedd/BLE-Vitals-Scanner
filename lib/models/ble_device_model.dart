import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';

/// موديل الجهاز المكتشف - بيغلف DiscoveredDevice
class BleDeviceModel {
  final String id; // MAC Address
  final String name; // اسم الجهاز
  final int rssi; // قوة الإشارة (سالب، كلما قرب من 0 أحسن)
  final DateTime lastSeen; // آخر مرة اتشاف

  const BleDeviceModel({
    required this.id,
    required this.name,
    required this.rssi,
    required this.lastSeen,
  });

  /// بنبني الموديل من DiscoveredDevice اللي بترجعه المكتبة
  factory BleDeviceModel.fromDiscoveredDevice(DiscoveredDevice device) {
    return BleDeviceModel(
      id: device.id,
      // لو مفيش اسم، بنعرض جزء من الـ MAC Address
      name: device.name.isEmpty
          ? 'Unknown (${device.id.substring(0, 8)})'
          : device.name,
      rssi: device.rssi,
      lastSeen: DateTime.now(),
    );
  }

  /// نسخة منقحة بـ RSSI جديد
  BleDeviceModel copyWith({int? rssi, DateTime? lastSeen}) {
    return BleDeviceModel(
      id: id,
      name: name,
      rssi: rssi ?? this.rssi,
      lastSeen: lastSeen ?? this.lastSeen,
    );
  }

  /// تحويل قوة الإشارة لنص مفهوم
  String get signalStrength {
    if (rssi >= -50) return 'Excellent';
    if (rssi >= -65) return 'Good';
    if (rssi >= -75) return 'Fair';
    return 'Weak';
  }

  /// تحويل قوة الإشارة لنسبة مئوية للـ UI
  double get signalPercent {
    // RSSI بيتراوح من -100 (أضعف) إلى -30 (أقوى)
    return ((rssi + 100) / 70).clamp(0.0, 1.0);
  }
}
