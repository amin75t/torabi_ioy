import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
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

  Widget _getWifiStrengthIcon(int level) {
    if (level >= -50) return Icon(Icons.signal_wifi_4_bar, color: Colors.green);
    if (level >= -60) return Icon(Icons.signal_wifi_4_bar, color: Colors.orange);
    if (level >= -70) return Icon(Icons.network_wifi_3_bar, color: Colors.orange);
    if (level >= -80) return Icon(Icons.network_wifi_2_bar, color: Colors.red);
    return Icon(Icons.network_wifi_1_bar, color: Colors.red);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        title: Text(
          'WiFi Configuration',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        centerTitle: true,
        actions: [
          Container(
            margin: EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.blue.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: IconButton(
              onPressed: () => getWifiList(),
              icon: Icon(Icons.refresh, color: Colors.blue),
              tooltip: 'Refresh WiFi Networks',
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              // Header Card
              Container(
                margin: EdgeInsets.all(16),
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.1),
                      spreadRadius: 1,
                      blurRadius: 10,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.blue.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.wifi, color: Colors.blue, size: 28),
                    ),
                    SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Select WiFi Network',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Choose a network to configure your device',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              
              // WiFi List
              Expanded(
                child: wifiList.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.wifi_off,
                              size: 64,
                              color: Colors.grey[400],
                            ),
                            SizedBox(height: 16),
                            Text(
                              'No WiFi networks found',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.grey[600],
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Tap refresh to scan again',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[500],
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        itemCount: wifiList.length,
                        itemBuilder: (context, index) {
                          final wifi = wifiList[index];
                          final isExpanded = expandedIndex == index;

                          return Container(
                            margin: EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isExpanded ? Colors.blue : Colors.transparent,
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.grey.withOpacity(0.08),
                                  spreadRadius: 1,
                                  blurRadius: 8,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                // WiFi Item Header
                                InkWell(
                                  onTap: () {
                                    setState(() {
                                      expandedIndex = isExpanded ? null : index;
                                      selectedWifi["ssid"] = wifi.ssid;
                                    });
                                  },
                                  borderRadius: BorderRadius.circular(16),
                                  child: Container(
                                    padding: EdgeInsets.all(20),
                                    child: Row(
                                      children: [
                                        _getWifiStrengthIcon(wifi.level ?? -70),
                                        SizedBox(width: 16),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                wifi.ssid ?? "Unknown Network",
                                                style: TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w600,
                                                  color: Colors.black87,
                                                ),
                                              ),
                                              SizedBox(height: 4),
                                              Text(
                                                '${wifi.level ?? -70} dBm',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey[600],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Container(
                                          padding: EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: isExpanded 
                                                ? Colors.blue.withOpacity(0.1) 
                                                : Colors.grey.withOpacity(0.1),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Icon(
                                            isExpanded
                                                ? Icons.keyboard_arrow_up
                                                : Icons.keyboard_arrow_down,
                                            color: isExpanded ? Colors.blue : Colors.grey[600],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                
                                // Expanded Configuration Panel
                                if (isExpanded)
                                  Container(
                                    padding: EdgeInsets.all(20),
                                    decoration: BoxDecoration(
                                      color: Colors.grey[50],
                                      borderRadius: BorderRadius.only(
                                        bottomLeft: Radius.circular(16),
                                        bottomRight: Radius.circular(16),
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Network Configuration',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.black87,
                                          ),
                                        ),
                                        SizedBox(height: 16),
                                        
                                        // ESP WiFi Password
                                        _buildInputField(
                                          label: 'ESP WiFi Password',
                                          hint: 'Enter password for ${wifi.ssid}',
                                          icon: Icons.lock,
                                          isPassword: true,
                                          onChanged: (value) => selectedWifi["password"] = value,
                                        ),
                                        SizedBox(height: 16),
                                        
                                        // Your WiFi Name
                                        _buildInputField(
                                          label: 'Your WiFi Name',
                                          hint: 'Enter your home WiFi SSID',
                                          icon: Icons.wifi,
                                          onChanged: (value) => selectedWifi["ssidMe"] = value,
                                        ),
                                        SizedBox(height: 16),
                                        
                                        // Your WiFi Password
                                        _buildInputField(
                                          label: 'Your WiFi Password',
                                          hint: 'Enter your home WiFi password',
                                          icon: Icons.key,
                                          isPassword: true,
                                          onChanged: (value) => selectedWifi["passwordMe"] = value,
                                        ),
                                        SizedBox(height: 24),
                                        
                                        // Connect Button
                                        SizedBox(
                                          width: double.infinity,
                                          child: ElevatedButton(
                                            onPressed: isConnecting ? null : () => connectDeviceToWifi(),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: Colors.blue,
                                              foregroundColor: Colors.white,
                                              padding: EdgeInsets.symmetric(vertical: 16),
                                              shape: RoundedRectangleBorder(
                                                borderRadius: BorderRadius.circular(12),
                                              ),
                                              elevation: 0,
                                            ),
                                            child: Row(
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              children: [
                                                if (isConnecting) ...[
                                                  SizedBox(
                                                    width: 20,
                                                    height: 20,
                                                    child: CircularProgressIndicator(
                                                      color: Colors.white,
                                                      strokeWidth: 2,
                                                    ),
                                                  ),
                                                  SizedBox(width: 12),
                                                  Text('Connecting...')
                                                ] else ...[
                                                  Icon(Icons.link, size: 20),
                                                  SizedBox(width: 8),
                                                  Text(
                                                    'Connect Device',
                                                    style: TextStyle(
                                                      fontSize: 16,
                                                      fontWeight: FontWeight.w600,
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
          
          // Loading Overlay
          if (isConnecting)
            Container(
              color: Colors.black.withOpacity(0.5),
              child: Center(
                child: Container(
                  padding: EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(color: Colors.blue),
                      SizedBox(height: 16),
                      Text(
                        'Configuring Device...',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Please wait while we set up your device',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInputField({
    required String label,
    required String hint,
    required IconData icon,
    required Function(String) onChanged,
    bool isPassword = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        SizedBox(height: 8),
        TextField(
          obscureText: isPassword,
          onChanged: onChanged,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, color: Colors.grey[600]),
            suffixIcon: isPassword 
                ? Icon(Icons.visibility_off, color: Colors.grey[600])
                : null,
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.blue, width: 2),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          ),
        ),
      ],
    );
  }
}
