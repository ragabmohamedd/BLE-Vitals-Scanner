import 'dart:async';

import 'package:ble_scanner/core/constants/ble_constants.dart';
import 'package:ble_scanner/core/enums/connection_phase.dart';
import 'package:ble_scanner/core/utils/data_parser.dart';
import 'package:ble_scanner/cubits/device_cubit/device_state.dart';
import 'package:ble_scanner/data/repositories/ble_repository.dart';
import 'package:ble_scanner/models/ble_device_model.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';

class DeviceCubit extends Cubit<DeviceState> {
  DeviceCubit(this._repository) : super(const DeviceState());

  final BleRepository _repository;

  StreamSubscription<ConnectionStateUpdate>? _connectionSubscription;
  final List<StreamSubscription<List<int>>> _notifySubscriptions = [];
  final Set<String> _subscribedKeys = {};
  Timer? _connectionTimeoutTimer;
  Timer? _readPollTimer;
  bool _connectionHandled = false;
  String? _sessionDeviceId;
  List<BleTarget> _activeTargets = [];

  Future<void> connect(BleDeviceModel device) async {
    if (_sessionDeviceId == device.id &&
        (state.phase == ConnectionPhase.connecting ||
            state.phase == ConnectionPhase.discovering ||
            state.phase == ConnectionPhase.connected)) {
      return;
    }

    await disconnect();

    _connectionHandled = false;
    _sessionDeviceId = device.id;
    _subscribedKeys.clear();
    _activeTargets = [];

    emit(
      DeviceState(
        phase: ConnectionPhase.connecting,
        deviceId: device.id,
        deviceName: device.name,
        statusDetail: 'Stopping scan…',
      ),
    );

    _startConnectionTimeout();

    await _repository.prepareForConnection();
    if (isClosed) return;

    emit(state.copyWith(statusDetail: 'Connecting to device…'));

    _connectionSubscription = _repository.connectToDevice(device.id).listen(
      (update) {
        switch (update.connectionState) {
          case DeviceConnectionState.connected:
            if (_connectionHandled) return;
            _connectionHandled = true;
            _cancelConnectionTimeout();
            unawaited(_onConnected(device));
          case DeviceConnectionState.disconnected:
            _cancelConnectionTimeout();
            if (state.phase != ConnectionPhase.idle) {
              unawaited(_onDisconnected());
            }
          case DeviceConnectionState.connecting:
            emit(state.copyWith(phase: ConnectionPhase.connecting));
          case DeviceConnectionState.disconnecting:
            emit(state.copyWith(phase: ConnectionPhase.disconnected));
        }
      },
      onError: (Object e) {
        _cancelConnectionTimeout();
        emit(
          state.copyWith(
            phase: ConnectionPhase.error,
            error: e.toString(),
          ),
        );
      },
      onDone: () {
        _cancelConnectionTimeout();
        if (!state.hasReceivedData && state.phase == ConnectionPhase.connecting) {
          emit(
            state.copyWith(
              phase: ConnectionPhase.error,
              error: 'Connection closed. Try again.',
            ),
          );
        }
      },
    );
    _repository.trackConnection(_connectionSubscription!);
  }

  void _startConnectionTimeout() {
    _connectionTimeoutTimer?.cancel();
    _connectionTimeoutTimer = Timer(const Duration(seconds: 25), () {
      if (state.phase == ConnectionPhase.connecting ||
          state.phase == ConnectionPhase.discovering) {
        emit(
          state.copyWith(
            phase: ConnectionPhase.error,
            error: 'Connection timed out.',
          ),
        );
        disconnect();
      }
    });
  }

  void _cancelConnectionTimeout() {
    _connectionTimeoutTimer?.cancel();
    _connectionTimeoutTimer = null;
  }

