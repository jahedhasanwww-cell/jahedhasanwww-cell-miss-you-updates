package com.missyou.couplechat

object AppConfig {
    const val FIREBASE_DB_URL = "https://miss-you-app-7d33c-default-rtdb.firebaseio.com"
    const val ONESIGNAL_APP_ID = "ba5247be-972d-4878-8673-29e9b17961a1"
    const val PUSH_WORKER_URL = "https://purple-thunder-1b1bmiss-you-push.jahedhasan-www.workers.dev"

    // Direct GitHub Releases Auto-Update Repository (Zero manual in-app publishing needed!)
    const val GITHUB_OWNER = "jahedhasanwww-cell"
    const val GITHUB_REPO = "jahedhasanwww-cell-miss-you-updates"
    const val GITHUB_LATEST_RELEASE_API =
        "https://api.github.com/repos/$GITHUB_OWNER/$GITHUB_REPO/releases/latest"

    fun avatarUrlFor(uid: String, version: Long): String {
        val v = if (version > 0L) version else System.currentTimeMillis() / 60000L
        return "$PUSH_WORKER_URL/avatar/$uid.jpg?v=$v"
    }

    fun mediaUrlFor(mediaId: String): String {
        return "$PUSH_WORKER_URL/media/$mediaId.jpg"
    }
}
