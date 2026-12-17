package com.missyou.couplechat

import android.app.Activity
import android.app.DownloadManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.Settings
import androidx.core.content.FileProvider
import java.io.File

object BackgroundUpdateManager {
    private const val PREFS = "miss_you_bg_updater"
    private const val KEY_DOWNLOAD_ID = "download_id"
    private const val KEY_VERSION = "version_name"
    private const val KEY_FILE_PATH = "file_path"

    private fun isValidApkFile(file: File): Boolean {
        if (!file.exists() || file.length() < 100_000L) return false
        return try {
            val header = ByteArray(2)
            file.inputStream().use { it.read(header) }
            header[0] == 'P'.code.toByte() && header[1] == 'K'.code.toByte()
        } catch (_: Exception) {
            false
        }
    }

    fun cleanupOldApks(context: Context, keepFileName: String? = null) {
        try {
            val downloadsDir = context.getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS) ?: return
            downloadsDir.listFiles()?.forEach { f ->
                if (f.name.startsWith("MissYou_") && f.name.endsWith(".apk") && f.name != keepFileName) {
                    f.delete()
                }
            }
        } catch (_: Exception) {
        }
    }

    fun startBackgroundDownload(context: Context, apkUrl: String, versionName: String): Map<String, Any> {
        return try {
            val cleanVer = versionName.replace(Regex("[^A-Za-z0-9._-]"), "")
            val fileName = "MissYou_v${cleanVer}.apk"
            cleanupOldApks(context, keepFileName = null)

            val downloadsDir = context.getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS)
                ?: File(context.cacheDir, "updates").apply { if (!exists()) mkdirs() }
            val targetFile = File(downloadsDir, fileName)
            if (targetFile.exists()) {
                targetFile.delete()
            }

            val dm = context.getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager
            val req = DownloadManager.Request(Uri.parse(apkUrl.trim())).apply {
                setTitle("Miss You v$versionName আপডেট")
                setDescription("ব্যাকগ্রাউন্ডে ডাউনলোড হচ্ছে — শেষ হলে ইনস্টল করতে পারবেন")
                setMimeType("application/vnd.android.package-archive")
                setNotificationVisibility(DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED)
                setAllowedOverMetered(true)
                setAllowedOverRoaming(true)
                setDestinationInExternalFilesDir(context, Environment.DIRECTORY_DOWNLOADS, fileName)
            }

            val downloadId = dm.enqueue(req)
            context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
                .putLong(KEY_DOWNLOAD_ID, downloadId)
                .putString(KEY_VERSION, versionName)
                .putString(KEY_FILE_PATH, targetFile.absolutePath)
                .apply()

            mapOf(
                "started" to true,
                "downloadId" to downloadId,
                "versionName" to versionName,
                "filePath" to targetFile.absolutePath
            )
        } catch (e: Exception) {
            mapOf(
                "started" to false,
                "error" to (e.localizedMessage ?: "ডাউনলোড শুরু করা যায়নি")
            )
        }
    }

    fun getDownloadStatus(context: Context): Map<String, Any> {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val downloadId = prefs.getLong(KEY_DOWNLOAD_ID, -1L)
        val versionName = prefs.getString(KEY_VERSION, "").orEmpty()
        val filePath = prefs.getString(KEY_FILE_PATH, "").orEmpty()

        if (downloadId == -1L) {
            return mapOf("status" to "none", "progress" to 0, "versionName" to "", "filePath" to "")
        }

        val dm = context.getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager
        val query = DownloadManager.Query().setFilterById(downloadId)
        try {
            dm.query(query)?.use { cursor ->
                if (cursor.moveToFirst()) {
                    val status = cursor.getInt(cursor.getColumnIndexOrThrow(DownloadManager.COLUMN_STATUS))
                    val downloaded = cursor.getLong(cursor.getColumnIndexOrThrow(DownloadManager.COLUMN_BYTES_DOWNLOADED_SO_FAR))
                    val total = cursor.getLong(cursor.getColumnIndexOrThrow(DownloadManager.COLUMN_TOTAL_SIZE_BYTES))
                    val pct = if (total > 0L) ((downloaded * 100L) / total).toInt().coerceIn(0, 100) else 0

                    return when (status) {
                        DownloadManager.STATUS_RUNNING, DownloadManager.STATUS_PENDING, DownloadManager.STATUS_PAUSED -> {
                            mapOf(
                                "status" to "running",
                                "progress" to pct,
                                "downloadedBytes" to downloaded,
                                "totalBytes" to total,
                                "versionName" to versionName,
                                "filePath" to filePath
                            )
                        }
                        DownloadManager.STATUS_SUCCESSFUL -> {
                            val file = File(filePath)
                            if (isValidApkFile(file)) {
                                mapOf(
                                    "status" to "ready",
                                    "progress" to 100,
                                    "downloadedBytes" to file.length(),
                                    "totalBytes" to file.length(),
                                    "versionName" to versionName,
                                    "filePath" to filePath
                                )
                            } else {
                                if (file.exists()) file.delete()
                                mapOf("status" to "none", "progress" to 0, "versionName" to "", "filePath" to "")
                            }
                        }
                        else -> mapOf("status" to "failed", "progress" to 0, "versionName" to versionName, "filePath" to "")
                    }
                }
            }
        } catch (_: Exception) {
        }

        val file = File(filePath)
        if (filePath.isNotBlank() && isValidApkFile(file)) {
            return mapOf(
                "status" to "ready",
                "progress" to 100,
                "downloadedBytes" to file.length(),
                "totalBytes" to file.length(),
                "versionName" to versionName,
                "filePath" to filePath
            )
        }

        return mapOf("status" to "none", "progress" to 0, "versionName" to "", "filePath" to "")
    }

    fun getSavedDownloadId(context: Context): Long =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getLong(KEY_DOWNLOAD_ID, -1L)

    fun getSavedVersionName(context: Context): String =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString(KEY_VERSION, "").orEmpty()

    fun getSavedFilePath(context: Context): String =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString(KEY_FILE_PATH, "").orEmpty()

    fun canInstallPackages(context: Context): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            context.packageManager.canRequestPackageInstalls()
        } else {
            true
        }
    }

    fun openInstallPermissionSettings(activity: Activity) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val intent = Intent(
                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                Uri.parse("package:${activity.packageName}")
            )
            activity.startActivity(intent)
        }
    }

    fun buildInstallIntent(context: Context, filePath: String): Intent? {
        val file = File(filePath)
        if (!isValidApkFile(file)) return null
        return try {
            val uri = FileProvider.getUriForFile(context, "${context.packageName}.fileprovider", file)
            Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, "application/vnd.android.package-archive")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
        } catch (_: Exception) {
            null
        }
    }

    fun installApk(context: Context, filePath: String): Boolean {
        val intent = buildInstallIntent(context, filePath) ?: return false
        return try {
            context.startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }
}
