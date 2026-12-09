===========================================================================
  Miss You v4.0 (Flutter Pro Edition) — GitHub Actions অটো-রিলিজ গাইড
===========================================================================

এই প্রজেক্টে আপনার আগের v3.1-এর ১০০% ফিচার (একই Firebase ডেটাবেস, AES-256 E2EE,
ভয়েস নোট, Direct Reply, ভার্চুয়াল গিফট, হোম উইজেট, Crashlytics, ৭ নম্বর অ্যানিমেটেড লোগো)
নতুন প্রফেশনাল Flutter ডিজাইন, Android DownloadManager ব্যাকগ্রাউন্ড আপডেট এবং
GitHub Actions অটোমেটিক রিলিজসহ যুক্ত করা হয়েছে।

ধাপ ১: স্থায়ী Release Keystore (.jks) তৈরি (একবারই করতে হবে)
  keytool -genkey -v -keystore missyou-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias missyou_key

ধাপ ২: GitHub Secrets সেটআপ (Settings -> Secrets and variables -> Actions)
  1. GOOGLE_SERVICES_JSON_BASE64
  2. KEYSTORE_BASE64
  3. KEYSTORE_PASSWORD
  4. KEY_ALIAS (missyou_key)
  5. KEY_PASSWORD

ধাপ ৩: ১-ক্লিকে অটোমেটিক APK বিল্ড ও GitHub রিলিজ
  GitHub-এর Actions ট্যাবে গিয়ে "Build & Auto-Release Miss You APK" সিলেক্ট করে
  "Run workflow" চাপুন, release_tag ঘরে v4.0.0 লিখে Run দিন!
