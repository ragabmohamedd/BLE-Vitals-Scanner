import 'dart:async';

import 'package:ble_scanner/core/constants/ble_constants.dart';
import 'package:ble_scanner/core/errors/ble_exceptions.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';

class BleTarget {
  const BleTarget({
    required this.serviceId,
    required this.characteristicId,
    required this.label,
    this.canNotify = false,
    this.canRead = false,
    this.priority = 99,
  });

  final Uuid serviceId;
  final Uuid characteristicId;
  final String label;
  final bool canNotify;
  final bool canRead;
  final int priority;

  String get key => '$serviceId|$characteristicId';
}

class BleRepository {
  BleRepository({FlutterReactiveBle? ble}) : _ble = ble ?? FlutterReactiveBle();

  final FlutterReactiveBle _ble;

  StreamSubscription<DiscoveredDevice>? _scanSubscription;
  StreamSubscription<ConnectionStateUpdate>? _connectionSubscription;

  Stream<BleStatus> get statusStream => _ble.statusStream;

  BleStatus get status => _ble.status;

  void registerScanSubscription(StreamSubscription<DiscoveredDevice> subscription) {
    _scanSubscription = subscription;
  }

  Stream<DiscoveredDevice> scanForDevices() {
    return _ble.scanForDevices(
      withServices: [],
      scanMode: ScanMode.lowLatency,
    );
  }

  Future<void> stopScan() async {
    if (_scanSubscription == null) return;
    await _scanSubscription?.cancel();
    _scanSubscription = null;
    await Future<void>.delayed(BleConstants.postScanDelay);
  }

  Future<void> prepareForConnection() async {
    await stopScan();
  }

  Stream<ConnectionStateUpdate> connectToDevice(String deviceId) {
    return _ble.connectToDevice(
      id: deviceId,
      connectionTimeout: BleConstants.connectionTimeout,
    );
  }

  void trackConnection(StreamSubscription<ConnectionStateUpdate> subscription) {
    _connectionSubscription = subscription;
  }

  Future<void> disconnect() async {
    await _connectionSubscription?.cancel();
    _connectionSubscription = null;
  }

  Future<List<DiscoveredService>> discoverServices(String deviceId) async {
    try {
      // ignore: deprecated_member_use
      return await _ble.discoverServices(deviceId);
    } catch (e) {
      debugPrint('discoverServices error: $e');
      throw ServiceNotFoundException(deviceId);
    }
  }

  Stream<List<int>> subscribeToCharacteristic({
    required String deviceId,
    required Uuid serviceId,
    required Uuid characteristicId,
  }) {
    final characteristic = QualifiedCharacteristic(
      deviceId: deviceId,
      serviceId: serviceId,
      characteristicId: characteristicId,
    );
    return _ble.subscribeToCharacteristic(characteristic);
  }

  Future<List<int>> readCharacteristic({
    required String deviceId,
    required Uuid serviceId,
    required Uuid characteristicId,
  }) {
    final characteristic = QualifiedCharacteristic(
      deviceId: deviceId,
      serviceId: serviceId,
      characteristicId: characteristicId,
    );
    return _ble.readCharacteristic(characteristic);
  }

  Future<void> dispose() async {
    await stopScan();
    await disconnect();
  }
}

bool _uuidMatches(Uuid actual, String shortOrFull) {
  final normalized = shortOrFull.toLowerCase().replaceAll('-', '');
  final actualNorm = actual.toString().toLowerCase().replaceAll('-', '');
  return actualNorm == normalized || actualNorm.endsWith(normalized);
}

bool _isGenericGattService(Uuid serviceId) {
  final id = serviceId.toString().toLowerCase();
  return id.contains('1800') ||
      id.contains('1801') ||
      id.contains('180a');
}

/// All characteristics that can deliver live sensor data.
List<BleTarget> findDataTargets(List<DiscoveredService> services) {
  final targets = <BleTarget>[];
  final seen = <String>{};

  void add(
    DiscoveredService service,
    DiscoveredCharacteristic char,
    String label,
    int priority,
  ) {
    final key = '${service.serviceId}|${char.characteristicId}';
    if (seen.contains(key)) return;
    seen.add(key);
    targets.add(
      BleTarget(
        serviceId: service.serviceId,
        characteristicId: char.characteristicId,
        label: label,
        canNotify: char.isNotifiable || char.isIndicatable,
        canRead: char.isReadable,
        priority: priority,
      ),
    );
  }

  for (final service in services) {
    for (final char in service.characteristics) {
      if (_uuidMatches(char.characteristicId, BleConstants.vitalsCharacteristicUuid)) {
        add(service, char, 'Vitals', 0);
      }
    }
  }

  for (final service in services) {
    for (final char in service.characteristics) {
      if (_uuidMatches(char.characteristicId, BleConstants.heartRateMeasurementUuid)) {
        add(service, char, 'Heart Rate', 1);
      }
    }
  }

  for (final service in services) {
    if (_isGenericGattService(service.serviceId)) continue;
    for (final char in service.characteristics) {
      if (char.isNotifiable || char.isIndicatable) {
        add(service, char, 'Notify', 10);
      }
    }
  }

  for (final service in services) {
    if (_isGenericGattService(service.serviceId)) continue;
    for (final char in service.characteristics) {
      if (char.isReadable) {
        add(service, char, 'Read', 20);
      }
    }
  }

  targets.sort((a, b) => a.priority.compareTo(b.priority));
  return targets;
}

List<BleTarget> notifyTargets(List<BleTarget> targets) =>
    targets.where((t) => t.canNotify).toList();

List<BleTarget> readTargets(List<BleTarget> targets) =>
    targets.where((t) => t.canRead).toList();
