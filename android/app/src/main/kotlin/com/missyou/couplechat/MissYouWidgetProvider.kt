package com.missyou.couplechat

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.widget.RemoteViews

class MissYouWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (widgetId in appWidgetIds) {
            updateSingleWidget(context, appWidgetManager, widgetId)
        }
    }

    companion object {
        private const val WIDGET_PREFS = "miss_you_widget_prefs"

        fun saveAndRefresh(
            context: Context,
            partnerName: String,
            partnerMood: String,
            myToday: String,
            partnerToday: String,
            statusLine: String
        ) {
            context.getSharedPreferences(WIDGET_PREFS, Context.MODE_PRIVATE).edit()
                .putString("partner_name", partnerName)
                .putString("partner_mood", partnerMood)
                .putString("my_today", myToday)
                .putString("partner_today", partnerToday)
                .putString("status_line", statusLine)
                .apply()

            try {
                val mgr = AppWidgetManager.getInstance(context)
                val ids = mgr.getAppWidgetIds(ComponentName(context, MissYouWidgetProvider::class.java))
                for (id in ids) {
                    updateSingleWidget(context, mgr, id)
                }
            } catch (_: Exception) {
            }
        }

        private fun updateSingleWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int
        ) {
            val prefs = context.getSharedPreferences(WIDGET_PREFS, Context.MODE_PRIVATE)
            val partnerName = prefs.getString("partner_name", "পার্টনার").orEmpty().ifBlank { "পার্টনার" }
            val partnerMood = prefs.getString("partner_mood", "").orEmpty()
            val myToday = prefs.getString("my_today", "০").orEmpty()
            val partnerToday = prefs.getString("partner_today", "০").orEmpty()
            val statusLine = prefs.getString("status_line", "ট্যাপ করে Miss You পাঠান").orEmpty()

            val timerLine = if (partnerMood.isNotBlank()) {
                "$statusLine • মুড: $partnerMood"
            } else {
                "$statusLine • ট্যাপ করে খুলুন"
            }

            val views = RemoteViews(context.packageName, R.layout.widget_miss_you).apply {
                setTextViewText(R.id.tvWidgetPartnerName, "❤️ $partnerName")
                setTextViewText(R.id.tvWidgetStatus, "• কানেক্টেড")
                setTextViewText(R.id.tvWidgetScore, "আপনি $myToday  VS  $partnerToday $partnerName")
                setTextViewText(R.id.tvWidgetTimer, timerLine)
            }

            val launchIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val flags = PendingIntent.FLAG_UPDATE_CURRENT or
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0
            val pi = PendingIntent.getActivity(context, 901, launchIntent, flags)
            views.setOnClickPendingIntent(R.id.widgetRoot, pi)
            views.setOnClickPendingIntent(R.id.btnWidgetQuickOpen, pi)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
