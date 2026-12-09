package com.missyou.couplechat

import com.google.android.gms.tasks.Tasks
import com.google.firebase.auth.FirebaseAuth
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import org.json.JSONObject
import java.util.concurrent.TimeUnit

data class PushResult(
    val success: Boolean,
    val statusCode: Int,
    val detail: String
)

object PushNotificationHelper {
    private val client = OkHttpClient.Builder()
        .connectTimeout(12, TimeUnit.SECONDS)
        .readTimeout(12, TimeUnit.SECONDS)
        .writeTimeout(12, TimeUnit.SECONDS)
        .build()

    private val jsonType = "application/json; charset=utf-8".toMediaType()

    suspend fun sendPush(
        targetUid: String,
        title: String,
        body: String,
        roomId: String,
        type: String,
        targetSubId: String? = null,
        senderPhotoUrl: String? = null,
        bigPictureUrl: String? = null,
        accentHex: String = "#FF3B5C",
        extraData: Map<String, String> = emptyMap()
    ): PushResult = withContext(Dispatchers.IO) {
        if (targetUid.isBlank() && targetSubId.isNullOrBlank()) {
            return@withContext PushResult(false, 0, "পার্টনারের আইডি পাওয়া যায়নি")
        }
        return@withContext try {
            val currentUser = FirebaseAuth.getInstance().currentUser
                ?: return@withContext PushResult(false, 401, "লগইন সেশন পাওয়া যায়নি")
            val token = Tasks.await(currentUser.getIdToken(false))?.token
                ?: return@withContext PushResult(false, 401, "Firebase টোকেন তৈরি হয়নি")

            val payload = JSONObject().apply {
                put("targetUid", targetUid)
                put("toUid", targetUid)
                if (!targetSubId.isNullOrBlank()) {
                    put("targetSubId", targetSubId)
                }
                put("title", title)
                put("body", body)
                put("message", body)
                put("roomId", roomId)
                put("type", type)
                put("accentColor", accentHex.removePrefix("#"))
                if (!senderPhotoUrl.isNullOrBlank()) {
                    put("largeIcon", senderPhotoUrl)
                    put("senderPhotoUrl", senderPhotoUrl)
                }
                if (!bigPictureUrl.isNullOrBlank()) {
                    put("bigPicture", bigPictureUrl)
                    put("imageUrl", bigPictureUrl)
                    put("chatImageUrl", bigPictureUrl)
                }
                if (extraData.isNotEmpty()) {
                    val dataJson = JSONObject()
                    for ((k, v) in extraData) {
                        dataJson.put(k, v)
                    }
                    put("extraData", dataJson)
                }
            }

            val req = Request.Builder()
                .url(AppConfig.PUSH_WORKER_URL)
                .addHeader("Authorization", "Bearer $token")
                .addHeader("Content-Type", "application/json")
                .post(payload.toString().toRequestBody(jsonType))
                .build()

            client.newCall(req).execute().use { resp ->
                val rawBody = resp.body?.string().orEmpty()
                val json = try { JSONObject(rawBody) } catch (_: Exception) { null }
                val okFlag = json?.optBoolean("ok", resp.isSuccessful) ?: resp.isSuccessful
                val errMsg = json?.optString("error", "").orEmpty()
                val osObj = json?.optJSONObject("onesignal")
                val osErr = osObj?.opt("errors")?.toString().orEmpty()

                if (resp.isSuccessful && okFlag && osErr.isBlank()) {
                    PushResult(true, resp.code, "পুশ নোটিফিকেশন সফলভাবে পাঠানো হয়েছে")
                } else {
                    val reason = when {
                        errMsg.isNotBlank() -> errMsg
                        osErr.isNotBlank() -> "OneSignal: $osErr"
                        rawBody.isNotBlank() -> rawBody.take(180)
                        else -> "HTTP ${resp.code}"
                    }
                    PushResult(false, resp.code, reason)
                }
            }
        } catch (e: Exception) {
            PushResult(false, -1, e.localizedMessage ?: "নেটওয়ার্ক এরর")
        }
    }
}
