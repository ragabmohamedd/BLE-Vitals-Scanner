import 'package:ble_scanner/models/ble_device_model.dart';
import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';

class ScanState {
  final bool isScanning;
  final Map<String, BleDeviceModel> devices;
  final String? error;
  final BleStatus bleStatus;

  const ScanState({
    this.isScanning = false,
    this.devices = const {},
    this.error,
    this.bleStatus = BleStatus.unknown,
  });

  List<BleDeviceModel> get deviceList {
    final list = devices.values.toList();
    list.sort((a, b) => b.rssi.compareTo(a.rssi));
    return list;
  }

  ScanState copyWith({
    bool? isScanning,
    Map<String, BleDeviceModel>? devices,
    String? error,
    BleStatus? bleStatus,
    bool clearError = false,
    bool clearDevices = false,
  }) {
    return ScanState(
      isScanning: isScanning ?? this.isScanning,
      devices: clearDevices ? {} : (devices ?? this.devices),
      error: clearError ? null : (error ?? this.error),
      bleStatus: bleStatus ?? this.bleStatus,
    );
  }
}
