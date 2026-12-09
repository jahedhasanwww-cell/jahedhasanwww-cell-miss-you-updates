package com.missyou.couplechat

import android.content.Context
import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {

    companion object {
        private const val CHANNEL = "com.missyou.couplechat/native"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)

        VoiceNoteUtils.setOnPlaybackChanged { playingId ->
            runOnUiThread {
                channel.invokeMethod("onVoicePlaybackChanged", mapOf("playingId" to playingId))
            }
        }

        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "startBackgroundDownload" -> {
                    val url = call.argument<String>("url").orEmpty()
                    val version = call.argument<String>("version").orEmpty()
                    result.success(BackgroundUpdateManager.startBackgroundDownload(this, url, version))
                }
                "getDownloadStatus" -> {
                    result.success(BackgroundUpdateManager.getDownloadStatus(this))
                }
                "canInstallPackages" -> {
                    result.success(BackgroundUpdateManager.canInstallPackages(this))
                }
                "openInstallPermissionSettings" -> {
                    BackgroundUpdateManager.openInstallPermissionSettings(this)
                    result.success(true)
                }
                "installDownloadedApk" -> {
                    val path = call.argument<String>("filePath")
                        ?.takeIf { it.isNotBlank() }
                        ?: BackgroundUpdateManager.getSavedFilePath(this)
                    result.success(BackgroundUpdateManager.installApk(this, path))
                }
                "setScreenshotBlock" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: true
                    runOnUiThread {
                        if (enabled) {
                            window.setFlags(
                                WindowManager.LayoutParams.FLAG_SECURE,
                                WindowManager.LayoutParams.FLAG_SECURE
                            )
                        } else {
                            window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                        }
                    }
                    result.success(true)
                }
                "saveNotifReplyContext" -> {
                    val prefs = getSharedPreferences("miss_you_notif_cache", Context.MODE_PRIVATE).edit()
                    call.argument<String>("roomId")?.let { prefs.putString("active_room_id", it) }
                    call.argument<String>("myUid")?.let { prefs.putString("my_uid", it) }
                    call.argument<String>("myName")?.let { prefs.putString("my_name", it) }
                    call.argument<String>("partnerUid")?.let { prefs.putString("partner_uid", it) }
                    call.argument<String>("partnerSubId")?.let { prefs.putString("partner_sub_id", it) }
                    call.argument<String>("myPhotoUrl")?.let { prefs.putString("my_photo_url", it) }
                    call.argument<String>("partnerPhotoBase64")?.let { prefs.putString("partner_photo_b64", it) }
                    call.argument<String>("accentHex")?.let { prefs.putString("accent_hex", it) }
                    prefs.apply()
                    result.success(true)
                }
                "startVoiceRecord" -> {
                    result.success(VoiceNoteUtils.startRecording(this))
                }
                "stopVoiceRecord" -> {
                    val res = VoiceNoteUtils.stopRecordingAndEncode()
                    if (res != null) {
                        result.success(mapOf("audioBase64" to res.first, "durationSec" to res.second))
                    } else {
                        result.success(null)
                    }
                }
                "cancelVoiceRecord" -> {
                    VoiceNoteUtils.cancelRecording()
                    result.success(true)
                }
                "togglePlayVoice" -> {
                    val msgId = call.argument<String>("msgId").orEmpty()
                    val audioBase64 = call.argument<String>("audioBase64").orEmpty()
                    val playing = VoiceNoteUtils.togglePlayVoice(this, msgId, audioBase64)
                    result.success(playing)
                }
                "stopPlayVoice" -> {
                    VoiceNoteUtils.stopPlayback()
                    result.success(true)
                }
                "saveImageToGallery" -> {
                    val b64 = call.argument<String>("base64").orEmpty()
                    result.success(ImageUtils.saveBase64ToGallery(this, b64))
                }
                "updateHomeWidget" -> {
                    MissYouWidgetProvider.saveAndRefresh(
                        context = this,
                        partnerName = call.argument<String>("partnerName").orEmpty(),
                        partnerMood = call.argument<String>("partnerMood").orEmpty(),
                        myToday = call.argument<String>("myToday").orEmpty(),
                        partnerToday = call.argument<String>("partnerToday").orEmpty(),
                        statusLine = call.argument<String>("statusLine").orEmpty()
                    )
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onPause() {
        super.onPause()
        VoiceNoteUtils.cancelRecording()
        VoiceNoteUtils.stopPlayback()
    }

    override fun onDestroy() {
        VoiceNoteUtils.cancelRecording()
        VoiceNoteUtils.stopPlayback()
        super.onDestroy()
    }
}
