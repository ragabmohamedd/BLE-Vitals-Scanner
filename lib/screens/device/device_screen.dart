import 'package:ble_scanner/core/enums/connection_phase.dart';
import 'package:ble_scanner/core/utils/data_parser.dart';
import 'package:ble_scanner/cubits/device_cubit/device_cubit.dart';
import 'package:ble_scanner/cubits/device_cubit/device_state.dart';
import 'package:ble_scanner/cubits/scan_cubit/scan_cubit.dart';
import 'package:ble_scanner/models/ble_device_model.dart';
import 'package:ble_scanner/screens/device/widgets/connection_status_card.dart';
import 'package:ble_scanner/screens/device/widgets/live_data_card.dart';
import 'package:ble_scanner/screens/device/widgets/services_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class DeviceScreen extends StatefulWidget {
  final BleDeviceModel device;
  const DeviceScreen({super.key, required this.device});

  @override
  State<DeviceScreen> createState() => _DeviceScreenState();
}

class _DeviceScreenState extends State<DeviceScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _connect());
  }

  Future<void> _connect() async {
    await context.read<ScanCubit>().stopScan();
    if (!mounted) return;
    await context.read<DeviceCubit>().connect(widget.device);
  }

  Future<void> _disconnectAndPop() async {
    await context.read<DeviceCubit>().disconnect();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          context.read<DeviceCubit>().disconnect();
        }
      },
      child: BlocBuilder<DeviceCubit, DeviceState>(
        builder: (context, deviceState) {
          return Scaffold(
            appBar: AppBar(
              title: Text(widget.device.name),
              centerTitle: true,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: _disconnectAndPop,
              ),
              actions: [
                if (deviceState.phase != ConnectionPhase.idle)
                  IconButton(
                    icon: const Icon(Icons.bluetooth_disabled),
                    tooltip: 'Disconnect',
                    onPressed: _disconnectAndPop,
                  ),
              ],
            ),
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ConnectionStatusCard(
                    phase: deviceState.phase,
                    deviceId: deviceState.deviceId ?? widget.device.id,
                    statusText: deviceState.statusText,
                    error: deviceState.error,
                  ),
                  if (deviceState.statusDetail != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      deviceState.statusDetail!,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                  if (deviceState.phase == ConnectionPhase.error &&
                      deviceState.error != null) ...[
                    const SizedBox(height: 8),
                    Card(
                      color: Theme.of(context).colorScheme.errorContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(deviceState.error!),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  LiveDataCard(
                    value: deviceState.parsedValue,
                    rawHex: DataParser.parseToHex(deviceState.rawData),
                    history: deviceState.dataHistory,
                    isLive: deviceState.hasReceivedData,
                    hasReceivedData: deviceState.hasReceivedData,
                    activeSource: deviceState.activeSource,
                  ),
                  if (deviceState.phase == ConnectionPhase.connected &&
                      !deviceState.hasReceivedData) ...[
                    const SizedBox(height: 8),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          'Targets found: ${deviceState.dataTargetsFound}\n'
                          'Notify subscriptions: ${deviceState.notifySubscriptions}\n\n'
                          'If this stays empty, the device is not sending sensor '
                          'data (e.g. phone/speaker). Use a BLE vitals simulator or '
                          'heart-rate band.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  if (deviceState.services.isNotEmpty)
                    ServicesList(services: deviceState.services),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
