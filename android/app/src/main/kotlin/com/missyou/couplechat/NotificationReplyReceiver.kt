package com.missyou.couplechat

import android.app.NotificationManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import androidx.core.app.NotificationCompat
import androidx.core.app.RemoteInput
import com.google.firebase.auth.FirebaseAuth
import com.google.firebase.crashlytics.FirebaseCrashlytics
import com.google.firebase.database.FirebaseDatabase
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch

class NotificationReplyReceiver : BroadcastReceiver() {

    companion object {
        const val KEY_DIRECT_REPLY = "key_direct_reply_text"
        const val EXTRA_NOTIF_ID = "extra_notif_id"
        const val EXTRA_ROOM_ID = "extra_room_id"
    }

    override fun onReceive(context: Context, intent: Intent) {
        val remoteInput = RemoteInput.getResultsFromIntent(intent) ?: return
        val replyText = remoteInput.getCharSequence(KEY_DIRECT_REPLY)?.toString()?.trim().orEmpty()
        if (replyText.isBlank()) return

        val notifId = intent.getIntExtra(EXTRA_NOTIF_ID, -1)
        val prefs = context.getSharedPreferences("miss_you_notif_cache", Context.MODE_PRIVATE)
        val roomId = intent.getStringExtra(EXTRA_ROOM_ID)?.takeIf { it.isNotBlank() }
            ?: prefs.getString("active_room_id", "").orEmpty()
        val myUid = FirebaseAuth.getInstance().currentUser?.uid
            ?: prefs.getString("my_uid", "").orEmpty()
        val myName = prefs.getString("my_name", "আপনি").orEmpty().ifBlank { "আপনি" }
        val partnerUid = prefs.getString("partner_uid", "").orEmpty()
        val partnerSubId = prefs.getString("partner_sub_id", "").orEmpty()
        val senderPhotoUrl = prefs.getString("my_photo_url", "").orEmpty().ifBlank { null }
        val accentHex = prefs.getString("accent_hex", "#D06A7E").orEmpty().ifBlank { "#D06A7E" }

        if (roomId.isBlank() || myUid.isBlank()) return

        val pendingResult = goAsync()
        CoroutineScope(Dispatchers.IO).launch {
            try {
                val now = System.currentTimeMillis()
                val db = FirebaseDatabase.getInstance(AppConfig.FIREBASE_DB_URL).reference
                val messagesRef = db.child("rooms").child(roomId).child("messages")
                val msgId = messagesRef.push().key

                if (msgId != null) {
                    val encryptedText = CryptoUtils.encrypt(replyText, roomId)
                    val msgMap = hashMapOf<String, Any>(
                        "id" to msgId,
                        "senderUid" to myUid,
                        "senderName" to myName,
                        "text" to encryptedText,
                        "imageBase64" to "",
                        "type" to "text",
                        "timestamp" to now,
                        "seen" to false,
                        "encrypted" to true
                    )
                    messagesRef.child(msgId).setValue(msgMap)

                    if (partnerUid.isNotBlank()) {
                        PushNotificationHelper.sendPush(
                            targetUid = partnerUid,
                            title = "$myName 💌",
                            body = replyText,
                            roomId = roomId,
                            type = "text",
                            targetSubId = partnerSubId.ifBlank { null },
                            senderPhotoUrl = senderPhotoUrl,
                            bigPictureUrl = null,
                            accentHex = accentHex
                        )
                    }
                }

                if (notifId != -1) {
                    val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
                    val repliedNotif = NotificationCompat.Builder(context, "miss_you_love_channel")
                        .setSmallIcon(R.drawable.ic_stat_onesignal_default)
                        .setContentTitle("রিপ্লাই পাঠানো হয়েছে ✓")
                        .setContentText(replyText)
                        .setAutoCancel(true)
                        .setTimeoutAfter(2500L)
                        .build()
                    nm?.notify(notifId, repliedNotif)
                }
            } catch (e: Exception) {
                try { FirebaseCrashlytics.getInstance().recordException(e) } catch (_: Exception) {}
            } finally {
                pendingResult.finish()
            }
        }
    }
}
