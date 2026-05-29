import 'package:ble_scanner/core/permissions/permission_service.dart';
import 'package:ble_scanner/cubits/scan_cubit/scan_cubit.dart';
import 'package:ble_scanner/cubits/scan_cubit/scan_state.dart';
import 'package:ble_scanner/models/ble_device_model.dart';
import 'package:ble_scanner/screens/scan/widgets/device_list_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';
import 'package:go_router/go_router.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final _permissionService = const PermissionService();
  bool _permissionsGranted = false;
  bool _checkingPermissions = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initPermissions());
  }

  Future<void> _initPermissions() async {
    setState(() => _checkingPermissions = true);

    var result = await _permissionService.requestBlePermissions();
    if (!result.granted) {
      final has = await _permissionService.hasBlePermissions();
      result = has
          ? const PermissionRequestResult(granted: true)
          : result;
    }

    if (!mounted) return;

    setState(() {
      _checkingPermissions = false;
      _permissionsGranted = result.granted;
    });

    if (!result.granted) {
      context.read<ScanCubit>().setPermissionError(
        result.permanentlyDenied
            ? 'Permissions permanently denied. Open Settings to grant '
                'Bluetooth and Location.'
            : 'Bluetooth and Location permissions are required to scan.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ScanCubit, ScanState>(
      builder: (context, scanState) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('BLE Vitals Scanner'),
            centerTitle: true,
            actions: [
              if (scanState.isScanning)
                const Padding(
                  padding: EdgeInsets.only(right: 16),
                  child: Center(
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                ),
            ],
          ),
          body: Column(
            children: [
              _ScanStatusBar(
                isScanning: scanState.isScanning,
                bleStatus: scanState.bleStatus,
                deviceCount: scanState.deviceList.length,
              ),
              if (_checkingPermissions)
                const Expanded(
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (!_permissionsGranted)
                Expanded(child: _PermissionDeniedView(onRetry: _initPermissions))
              else if (scanState.error != null)
                MaterialBanner(
                  content: Text(scanState.error!),
                  actions: [
                    TextButton(
                      onPressed: () => context.read<ScanCubit>().startScan(),
                      child: const Text('RETRY'),
                    ),
                  ],
                ),
              Expanded(
                child: scanState.deviceList.isEmpty
                    ? _EmptyScanView(isScanning: scanState.isScanning)
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: scanState.deviceList.length,
                        itemBuilder: (context, index) {
                          final device = scanState.deviceList[index];
                          return DeviceListTile(
                            device: device,
                            onTap: () async =>
                                _onDeviceTapped(device, scanState),
                          );
                        },
                      ),
              ),
            ],
          ),
          floatingActionButton: _permissionsGranted && !_checkingPermissions
              ? FloatingActionButton.extended(
                  onPressed: scanState.isScanning
                      ? () => context.read<ScanCubit>().stopScan()
                      : () => context.read<ScanCubit>().startScan(),
                  icon: Icon(
                    scanState.isScanning ? Icons.stop : Icons.bluetooth_searching,
                  ),
                  label: Text(scanState.isScanning ? 'Stop scan' : 'Start scan'),
                )
              : null,
        );
      },
    );
  }

  Future<void> _onDeviceTapped(
    BleDeviceModel device,
    ScanState scanState,
  ) async {
    if (scanState.isScanning) {
      await context.read<ScanCubit>().stopScan();
    }
    if (!mounted) return;
    await context.push('/device', extra: device);
  }
}

class _ScanStatusBar extends StatelessWidget {
  final bool isScanning;
  final BleStatus bleStatus;
  final int deviceCount;

  const _ScanStatusBar({
    required this.isScanning,
    required this.bleStatus,
    required this.deviceCount,
  });

  @override
  Widget build(BuildContext context) {
    final statusLabel = switch (bleStatus) {
      BleStatus.ready => isScanning ? 'Scanning…' : 'Bluetooth ready',
      BleStatus.poweredOff => 'Bluetooth is off',
      BleStatus.unauthorized => 'Bluetooth permission denied',
      BleStatus.unsupported => 'BLE not supported',
      _ => 'Checking Bluetooth…',
    };

    return Container(
      width: double.infinity,
      color: Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Icon(
            isScanning ? Icons.radar : Icons.bluetooth,
            size: 18,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '$statusLabel · $deviceCount device(s)',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyScanView extends StatelessWidget {
  final bool isScanning;

  const _EmptyScanView({required this.isScanning});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.bluetooth_searching,
            size: 64,
            color: Theme.of(context).colorScheme.outline,
          ),
          const SizedBox(height: 16),
          Text(
            isScanning
                ? 'Searching for nearby devices…'
                : 'Tap "Start scan" to find BLE devices',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ],
      ),
    );
  }
}

class _PermissionDeniedView extends StatelessWidget {
  final VoidCallback onRetry;

  const _PermissionDeniedView({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.lock_outline, size: 56),
            const SizedBox(height: 16),
            const Text(
              'Bluetooth and Location permissions are required to scan for devices.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Grant permissions'),
            ),
            TextButton(
              onPressed: () => const PermissionService().openSettings(),
              child: const Text('Open Settings'),
            ),
          ],
        ),
      ),
    );
  }
}
