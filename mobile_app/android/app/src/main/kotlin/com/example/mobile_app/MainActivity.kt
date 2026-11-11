package com.example.mobile_app

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.example.mobile_app/sms_alerts"
    private var methodChannel: MethodChannel? = null
    private var pendingThreatUrl: String? = null
    private var pendingThreatSms: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        handleIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        handleIntent(intent)
    }

    private fun handleIntent(intent: Intent?) {
        intent?.let {
            if (it.hasExtra("threat_url") || it.hasExtra("threat_sms")) {
                pendingThreatUrl = it.getStringExtra("threat_url")
                pendingThreatSms = it.getStringExtra("threat_sms")
                notifyFlutterOfThreat()
            }
        }
    }

    private fun notifyFlutterOfThreat() {
        if (pendingThreatSms != null && methodChannel != null) {
            val data = mapOf(
                "url" to (pendingThreatUrl ?: ""),
                "message" to (pendingThreatSms ?: "")
            )
            methodChannel?.invokeMethod("onThreatAlertTapped", data)
            pendingThreatUrl = null
            pendingThreatSms = null
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        methodChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "simulateAlert" -> {
                    val sender = call.argument<String>("sender") ?: "(650) 555-1212"
                    val message = call.argument<String>("message")
                        ?: "Account notice: Your payment is on hold due to a billing issue. Review your billing information here: https://update-cimbclicks-account.top/"
                    val url = call.argument<String>("url") ?: "https://update-cimbclicks-account.top/"
                    SmsReceiver.showThreatNotification(context, sender, message, url)
                    result.success(true)
                }
                "requestPermissions" -> {
                    val permissions = mutableListOf<String>()
                    if (ContextCompat.checkSelfPermission(this, Manifest.permission.RECEIVE_SMS) != PackageManager.PERMISSION_GRANTED) {
                        permissions.add(Manifest.permission.RECEIVE_SMS)
                    }
                    if (ContextCompat.checkSelfPermission(this, Manifest.permission.READ_SMS) != PackageManager.PERMISSION_GRANTED) {
                        permissions.add(Manifest.permission.READ_SMS)
                    }
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        if (ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                            permissions.add(Manifest.permission.POST_NOTIFICATIONS)
                        }
                    }
                    if (permissions.isNotEmpty()) {
                        ActivityCompat.requestPermissions(this, permissions.toTypedArray(), 1001)
                    }
                    result.success(true)
                }
                "getPendingThreat" -> {
                    if (pendingThreatSms != null) {
                        val data = mapOf(
                            "url" to (pendingThreatUrl ?: ""),
                            "message" to (pendingThreatSms ?: "")
                        )
                        pendingThreatUrl = null
                        pendingThreatSms = null
                        result.success(data)
                    } else {
                        result.success(null)
                    }
                }
                else -> result.notImplemented()
            }
        }
        notifyFlutterOfThreat()
    }
}
