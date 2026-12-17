class ClockSnapshot {
  final int serverNowMs;
  final String todayKey;
  final String yesterdayKey;
  final String hourKey;
  final int millisUntilMidnight;
  final int millisUntilNextHour;

  const ClockSnapshot({
    required this.serverNowMs,
    required this.todayKey,
    required this.yesterdayKey,
    required this.hourKey,
    required this.millisUntilMidnight,
    required this.millisUntilNextHour,
  });

  String get dayFormattedHHMMSS => BanglaUtils.formatHMSBangla(millisUntilMidnight);
  String get hourFormattedMMSS => BanglaUtils.formatMinSecBangla(millisUntilNextHour);
}

class BanglaUtils {
  static int serverTimeOffsetMs = 0;

  static const _bnDigits = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
  static const _bnMonths = [
    'জানুয়ারি', 'ফেব্রুয়ারি', 'মার্চ', 'এপ্রিল', 'মে', 'জুন',
    'জুলাই', 'আগস্ট', 'সেপ্টেম্বর', 'অক্টোবর', 'নভেম্বর', 'ডিসেম্বর',
  ];

  static String toBangla(Object value) {
    final s = value.toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      final code = s.codeUnitAt(i);
      if (code >= 48 && code <= 57) {
        buf.write(_bnDigits[code - 48]);
      } else {
        buf.writeCharCode(code);
      }
    }
    return buf.toString();
  }

  static int nowServerMillis() =>
      DateTime.now().millisecondsSinceEpoch + serverTimeOffsetMs;

  static DateTime nowServerDate() =>
      DateTime.fromMillisecondsSinceEpoch(nowServerMillis());

  static String dateKeyFromDate(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static String dateKeyFromTimestamp(int ms) {
    if (ms <= 0) return '';
    return dateKeyFromDate(DateTime.fromMillisecondsSinceEpoch(ms));
  }

  static String todayKey() => dateKeyFromDate(nowServerDate());

  static String yesterdayKey() =>
      dateKeyFromDate(nowServerDate().subtract(const Duration(days: 1)));

  static String currentHourKey() =>
      nowServerDate().hour.toString().padLeft(2, '0');

  static ClockSnapshot computeClockSnapshot() {
    final nowMs = nowServerMillis();
    final now = DateTime.fromMillisecondsSinceEpoch(nowMs);
    final nextMidnight = DateTime(now.year, now.month, now.day + 1);
    final nextHour = DateTime(now.year, now.month, now.day, now.hour + 1);

    return ClockSnapshot(
      serverNowMs: nowMs,
      todayKey: dateKeyFromDate(now),
      yesterdayKey: dateKeyFromDate(now.subtract(const Duration(days: 1))),
      hourKey: now.hour.toString().padLeft(2, '0'),
      millisUntilMidnight: (nextMidnight.millisecondsSinceEpoch - nowMs).clamp(0, 86400000),
      millisUntilNextHour: (nextHour.millisecondsSinceEpoch - nowMs).clamp(0, 3600000),
    );
  }

  static bool isCompleted24hDay(String dateKey) {
    return dateKey.compareTo(todayKey()) < 0;
  }

  static String formatHMSBangla(int millis) {
    final totalSec = (millis ~/ 1000).clamp(0, 86400);
    final h = (totalSec ~/ 3600).toString().padLeft(2, '0');
    final m = ((totalSec % 3600) ~/ 60).toString().padLeft(2, '0');
    final s = (totalSec % 60).toString().padLeft(2, '0');
    return toBangla('$h:$m:$s');
  }

  static String formatMinSecBangla(int millis) {
    final totalSec = (millis ~/ 1000).clamp(0, 3600);
    final m = (totalSec ~/ 60).toString().padLeft(2, '0');
    final s = (totalSec % 60).toString().padLeft(2, '0');
    return toBangla('$m:$s');
  }

  static String formatDurationBangla(int seconds) {
    final safe = seconds < 0 ? 0 : seconds;
    final m = safe ~/ 60;
    final s = (safe % 60).toString().padLeft(2, '0');
    return toBangla('$m:$s');
  }

  /// Pure Bangla time (no AM/PM English characters!)
  static String formatTimeBangla(int ms) {
    if (ms <= 0) return '';
    final dt = DateTime.fromMillisecondsSinceEpoch(ms);
    final h = dt.hour;
    final period = h < 5
        ? 'রাত'
        : (h < 12
            ? 'সকাল'
            : (h < 15
                ? 'দুপুর'
                : (h < 18
                    ? 'বিকাল'
                    : (h < 20 ? 'সন্ধ্যা' : 'রাত'))));
    final hour12 = h % 12 == 0 ? 12 : h % 12;
    final min = dt.minute.toString().padLeft(2, '0');
    return '$period ${toBangla(hour12)}:${toBangla(min)}';
  }

  static String formatMonthYearBangla(int year, int month) {
    final mIdx = (month - 1).clamp(0, 11);
    return '${_bnMonths[mIdx]} ${toBangla(year)}';
  }

  static String formatDateKeyBangla(String dateKey) {
    final parts = dateKey.split('-');
    if (parts.length != 3) return dateKey;
    final y = int.tryParse(parts[0]) ?? 2026;
    final m = int.tryParse(parts[1]) ?? 1;
    final d = int.tryParse(parts[2]) ?? 1;
    final mIdx = (m - 1).clamp(0, 11);
    return '${toBangla(d)} ${_bnMonths[mIdx]} ${toBangla(y)}';
  }

  static String formatChatDateDivider(int ms) {
    final key = dateKeyFromTimestamp(ms);
    if (key == todayKey()) return 'আজ';
    if (key == yesterdayKey()) return 'গতকাল';
    return formatDateKeyBangla(key);
  }

  static String formatMbBangla(int bytes) {
    final mb = bytes / (1024.0 * 1024.0);
    return '${toBangla(mb.toStringAsFixed(1))} মে.বা.';
  }

  static ({String shortBadge, String compactDays, String durationLine, String nextMilestone})?
      computeAnniversaryInfo(String dateKey) {
    final parts = dateKey.split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;

    final start = DateTime(y, m, d);
    final now = nowServerDate();
    final today = DateTime(now.year, now.month, now.day);
    final totalDays = today.difference(start).inDays;
    if (totalDays < 0) {
      return (
        shortBadge: formatDateKeyBangla(dateKey),
        compactDays: '${toBangla(-totalDays)} দিন বাকি',
        durationLine: '${toBangla(-totalDays)} দিন বাকি',
        nextMilestone: formatDateKeyBangla(dateKey),
      );
    }

    final years = totalDays ~/ 365;
    final remDays = totalDays % 365;
    final months = remDays ~/ 30;
    final days = remDays % 30;

    var nextAnniv = DateTime(today.year, m, d);
    if (nextAnniv.isBefore(today)) {
      nextAnniv = DateTime(today.year + 1, m, d);
    }
    final daysToNext = nextAnniv.difference(today).inDays;

    final daysBn = toBangla(totalDays + 1);
    final shortBadge = '$daysBn দিন একসাথে';
    final compactDays = '$daysBn দিন';
    final durationLine = years > 0
        ? '${toBangla(years)} বছর ${toBangla(months)} মাস ${toBangla(days)} দিন ($daysBn দিন)'
        : '${toBangla(months)} মাস ${toBangla(days)} দিন ($daysBn দিন)';
    final nextMilestone = daysToNext == 0
        ? 'আজই আপনাদের অ্যানিভার্সারি!'
        : 'পরবর্তী অ্যানিভার্সারি: ${toBangla(daysToNext)} দিন বাকি';

    return (
      shortBadge: shortBadge,
      compactDays: compactDays,
      durationLine: durationLine,
      nextMilestone: nextMilestone,
    );
  }
}
