import 'package:ble_scanner/models/ble_device_model.dart';
import 'package:flutter/material.dart';

class DeviceListTile extends StatelessWidget {
  final BleDeviceModel device;
  final VoidCallback onTap;

  const DeviceListTile({super.key, required this.device, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: ListTile(
        onTap: onTap,
        leading: _SignalIcon(percent: device.signalPercent),
        title: Text(
          device.name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              device.id,
              style: const TextStyle(fontSize: 11, color: Colors.grey),
            ),
            Text('Signal: ${device.signalStrength} (${device.rssi} dBm)'),
          ],
        ),
        trailing: const Icon(Icons.chevron_right),
        isThreeLine: true,
      ),
    );
  }
}

class _SignalIcon extends StatelessWidget {
  final double percent;
  const _SignalIcon({required this.percent});

  @override
  Widget build(BuildContext context) {
    final color = percent > 0.6
        ? Colors.green
        : percent > 0.3
        ? Colors.orange
        : Colors.red;

    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        shape: BoxShape.circle,
      ),
      child: Icon(Icons.bluetooth, color: color),
    );
  }
}
