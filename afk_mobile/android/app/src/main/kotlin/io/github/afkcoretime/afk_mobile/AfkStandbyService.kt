package io.github.afkcoretime.afk_mobile

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder

class AfkStandbyService : Service() {
    companion object {
        const val CHANNEL_ID = "afk_standby_channel"
        const val NOTIF_ID = 4201
        var onScreenEvent: ((String) -> Unit)? = null
    }

    private var receiver: BroadcastReceiver? = null
    private var screenOffTimestampMs: Long = 0L

    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()
        val notification = buildNotification()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(NOTIF_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
        } else {
            startForeground(NOTIF_ID, notification)
        }

        receiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                val prefs = getSharedPreferences(AfkWidgetProvider.PREFS_NAME, Context.MODE_PRIVATE)
                val currentSaved = prefs.getLong(AfkWidgetProvider.KEY_SAVED_MINUTES, 0L)
                val currentStreak = prefs.getFloat(AfkWidgetProvider.KEY_STREAK_MULT, 1.0f).toDouble()
                val currentEpochs = prefs.getInt(AfkWidgetProvider.KEY_OPEN_EPOCHS, 0)

                when (intent?.action) {
                    Intent.ACTION_SCREEN_OFF -> {
                        screenOffTimestampMs = System.currentTimeMillis()
                        syncHomeScreenWidget(
                            savedMinutes = currentSaved,
                            streakMultiplier = currentStreak,
                            openEpochs = currentEpochs,
                            isStandby = true
                        )
                        onScreenEvent?.invoke("SCREEN_OFF")
                    }
                    Intent.ACTION_SCREEN_ON -> {
                        onScreenEvent?.invoke("SCREEN_ON")
                    }
                    Intent.ACTION_USER_PRESENT -> {
                        val deltaMinutes = if (screenOffTimestampMs > 0L) {
                            ((System.currentTimeMillis() - screenOffTimestampMs) / 60_000L).coerceAtLeast(0L)
                        } else {
                            0L
                        }
                        screenOffTimestampMs = 0L
                        val updatedSaved = currentSaved + deltaMinutes
                        val addedEpochs = (deltaMinutes / 15L).toInt()
                        syncHomeScreenWidget(
                            savedMinutes = updatedSaved,
                            streakMultiplier = currentStreak,
                            openEpochs = currentEpochs + addedEpochs,
                            isStandby = false
                        )
                        onScreenEvent?.invoke("USER_PRESENT")
                    }
                }
            }
        }
        val filter = IntentFilter().apply {
            addAction(Intent.ACTION_SCREEN_OFF)
            addAction(Intent.ACTION_SCREEN_ON)
            addAction(Intent.ACTION_USER_PRESENT)
        }
        registerReceiver(receiver, filter)
        AfkWidgetProvider.refreshAllWidgets(this)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        return START_STICKY
    }

    override fun onDestroy() {
        receiver?.let { unregisterReceiver(it) }
        receiver = null
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "AFK Standby-Sensor",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Hält die Offline-Epochenzählung im Hintergrund aktiv"
                setShowBadge(false)
            }
            val manager = getSystemService(NotificationManager::class.java)
            manager.createNotificationChannel(channel)
        }
    }

    private fun buildNotification(): Notification {
        val openIntent = Intent(this, MainActivity::class.java)
        val pendingIntent = PendingIntent.getActivity(
            this, 0, openIntent, PendingIntent.FLAG_IMMUTABLE
        )
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        return builder
            .setContentTitle("AFK Standby aktiv")
            .setContentText("Display-Sensor läuft · 0 Bytes Netzlast")
            .setSmallIcon(android.R.drawable.ic_lock_idle_lock)
            .setContentIntent(pendingIntent)
            .setOngoing(true)
            .build()
    }

    private fun syncHomeScreenWidget(
        savedMinutes: Long,
        streakMultiplier: Double = 1.0,
        openEpochs: Int = 0,
        isStandby: Boolean = true
    ) {
        AfkWidgetProvider.updateFromService(
            context = this,
            savedMinutes = savedMinutes,
            streakMultiplier = streakMultiplier,
            openEpochs = openEpochs,
            isStandby = isStandby
        )
    }
}
