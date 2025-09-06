import 'package:permission_handler/permission_handler.dart';
import 'package:wifi_scan/wifi_scan.dart';
import 'package:wifi_iot/wifi_iot.dart';

Future<bool> requestPermissions() async {
  // Request location permission
  final locationStatus = await Permission.location.request();
  if (locationStatus != PermissionStatus.granted) {
    print('Location permission denied');
    return false;
  }

  // Check if location services are enabled
  bool locationServiceEnabled =
      await Permission.locationWhenInUse.serviceStatus.isEnabled;
  if (!locationServiceEnabled) {
    print(
      'Location services are disabled. Please enable location services in settings.',
    );
    return false;
  }

  return true;
}

Future<bool> ensureWiFiEnabled() async {
  try {
    // Check if WiFi is enabled
    bool isWiFiEnabled = await WiFiForIoTPlugin.isEnabled();

    if (!isWiFiEnabled) {
      print('WiFi is off, turning it on...');
      // Turn on WiFi
      bool result = await WiFiForIoTPlugin.setEnabled(true);
      if (result) {
        // Wait a bit for WiFi to stabilize
        await Future.delayed(Duration(seconds: 3));
        print('WiFi turned on successfully');
        return true;
      } else {
        print('Failed to turn on WiFi');
        return false;
      }
    }

    print('WiFi is already enabled');
    return true;
  } catch (e) {
    print('Error checking/enabling WiFi: $e');
    return false;
  }
}

Future<List<WiFiAccessPoint>> scanAndDisplayWifiNetworks() async {
  // Request permissions first
  bool permissionsGranted = await requestPermissions();
  if (!permissionsGranted) {
    print('Required permissions not granted');
    return [];
  }

  // Ensure WiFi is enabled
  bool wifiEnabled = await ensureWiFiEnabled();
  if (!wifiEnabled) {
    print('WiFi could not be enabled');
    return [];
  }

  // Check if we can start scan
  final canStartScan = await WiFiScan.instance.canStartScan();
  if (canStartScan != CanStartScan.yes) {
    switch (canStartScan) {
      case CanStartScan.noLocationServiceDisabled:
        print(
          'Location services are disabled. Please enable location services in device settings.',
        );
        break;
      case CanStartScan.noLocationPermissionDenied:
        print('Location permission denied. Please grant location permission.');
        break;
      case CanStartScan.noLocationPermissionRequired:
        print('Location permission is required for WiFi scanning.');
        break;
      default:
        print('Cannot start scan: $canStartScan');
    }
    return [];
  }

  // Start scan
  final isScanning = await WiFiScan.instance.startScan();
  if (!isScanning) {
    print('اسکن آغاز نشد.');
    return [];
  }

  // Wait for scan to complete
  await Future.delayed(Duration(seconds: 5));

  // Get scan results
  final canGetResults = await WiFiScan.instance.canGetScannedResults();
  if (canGetResults != CanGetScannedResults.yes) {
    print('امکان دریافت نتایج اسکن وجود ندارد: $canGetResults');
    return [];
  }

  final accessPoints = await WiFiScan.instance.getScannedResults();
  for (final ap in accessPoints) {
    print('SSID: ${ap.ssid}, قدرت سیگنال: ${ap.level}dBm');
  }
  return accessPoints;
}
