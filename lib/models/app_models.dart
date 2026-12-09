class ChatMessage {
  final String id;
  final String senderUid;
  final String senderName;
  final String text;
  final String imageBase64;
  final String audioBase64;
  final int audioDurationSec;
  final String type;
  final int timestamp;
  final bool seen;
  final String replyToSender;
  final String replyToText;
  final String reaction;

  const ChatMessage({
    required this.id,
    required this.senderUid,
    required this.senderName,
    required this.text,
    this.imageBase64 = '',
    this.audioBase64 = '',
    this.audioDurationSec = 0,
    this.type = 'text',
    required this.timestamp,
    this.seen = false,
    this.replyToSender = '',
    this.replyToText = '',
    this.reaction = '',
  });
}

enum DayWinner { none, me, partner, tie }

class DailyStat {
  final String dateKey;
  final int myCount;
  final int partnerCount;
  final Map<String, int> myHourlyCounts;
  final Map<String, int> partnerHourlyCounts;

  const DailyStat({
    required this.dateKey,
    required this.myCount,
    required this.partnerCount,
    this.myHourlyCounts = const {},
    this.partnerHourlyCounts = const {},
  });

  int get total => myCount + partnerCount;

  DayWinner get winner {
    if (total == 0) return DayWinner.none;
    if (myCount > partnerCount) return DayWinner.me;
    if (partnerCount > myCount) return DayWinner.partner;
    return DayWinner.tie;
  }
}

class VirtualGiftItem {
  final String id;
  final String emoji;
  final String title;
  final String message;
  final String tag;

  const VirtualGiftItem({
    required this.id,
    required this.emoji,
    required this.title,
    required this.message,
    required this.tag,
  });

  static const List<VirtualGiftItem> catalog = [
    VirtualGiftItem(id: 'teddy', emoji: '🧸', title: 'টেডি বেয়ার', message: '🧸 তোমার জন্য কিউট টেডি বেয়ার পাঠালাম!', tag: 'জনপ্রিয়'),
    VirtualGiftItem(id: 'rose', emoji: '🌹', title: 'লাল গোলাপ', message: '🌹 ভালোবাসার তাজা লাল গোলাপ তোমার জন্য!', tag: 'রোমান্টিক'),
    VirtualGiftItem(id: 'ring', emoji: '💍', title: 'ডায়মন্ড রিং', message: '💍 চিরদিনের ভালোবাসার প্রতিশ্রুতি!', tag: 'বিশেষ'),
    VirtualGiftItem(id: 'choco', emoji: '🍫', title: 'চকলেট বক্স', message: '🍫 মিষ্টি চকলেট বক্স পাঠালাম!', tag: 'মিষ্টি'),
    VirtualGiftItem(id: 'bouquet', emoji: '💐', title: 'ফুলের তোড়া', message: '💐 একগুচ্ছ সুন্দর ফুলের শুভেচ্ছা!', tag: 'ফ্রি'),
    VirtualGiftItem(id: 'kiss', emoji: '💋', title: 'ফ্লাইং কিস', message: '💋 উড়ন্ত ভালোবাসার চুম্বন পাঠালাম!', tag: 'আদর'),
    VirtualGiftItem(id: 'cake', emoji: '🎂', title: 'সারপ্রাইজ কেক', message: '🎂 মিষ্টি সারপ্রাইজ কেক তোমার জন্য!', tag: 'সারপ্রাইজ'),
    VirtualGiftItem(id: 'heartblast', emoji: '❤️‍🔥', title: 'লাভ ব্লাস্ট', message: '❤️‍🔥 অফুরন্ত ভালোবাসার ঝড় পাঠালাম!', tag: 'সুপার'),
  ];

  static VirtualGiftItem findById(String id) {
    return catalog.firstWhere(
      (g) => g.id.toLowerCase() == id.toLowerCase(),
      orElse: () => catalog.first,
    );
  }
}

class PendingGiftEvent {
  final String recordId;
  final String giftTypeId;
  final String title;
  final String senderName;

  const PendingGiftEvent({
    required this.recordId,
    required this.giftTypeId,
    required this.title,
    required this.senderName,
  });
}

class AchievementBadge {
  final String id;
  final String icon;
  final String title;
  final String requirement;
  final bool unlocked;

  const AchievementBadge({
    required this.id,
    required this.icon,
    required this.title,
    required this.requirement,
    required this.unlocked,
  });
}

class AppUpdateInfo {
  final String versionName;
  final String apkUrl;
  final String changelog;
  final bool forceUpdate;

  const AppUpdateInfo({
    required this.versionName,
    required this.apkUrl,
    required this.changelog,
    this.forceUpdate = false,
  });
}

class DownloadStatusInfo {
  final String status;
  final int progress;
  final int downloadedBytes;
  final int totalBytes;
  final String versionName;
  final String filePath;

  const DownloadStatusInfo({
    this.status = 'none',
    this.progress = 0,
    this.downloadedBytes = 0,
    this.totalBytes = 0,
    this.versionName = '',
    this.filePath = '',
  });

  bool get isRunning => status == 'running';
  bool get isReady => status == 'ready' && filePath.isNotEmpty;
}
