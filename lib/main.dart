import 'package:flutter/material.dart';
import 'package:iot_dr_torabi/view/home_screen.dart';
import 'package:iot_dr_torabi/view/devices_list_screen.dart';
import 'package:iot_dr_torabi/view/wifi_list_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      initialRoute: '/',
      routes: {
        '/': (context) => HomeScreen(),
        '/device-list': (context) => DeviceListScreen(),
        '/wifi-list': (context) => WifiListScreen(),
      },
    );
  }
}
