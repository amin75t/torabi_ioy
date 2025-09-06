import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:wifi_iot/wifi_iot.dart';

import '../services/mdns_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int? status;
  String? deviceUrl;
  final MdnsService _mdnsService = MdnsService();
  bool isDiscovering = false;
  Map<String, dynamic>? deviceData;
  List<Map<String, dynamic>> discoveredDevices = [];

  Future<void> turnOnDevice(String deviceUrl, int deviceIndex) async {
    try {
      await Dio().get("$deviceUrl/on");
      print("Device turned on: $deviceUrl");
      await _refreshDeviceStatus(deviceIndex);
    } catch (e) {
      print("Error turning on device: $e");
    }
  }

  Future<void> turnOffDevice(String deviceUrl, int deviceIndex) async {
    try {
      await Dio().get("$deviceUrl/off");
      print("Device turned off: $deviceUrl");
      await _refreshDeviceStatus(deviceIndex);
    } catch (e) {
      print("Error turning off device: $e");
    }
  }

  Future<void> _refreshDeviceStatus(int deviceIndex) async {
    if (deviceIndex < discoveredDevices.length) {
      try {
        final device = discoveredDevices[deviceIndex];
        final response = await Dio().get("${device['url']}/status");

        setState(() {
          if (response.data is String) {
            discoveredDevices[deviceIndex]['status'] =
                int.tryParse(response.data) ?? 0;
          } else if (response.data is Map) {
            discoveredDevices[deviceIndex]['status'] =
                response.data['status'] ?? 0;
            discoveredDevices[deviceIndex]['data'] = response.data;
          }
        });
      } catch (e) {
        print("Error refreshing device status: $e");
      }
    }
  }

  void toggleDeviceStatus(int deviceIndex) {
    if (deviceIndex < discoveredDevices.length) {
      final device = discoveredDevices[deviceIndex];
      if (device['status'] == 1) {
        turnOffDevice(device['url'], deviceIndex);
      } else {
        turnOnDevice(device['url'], deviceIndex);
      }
    }
  }

  // Legacy methods for backward compatibility
  Future<void> turnOn() async {
    if (discoveredDevices.isNotEmpty) {
      await turnOnDevice(discoveredDevices[0]['url'], 0);
    } else {
      await _scanWiFiNetworkForDevices();
      if (discoveredDevices.isNotEmpty) {
        await turnOnDevice(discoveredDevices[0]['url'], 0);
      }
    }
  }

  Future<void> turnOff() async {
    if (discoveredDevices.isNotEmpty) {
      await turnOffDevice(discoveredDevices[0]['url'], 0);
    } else {
      await _scanWiFiNetworkForDevices();
      if (discoveredDevices.isNotEmpty) {
        await turnOffDevice(discoveredDevices[0]['url'], 0);
      }
    }
  }

  Future<void> _scanWiFiNetworkForDevices() async {
    print("isDiscovering:$isDiscovering");
    if (isDiscovering) return; // Prevent multiple simultaneous scans

    setState(() {
      isDiscovering = true;
    });

    try {
      // Get current WiFi info
      String? currentSSID = await WiFiForIoTPlugin.getSSID();

      bool foundDevices = false;

      // Scan for devices on any WiFi network (removed SSID restriction)
      if (currentSSID != null) {
        // Get current device IP to determine network range
        String? currentIP = await WiFiForIoTPlugin.getIP();
        print('Current device IP: $currentIP');
        
        List<String> ipsToScan = [];
        
        if (currentIP != null && currentIP.isNotEmpty) {
          // Extract network prefix (e.g., "192.168.1" from "192.168.1.100")
          List<String> ipParts = currentIP.split('.');
          if (ipParts.length == 4) {
            String networkPrefix = '${ipParts[0]}.${ipParts[1]}.${ipParts[2]}';
            
            // Scan likely device IPs in the current network (common device IP ranges)
            List<int> commonDeviceIPs = [150, 136, 100, 101, 102, 103, 104, 105, 110, 111, 112, 113, 114, 115, 120, 121, 122, 123, 124, 125, 200, 201, 202, 203, 204, 205];
            for (int ip in commonDeviceIPs) {
              ipsToScan.add('$networkPrefix.$ip');
            }
          }
        }
        
        // If we couldn't get current IP, fall back to common ranges
        if (ipsToScan.isEmpty) {
          ipsToScan = [
            '192.168.100.136',  // The known device IP
            '192.168.1.136',    // Alternative common ranges
            '192.168.0.136',
            '10.0.0.136',
          ];
        }

        for (String ip in ipsToScan) {
          try {
            final dio = Dio();
            dio.options.connectTimeout = Duration(seconds: 2);
            dio.options.receiveTimeout = Duration(seconds: 2);
            
            final response = await dio.get('http://$ip/status');

            if (response.statusCode == 200) {
              foundDevices = true;
              deviceUrl = 'http://$ip';
              deviceData = response.data is String 
                  ? {'status': int.tryParse(response.data) ?? 0}
                  : response.data;
              
              print('Found device at $ip with data: $deviceData');
              
              // Create device info with all available data
              Map<String, dynamic> device = {
                'ip': ip,
                'url': 'http://$ip',
                'data': deviceData,
                'id': deviceData?['id'] ?? ip.replaceAll('.', '_'),
                'name': deviceData?['name'] ?? 'Unknown Device',
                'displayName': deviceData?['displayName'] ?? 'Smart Device',
                'status': deviceData?['status'] ?? (response.data is String ? int.tryParse(response.data) ?? 0 : 0),
              };
              
              // Add to discovered devices if not already present
              setState(() {
                bool alreadyExists = discoveredDevices.any((d) => d['ip'] == ip);
                if (!alreadyExists) {
                  discoveredDevices.add(device);
                }
                
                // Update status for the first device (backward compatibility)
                if (deviceData != null) {
                  if (deviceData!.containsKey('status')) {
                    status = deviceData!['status'];
                  } else if (response.data is String) {
                    status = int.tryParse(response.data);
                  }
                }
              });
              
              // Continue scanning for more devices but don't call mDNS if we found any
            }
          } catch (e) {
            // Silently continue to next IP
            continue;
          }
        }
      }

      // Skip mDNS discovery if we found devices via IP scan
      if (!foundDevices && discoveredDevices.isEmpty) {
        print('No devices found via IP scan, trying mDNS discovery...');
        await _discoverDevice();
      } else if (foundDevices) {
        print('Devices found via IP scan, skipping mDNS discovery');
      }
    } catch (e) {
      print('WiFi network scan failed: $e');
      // Only fallback to mDNS if we haven't found devices yet
      if (discoveredDevices.isEmpty) {
        await _discoverDevice();
      }
    } finally {
      setState(() {
        isDiscovering = false;
      });
    }
  }

  Future<void> _discoverDevice() async {
    try {
      await _mdnsService.startDiscovery();

      // Wait for discovery and find ESP8266 device
      await Future.delayed(Duration(seconds: 5));

      final devices = _mdnsService.discoveredDevices;
      final esp8266Device = devices.firstWhere(
        (device) =>
            device.name.toLowerCase().contains('esp8266') ||
            device.txtRecords.any(
              (txt) => txt.toLowerCase().contains('esp8266'),
            ),
        orElse:
            () =>
                devices.isNotEmpty
                    ? devices.first
                    : throw Exception('No devices found'),
      );

      deviceUrl = "http://${esp8266Device.address}:${esp8266Device.port}";
      print('Found ESP8266 device at: ${esp8266Device.url}');
      print('Found ESP8266 device at: ${esp8266Device.address}');
      print('Found ESP8266 device at: ${esp8266Device.displayName}');
      print('Found ESP8266 device at: ${esp8266Device.name}');
      print('Found ESP8266 device at: ${esp8266Device.txtRecords}');
      print('Found ESP8266 device at: ${esp8266Device.port}');
    } catch (e) {
      print('Device discovery failed: $e');
      // Fallback to known IP address
      deviceUrl = "http://192.168.100.136";
    }
  }

  Future<void> getStatus() async {
    // Always try to discover and get status when app opens
    print("deviceUrl:$deviceUrl");
    if (deviceUrl == null) {
      await _scanWiFiNetworkForDevices();
    }

    if (deviceUrl != null) {
      try {
        final response = await Dio().get("$deviceUrl/status");

        if (response.data is String) {
          setState(() {
            status = int.tryParse(response.data);
          });
        } else if (response.data is Map) {
          deviceData = response.data;
          setState(() {
            status = deviceData!['status'] ?? 0;
          });
        }

        print("Device status: $status");
      } catch (e) {
        print("Error getting status: $e");
        setState(() {});
      }
    }
  }

  void toggleStatus() {
    if (status == 1) {
      turnOff();
    } else {
      turnOn();
    }
  }

  @override
  void initState() {
    super.initState();
    getStatus();
  }

  @override
  void dispose() {
    _mdnsService.dispose();
    super.dispose();
  }

  Widget _buildDeviceWidget(Map<String, dynamic> device, int index) {
    final deviceName =
        device['displayName'] ?? device['name'] ?? 'Unknown Device';
    final deviceStatus = device['status'] ?? 0;
    final deviceIP = device['ip'];

    return Container(
      margin: EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.2),
            spreadRadius: 2,
            blurRadius: 5,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Device Icon
          GestureDetector(
            onTap: () => toggleDeviceStatus(index),
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color:
                    deviceStatus == 1
                        ? Colors.yellow.withOpacity(0.2)
                        : Colors.grey.withOpacity(0.1),
                borderRadius: BorderRadius.circular(40),
              ),
              child: Icon(
                _getDeviceIcon(deviceName),
                size: 40,
                color:
                    deviceStatus == 1 ? Colors.yellow[700] : Colors.grey[600],
              ),
            ),
          ),
          SizedBox(width: 16),

          // Device Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  deviceName,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'IP: $deviceIP',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
                SizedBox(height: 8),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: deviceStatus == 1 ? Colors.green : Colors.red,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    deviceStatus == 1 ? 'ON' : 'OFF',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Toggle Switch
          Switch(
            value: deviceStatus == 1,
            onChanged: (value) => toggleDeviceStatus(index),
            activeColor: Colors.yellow[700],
          ),
        ],
      ),
    );
  }

  IconData _getDeviceIcon(String deviceName) {
    final name = deviceName.toLowerCase();
    if (name.contains('lamp') || name.contains('light')) {
      return Icons.lightbulb_rounded;
    } else if (name.contains('fan')) {
      return Icons.air;
    } else if (name.contains('plug') || name.contains('socket')) {
      return Icons.power;
    } else if (name.contains('switch')) {
      return Icons.power_settings_new;
    } else if (name.contains('sensor')) {
      return Icons.sensors;
    } else {
      return Icons.devices_other;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: GestureDetector(
        child: Icon(Icons.add_box, weight: 100, size: 60),
        onTap: () => Navigator.pushNamed(context, "/wifi-list"),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Header with scan button
            Container(
              padding: EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Smart Devices',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  GestureDetector(
                    onTap: () => _scanWiFiNetworkForDevices(),
                    child: Container(
                      padding: EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isDiscovering ? Colors.blue : Colors.grey[300],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.refresh,
                        size: 24,
                        color: isDiscovering ? Colors.white : Colors.grey[700],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Device List
            Expanded(
              child:
                  discoveredDevices.isEmpty
                      ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.search,
                              size: 64,
                              color: Colors.grey[400],
                            ),
                            SizedBox(height: 16),
                            Text(
                              isDiscovering
                                  ? 'Scanning for devices...'
                                  : 'No devices found\nTap refresh to scan',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      )
                      : ListView.builder(
                        itemCount: discoveredDevices.length,
                        itemBuilder: (context, index) {
                          return _buildDeviceWidget(
                            discoveredDevices[index],
                            index,
                          );
                        },
                      ),
            ),
          ],
        ),
      ),
    );
  }
}
