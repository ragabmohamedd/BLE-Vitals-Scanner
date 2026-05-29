import 'package:ble_scanner/core/enums/connection_phase.dart';
import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';

class DeviceState {
  final ConnectionPhase phase;
  final String? deviceId;
  final String? deviceName;
  final List<DiscoveredService> services;
  final List<int> rawData;
  final double parsedValue;
  final List<double> dataHistory;
  final String? error;
  final bool hasReceivedData;
  final String? activeSource;
  final int notifySubscriptions;
  final int dataTargetsFound;
  final String? statusDetail;

  const DeviceState({
    this.phase = ConnectionPhase.idle,
    this.deviceId,
    this.deviceName,
    this.services = const [],
    this.rawData = const [],
    this.parsedValue = 0.0,
    this.dataHistory = const [],
    this.error,
    this.hasReceivedData = false,
    this.activeSource,
    this.notifySubscriptions = 0,
    this.dataTargetsFound = 0,
    this.statusDetail,
  });

  bool get isConnected =>
      phase == ConnectionPhase.connected ||
      (phase == ConnectionPhase.connecting && hasReceivedData);

  bool get isConnecting =>
      phase == ConnectionPhase.connecting ||
      phase == ConnectionPhase.discovering;

  String get statusText {
    switch (phase) {
      case ConnectionPhase.idle:
        return 'Not connected';
      case ConnectionPhase.connecting:
        return 'Connecting…';
      case ConnectionPhase.discovering:
        return 'Discovering services…';
      case ConnectionPhase.connected:
        if (!hasReceivedData) {
          return 'Connected — searching for data…';
        }
        return activeSource != null
            ? 'Live: $activeSource'
            : 'Connected — live data';
      case ConnectionPhase.disconnected:
        return 'Disconnected';
      case ConnectionPhase.error:
        return 'Error';
    }
  }

  DeviceState copyWith({
    ConnectionPhase? phase,
    String? deviceId,
    String? deviceName,
    List<DiscoveredService>? services,
    List<int>? rawData,
    double? parsedValue,
    List<double>? dataHistory,
    String? error,
    bool clearError = false,
    bool clearServices = false,
    bool? hasReceivedData,
    String? activeSource,
    int? notifySubscriptions,
    int? dataTargetsFound,
    String? statusDetail,
  }) {
    return DeviceState(
      phase: phase ?? this.phase,
      deviceId: deviceId ?? this.deviceId,
      deviceName: deviceName ?? this.deviceName,
      services: clearServices ? const [] : (services ?? this.services),
      rawData: rawData ?? this.rawData,
      parsedValue: parsedValue ?? this.parsedValue,
      dataHistory: dataHistory ?? this.dataHistory,
      error: clearError ? null : (error ?? this.error),
      hasReceivedData: hasReceivedData ?? this.hasReceivedData,
      activeSource: activeSource ?? this.activeSource,
      notifySubscriptions: notifySubscriptions ?? this.notifySubscriptions,
      dataTargetsFound: dataTargetsFound ?? this.dataTargetsFound,
      statusDetail: statusDetail ?? this.statusDetail,
    );
  }
}
