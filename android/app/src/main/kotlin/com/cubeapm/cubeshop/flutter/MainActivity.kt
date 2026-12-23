package com.cubeapm.cubeshop.flutter

import android.content.Intent
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Hosts the Flutter app and does the two things Dart cannot do by itself (see
 * lib/host.dart): pass on deep links (cubeshop-flutter://scenario/<id>) and
 * crash or block the app natively.
 */
class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null
    private var launchScenario: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        launchScenario = scenarioId(intent)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.cubeapm.cubeshop.flutter/host")
        channel?.setMethodCallHandler { call, result ->
            when (call.method) {
                // The scenario the app was launched with, if any.
                "initialScenario" -> {
                    result.success(launchScenario)
                    launchScenario = null
                }
                // Posted so the exception is thrown outside this handler, where
                // Flutter would catch it.
                "crash" -> {
                    result.success(null)
                    Handler(Looper.getMainLooper()).post {
                        throw IllegalStateException("Sample crash from the crash scenario")
                    }
                }
                "anr" -> {
                    result.success(null)
                    Handler(Looper.getMainLooper()).post { Thread.sleep(30_000) }
                }
                else -> result.notImplemented()
            }
        }
    }

    // A deep link opened while the app is running.
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        scenarioId(intent)?.let { channel?.invokeMethod("scenario", it) }
    }

    private fun scenarioId(intent: Intent?): String? =
        intent?.data?.takeIf { it.scheme == "cubeshop-flutter" && it.host == "scenario" }?.lastPathSegment
}
