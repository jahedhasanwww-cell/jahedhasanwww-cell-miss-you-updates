package com.missyou.couplechat

import android.content.Context
import android.media.MediaPlayer
import android.media.MediaRecorder
import android.os.Build
import android.util.Base64
import java.io.File
import java.io.FileOutputStream

object VoiceNoteUtils {

    private var recorder: MediaRecorder? = null
    private var recordingFile: File? = null
    private var recordStartMs: Long = 0L

    private var mediaPlayer: MediaPlayer? = null
    private var currentPlayingId: String? = null
    private var onPlaybackFinished: ((String?) -> Unit)? = null

    fun setOnPlaybackChanged(listener: (String?) -> Unit) {
        onPlaybackFinished = listener
    }

    fun startRecording(context: Context): Boolean {
        stopPlayback()
        cancelRecording()
        return try {
            val outFile = File(context.cacheDir, "voice_note_${System.currentTimeMillis()}.m4a")
            val mr = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                MediaRecorder(context)
            } else {
                @Suppress("DEPRECATION")
                MediaRecorder()
            }
            mr.setAudioSource(MediaRecorder.AudioSource.MIC)
            mr.setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
            mr.setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
            mr.setAudioEncodingBitRate(24000)
            mr.setAudioSamplingRate(16000)
            mr.setMaxDuration(30_000)
            mr.setOutputFile(outFile.absolutePath)
            mr.prepare()
            mr.start()

            recorder = mr
            recordingFile = outFile
            recordStartMs = System.currentTimeMillis()
            true
        } catch (_: Exception) {
            cancelRecording()
            false
        }
    }

    fun stopRecordingAndEncode(): Pair<String, Int>? {
        val mr = recorder ?: return null
        val file = recordingFile
        val elapsedSec = ((System.currentTimeMillis() - recordStartMs) / 1000L).toInt().coerceIn(1, 30)
        recorder = null
        recordingFile = null
        return try {
            mr.stop()
            mr.release()
            if (file == null || !file.exists() || file.length() < 600L) {
                file?.delete()
                return null
            }
            val bytes = file.readBytes()
            file.delete()
            if (bytes.size > 260_000) return null
            val b64 = Base64.encodeToString(bytes, Base64.NO_WRAP)
            Pair(b64, elapsedSec)
        } catch (_: Exception) {
            try { mr.release() } catch (_: Exception) {}
            file?.delete()
            null
        }
    }

    fun cancelRecording() {
        try { recorder?.stop() } catch (_: Exception) {}
        try { recorder?.release() } catch (_: Exception) {}
        recorder = null
        recordingFile?.delete()
        recordingFile = null
    }

    fun togglePlayVoice(context: Context, msgId: String, audioBase64: String): String? {
        if (currentPlayingId == msgId) {
            stopPlayback()
            return null
        }
        stopPlayback()
        return try {
            val bytes = Base64.decode(audioBase64, Base64.NO_WRAP)
            val tempFile = File(context.cacheDir, "play_${msgId.hashCode()}.m4a")
            FileOutputStream(tempFile).use { it.write(bytes) }

            val mp = MediaPlayer().apply {
                setDataSource(tempFile.absolutePath)
                setOnCompletionListener { stopPlayback() }
                setOnErrorListener { _, _, _ ->
                    stopPlayback()
                    true
                }
                prepare()
                start()
            }
            mediaPlayer = mp
            currentPlayingId = msgId
            onPlaybackFinished?.invoke(msgId)
            msgId
        } catch (_: Exception) {
            stopPlayback()
            null
        }
    }

    fun stopPlayback() {
        try { mediaPlayer?.stop() } catch (_: Exception) {}
        try { mediaPlayer?.release() } catch (_: Exception) {}
        mediaPlayer = null
        val hadActive = currentPlayingId != null
        currentPlayingId = null
        if (hadActive) {
            onPlaybackFinished?.invoke(null)
        }
    }
}
