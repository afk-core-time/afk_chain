package io.github.afkcoretime.afk_mobile

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

class AfkWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (appWidgetId in appWidgetIds) {
            updateAppWidget(context, appWidgetManager, appWidgetId)
        }
    }

    companion object {
        const val PREFS_NAME = "afk_widget_prefs"
        const val KEY_SAVED_MINUTES = "saved_minutes"
        const val KEY_STREAK_MULT = "streak_multiplier"
        const val KEY_OPEN_EPOCHS = "open_epochs"
        const val KEY_IS_STANDBY = "is_standby"

        fun updateFromService(
            context: Context,
            savedMinutes: Long,
            streakMultiplier: Double,
            openEpochs: Int,
            isStandby: Boolean
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            prefs.edit()
                .putLong(KEY_SAVED_MINUTES, savedMinutes)
                .putFloat(KEY_STREAK_MULT, streakMultiplier.toFloat())
                .putInt(KEY_OPEN_EPOCHS, openEpochs)
                .putBoolean(KEY_IS_STANDBY, isStandby)
                .apply()

            refreshAllWidgets(context)
        }

        fun refreshAllWidgets(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val component = ComponentName(context, AfkWidgetProvider::class.java)
            val ids = manager.getAppWidgetIds(component)
            for (id in ids) {
                updateAppWidget(context, manager, id)
            }
        }

        private fun updateAppWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val minutes = prefs.getLong(KEY_SAVED_MINUTES, 0L)
            val streak = prefs.getFloat(KEY_STREAK_MULT, 1.0f)
            val epochs = prefs.getInt(KEY_OPEN_EPOCHS, 0)
            val isStandby = prefs.getBoolean(KEY_IS_STANDBY, false)

            val hours = minutes / 60
            val mins = minutes % 60
            val formattedTime = String.format("%dh %02dm", hours, mins)
            val formattedStreak = String.format("%.1fx", streak)

            val views = RemoteViews(context.packageName, R.layout.afk_widget).apply {
                setTextViewText(R.id.tv_widget_saved_time, formattedTime)
                setTextViewText(R.id.tv_widget_streak, formattedStreak)
                setTextViewText(R.id.tv_widget_epochs, epochs.toString())
                setTextViewText(
                    R.id.tv_widget_status,
                    if (isStandby) "● AFK AKTIV" else "○ DISPLAY AN"
                )
            }

            val launchIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val pendingIntent = PendingIntent.getActivity(
                context,
                0,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_root, pendingIntent)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
