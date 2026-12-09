package com.missyou.couplechat

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.os.Build
import android.view.View
import android.widget.RemoteViews
import androidx.core.app.NotificationCompat
import androidx.core.app.RemoteInput
import com.onesignal.notifications.INotificationReceivedEvent
import com.onesignal.notifications.INotificationServiceExtension
import okhttp3.OkHttpClient
import okhttp3.Request
import java.util.concurrent.TimeUnit

class MissYouNotificationServiceExtension : INotificationServiceExtension {

    private val imgClient = OkHttpClient.Builder()
        .connectTimeout(5, TimeUnit.SECONDS)
        .readTimeout(6, TimeUnit.SECONDS)
        .followRedirects(true)
        .build()

    override fun onNotificationReceived(event: INotificationReceivedEvent) {
        val context = event.context
        val notification = event.notification
        val data = notification.additionalData
        val type = data?.optString("type", "miss").orEmpty()
        val roomId = data?.optString("roomId", "").orEmpty()

        if (type == "gift_received" && MissYouApplication.isAppInForeground) {
            event.preventDefault()
            return
        }

        val title = notification.title?.trim().orEmpty().ifBlank { "Miss You" }
        val body = notification.body?.trim().orEmpty().ifBlank { "নতুন বার্তা এসেছে!" }

        val photoUrl = data?.optString("senderPhotoUrl", "")?.trim().orEmpty()
            .ifBlank { notification.largeIcon?.trim().orEmpty() }
        val chatPhotoUrl = if (type == "image") {
            data?.optString("chatImageUrl", "")?.trim().orEmpty()
                .ifBlank { notification.bigPicture?.trim().orEmpty() }
        } else {
            ""
        }

        val partnerCircularBmp = loadCircularPartnerAvatar(context, photoUrl)
        val chatAttachmentBmp = if (chatPhotoUrl.startsWith("http")) fetchBitmap(chatPhotoUrl) else null

        val badgeText = when (type) {
            "miss" -> "মিস ইউ ❤️"
            "voice" -> "ভয়েস 🎤"
            "gift_received", "gift" -> "গিফট 🎁"
            "update" -> "আপডেট 🚀"
            else -> "মেসেজ 💌"
        }

        val notifId = notification.androidNotificationId

        notification.setExtender { builder ->
            builder.setSmallIcon(R.drawable.ic_stat_onesignal_default)
            builder.setLargeIcon(null as Bitmap?)

            val compactViews = RemoteViews(context.packageName, R.layout.notification_custom).apply {
                setTextViewText(R.id.tvNotifTitle, title)
                setTextViewText(R.id.tvNotifBadge, badgeText)
                setTextViewText(R.id.tvNotifBody, body)
                if (partnerCircularBmp != null) {
                    setImageViewBitmap(R.id.ivNotifPartnerAvatar, partnerCircularBmp)
                } else {
                    setImageViewResource(R.id.ivNotifPartnerAvatar, R.drawable.ic_heart_filled)
                }
            }

            val expandedViews = RemoteViews(context.packageName, R.layout.notification_custom_big).apply {
                setTextViewText(R.id.tvNotifTitleBig, title)
                setTextViewText(R.id.tvNotifBadgeBig, badgeText)
                setTextViewText(R.id.tvNotifBodyBig, body)
                if (partnerCircularBmp != null) {
                    setImageViewBitmap(R.id.ivNotifPartnerAvatarBig, partnerCircularBmp)
                } else {
                    setImageViewResource(R.id.ivNotifPartnerAvatarBig, R.drawable.ic_heart_filled)
                }
                if (chatAttachmentBmp != null) {
                    setViewVisibility(R.id.ivNotifChatPhoto, View.VISIBLE)
                    setImageViewBitmap(R.id.ivNotifChatPhoto, chatAttachmentBmp)
                } else {
                    setViewVisibility(R.id.ivNotifChatPhoto, View.GONE)
                }
            }

            builder
                .setCustomContentView(compactViews)
                .setCustomBigContentView(expandedViews)
                .setStyle(NotificationCompat.DecoratedCustomViewStyle())

            if (type != "update" && Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                val remoteInput = RemoteInput.Builder(NotificationReplyReceiver.KEY_DIRECT_REPLY)
                    .setLabel("সরাসরি রিপ্লাই লিখুন...")
                    .build()

                val replyIntent = Intent(context, NotificationReplyReceiver::class.java).apply {
                    putExtra(NotificationReplyReceiver.EXTRA_NOTIF_ID, notifId)
                    putExtra(NotificationReplyReceiver.EXTRA_ROOM_ID, roomId)
                }
                val flags = PendingIntent.FLAG_UPDATE_CURRENT or
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) PendingIntent.FLAG_MUTABLE else 0
                val replyPendingIntent = PendingIntent.getBroadcast(
                    context,
                    (notifId and 0x7FFF) + 500,
                    replyIntent,
                    flags
                )
                val replyAction = NotificationCompat.Action.Builder(
                    R.drawable.ic_reply_notif,
                    "রিপ্লাই দিন",
                    replyPendingIntent
                )
                    .addRemoteInput(remoteInput)
                    .setAllowGeneratedReplies(true)
                    .build()
                builder.addAction(replyAction)
            }
            builder
        }
    }

    private fun loadCircularPartnerAvatar(context: Context, url: String): Bitmap? {
        val fetched = if (url.startsWith("http")) fetchBitmap(url) else null
        if (fetched != null) {
            return ImageUtils.toCircularBitmap(fetched, 132)
        }
        val cachedB64 = context.getSharedPreferences("miss_you_notif_cache", Context.MODE_PRIVATE)
            .getString("partner_photo_b64", null)
        val cachedBmp = ImageUtils.decodeBase64(cachedB64)
        return cachedBmp?.let { ImageUtils.toCircularBitmap(it, 132) }
    }

    private fun fetchBitmap(url: String): Bitmap? {
        return try {
            val req = Request.Builder().url(url).build()
            imgClient.newCall(req).execute().use { resp ->
                if (!resp.isSuccessful) return null
                val bytes = resp.body?.bytes() ?: return null
                BitmapFactory.decodeByteArray(bytes, 0, bytes.size)
            }
        } catch (_: Exception) {
            null
        }
    }
}
