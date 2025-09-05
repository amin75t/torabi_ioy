import 'package:flutter/services.dart';

class MdnsHelper {
  static const MethodChannel _channel = MethodChannel('com.example.wifi/scan');

  static Future<List> getMdnsServices() async {
    try {
      final List<dynamic> services = await _channel.invokeMethod('getMdnsServices');
      return services;
    } catch (e) {
      print('خطا در mDNS discovery: $e');
      return [];
    }
  }
}
