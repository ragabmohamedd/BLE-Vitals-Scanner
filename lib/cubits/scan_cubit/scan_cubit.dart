import 'dart:async';

import 'package:ble_scanner/core/constants/ble_constants.dart';
import 'package:ble_scanner/cubits/scan_cubit/scan_state.dart';
import 'package:ble_scanner/data/repositories/ble_repository.dart';
import 'package:ble_scanner/models/ble_device_model.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';

class ScanCubit extends Cubit<ScanState> {
  ScanCubit(this._repository) : super(const ScanState()) {
    _listenBleStatus();
  }

  final BleRepository _repository;

  StreamSubscription<DiscoveredDevice>? _scanSubscription;
  StreamSubscription<BleStatus>? _statusSubscription;
  Timer? _scanTimer;
  final Map<String, BleDeviceModel> _discoveredDevices = {};

  void _listenBleStatus() {
    _statusSubscription = _repository.statusStream.listen((status) {
      emit(state.copyWith(bleStatus: status));
      if (status != BleStatus.ready && state.isScanning) {
        stopScan();
      }
    });
  }

  Future<void> startScan() async {
    if (state.isScanning) return;

    if (_repository.status != BleStatus.ready) {
      emit(
        state.copyWith(
          error: 'Bluetooth is not ready (${_repository.status}). '
              'Enable Bluetooth and try again.',
          clearDevices: false,
        ),
      );
      return;
    }

    _discoveredDevices.clear();
    emit(
      state.copyWith(
        isScanning: true,
        devices: {},
        clearError: true,
      ),
    );

    _scanSubscription = _repository.scanForDevices().listen(
      (device) {
        if (device.rssi < BleConstants.minRssiThreshold) return;

        _discoveredDevices[device.id] =
            _discoveredDevices.containsKey(device.id)
            ? _discoveredDevices[device.id]!.copyWith(
                rssi: device.rssi,
                lastSeen: DateTime.now(),
              )
            : BleDeviceModel.fromDiscoveredDevice(device);

        emit(state.copyWith(devices: Map.from(_discoveredDevices)));
      },
      onError: (Object e) {
        emit(state.copyWith(isScanning: false, error: e.toString()));
      },
      onDone: () {
        emit(state.copyWith(isScanning: false));
      },
    );
    _repository.registerScanSubscription(_scanSubscription!);

    _scanTimer = Timer(BleConstants.scanTimeout, stopScan);
  }

  Future<void> stopScan() async {
    _scanTimer?.cancel();
    _scanTimer = null;
    await _repository.stopScan();
    _scanSubscription = null;
    emit(state.copyWith(isScanning: false));
  }

  void setPermissionError(String message) {
    emit(state.copyWith(error: message, isScanning: false));
  }

  @override
  Future<void> close() async {
    _scanTimer?.cancel();
    await _scanSubscription?.cancel();
    await _statusSubscription?.cancel();
    return super.close();
  }
}
