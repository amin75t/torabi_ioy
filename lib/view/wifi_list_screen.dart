import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iot_dr_torabi/utility/connect_to_wifi.dart';
import 'package:iot_dr_torabi/utility/get_wifi_list.dart';

class WifiListScreen extends StatefulWidget {
  WifiListScreen({super.key});

  @override
  State<WifiListScreen> createState() => _WifiListScreenState();
}

class _WifiListScreenState extends State<WifiListScreen> {
  List<dynamic> wifiList = [];
  Map<String, String> selectedWifi = {
    "ssid": "",
    "password": "",
    "ssidMe": "",
    "passwordMe": "",
  };
  int? expandedIndex;
  bool isConnecting = false;

  void getWifiList() async {
    var wifi = await scanAndDisplayWifiNetworks();
    setState(() {
      wifiList = wifi;
    });
  }

  Future<void> connectDeviceToWifi() async {
    if (selectedWifi["ssid"]!.isEmpty || selectedWifi["password"]!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("لطفاً SSID و رمز عبور را وارد کنید")),
      );
      return;
    }

    setState(() {
      isConnecting = true;
    });
    //
    //
    try {
      bool connectionStateESP = await connectToESP(
        ssid: selectedWifi["ssid"],
        password: selectedWifi["password"],
      );
      if (connectionStateESP) {
        await Dio().post(
          "http://192.168.4.1/connect",
          data: {
            "ssid": selectedWifi["ssidMe"],
            "password": selectedWifi["passwordMe"],
          },
          options: Options(contentType: Headers.formUrlEncodedContentType),
        );

        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("اتصال با موفقیت انجام شد ✅")));
        await connectToESP(
          ssid: selectedWifi["ssidMe"],
          password: selectedWifi["passwordMe"],
        );
        await Future.delayed(Duration(seconds: 1)); // برای دیده شدن پیغام
        if (connectionStateESP) Navigator.pushNamed(context, "/");
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("اتصال با شکست مواجه شد ❌")));
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("خطا در اتصال: $e")));
      print("error e:$e");
    } finally {
      setState(() {
        isConnecting = false;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    getWifiList();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        body: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 8.0,
                vertical: 20,
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GestureDetector(
                        onTap: () => getWifiList(),
                        child: Icon(Icons.refresh_outlined),
                      ),
                      Text("wifi خود را انتخاب کنید"),
                    ],
                  ),
                  Expanded(
                    child: ListView.builder(
                      itemCount: wifiList.length,
                      itemBuilder: (context, index) {
                        final wifi = wifiList[index];
                        final isExpanded = expandedIndex == index;

                        return Column(
                          children: [
                            GestureDetector(
                              onTap: () {
                                setState(() {
                                  expandedIndex = isExpanded ? null : index;
                                  selectedWifi["ssid"] = wifi.ssid;
                                });
                              },
                              child: Container(
                                padding: EdgeInsets.all(12),
                                margin: EdgeInsets.symmetric(vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.grey[200],
                                  border: Border.all(
                                    width: 2,
                                    color:
                                        isExpanded
                                            ? Colors.blue
                                            : Colors.transparent,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.wifi),
                                    SizedBox(width: 10),
                                    Text(wifi.ssid ?? "SSID"),
                                    Spacer(),
                                    Icon(
                                      isExpanded
                                          ? Icons.keyboard_arrow_up
                                          : Icons.keyboard_arrow_down,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (isExpanded)
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      children: [
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 16.0,
                                          ),
                                          child: TextField(
                                            obscureText: true,
                                            decoration: InputDecoration(
                                              labelText: 'رمز عبور WiFi',
                                              border: OutlineInputBorder(),
                                            ),
                                            onChanged: (value) {
                                              selectedWifi["password"] = value;
                                            },
                                          ),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 16.0,
                                          ),
                                          child: TextField(
                                            obscureText: true,
                                            decoration: InputDecoration(
                                              labelText: ' WiFi name',
                                              border: OutlineInputBorder(),
                                            ),
                                            onChanged: (value) {
                                              selectedWifi["ssidMe"] = value;
                                            },
                                          ),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 16.0,
                                          ),
                                          child: TextField(
                                            obscureText: true,
                                            decoration: InputDecoration(
                                              labelText: 'رمز عبور من WiFi',
                                              border: OutlineInputBorder(),
                                            ),
                                            onChanged: (value) {
                                              selectedWifi["passwordMe"] =
                                                  value;
                                            },
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8.0,
                                    ),
                                    child: ElevatedButton(
                                      onPressed:
                                          isConnecting
                                              ? null
                                              : () {
                                                connectDeviceToWifi();
                                              },
                                      child: Text("اتصال"),
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            if (isConnecting)
              Container(
                color: Colors.black.withOpacity(0.3),
                child: Center(child: CircularProgressIndicator()),
              ),
          ],
        ),
      ),
    );
  }
}
