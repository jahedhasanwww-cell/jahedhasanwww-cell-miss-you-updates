package com.missyou.couplechat

import android.app.DownloadManager
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import androidx.core.app.NotificationCompat

class UpdateDownloadReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != DownloadManager.ACTION_DOWNLOAD_COMPLETE) return
        val completedId = intent.getLongExtra(DownloadManager.EXTRA_DOWNLOAD_ID, -1L)
        val expectedId = BackgroundUpdateManager.getSavedDownloadId(context)
        if (completedId == -1L || completedId != expectedId) return

        val status = BackgroundUpdateManager.getDownloadStatus(context)
        if (status["status"] != "ready") return

        val versionName = BackgroundUpdateManager.getSavedVersionName(context).ifBlank { "নতুন ভার্সন" }
        val filePath = BackgroundUpdateManager.getSavedFilePath(context)
        val installIntent = BackgroundUpdateManager.buildInstallIntent(context, filePath)
            ?: Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
            }

        val flags = PendingIntent.FLAG_UPDATE_CURRENT or
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0

        val pi = PendingIntent.getActivity(context, 4901, installIntent, flags)

        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
        val notif = NotificationCompat.Builder(context, "miss_you_update_channel")
            .setSmallIcon(R.drawable.ic_stat_onesignal_default)
            .setContentTitle("Miss You v$versionName ডাউনলোড সম্পন্ন")
            .setContentText("এখনই ইনস্টল করতে এখানে ট্যাপ করুন")
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setAutoCancel(true)
            .setContentIntent(pi)
            .build()

        nm.notify(4901, notif)
    }
}
