import 'package:ble_scanner/core/enums/connection_phase.dart';
import 'package:flutter/material.dart';

class ConnectionStatusCard extends StatelessWidget {
  final ConnectionPhase phase;
  final String deviceId;
  final String statusText;
  final String? error;

  const ConnectionStatusCard({
    super.key,
    required this.phase,
    required this.deviceId,
    required this.statusText,
    this.error,
  });

  Color get _statusColor {
    switch (phase) {
      case ConnectionPhase.connected:
        return Colors.green;
      case ConnectionPhase.connecting:
      case ConnectionPhase.discovering:
        return Colors.orange;
      case ConnectionPhase.error:
        return Colors.red;
      case ConnectionPhase.disconnected:
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  IconData get _statusIcon {
    switch (phase) {
      case ConnectionPhase.connected:
        return Icons.bluetooth_connected;
      case ConnectionPhase.connecting:
      case ConnectionPhase.discovering:
        return Icons.bluetooth_searching;
      case ConnectionPhase.error:
        return Icons.bluetooth_disabled;
      case ConnectionPhase.disconnected:
        return Icons.bluetooth_disabled;
      default:
        return Icons.bluetooth;
    }
  }

  bool get _showProgress =>
      phase == ConnectionPhase.connecting ||
      phase == ConnectionPhase.discovering;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: _statusColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: _showProgress
                  ? CircularProgressIndicator(
                      color: _statusColor,
                      strokeWidth: 2,
                    )
                  : Icon(_statusIcon, color: _statusColor),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    statusText,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: _statusColor,
                    ),
                  ),
                  Text(
                    deviceId,
                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                  if (error != null && phase == ConnectionPhase.connected)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        error!,
                        style: TextStyle(
                          fontSize: 11,
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
