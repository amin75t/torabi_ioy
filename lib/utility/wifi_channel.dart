import 'package:flutter/services.dart';

class WifiChannel {
  static const MethodChannel _channel = MethodChannel('com.example.wifi/scan');

  static Future<List<String>> scanWifiList() async {
    try {
      final List<dynamic> networks = await _channel.invokeMethod('getWifiList');
      return networks.cast<String>();
    } catch (e) {
      print("خطا در دریافت لیست وای‌فای: $e");
      return [];
    }
  }
}
