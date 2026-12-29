package com.sonora.sonora_android

import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.view.Display
import android.view.WindowManager
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {
    private val shareChannelName = "com.sonora.sonora_android/share"
    private val displayChannelName = "com.sonora.sonora_android/display"
    private var shareChannel: MethodChannel? = null
    private var pendingSharedText: String? = null
    private var activeRefreshRateHz: Float = 60f

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        requestHighestRefreshRate()
        extractSharedText(intent)?.let { pendingSharedText = it }
    }

    override fun onResume() {
        super.onResume()
        requestHighestRefreshRate()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val text = extractSharedText(intent)
        if (text != null) {
            if (shareChannel != null) {
                shareChannel?.invokeMethod("onSharedText", text)
            } else {
                pendingSharedText = text
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        shareChannel = MethodChannel(messenger, shareChannelName)
        shareChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "getInitialSharedText" -> {
                    val value = pendingSharedText
                    pendingSharedText = null
                    result.success(value)
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(messenger, displayChannelName).setMethodCallHandler { call, result ->
            when (call.method) {
                "getRefreshRate" -> {
                    val applied = requestHighestRefreshRate()
                    result.success(applied.toDouble())
                }
                else -> result.notImplemented()
            }
        }
    }

    /// Requests the highest supported display refresh rate (90 / 120 / 144 / 160 Hz)
    /// while preserving native resolution so animations run ultra-smoothly.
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
            // Keep default system refresh rate safely
        }
        return activeRefreshRateHz
    }

    private fun extractSharedText(intent: Intent?): String? {
        if (intent == null) return null
        if (intent.action == Intent.ACTION_SEND && intent.type == "text/plain") {
            return intent.getStringExtra(Intent.EXTRA_TEXT)?.trim()?.takeIf { it.isNotEmpty() }
        }
        return null
    }
}
