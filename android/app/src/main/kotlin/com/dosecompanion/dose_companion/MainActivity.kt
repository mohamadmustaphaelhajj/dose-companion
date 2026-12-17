package com.dosecompanion.dose_companion

import android.annotation.SuppressLint
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "dose_companion/battery")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isUnrestricted" -> result.success(isUnrestricted())
                    "requestUnrestricted" -> {
                        requestUnrestricted()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /** True when Android's battery optimisation leaves this app alone. */
    private fun isUnrestricted(): Boolean {
        val power = getSystemService(POWER_SERVICE) as PowerManager
        return power.isIgnoringBatteryOptimizations(packageName)
    }

    /**
     * Shows the system "let this app run in the background?" question.
     * Falls back to the battery optimisation list on phones without it.
     */
    @SuppressLint("BatteryLife") // Reminders are this app's core function.
    private fun requestUnrestricted() {
        try {
            startActivity(
                Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS)
                    .setData(Uri.parse("package:$packageName"))
            )
        } catch (e: ActivityNotFoundException) {
            startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
        }
    }
}
