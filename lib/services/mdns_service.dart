import 'dart:async';
import 'dart:io';
import 'package:multicast_dns/multicast_dns.dart';

class MdnsService {
  MDnsClient? _client;
  final List<DiscoveredDevice> _discoveredDevices = [];
  final StreamController<List<DiscoveredDevice>> _devicesController = 
      StreamController<List<DiscoveredDevice>>.broadcast();

  Stream<List<DiscoveredDevice>> get devicesStream => _devicesController.stream;
  List<DiscoveredDevice> get discoveredDevices => List.unmodifiable(_discoveredDevices);

  Future<void> startDiscovery() async {
    await stopDiscovery();
    
    _client = MDnsClient();
    await _client!.start();

    // Look for ESP8266 devices with common service types
    final serviceTypes = [
      '_http._tcp',
      '_esp8266._tcp',
      '_arduino._tcp',
      '_iot._tcp',
    ];

    for (final serviceType in serviceTypes) {
      await _discoverService(serviceType);
    }
  }

  Future<void> _discoverService(String serviceType) async {
    if (_client == null) return;

    try {
      await for (final PtrResourceRecord ptr in _client!
          .lookup<PtrResourceRecord>(ResourceRecordQuery.serverPointer(serviceType))) {
        
        // Get service details
        await for (final SrvResourceRecord srv in _client!
            .lookup<SrvResourceRecord>(ResourceRecordQuery.service(ptr.domainName))) {
          
          // Get IP address
          await for (final IPAddressResourceRecord ip in _client!
              .lookup<IPAddressResourceRecord>(
                  ResourceRecordQuery.addressIPv4(srv.target))) {
            
            // Get TXT records for additional info
            final txtRecords = <String>[];
            await for (final TxtResourceRecord txt in _client!
                .lookup<TxtResourceRecord>(ResourceRecordQuery.text(ptr.domainName))) {
              if (txt.text is Iterable<String>) {
                txtRecords.addAll(txt.text as Iterable<String>);
              } else {
                txtRecords.add(txt.text.toString());
              }
            }

            final device = DiscoveredDevice(
              name: ptr.domainName,
              address: ip.address.address,
              port: srv.port,
              serviceType: serviceType,
              txtRecords: txtRecords,
            );

            // Add if not already discovered
            if (!_discoveredDevices.any((d) => 
                d.address == device.address && d.port == device.port)) {
              _discoveredDevices.add(device);
              _devicesController.add(List.unmodifiable(_discoveredDevices));
            }
          }
        }
      }
    } catch (e) {
      print('Error discovering service $serviceType: $e');
    }
  }

  Future<void> stopDiscovery() async {
    _client?.stop();
    _client = null;
    _discoveredDevices.clear();
    _devicesController.add([]);
  }

  void dispose() {
    stopDiscovery().then((_) => _devicesController.close());
  }
}

class DiscoveredDevice {
  final String name;
  final String address;
  final int port;
  final String serviceType;
  final List<String> txtRecords;

  DiscoveredDevice({
    required this.name,
    required this.address,
    required this.port,
    required this.serviceType,
    required this.txtRecords,
  });

  String get displayName {
    // Try to get a friendly name from TXT records
    for (final txt in txtRecords) {
      if (txt.startsWith('name=')) {
        return txt.substring(5);
      }
    }
    return name.split('.').first;
  }

  String get url => 'http://$address:$port';

  @override
  String toString() {
    return 'DiscoveredDevice(name: $name, address: $address:$port, service: $serviceType)';
  }
}