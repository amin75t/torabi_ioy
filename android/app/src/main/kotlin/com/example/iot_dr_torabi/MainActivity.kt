package com.example.iot_dr_torabi

import android.net.nsd.NsdManager
import android.net.nsd.NsdServiceInfo
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.example.wifi/scan"
    private lateinit var nsdManager: NsdManager
    private val foundServices = mutableListOf<String>()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        nsdManager = getSystemService(NSD_SERVICE) as NsdManager

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "getMdnsServices") {
                discoverMdnsServices(result)
            } else {
                result.notImplemented()
            }
        }
    }

    private fun discoverMdnsServices(result: MethodChannel.Result) {
        foundServices.clear()

        val discoveryListener = object : NsdManager.DiscoveryListener {
            override fun onDiscoveryStarted(serviceType: String) {
                println("🔍 mDNS discovery started...")
            }

            override fun onServiceFound(serviceInfo: NsdServiceInfo) {
                println("✅ Found: ${serviceInfo.serviceName}")
                foundServices.add(serviceInfo.serviceName)
            }

            override fun onServiceLost(serviceInfo: NsdServiceInfo) {
                println("❌ Lost: ${serviceInfo.serviceName}")
            }

            override fun onDiscoveryStopped(serviceType: String) {
                println("⛔ Discovery stopped.")
                result.success(foundServices)
            }

            override fun onStartDiscoveryFailed(serviceType: String, errorCode: Int) {
                println("💥 Start failed: $errorCode")
                result.error("START_FAILED", "mDNS discovery failed", null)
            }

            override fun onStopDiscoveryFailed(serviceType: String, errorCode: Int) {
                println("💥 Stop failed: $errorCode")
            }
        }

        try {
            nsdManager.discoverServices(
                "_http._tcp.",  // سرویس موردنظر mDNS
                NsdManager.PROTOCOL_DNS_SD,
                discoveryListener
            )

            // stop after 5 ثانیه
            android.os.Handler(mainLooper).postDelayed({
                nsdManager.stopServiceDiscovery(discoveryListener)
            }, 5000)

        } catch (e: Exception) {
            result.error("EXCEPTION", "Exception during discovery: ${e.message}", null)
        }
    }
}