  Future<void> _onConnected(BleDeviceModel device) async {
    emit(
      state.copyWith(
        phase: ConnectionPhase.discovering,
        statusDetail: 'Discovering GATT services…',
        clearError: true,
      ),
    );

    try {
      final services = await _repository.discoverServices(device.id);
      if (isClosed) return;

      _activeTargets = findDataTargets(services);
      final notifyList = notifyTargets(_activeTargets);
      final readList = readTargets(_activeTargets);

      debugPrint(
        'GATT: ${services.length} services, '
        '${_activeTargets.length} targets, '
        '${notifyList.length} notify, ${readList.length} read',
      );

      emit(
        state.copyWith(
          phase: ConnectionPhase.connected,
          services: services,
          dataTargetsFound: _activeTargets.length,
          statusDetail: _activeTargets.isEmpty
              ? 'No sensor characteristics on this device'
              : 'Subscribing to ${notifyList.length} notify + reading ${readList.length} chars…',
        ),
      );

      if (_activeTargets.isEmpty) {
        emit(
          state.copyWith(
            error:
                'This device has no readable/notifiable characteristics. '
                'Use a BLE vitals peripheral or heart-rate monitor.',
          ),
        );
        return;
      }

      _listenToTargets(device.id, notifyList);

      emit(
        state.copyWith(
          notifySubscriptions: _notifySubscriptions.length,
        ),
      );

      await _readTargetsParallel(device.id, readList);
      _startReadPolling(device.id, readList);

      if (!state.hasReceivedData) {
        emit(
          state.copyWith(
            statusDetail:
                'Connected. Waiting for data from device '
                '(${notifyList.length} notify active)…',
          ),
        );
      }
    } catch (e) {
      debugPrint('_onConnected error: $e');
      emit(
        state.copyWith(
          phase: ConnectionPhase.error,
          error: 'Discovery failed: $e',
        ),
      );
    }
  }

  void _listenToTargets(String deviceId, List<BleTarget> targets) {
    for (final target in targets) {
      if (_subscribedKeys.contains(target.key)) continue;

      try {
        final sub = _repository
            .subscribeToCharacteristic(
              deviceId: deviceId,
              serviceId: target.serviceId,
              characteristicId: target.characteristicId,
            )
            .listen(
              (data) {
                debugPrint(
                  'Notify [${target.label}] ${DataParser.parseToHex(data)}',
                );
                _onCharacteristicData(data, target);
              },
              onError: (Object e) {
                debugPrint('Notify error [${target.label}]: $e');
              },
            );
        _notifySubscriptions.add(sub);
        _subscribedKeys.add(target.key);
      } catch (e) {
        debugPrint('Subscribe failed [${target.label}]: $e');
      }
    }
  }

  Future<void> _readTargetsParallel(
    String deviceId,
    List<BleTarget> targets,
  ) async {
    if (targets.isEmpty) return;

    await Future.wait(
      targets.map((target) async {
        try {
          final data = await _repository.readCharacteristic(
            deviceId: deviceId,
            serviceId: target.serviceId,
            characteristicId: target.characteristicId,
          );
          if (data.isNotEmpty) {
            debugPrint('Read [${target.label}] ${DataParser.parseToHex(data)}');
            _onCharacteristicData(data, target);
          }
        } catch (e) {
          debugPrint('Read failed [${target.label}]: $e');
        }
      }),
    );
  }

  void _startReadPolling(String deviceId, List<BleTarget> targets) {
    _readPollTimer?.cancel();
    if (targets.isEmpty) return;

    _readPollTimer = Timer.periodic(
      BleConstants.readPollInterval,
      (_) {
        if (isClosed) return;
        if (state.hasReceivedData && _notifySubscriptions.isNotEmpty) return;
        unawaited(_readTargetsParallel(deviceId, targets));
      },
    );
  }

  void _onCharacteristicData(List<int> data, BleTarget target) {
    if (data.isEmpty) return;

    final value = DataParser.parseAuto(
      data,
      characteristicId: target.characteristicId.toString(),
    );

    final history = [...state.dataHistory, value];
    if (history.length > 50) history.removeAt(0);

    emit(
      state.copyWith(
        rawData: data,
        parsedValue: value,
        dataHistory: history,
        phase: ConnectionPhase.connected,
        hasReceivedData: true,
        activeSource: '${target.label} (${target.characteristicId})',
        statusDetail: 'Receiving live data',
        clearError: true,
      ),
    );
  }

  Future<void> _cancelNotifySubscriptions() async {
    for (final sub in _notifySubscriptions) {
      await sub.cancel();
    }
    _notifySubscriptions.clear();
    _subscribedKeys.clear();
  }

  Future<void> _onDisconnected() async {
    _readPollTimer?.cancel();
    _readPollTimer = null;
    await _cancelNotifySubscriptions();
    _connectionHandled = false;
    _sessionDeviceId = null;
    _activeTargets = [];

    emit(state.copyWith(phase: ConnectionPhase.disconnected));
  }

  Future<void> disconnect() async {
    _cancelConnectionTimeout();
    _readPollTimer?.cancel();
    _readPollTimer = null;
    _connectionHandled = false;
    _sessionDeviceId = null;
    _activeTargets = [];

    await _repository.disconnect();
    await _cancelNotifySubscriptions();
    await _connectionSubscription?.cancel();
    _connectionSubscription = null;

    emit(const DeviceState());
  }

  @override
  Future<void> close() async {
    await disconnect();
    return super.close();
  }
}
