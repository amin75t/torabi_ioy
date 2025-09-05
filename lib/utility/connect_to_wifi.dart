import 'package:shared_preferences/shared_preferences.dart';
import 'package:wifi_iot/wifi_iot.dart';

Future<bool> connectToESP({password, ssid}) async {
  bool? isEnabled = await WiFiForIoTPlugin.isEnabled();
  if (!(isEnabled ?? false)) {
    await WiFiForIoTPlugin.setEnabled(true);
  }
  print("ssid:$ssid");
  print("pass:$password");
  bool isConnected = await WiFiForIoTPlugin.connect(
    ssid,
    password: password,
    joinOnce: true,
    security: NetworkSecurity.WPA,
  );

  if (isConnected) {
    print("✅ متصل شد به WiFi");
    WiFiForIoTPlugin.forceWifiUsage(true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('first_time', true);

    return true;
  } else {
    print("❌ اتصال انجام نشد");
    return false;
  }
}
