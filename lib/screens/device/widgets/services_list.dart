import 'package:flutter/material.dart';
import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';

class ServicesList extends StatelessWidget {
  final List<DiscoveredService> services;
  const ServicesList({super.key, required this.services});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Services & Characteristics',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 8),
        ...services.map((service) => _ServiceCard(service: service)),
      ],
    );
  }
}

class _ServiceCard extends StatelessWidget {
  final DiscoveredService service;
  const _ServiceCard({required this.service});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ExpansionTile(
        title: const Text(
          'Service',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          service.serviceId.toString(),
          style: const TextStyle(fontSize: 10, color: Colors.grey),
        ),
        children: service.characteristics.map((char) {
          return ListTile(
            title: Text(
              char.characteristicId.toString(),
              style: const TextStyle(fontSize: 12),
            ),
            subtitle: Text(_getProperties(char)),
            leading: const Icon(Icons.data_array, size: 16),
          );
        }).toList(),
      ),
    );
  }

  String _getProperties(DiscoveredCharacteristic char) {
    final props = <String>[];
    if (char.isReadable) props.add('Read');
    if (char.isWritableWithResponse || char.isWritableWithoutResponse) {
      props.add('Write');
    }
    if (char.isNotifiable) props.add('Notify');
    if (char.isIndicatable) props.add('Indicate');
    return props.isEmpty ? 'No properties' : props.join(' · ');
  }
}
