package io.github.afkcoretime.afk_mobile

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "afk_chain/screen_events"
    private val WIDGET_CHANNEL = "afk_chain/widget"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        requestNotificationPermissionIfNeeded()

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    AfkStandbyService.onScreenEvent = { state ->
                        runOnUiThread { events?.success(state) }
                    }
                    val serviceIntent = Intent(this@MainActivity, AfkStandbyService::class.java)
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        startForegroundService(serviceIntent)
                    } else {
                        startService(serviceIntent)
                    }
                }

                override fun onCancel(arguments: Any?) {
                    AfkStandbyService.onScreenEvent = null
                }
            }
        )

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, WIDGET_CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "syncWidget") {
                val savedMinutes = (call.argument<Number>("savedMinutes") ?: 0).toLong()
                val streakMultiplier = (call.argument<Number>("streakMultiplier") ?: 1.0).toDouble()
                val openEpochs = (call.argument<Number>("openEpochs") ?: 0).toInt()
                val isStandby = call.argument<Boolean>("isStandby") ?: false

                AfkWidgetProvider.updateFromService(
                    context = this,
                    savedMinutes = savedMinutes,
                    streakMultiplier = streakMultiplier,
                    openEpochs = openEpochs,
                    isStandby = isStandby
                )
                result.success(true)
            } else {
                result.notImplemented()
            }
        }
    }

    private fun requestNotificationPermissionIfNeeded() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            if (checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 1001)
            }
        }
    }
}
