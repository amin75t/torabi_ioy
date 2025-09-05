import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utility/get_wifi_list.dart';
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

  Future<void> turnOn() async {
    if (deviceUrl == null) await _discoverDevice();
    if (deviceUrl != null) {
      await Dio().get("$deviceUrl/on").then((_) {
        print("finish call");
      });
      getStatus();
    }
  }

  Future<void> turnOff() async {
    if (deviceUrl == null) await _discoverDevice();
    if (deviceUrl != null) {
      _discoverDevice();
      await Dio().get("$deviceUrl/off").then((_) {
        print("finish call");
      });
      getStatus();
    }
  }

  Future<void> _discoverDevice() async {
    if (isDiscovering) return;
    
    setState(() {
      isDiscovering = true;
    });

    try {
      await _mdnsService.startDiscovery();
      
      // Wait for discovery and find ESP8266 device
      await Future.delayed(Duration(seconds: 5));
      
      final devices = _mdnsService.discoveredDevices;
      final esp8266Device = devices.firstWhere(
        (device) => device.name.toLowerCase().contains('esp8266') || 
                   device.txtRecords.any((txt) => txt.toLowerCase().contains('esp8266')),
        orElse: () => devices.isNotEmpty ? devices.first : throw Exception('No devices found')
      );
      
      deviceUrl = "${esp8266Device.displayName}.local";
      print('Found ESP8266 device at: ${esp8266Device.url}');
      print('Found ESP8266 device at: ${esp8266Device.address}');
      print('Found ESP8266 device at: ${esp8266Device.displayName}');
      print('Found ESP8266 device at: ${esp8266Device.name}');
      print('Found ESP8266 device at: ${esp8266Device.txtRecords}');
      print('Found ESP8266 device at: ${esp8266Device.port}');

    } catch (e) {
      print('Device discovery failed: $e');
      // Fallback to .local address
      deviceUrl = "http://esp8266-01.local";
    } finally {
      setState(() {
        isDiscovering = false;
      });
    }
  }

  Future<void> getStatus() async {
    final prefs = await SharedPreferences.getInstance();
    bool isFirstTime = prefs.getBool('first_time') ?? false;
    if (isFirstTime) {
      if (deviceUrl == null) await _discoverDevice();
      
      if (deviceUrl != null) {
        try {
          await Dio().get("$deviceUrl/status").then((res) {
            setState(() {
              status = int.tryParse(res.data);
            });
            print("finish call $status");
          });
        } catch (e) {
          print(e);
          setState(() {});
        }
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: GestureDetector(
        child: Icon(Icons.add_box, weight: 100, size: 60),
        onTap: () => Navigator.pushNamed(context, "/wifi-list"),
      ),
      body: Center(
        child: GestureDetector(
          onTap: () => toggleStatus(),
          child: SizedBox(
            height: 100,
            width: 100,
            child: Icon(
              Icons.lightbulb_rounded,
              size: 100,
              color: status == 1 ? Colors.yellow : Colors.grey,
            ),
          ),
        ),
      ),
    );
  }
}
