package com.missyou.couplechat

import android.app.Activity
import android.app.Application
import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import android.os.Bundle

class MissYouApplication : Application(), Application.ActivityLifecycleCallbacks {

    companion object {
        @Volatile
        var isAppInForeground: Boolean = false
        private var startedActivities: Int = 0
    }

    override fun onCreate() {
        super.onCreate()
        registerActivityLifecycleCallbacks(this)
        createNotificationChannels()
    }

    private fun createNotificationChannels() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = getSystemService(NotificationManager::class.java) ?: return

            val loveChannel = NotificationChannel(
                "miss_you_love_channel",
                "Miss You & Messages",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "প্রিয়জনের Miss You, গিফট এবং চ্যাট নোটিফিকেশন"
                enableVibration(true)
                enableLights(true)
            }
            nm.createNotificationChannel(loveChannel)

            val updateChannel = NotificationChannel(
                "miss_you_update_channel",
                "App Updates",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "ব্যাকগ্রাউন্ড অ্যাপ আপডেট ডাউনলোড ও ইনস্টল নোটিফিকেশন"
                enableLights(true)
            }
            nm.createNotificationChannel(updateChannel)
        }
    }

    override fun onActivityStarted(activity: Activity) {
        startedActivities++
        isAppInForeground = startedActivities > 0
    }

    override fun onActivityStopped(activity: Activity) {
        startedActivities = (startedActivities - 1).coerceAtLeast(0)
        isAppInForeground = startedActivities > 0
    }

    override fun onActivityCreated(activity: Activity, savedInstanceState: Bundle?) {}
    override fun onActivityResumed(activity: Activity) {}
    override fun onActivityPaused(activity: Activity) {}
    override fun onActivitySaveInstanceState(activity: Activity, outState: Bundle) {}
    override fun onActivityDestroyed(activity: Activity) {}
}
