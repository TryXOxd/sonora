package com.sonora.sonora_android

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.view.Display
import android.view.WindowManager
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {
    private val displayChannelName = "com.sonora.sonora_android/display"
    private var activeRefreshRateHz: Float = 60f

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        requestHighestRefreshRate()
    }

    override fun onResume() {
        super.onResume()
        requestHighestRefreshRate()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, displayChannelName).setMethodCallHandler { call, result ->
            when (call.method) {
                "getRefreshRate" -> result.success(requestHighestRefreshRate().toDouble())
                "openUrl" -> {
                    val raw = call.argument<String>("url") ?: ""
                    val uri = try { Uri.parse(raw) } catch (_: Throwable) { null }
                    if (uri == null || uri.scheme?.lowercase() != "https") {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    try {
                        val intent = Intent(Intent.ACTION_VIEW, uri).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        startActivity(intent)
                        result.success(true)
                    } catch (_: Throwable) {
                        result.success(false)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    /// Unlocks the phone display's highest supported refresh rate (90 / 120 / 144 / 160 Hz)
    /// while preserving native resolution.
    private fun requestHighestRefreshRate(): Float {
        try {
            val currentDisplay: Display? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                display
            } else {
                @Suppress("DEPRECATION")
                windowManager.defaultDisplay
            }
            if (currentDisplay == null) return activeRefreshRateHz

            val currentMode = currentDisplay.mode
            val sameResModes = currentDisplay.supportedModes.filter {
                it.physicalWidth == currentMode.physicalWidth &&
                    it.physicalHeight == currentMode.physicalHeight &&
                    it.refreshRate <= 165f
            }
            val bestMode = (if (sameResModes.isNotEmpty()) sameResModes else currentDisplay.supportedModes.toList())
                .filter { it.refreshRate <= 165f }
                .maxByOrNull { it.refreshRate } ?: currentMode

            val lp: WindowManager.LayoutParams = window.attributes
            if (lp.preferredDisplayModeId != bestMode.modeId) {
                lp.preferredDisplayModeId = bestMode.modeId
                window.attributes = lp
            }
            activeRefreshRateHz = bestMode.refreshRate
        } catch (_: Throwable) {
            // Keep system default safely
        }
        return activeRefreshRateHz
    }
}
