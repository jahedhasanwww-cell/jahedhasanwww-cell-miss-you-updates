import 'dart:async';
import 'dart:math';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/app_config.dart';
import '../core/bangla_utils.dart';
import '../core/crypto_utils.dart';
import '../core/native_bridge.dart';
import '../core/theme_engine.dart';
import '../models/app_models.dart';
import '../services/push_service.dart';
import '../services/update_service.dart';

class MissYouController extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  late final FirebaseDatabase _rtdb;
  late final DatabaseReference _db;
  final LocalAuthentication _localAuth = LocalAuthentication();

  // 3 Exclusive Themes (0: Aurora Glass, 1: Velvet Rose Gold, 2: Pearl Blossom)
  int themeId = 0;
  int chatWallpaperId = 0; // 0..7 (8 unique working backgrounds)
  bool showQuickMessages = true;
  bool themeSyncEnabled = true;
  bool biometricLockEnabled = false;
  bool screenshotBlockEnabled = true;
  bool notifPhotoEnabled = true;
  bool vibrationEnabled = true;

  // Connectivity & Navigation
  bool isConnected = true;
  int currentTab = 0;
  bool isLocked = false;
  bool _suppressNextLock = false;
  int _lastBackgroundedMs = 0;
  bool _oneSignalHooksRegistered = false;

  // Version & Background Update State
  String appVersionName = '4.2.0';
  int appVersionCode = 40200;
  AppUpdateInfo? availableUpdate;
  DownloadStatusInfo downloadStatus = const DownloadStatusInfo();
  bool isCheckingUpdate = false;
  bool updateDialogVisible = false;
  String? _dismissedUpdateVersion;

  // User & Room Identity
  String myUid = '';
  String myName = 'আপনি';
  String myEmail = '';
  String myPhotoBase64 = '';
  String myPhotoUrl = '';
  int myPhotoUpdatedAt = 0;
  String myMood = '';

  String currentRoomId = '';
  String currentRoomCode = '';
  String anniversaryDateKey = '';

  String partnerUid = '';
  String partnerName = 'পার্টনারের অপেক্ষায়...';
  String partnerPhotoBase64 = '';
  String partnerPhotoUrl = '';
  String partnerOneSignalSubId = '';
  String partnerMood = '';
  bool partnerOnline = false;
  int partnerLastSeen = 0;
  bool partnerTyping = false;

  // Live Score, Timers & Stats
  ClockSnapshot clock = BanglaUtils.computeClockSnapshot();
  int totalMissCount = 0;
  String lastMissStatus = 'এখনো কোনো মিস ইউ পাঠানো হয়নি';
  Map<String, DailyStat> dailyStatsMap = {};
  Map<String, int> localHourlyCache = {};
  bool yesterdayBannerDismissed = false;

  // Chat State + Bulletproof Unread Tracking
  int chatPageLimit = 100;
  List<ChatMessage> allMessages = [];
  String chatSearchQuery = '';
  int unreadCount = 0;
  int _lastChatReadTs = 0;
  int _msgSyncSeq = 0;
  final Set<String> _locallySeenIds = {};
  ChatMessage? replyingTo;
  String? playingVoiceMsgId;
  int myGiftsSentCount = 0;

  // Virtual Gift Queue
  final List<PendingGiftEvent> _giftQueue = [];
  final Set<String> _processedGiftIds = {};
  PendingGiftEvent? activeGiftCelebration;

  // Timers & Streams
  Timer? _clockTimer;
  Timer? _updatePollTimer;
  Timer? _downloadPollTimer;
  Timer? _typingTimeoutTimer;
  Timer? _smartPushTimer;
  int _pendingMissBatch = 0;
  int _lastAppliedRemoteThemeAt = 0;

  StreamSubscription<DatabaseEvent>? _connectedSub;
  StreamSubscription<DatabaseEvent>? _serverOffsetSub;
  StreamSubscription<DatabaseEvent>? _userSub;
  StreamSubscription<DatabaseEvent>? _membersSub;
  StreamSubscription<DatabaseEvent>? _annivSub;
  StreamSubscription<DatabaseEvent>? _typingSub;
  StreamSubscription<DatabaseEvent>? _missStatsSub;
  StreamSubscription<DatabaseEvent>? _dailyMissSub;
  StreamSubscription<DatabaseEvent>? _messagesSub;
  StreamSubscription<DatabaseEvent>? _themePrefSub;
  StreamSubscription<DatabaseEvent>? _giftsSub;

  void Function(String message)? onToast;
  VoidCallback? onTriggerConfetti;

  MissYouPalette get palette => ThemeEngine.getTheme(themeId);

  bool get isLoggedIn => _auth.currentUser != null;

  List<ChatMessage> get visibleMessages {
    final q = chatSearchQuery.trim().toLowerCase();
    if (q.isEmpty) return allMessages;
    return allMessages
        .where((m) => m.text.toLowerCase().contains(q) || m.replyToText.toLowerCase().contains(q))
        .toList();
  }

  bool get canLoadOlderMessages =>
      allMessages.length >= chatPageLimit && chatSearchQuery.trim().isEmpty;

  DailyStat get todayStat =>
      dailyStatsMap[clock.todayKey] ?? DailyStat(dateKey: clock.todayKey, myCount: 0, partnerCount: 0);

  DailyStat? get yesterdayStat {
    final st = dailyStatsMap[clock.yesterdayKey];
    if (st == null || st.total == 0) return null;
    return st;
  }

  int get myClicksThisHour {
    final remote = dailyStatsMap[clock.todayKey]?.myHourlyCounts[clock.hourKey];
    final localKey = '${currentRoomId}_${myUid}_${clock.todayKey}_${clock.hourKey}';
    final local = localHourlyCache[localKey] ?? 0;
    final best = remote != null ? (remote > local ? remote : local) : local;
    return best.clamp(0, AppConfig.maxClicksPerHour);
  }

  int get remainingClicksThisHour =>
      (AppConfig.maxClicksPerHour - myClicksThisHour).clamp(0, AppConfig.maxClicksPerHour);

  MissYouController() {
    _rtdb = FirebaseDatabase.instanceFor(app: Firebase.app(), databaseURL: AppConfig.firebaseDbUrl);
    try {
      _rtdb.setPersistenceEnabled(true);
      _rtdb.setPersistenceCacheSizeBytes(15 * 1024 * 1024);
    } catch (_) {}
    _db = _rtdb.ref();
  }

  /// PHASE 1 (Instant, 100% Offline-Safe): Reads only local SharedPreferences & cached Firebase user.
  Future<void> loadFastLocalState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      themeId = (prefs.getInt('v41_theme_id') ?? 0).clamp(0, ThemeEngine.themes.length - 1);
      chatWallpaperId = (prefs.getInt('chat_wallpaper_id') ?? 0).clamp(0, 7);
      showQuickMessages = prefs.getBool('show_quick_messages') ?? true;
      themeSyncEnabled = prefs.getBool('theme_sync') ?? true;
      biometricLockEnabled = prefs.getBool('biometric_lock') ?? false;
      screenshotBlockEnabled = prefs.getBool('screenshot_block') ?? true;
      notifPhotoEnabled = prefs.getBool('notif_photo') ?? true;
      vibrationEnabled = prefs.getBool('vibration_enabled') ?? true;
      yesterdayBannerDismissed = prefs.getString('dismissed_winner_date') == BanglaUtils.yesterdayKey();
      _lastChatReadTs = prefs.getInt('last_chat_read_ts') ?? 0;
      if (biometricLockEnabled && isLoggedIn) isLocked = true;

      final user = _auth.currentUser;
      if (user != null) {
        myUid = user.uid;
        myEmail = user.email ?? (prefs.getString('cached_my_email') ?? '');
        final cachedName = prefs.getString('cached_my_name') ?? '';
        myName = cachedName.isNotEmpty
            ? cachedName
            : ((user.displayName?.trim().isNotEmpty == true)
                ? user.displayName!.trim()
                : (myEmail.contains('@') ? myEmail.split('@').first : 'আপনি'));

        currentRoomId = prefs.getString('cached_room_id') ?? '';
        currentRoomCode = prefs.getString('cached_room_code') ?? '';
        partnerUid = prefs.getString('cached_partner_uid') ?? '';
        final cachedPName = prefs.getString('cached_partner_name') ?? '';
        if (cachedPName.isNotEmpty) partnerName = cachedPName;
        partnerMood = prefs.getString('cached_partner_mood') ?? '';
        myMood = prefs.getString('cached_my_mood') ?? '';
        anniversaryDateKey = prefs.getString('cached_anniversary') ?? '';
        totalMissCount = prefs.getInt('cached_total_miss') ?? 0;
        final cachedLast = prefs.getString('cached_last_miss') ?? '';
        if (cachedLast.isNotEmpty) lastMissStatus = cachedLast;

        final cachedToday = prefs.getString('cached_today_key') ?? '';
        if (cachedToday == clock.todayKey) {
          final myT = prefs.getInt('cached_today_my') ?? 0;
          final pT = prefs.getInt('cached_today_partner') ?? 0;
          if (myT > 0 || pT > 0) {
            dailyStatsMap[cachedToday] = DailyStat(
              dateKey: cachedToday,
              myCount: myT,
              partnerCount: pT,
            );
          }
        }
      }
    } catch (_) {}

    try {
      final ver = await UpdateService.getAppVersion();
      appVersionName = ver.versionName;
      appVersionCode = ver.versionCode;
    } catch (_) {}
    notifyListeners();
  }

  /// PHASE 2 (Non-blocking Background Services): Runs AFTER runApp() so offline NEVER freezes boot!
  Future<void> startBackgroundServices() async {
    NativeBridge.setVoicePlaybackListener((playingId) {
      playingVoiceMsgId = playingId;
      notifyListeners();
    });

    _registerOneSignalListeners();

    unawaited(NativeBridge.setScreenshotBlock(screenshotBlockEnabled));
    unawaited(refreshDownloadStatus());

    _clockTimer?.cancel();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      clock = BanglaUtils.computeClockSnapshot();
      notifyListeners();
    });

    _connectedSub?.cancel();
    _connectedSub = _db.child('.info/connected').onValue.listen((event) {
      final conn = event.snapshot.value == true;
      if (isConnected != conn) {
        isConnected = conn;
        if (conn && isLoggedIn) {
          setPresence(true);
          if (currentTab == 1) _markPartnerMessagesSeen();
        }
        notifyListeners();
      }
    });

    _serverOffsetSub?.cancel();
    _serverOffsetSub = _db.child('.info/serverTimeOffset').onValue.listen((event) {
      final v = event.snapshot.value;
      if (v is num) {
        BanglaUtils.serverTimeOffsetMs = v.toInt();
        clock = BanglaUtils.computeClockSnapshot();
        notifyListeners();
      }
    });

    if (_auth.currentUser != null) {
      await attachAuthenticatedSession();
    }

    _startUpdateWatcher();
  }

  void _registerOneSignalListeners() {
    if (_oneSignalHooksRegistered) return;
    _oneSignalHooksRegistered = true;
    try {
      // Auto-sync subscription ID the moment OneSignal finishes registration on fresh installs
      OneSignal.User.pushSubscription.addObserver((state) {
        _syncMyOneSignalSubId();
      });

      // Open exact target tab when tapping a notification
      OneSignal.Notifications.addClickListener((event) {
        final data = event.notification.additionalData;
        final type = (data?['type'] as String?) ?? 'miss';
        if (type == 'miss' || type == 'update') {
          selectTab(0);
        } else {
          selectTab(1);
        }
      });
    } catch (_) {}
  }

  Future<void> attachAuthenticatedSession() async {
    final user = _auth.currentUser;
    if (user == null) return;

    myUid = user.uid;
    myEmail = user.email ?? myEmail;
    if (myName == 'আপনি' || myName.isEmpty) {
      myName = (user.displayName?.trim().isNotEmpty == true)
          ? user.displayName!.trim()
          : (myEmail.contains('@') ? myEmail.split('@').first : 'আপনি');
    }

    try {
      FirebaseCrashlytics.instance.setUserIdentifier(myUid);
    } catch (_) {}

    unawaited(_initOneSignalSafely(myUid));

    if (currentRoomId.isNotEmpty) {
      _attachRoomListeners(currentRoomId);
    }

    _listenMyUserProfile();
    setPresence(true);
    unawaited(_pruneStaleNotifMedia());
    notifyListeners();
  }

  Future<void> _initOneSignalSafely(String uid) async {
    try {
      await OneSignal.login(uid).timeout(const Duration(seconds: 6));
      await OneSignal.Notifications.requestPermission(true).timeout(const Duration(seconds: 6));
      _syncMyOneSignalSubId();
    } catch (_) {}
  }

  void _syncMyOneSignalSubId() {
    try {
      final subId = OneSignal.User.pushSubscription.id;
      if (subId != null && subId.isNotEmpty && myUid.isNotEmpty) {
        _db.child('users/$myUid/oneSignalSubId').set(subId).catchError((_) {});
        if (currentRoomId.isNotEmpty) {
          _db.child('rooms/$currentRoomId/members/$myUid/oneSignalSubId').set(subId).catchError((_) {});
        }
      }
    } catch (_) {}
  }

  /// Cleans up temporary notification media older than 24h to keep Firebase Spark DB light forever
  Future<void> _pruneStaleNotifMedia() async {
    if (myUid.isEmpty) return;
    try {
      final cutoff = BanglaUtils.nowServerMillis() - 86400000;
      final snap = await _db.child('notifMedia').limitToFirst(30).get().timeout(const Duration(seconds: 6));
      final raw = _asMap(snap.value);
      final removals = <String, dynamic>{};
      for (final entry in raw.entries) {
        if (!entry.key.startsWith('${myUid}_')) continue;
        final m = _asMap(entry.value);
        final created = (m['createdAt'] as num?)?.toInt() ?? 0;
        if (created > 0 && created < cutoff) {
          removals['notifMedia/${entry.key}'] = null;
        }
      }
      if (removals.isNotEmpty) {
        await _db.update(removals);
      }
    } catch (_) {}
  }

  void _listenMyUserProfile() {
    _userSub?.cancel();
    _userSub = _db.child('users/$myUid').onValue.listen((event) {
      final data = _asMap(event.snapshot.value);
      if (data.isEmpty) {
        if (isConnected) {
          _db.child('users/$myUid').update({
            'name': myName,
            'email': myEmail,
            'online': true,
            'lastSeen': BanglaUtils.nowServerMillis(),
          }).catchError((_) {});
        }
        return;
      }

      final n = (data['name'] as String?)?.trim() ?? '';
      if (n.isNotEmpty) myName = n;
      myEmail = (data['email'] as String?)?.trim().isNotEmpty == true
          ? data['email'] as String
          : (_auth.currentUser?.email ?? myEmail);
      myPhotoBase64 = (data['photoBase64'] as String?) ?? '';
      myPhotoUrl = (data['photoUrl'] as String?) ?? '';
      myPhotoUpdatedAt = (data['photoUpdatedAt'] as num?)?.toInt() ?? 0;

      final roomId = (data['roomId'] as String?)?.trim() ?? '';
      if (roomId.isNotEmpty && roomId != currentRoomId) {
        _attachRoomListeners(roomId);
      }

      _persistSessionCache();
      _saveNativeReplyContext();
      notifyListeners();
    });
  }

  void _attachRoomListeners(String roomId) {
    _detachRoomListeners();
    currentRoomId = roomId;
    final roomRef = _db.child('rooms/$roomId');
    try {
      roomRef.keepSynced(true);
    } catch (_) {}

    // Fetch persisted lastRead timestamp for this room (prevents stale unread counts across restarts)
    if (myUid.isNotEmpty) {
      roomRef.child('lastRead/$myUid').get().then((snap) {
        final v = (snap.value as num?)?.toInt() ?? 0;
        if (v > _lastChatReadTs) {
          _lastChatReadTs = v;
          _recomputeUnreadLocally();
        }
      }).catchError((_) {});
    }

    roomRef.child('code').get().then((snap) {
      final existing = (snap.value as String?)?.trim().toUpperCase() ?? '';
      if (existing.length == 6) {
        currentRoomCode = existing;
        _db.child('roomCodes/$existing').set(roomId).catchError((_) {});
      } else {
        final code = roomId.length == 6 ? roomId.toUpperCase() : _generateRoomCode();
        currentRoomCode = code;
        roomRef.child('code').set(code).catchError((_) {});
        _db.child('roomCodes/$code').set(roomId).catchError((_) {});
      }
      _persistSessionCache();
      notifyListeners();
    }).catchError((_) {});

    _syncMyOneSignalSubId();
    setPresence(true);

    _membersSub = roomRef.child('members').onValue.listen((event) {
      final members = _asMap(event.snapshot.value);
      for (final entry in members.entries) {
        final uid = entry.key;
        final m = _asMap(entry.value);
        if (uid == myUid) {
          myMood = (m['mood'] as String?) ?? myMood;
        } else {
          partnerUid = uid;
          final pn = (m['name'] as String?)?.trim() ?? '';
          if (pn.isNotEmpty) partnerName = pn;
          partnerPhotoBase64 = (m['photoBase64'] as String?) ?? partnerPhotoBase64;
          partnerPhotoUrl = (m['photoUrl'] as String?) ?? partnerPhotoUrl;
          partnerOneSignalSubId = (m['oneSignalSubId'] as String?) ?? partnerOneSignalSubId;
          partnerMood = (m['mood'] as String?) ?? '';
          partnerOnline = m['online'] == true;
          partnerLastSeen = (m['lastSeen'] as num?)?.toInt() ?? 0;
        }
      }
      _persistSessionCache();
      _saveNativeReplyContext();
      _refreshHomeWidget();
      notifyListeners();
    });

    _annivSub = roomRef.child('anniversaryDate').onValue.listen((event) {
      anniversaryDateKey = (event.snapshot.value as String?) ?? '';
      _persistSessionCache();
      notifyListeners();
    });

    _typingSub = roomRef.child('typing').onValue.listen((event) {
      final tMap = _asMap(event.snapshot.value);
      bool typing = false;
      for (final entry in tMap.entries) {
        if (entry.key != myUid && entry.value == true) {
          typing = true;
          break;
        }
      }
      partnerTyping = typing;
      notifyListeners();
    });

    _missStatsSub = roomRef.child('missStats').onValue.listen((event) {
      final ms = _asMap(event.snapshot.value);
      totalMissCount = (ms['totalCount'] as num?)?.toInt() ?? totalMissCount;
      final latest = _asMap(ms['latest']);
      final byUid = (latest['byUid'] as String?) ?? '';
      final byName = (latest['byName'] as String?) ?? partnerName;
      final ts = (latest['timestamp'] as num?)?.toInt() ?? 0;
      if (ts > 0) {
        final who = byUid == myUid ? 'তুমি মিস করেছো' : '$byName তোমাকে মিস করেছে';
        lastMissStatus = 'সর্বশেষ $who • ${BanglaUtils.formatTimeBangla(ts)}';
      }
      _persistSessionCache();
      notifyListeners();
    });

    _dailyMissSub = roomRef.child('dailyMiss').onValue.listen((event) {
      final rawDays = _asMap(event.snapshot.value);
      final parsed = <String, DailyStat>{};
      final dateRegex = RegExp(r'^\d{4}-\d{2}-\d{2}$');

      for (final entry in rawDays.entries) {
        final dateKey = entry.key;
        if (!dateRegex.hasMatch(dateKey)) continue;
        final dayMap = _asMap(entry.value);
        final myHours = <String, int>{};
        final partnerHours = <String, int>{};

        final hoursMap = _asMap(dayMap['hours']);
        for (final hEntry in hoursMap.entries) {
          final hKey = hEntry.key;
          final uMap = _asMap(hEntry.value);
          for (final uEntry in uMap.entries) {
            final cnt = (uEntry.value as num?)?.toInt() ?? 0;
            if (uEntry.key == myUid) {
              myHours[hKey] = (myHours[hKey] ?? 0) + cnt;
            } else {
              partnerHours[hKey] = (partnerHours[hKey] ?? 0) + cnt;
            }
          }
        }

        int myC = 0;
        int pC = 0;
        final countsSource = dayMap.containsKey('counts') ? _asMap(dayMap['counts']) : dayMap;
        for (final cEntry in countsSource.entries) {
          final k = cEntry.key;
          if (k == 'lastUpdated' || k == 'timestamp' || k == 'total' || k == 'hours' || k == 'counts') continue;
          final val = (cEntry.value as num?)?.toInt();
          if (val == null) continue;
          if (k == myUid) {
            myC += val;
          } else {
            pC += val;
          }
        }

        parsed[dateKey] = DailyStat(
          dateKey: dateKey,
          myCount: myC,
          partnerCount: pC,
          myHourlyCounts: myHours,
          partnerHourlyCounts: partnerHours,
        );
      }

      dailyStatsMap = parsed;
      _persistSessionCache();
      _refreshHomeWidget();
      notifyListeners();
    });

    _themePrefSub = roomRef.child('themePreference').onValue.listen((event) async {
      if (!themeSyncEnabled) return;
      final tp = _asMap(event.snapshot.value);
      final updatedBy = (tp['updatedBy'] as String?) ?? '';
      final updatedAt = (tp['updatedAt'] as num?)?.toInt() ?? 0;
      if (updatedBy.isEmpty || updatedBy == myUid || updatedAt <= _lastAppliedRemoteThemeAt) return;
      _lastAppliedRemoteThemeAt = updatedAt;

      final isV41 = tp['v41'] == true;
      final rTheme = (tp['themeId'] as num?)?.toInt();
      if (rTheme != null && (isV41 || (rTheme >= 0 && rTheme < ThemeEngine.themes.length))) {
        themeId = rTheme.clamp(0, ThemeEngine.themes.length - 1);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt('v41_theme_id', themeId);
        _saveNativeReplyContext();
        notifyListeners();
      }
    });

    _giftsSub = roomRef.child('gifts').limitToLast(25).onValue.listen((event) {
      final rawGifts = _asMap(event.snapshot.value);
      final pending = <PendingGiftEvent>[];
      for (final entry in rawGifts.entries) {
        final g = _asMap(entry.value);
        final id = (g['id'] as String?) ?? entry.key;
        final senderUid = (g['senderUid'] as String?) ?? '';
        final status = (g['status'] as String?) ?? 'read';
        if (senderUid.isNotEmpty && senderUid != myUid && status == 'unread' && !_processedGiftIds.contains(id)) {
          final giftId = (g['giftId'] as String?) ?? 'teddy';
          final giftMeta = VirtualGiftItem.findById(giftId);
          pending.add(PendingGiftEvent(
            recordId: id,
            giftTypeId: giftId,
            title: (g['title'] as String?)?.isNotEmpty == true ? g['title'] as String : giftMeta.title,
            senderName: (g['senderName'] as String?)?.isNotEmpty == true ? g['senderName'] as String : partnerName,
          ));
        }
      }
      for (final ev in pending) {
        if (!_giftQueue.any((e) => e.recordId == ev.recordId) && activeGiftCelebration?.recordId != ev.recordId) {
          _giftQueue.add(ev);
        }
      }
      if (activeGiftCelebration == null && _giftQueue.isNotEmpty) {
        activeGiftCelebration = _giftQueue.removeAt(0);
        _haptic(strong: true);
        notifyListeners();
      }
    });

    chatPageLimit = 100;
    _attachMessagesListener(roomId);
  }

  void _attachMessagesListener(String roomId) {
    _messagesSub?.cancel();
    _messagesSub = _db.child('rooms/$roomId/messages').limitToLast(chatPageLimit).onValue.listen((event) async {
      // Monotonic sequence guard: prevents stale async decryptions from overwriting newer state!
      final seq = ++_msgSyncSeq;
      final raw = _asMap(event.snapshot.value);
      final list = <ChatMessage>[];
      int giftsByMe = 0;

      for (final entry in raw.entries) {
        final id = entry.key;
        final m = _asMap(entry.value);
        final senderUid = (m['senderUid'] as String?) ?? (m['senderId'] as String?) ?? '';
        final senderName = (m['senderName'] as String?) ?? '';
        final rawText = (m['text'] as String?) ?? (m['message'] as String?) ?? '';
        final decText = await CryptoUtils.decrypt(rawText, roomId);
        if (seq != _msgSyncSeq) return; // Discard stale event

        final img = (m['imageBase64'] as String?) ?? (m['image'] as String?) ?? (m['photo'] as String?) ?? '';
        final audioB64 = (m['audioBase64'] as String?) ?? '';
        final audioDur = (m['audioDurationSec'] as num?)?.toInt() ?? 0;
        final type = (m['type'] as String?) ?? 'text';
        final ts = (m['timestamp'] as num?)?.toInt() ?? 0;
        final rawSeen = m['seen'] == true;
        final effectiveSeen = rawSeen ||
            _locallySeenIds.contains(id) ||
            (senderUid != myUid && ts > 0 && ts <= _lastChatReadTs);

        final replySender = (m['replyToSender'] as String?) ?? '';
        final rawReply = (m['replyToText'] as String?) ?? '';
        final replyText = await CryptoUtils.decrypt(rawReply, roomId);
        if (seq != _msgSyncSeq) return;

        final reaction = (m['reaction'] as String?) ?? '';
        if (senderUid == myUid && type == 'gift') giftsByMe++;

        list.add(ChatMessage(
          id: id,
          senderUid: senderUid,
          senderName: senderName,
          text: decText,
          imageBase64: img,
          audioBase64: audioB64,
          audioDurationSec: audioDur,
          type: type,
          timestamp: ts,
          seen: effectiveSeen,
          replyToSender: replySender,
          replyToText: replyText,
          reaction: reaction,
        ));
      }

      if (seq != _msgSyncSeq) return;
      list.sort((a, b) => a.timestamp.compareTo(b.timestamp));
      allMessages = list;
      myGiftsSentCount = giftsByMe;

      if (currentTab == 1) {
        unreadCount = 0;
        _markPartnerMessagesSeen();
      } else {
        _recomputeUnreadLocally();
      }
      notifyListeners();
    });
  }

  void _recomputeUnreadLocally() {
    if (currentTab == 1 || myUid.isEmpty) {
      unreadCount = 0;
      return;
    }
    int count = 0;
    for (final m in allMessages) {
      final isPartnerMsg = m.senderUid.isNotEmpty && m.senderUid != myUid;
      if (!isPartnerMsg) continue;
      if (m.seen || _locallySeenIds.contains(m.id)) continue;
      if (m.timestamp > 0 && m.timestamp <= _lastChatReadTs) continue;
      count++;
    }
    unreadCount = count;
  }

  void loadOlderMessages() {
    if (currentRoomId.isEmpty) return;
    chatPageLimit += 100;
    onToast?.call('আরও পুরনো মেসেজ লোড হচ্ছে...');
    _attachMessagesListener(currentRoomId);
  }

  void _detachRoomListeners() {
    _membersSub?.cancel();
    _annivSub?.cancel();
    _typingSub?.cancel();
    _missStatsSub?.cancel();
    _dailyMissSub?.cancel();
    _messagesSub?.cancel();
    _themePrefSub?.cancel();
    _giftsSub?.cancel();
    _membersSub = _annivSub = _typingSub = _missStatsSub = _dailyMissSub = _messagesSub = _themePrefSub = _giftsSub = null;
  }

  void selectTab(int idx) {
    currentTab = idx;
    if (idx == 1) {
      unreadCount = 0;
      _markPartnerMessagesSeen();
    } else {
      setTyping(false);
    }
    notifyListeners();
  }

  Future<bool> tapMissYou() async {
    if (currentRoomId.isEmpty) return false;
    final used = myClicksThisHour;
    if (used >= AppConfig.maxClicksPerHour) {
      _haptic(strong: false);
      onToast?.call('এই ঘন্টার ১০/১০ শেষ! ${clock.hourFormattedMMSS} পর আবার পাঠাতে পারবেন');
      return false;
    }

    final now = BanglaUtils.nowServerMillis();
    final today = clock.todayKey;
    final hour = clock.hourKey;
    final newCount = used + 1;

    _haptic(strong: true);
    if (newCount == AppConfig.maxClicksPerHour) onTriggerConfetti?.call();

    final localKey = '${currentRoomId}_${myUid}_${today}_$hour';
    localHourlyCache[localKey] = newCount;
    totalMissCount += 1;

    final existing = dailyStatsMap[today];
    final updatedHours = Map<String, int>.from(existing?.myHourlyCounts ?? {});
    updatedHours[hour] = newCount;
    dailyStatsMap[today] = DailyStat(
      dateKey: today,
      myCount: (existing?.myCount ?? 0) + 1,
      partnerCount: existing?.partnerCount ?? 0,
      myHourlyCounts: updatedHours,
      partnerHourlyCounts: existing?.partnerHourlyCounts ?? {},
    );
    lastMissStatus = 'সর্বশেষ তুমি মিস করেছো • ${BanglaUtils.formatTimeBangla(now)}';
    _persistSessionCache();
    notifyListeners();

    _db.child('rooms/$currentRoomId').update({
      'missStats/totalCount': ServerValue.increment(1),
      'missStats/latest/byUid': myUid,
      'missStats/latest/byName': myName,
      'missStats/latest/timestamp': now,
      'dailyMiss/$today/$myUid': ServerValue.increment(1),
      'dailyMiss/$today/hours/$hour/$myUid': ServerValue.increment(1),
      'dailyMiss/$today/lastUpdated': now,
    }).catchError((_) {});

    _scheduleSmartMissPush();
    _refreshHomeWidget();
    return true;
  }

  void _scheduleSmartMissPush() {
    if (partnerUid.isEmpty) return;
    _pendingMissBatch += 1;
    _smartPushTimer?.cancel();
    _smartPushTimer = Timer(const Duration(milliseconds: 1400), () async {
      final batch = _pendingMissBatch;
      _pendingMissBatch = 0;
      if (batch <= 0 || partnerUid.isEmpty) return;
      final body = batch > 1
          ? '$myName তোমাকে ${BanglaUtils.toBangla(batch)} বার মিস করেছে ❤️'
          : '$myName এখন তোমাকে খুব মিস করছে ❤️';
      await PushService.sendPush(
        targetUid: partnerUid,
        title: '$myName ❤️',
        body: body,
        roomId: currentRoomId,
        type: 'miss',
        targetSubId: partnerOneSignalSubId,
        senderPhotoUrl: _myNotificationPhotoUrl(),
        accentHex: palette.primaryHex,
      );
    });
  }

  Future<void> connectByRoomCode(String rawCode, {bool createNew = false}) async {
    final code = createNew ? _generateRoomCode() : rawCode.trim().toUpperCase();
    if (code.length != 6) {
      onToast?.call('সঠিক ৬ অক্ষরের রুম কোড লিখুন');
      return;
    }

    String targetRoomId = code;
    if (!createNew) {
      try {
        final snap = await _db.child('roomCodes/$code').get().timeout(const Duration(seconds: 6));
        final mapped = (snap.value as String?)?.trim() ?? '';
        if (mapped.isNotEmpty) targetRoomId = mapped;
      } catch (_) {}
    }

    final now = BanglaUtils.nowServerMillis();
    final updates = <String, dynamic>{
      'users/$myUid/roomId': targetRoomId,
      'rooms/$targetRoomId/code': code,
      'roomCodes/$code': targetRoomId,
      'rooms/$targetRoomId/members/$myUid/name': myName,
      'rooms/$targetRoomId/members/$myUid/online': true,
      'rooms/$targetRoomId/members/$myUid/lastSeen': now,
    };
    if (myPhotoBase64.isNotEmpty) updates['rooms/$targetRoomId/members/$myUid/photoBase64'] = myPhotoBase64;
    if (myPhotoUrl.isNotEmpty) updates['rooms/$targetRoomId/members/$myUid/photoUrl'] = myPhotoUrl;

    unawaited(_db.update(updates).catchError((_) {}));
    currentRoomCode = code;
    _attachRoomListeners(targetRoomId);
    _persistSessionCache();
    onToast?.call('কাপল রুম সংযুক্ত হয়েছে: $code');
    notifyListeners();
  }

  Future<void> setMood(String mood) async {
    myMood = mood;
    _persistSessionCache();
    notifyListeners();
    if (currentRoomId.isNotEmpty) {
      _db.child('rooms/$currentRoomId/members/$myUid/mood').set(mood).catchError((_) {});
    }
    _haptic(strong: false);
  }

  Future<void> setAnniversaryDate(DateTime date) async {
    if (currentRoomId.isEmpty) return;
    final key = BanglaUtils.dateKeyFromDate(date);
    anniversaryDateKey = key;
    _persistSessionCache();
    _db.child('rooms/$currentRoomId/anniversaryDate').set(key).catchError((_) {});
    onToast?.call('বিশেষ দিন সেভ হয়েছে: ${BanglaUtils.formatDateKeyBangla(key)}');
    notifyListeners();
  }

  Future<void> dismissYesterdayBanner() async {
    yesterdayBannerDismissed = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('dismissed_winner_date', clock.yesterdayKey);
    notifyListeners();
  }

  void setTyping(bool isTyping) {
    if (currentRoomId.isEmpty || myUid.isEmpty) return;
    _db.child('rooms/$currentRoomId/typing/$myUid').set(isTyping).catchError((_) {});
    _typingTimeoutTimer?.cancel();
    if (isTyping) {
      _typingTimeoutTimer = Timer(const Duration(seconds: 3), () {
        _db.child('rooms/$currentRoomId/typing/$myUid').set(false).catchError((_) {});
      });
    }
  }

  void setChatSearchQuery(String q) {
    chatSearchQuery = q;
    notifyListeners();
  }

  void setReplyingTo(ChatMessage? msg) {
    replyingTo = msg;
    notifyListeners();
  }

  Future<void> sendChatMessage({String text = '', String imageBase64 = '', String type = 'text'}) async {
    if (currentRoomId.isEmpty) return;
    final msgRef = _db.child('rooms/$currentRoomId/messages').push();
    final msgId = msgRef.key;
    if (msgId == null) return;

    final now = BanglaUtils.nowServerMillis();
    final encText = text.trim().isNotEmpty ? await CryptoUtils.encrypt(text.trim(), currentRoomId) : '';

    final payload = <String, dynamic>{
      'id': msgId,
      'senderUid': myUid,
      'senderName': myName,
      'text': encText,
      'imageBase64': imageBase64,
      'type': type,
      'timestamp': now,
      'seen': false,
      'encrypted': true,
    };

    if (replyingTo != null) {
      final rep = replyingTo!;
      payload['replyToSender'] = rep.senderUid == myUid ? myName : partnerName;
      payload['replyToText'] = await CryptoUtils.encrypt(rep.text.isNotEmpty ? rep.text : 'ছবি', currentRoomId);
      replyingTo = null;
    }

    unawaited(msgRef.set(payload).catchError((_) {}));
    setTyping(false);
    _haptic(strong: false);
    notifyListeners();

    String? bigPicUrl;
    if (imageBase64.isNotEmpty) {
      final mediaId = '${myUid}_${now}_${Random().nextInt(9999)}';
      unawaited(_db.child('notifMedia/$mediaId').set({'data': imageBase64, 'createdAt': now}).catchError((_) {}));
      bigPicUrl = AppConfig.mediaUrlFor(mediaId);
    }

    if (partnerUid.isNotEmpty) {
      final preview = text.trim().isNotEmpty ? text.trim() : (type == 'image' ? 'একটি ছবি পাঠিয়েছে' : 'নতুন মেসেজ');
      unawaited(PushService.sendPush(
        targetUid: partnerUid,
        title: '$myName 💌',
        body: preview,
        roomId: currentRoomId,
        type: type,
        targetSubId: partnerOneSignalSubId,
        senderPhotoUrl: _myNotificationPhotoUrl(),
        bigPictureUrl: bigPicUrl,
        accentHex: palette.primaryHex,
      ));
    }
  }

  Future<void> sendVoiceMessage(String audioBase64, int durationSec) async {
    if (currentRoomId.isEmpty) return;
    final msgRef = _db.child('rooms/$currentRoomId/messages').push();
    final msgId = msgRef.key;
    if (msgId == null) return;

    final now = BanglaUtils.nowServerMillis();
    final durLabel = BanglaUtils.formatDurationBangla(durationSec);
    final encText = await CryptoUtils.encrypt('ভয়েস মেসেজ ($durLabel)', currentRoomId);

    unawaited(msgRef.set({
      'id': msgId,
      'senderUid': myUid,
      'senderName': myName,
      'text': encText,
      'imageBase64': '',
      'audioBase64': audioBase64,
      'audioDurationSec': durationSec,
      'type': 'voice',
      'timestamp': now,
      'seen': false,
      'encrypted': true,
    }).catchError((_) {}));
    _haptic(strong: false);

    if (partnerUid.isNotEmpty) {
      unawaited(PushService.sendPush(
        targetUid: partnerUid,
        title: '$myName 🎤',
        body: 'একটি ভয়েস মেসেজ পাঠিয়েছে ($durLabel)',
        roomId: currentRoomId,
        type: 'voice',
        targetSubId: partnerOneSignalSubId,
        senderPhotoUrl: _myNotificationPhotoUrl(),
        accentHex: palette.primaryHex,
      ));
    }
  }

  Future<void> reactToMessage(ChatMessage msg, String emoji) async {
    if (currentRoomId.isEmpty) return;
    final next = msg.reaction == emoji ? '' : emoji;
    unawaited(_db.child('rooms/$currentRoomId/messages/${msg.id}/reaction').set(next).catchError((_) {}));
  }

  Future<void> deleteMessage(ChatMessage msg) async {
    if (currentRoomId.isEmpty) return;
    unawaited(_db.child('rooms/$currentRoomId/messages/${msg.id}').remove().catchError((_) {}));
  }

  Future<void> sendVirtualGift(VirtualGiftItem gift) async {
    if (currentRoomId.isEmpty) return;
    final now = BanglaUtils.nowServerMillis();
    final giftRecordId = 'gift_${now}_${1000 + Random().nextInt(9000)}';

    unawaited(_db.child('rooms/$currentRoomId/gifts/$giftRecordId').set({
      'id': giftRecordId,
      'senderUid': myUid,
      'receiverUid': partnerUid,
      'senderName': myName,
      'giftId': gift.id,
      'emoji': gift.emoji,
      'title': gift.title,
      'timestamp': now,
      'status': 'unread',
    }).catchError((_) {}));

    await sendChatMessage(text: gift.message, type: 'gift');

    if (partnerUid.isNotEmpty) {
      unawaited(PushService.sendPush(
        targetUid: partnerUid,
        title: '$myName একটি গিফট পাঠিয়েছে 🎁',
        body: '${gift.emoji} ${gift.title} — ট্যাপ করে খুলুন!',
        roomId: currentRoomId,
        type: 'gift_received',
        targetSubId: partnerOneSignalSubId,
        senderPhotoUrl: _myNotificationPhotoUrl(),
        accentHex: palette.primaryHex,
        extraData: {
          'gift_id': giftRecordId,
          'gift_type': gift.id,
          'gift_title': gift.title,
          'sender_name': myName,
        },
      ));
    }
    onToast?.call('${gift.title} পাঠানো হয়েছে!');
  }

  Future<void> claimActiveGift() async {
    final ev = activeGiftCelebration;
    if (ev == null) return;
    _processedGiftIds.add(ev.recordId);
    if (currentRoomId.isNotEmpty) {
      unawaited(_db.child('rooms/$currentRoomId/gifts/${ev.recordId}/status').set('read').catchError((_) {}));
    }
    activeGiftCelebration = _giftQueue.isNotEmpty ? _giftQueue.removeAt(0) : null;
    notifyListeners();
  }

  /// Bulletproof mark-seen: updates local memory, SharedPreferences lastReadTs, and Firebase RTDB simultaneously!
  void _markPartnerMessagesSeen() {
    if (currentRoomId.isEmpty || myUid.isEmpty) return;
    final updates = <String, dynamic>{};
    int maxTs = _lastChatReadTs;
    bool mutatedLocal = false;

    for (int i = 0; i < allMessages.length; i++) {
      final m = allMessages[i];
      if (m.timestamp > maxTs) maxTs = m.timestamp;
      if (m.senderUid.isNotEmpty && m.senderUid != myUid) {
        _locallySeenIds.add(m.id);
        if (!m.seen) {
          updates['rooms/$currentRoomId/messages/${m.id}/seen'] = true;
          allMessages[i] = ChatMessage(
            id: m.id,
            senderUid: m.senderUid,
            senderName: m.senderName,
            text: m.text,
            imageBase64: m.imageBase64,
            audioBase64: m.audioBase64,
            audioDurationSec: m.audioDurationSec,
            type: m.type,
            timestamp: m.timestamp,
            seen: true,
            replyToSender: m.replyToSender,
            replyToText: m.replyToText,
            reaction: m.reaction,
          );
          mutatedLocal = true;
        }
      }
    }

    final now = BanglaUtils.nowServerMillis();
    if (now > maxTs) maxTs = now;
    if (maxTs > _lastChatReadTs) {
      _lastChatReadTs = maxTs;
      updates['rooms/$currentRoomId/lastRead/$myUid'] = maxTs;
      unawaited(SharedPreferences.getInstance().then((p) => p.setInt('last_chat_read_ts', maxTs)));
    }

    unreadCount = 0;
    if (updates.isNotEmpty) {
      unawaited(_db.update(updates).catchError((_) {}));
    }
    if (mutatedLocal) {
      notifyListeners();
    }
  }

  Future<void> updateDisplayName(String newName) async {
    final clean = newName.trim();
    if (clean.isEmpty) return;
    myName = clean;
    final updates = <String, dynamic>{'users/$myUid/name': clean};
    if (currentRoomId.isNotEmpty) updates['rooms/$currentRoomId/members/$myUid/name'] = clean;
    unawaited(_db.update(updates).catchError((_) {}));
    _persistSessionCache();
    _saveNativeReplyContext();
    onToast?.call('নাম আপডেট হয়েছে');
    notifyListeners();
  }

  Future<void> updateProfilePhoto(String base64) async {
    if (base64.isEmpty || myUid.isEmpty) return;
    final now = BanglaUtils.nowServerMillis();
    final workerUrl = AppConfig.avatarUrlFor(myUid, now);

    myPhotoBase64 = base64;
    myPhotoUrl = workerUrl;
    myPhotoUpdatedAt = now;
    notifyListeners();

    final updates = <String, dynamic>{
      'users/$myUid/photoBase64': base64,
      'users/$myUid/photoUrl': workerUrl,
      'users/$myUid/photoUpdatedAt': now,
      'avatars/$myUid/data': base64,
      'avatars/$myUid/updatedAt': now,
    };
    if (currentRoomId.isNotEmpty) {
      updates['rooms/$currentRoomId/members/$myUid/photoBase64'] = base64;
      updates['rooms/$currentRoomId/members/$myUid/photoUrl'] = workerUrl;
      updates['rooms/$currentRoomId/members/$myUid/photoUpdatedAt'] = now;
    }
    unawaited(_db.update(updates).catchError((_) {}));
    _saveNativeReplyContext();
    onToast?.call('প্রোফাইল ছবি সেভ হয়েছে');
  }

  Future<void> setThemeId(int id) async {
    themeId = id.clamp(0, ThemeEngine.themes.length - 1);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('v41_theme_id', themeId);
    _syncThemeToPartner();
    _saveNativeReplyContext();
    _haptic(strong: false);
    notifyListeners();
  }

  Future<void> setChatWallpaperId(int id) async {
    chatWallpaperId = id.clamp(0, 7);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('chat_wallpaper_id', chatWallpaperId);
    _haptic(strong: false);
    notifyListeners();
  }

  Future<void> setShowQuickMessages(bool visible) async {
    showQuickMessages = visible;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('show_quick_messages', visible);
    notifyListeners();
  }

  Future<void> setThemeSyncEnabled(bool enabled) async {
    themeSyncEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('theme_sync', enabled);
    notifyListeners();
  }

  Future<void> setBiometricLockEnabled(bool enabled) async {
    biometricLockEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('biometric_lock', enabled);
    if (!enabled) isLocked = false;
    notifyListeners();
  }

  Future<void> setScreenshotBlockEnabled(bool enabled) async {
    screenshotBlockEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('screenshot_block', enabled);
    await NativeBridge.setScreenshotBlock(enabled);
    notifyListeners();
  }

  Future<void> setNotifPhotoEnabled(bool enabled) async {
    notifPhotoEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notif_photo', enabled);
    notifyListeners();
  }

  Future<void> setVibrationEnabled(bool enabled) async {
    vibrationEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('vibration_enabled', enabled);
    notifyListeners();
  }

  void testVibration() => _haptic(strong: true, force: true);

  Future<String> runPushDiagnostic() async {
    final mySub = OneSignal.User.pushSubscription.id ?? '';
    final optedIn = OneSignal.User.pushSubscription.optedIn ?? false;
    final buf = StringBuffer()
      ..writeln('ইন্টারনেট অবস্থা: ${isConnected ? "সক্রিয়" : "অফলাইন"}')
      ..writeln('নোটিফিকেশন আইডি: ${mySub.isEmpty ? "নেই" : mySub.substring(0, mySub.length > 14 ? 14 : mySub.length)}...')
      ..writeln('পুশ অনুমোদন: ${optedIn ? "চালু আছে" : "বন্ধ আছে"}')
      ..writeln('পার্টনার সংযোগ: ${partnerUid.isNotEmpty ? partnerName : "নেই"}');

    if (partnerUid.isNotEmpty) {
      final res = await PushService.sendPush(
        targetUid: partnerUid,
        title: 'মিস ইউ টেস্ট নোটিফিকেশন',
        body: '$myName থেকে টেস্ট পুশ পাঠানো হয়েছে',
        roomId: currentRoomId,
        type: 'text',
        targetSubId: partnerOneSignalSubId,
        senderPhotoUrl: _myNotificationPhotoUrl(),
        accentHex: palette.primaryHex,
      );
      buf.writeln('ফলাফল: ${res.success ? "সফল (${res.statusCode})" : "ব্যর্থ — ${res.detail}"}');
    }
    return buf.toString();
  }

  void suppressNextLockOnce() {
    _suppressNextLock = true;
  }

  void handleLifecycleChanged(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      if (!_suppressNextLock) _lastBackgroundedMs = DateTime.now().millisecondsSinceEpoch;
      setPresence(false);
      setTyping(false);
      NativeBridge.cancelVoiceRecord();
      NativeBridge.stopPlayVoice();
    } else if (state == AppLifecycleState.resumed) {
      setPresence(true);
      refreshDownloadStatus();
      if (currentTab == 1) {
        _markPartnerMessagesSeen();
      }
      if (_suppressNextLock) {
        _suppressNextLock = false;
      } else if (biometricLockEnabled &&
          isLoggedIn &&
          _lastBackgroundedMs > 0 &&
          DateTime.now().millisecondsSinceEpoch - _lastBackgroundedMs > 2000) {
        isLocked = true;
        notifyListeners();
      }
    }
  }

  Future<bool> authenticateToUnlock() async {
    try {
      final supported = await _localAuth.isDeviceSupported();
      if (!supported) {
        isLocked = false;
        notifyListeners();
        return true;
      }
      final ok = await _localAuth.authenticate(
        localizedReason: 'অ্যাপ আনলক করতে ফিঙ্গারপ্রিন্ট, ফেস লক বা পিন দিন',
        options: const AuthenticationOptions(stickyAuth: true, biometricOnly: false),
      );
      if (ok) {
        isLocked = false;
        notifyListeners();
      }
      return ok;
    } catch (_) {
      isLocked = false;
      notifyListeners();
      return true;
    }
  }

  void _startUpdateWatcher() {
    _updatePollTimer?.cancel();
    unawaited(checkForUpdate(manual: false));
    _updatePollTimer = Timer.periodic(const Duration(seconds: 45), (_) => checkForUpdate(manual: false));
  }

  Future<void> checkForUpdate({required bool manual}) async {
    if (isCheckingUpdate) return;
    isCheckingUpdate = true;
    if (manual) notifyListeners();

    await refreshDownloadStatus();
    final res = await UpdateService.checkGitHubRelease(forceFresh: manual);
    isCheckingUpdate = false;

    if (res.updateInfo != null) {
      availableUpdate = res.updateInfo;
      if (manual || _dismissedUpdateVersion != res.updateInfo!.versionName) {
        updateDialogVisible = true;
      }
    } else if (manual) {
      onToast?.call(res.errorMessage ?? 'আপনি সর্বশেষ ভার্সন (${BanglaUtils.toBangla(appVersionName)}) ব্যবহার করছেন');
    }
    notifyListeners();
  }

  void dismissUpdateDialog() {
    if (availableUpdate?.forceUpdate == true) return;
    _dismissedUpdateVersion = availableUpdate?.versionName;
    updateDialogVisible = false;
    notifyListeners();
  }

  Future<void> startBackgroundUpdateDownload() async {
    final upd = availableUpdate;
    if (upd == null) return;
    final res = await NativeBridge.startBackgroundDownload(url: upd.apkUrl, version: upd.versionName);
    if (res['started'] == true) {
      onToast?.call('ব্যাকগ্রাউন্ডে ডাউনলোড শুরু হয়েছে — অ্যাপ বন্ধ করলেও ডাউনলোড চলবে!');
      _startDownloadProgressPolling();
      await refreshDownloadStatus();
    } else {
      onToast?.call((res['error'] as String?) ?? 'ডাউনলোড শুরু করা যায়নি');
    }
  }

  void _startDownloadProgressPolling() {
    _downloadPollTimer?.cancel();
    _downloadPollTimer = Timer.periodic(const Duration(milliseconds: 900), (_) async {
      await refreshDownloadStatus();
      if (!downloadStatus.isRunning) _downloadPollTimer?.cancel();
    });
  }

  Future<void> refreshDownloadStatus() async {
    downloadStatus = await NativeBridge.getDownloadStatus();
    if (downloadStatus.isRunning && (_downloadPollTimer == null || !_downloadPollTimer!.isActive)) {
      _startDownloadProgressPolling();
    }
    notifyListeners();
  }

  Future<void> installDownloadedUpdate() async {
    final canInstall = await NativeBridge.canInstallPackages();
    if (!canInstall) {
      onToast?.call('অনুগ্রহ করে ইনস্টল অনুমতি চালু করে ব্যাক আসুন');
      await NativeBridge.openInstallPermissionSettings();
      return;
    }
    final ok = await NativeBridge.installDownloadedApk(filePath: downloadStatus.filePath);
    if (!ok) onToast?.call('ইনস্টলার খোলা যায়নি, আবার ডাউনলোড চেষ্টা করুন');
  }

  ({int currentStreak, int bestStreak, int totalWins, int allTimeTotal, int allTimeMy, int allTimePartner, DailyStat? bestDay, double dailyAvg, int activeDays})
      computeAllTimeMetrics() {
    int totalWins = 0;
    int allTimeMy = 0;
    int allTimePartner = 0;
    int activeDays = 0;
    DailyStat? bestDay;

    final sortedKeys = dailyStatsMap.keys.toList()..sort();
    for (final k in sortedKeys) {
      final st = dailyStatsMap[k]!;
      allTimeMy += st.myCount;
      allTimePartner += st.partnerCount;
      if (st.total > 0) {
        activeDays++;
        if (bestDay == null || st.total > bestDay.total) bestDay = st;
        if (BanglaUtils.isCompleted24hDay(k) && st.winner == DayWinner.me) totalWins++;
      }
    }

    int bestStreak = 0;
    int run = 0;
    DateTime? prevDate;
    for (final k in sortedKeys) {
      final st = dailyStatsMap[k]!;
      if (st.total == 0) continue;
      final parts = k.split('-');
      if (parts.length != 3) continue;
      final dt = DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
      if (prevDate != null && dt.difference(prevDate).inDays == 1) {
        run++;
      } else {
        run = 1;
      }
      if (run > bestStreak) bestStreak = run;
      prevDate = dt;
    }

    int curStreak = 0;
    DateTime cursor = BanglaUtils.nowServerDate();
    cursor = DateTime(cursor.year, cursor.month, cursor.day);
    if ((dailyStatsMap[BanglaUtils.dateKeyFromDate(cursor)]?.total ?? 0) == 0) {
      cursor = cursor.subtract(const Duration(days: 1));
    }
    while ((dailyStatsMap[BanglaUtils.dateKeyFromDate(cursor)]?.total ?? 0) > 0) {
      curStreak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }

    final allTotal = allTimeMy + allTimePartner;
    final avg = activeDays > 0 ? allTotal / activeDays : 0.0;
    return (
      currentStreak: curStreak,
      bestStreak: bestStreak,
      totalWins: totalWins,
      allTimeTotal: allTotal,
      allTimeMy: allTimeMy,
      allTimePartner: allTimePartner,
      bestDay: bestDay,
      dailyAvg: avg,
      activeDays: activeDays,
    );
  }

  List<AchievementBadge> computeBadges() {
    final m = computeAllTimeMetrics();
    return [
      AchievementBadge(id: 'streak_7', icon: '🔥', title: '৭ দিন স্ট্রিক', requirement: 'টানা ৭ দিন একসাথে সক্রিয়', unlocked: m.bestStreak >= 7),
      AchievementBadge(id: 'streak_30', icon: '👑', title: '৩০ দিন কিংবদন্তি', requirement: 'টানা ৩০ দিন একসাথে সক্রিয়', unlocked: m.bestStreak >= 30),
      AchievementBadge(id: 'wins_7', icon: '🏆', title: '৭ দিন বিজয়ী', requirement: '২৪ ঘন্টার যুদ্ধে ৭ বার জয়', unlocked: m.totalWins >= 7),
      AchievementBadge(id: 'wins_30', icon: '💎', title: '৩০ দিন চ্যাম্পিয়ন', requirement: '২৪ ঘন্টার যুদ্ধে ৩০ বার জয়', unlocked: m.totalWins >= 30),
      AchievementBadge(id: 'miss_100', icon: '💘', title: 'শতক ভালোবাসা', requirement: 'মোট ১০০+ বার মিস ইউ', unlocked: m.allTimeTotal >= 100),
      AchievementBadge(id: 'gift_5', icon: '🎁', title: 'গিফট মাস্টার', requirement: '৫টি ভার্চুয়াল গিফট পাঠানো', unlocked: myGiftsSentCount >= 5),
    ];
  }

  void setPresence(bool online) {
    if (myUid.isEmpty) return;
    final now = BanglaUtils.nowServerMillis();
    _db.child('users/$myUid').update({'online': online, 'lastSeen': now}).catchError((_) {});
    if (online) {
      _db.child('users/$myUid/online').onDisconnect().set(false).catchError((_) {});
      _db.child('users/$myUid/lastSeen').onDisconnect().set(ServerValue.timestamp).catchError((_) {});
    }
    if (currentRoomId.isNotEmpty) {
      _db.child('rooms/$currentRoomId/members/$myUid').update({'online': online, 'lastSeen': now}).catchError((_) {});
      if (online) {
        _db.child('rooms/$currentRoomId/members/$myUid/online').onDisconnect().set(false).catchError((_) {});
        _db.child('rooms/$currentRoomId/members/$myUid/lastSeen').onDisconnect().set(ServerValue.timestamp).catchError((_) {});
      }
    }
  }

  Future<void> logout() async {
    setPresence(false);
    _detachRoomListeners();
    _userSub?.cancel();
    try {
      await OneSignal.logout().timeout(const Duration(seconds: 4));
    } catch (_) {}
    await _auth.signOut();
    await _clearSessionCache();
    _resetSessionState();
    notifyListeners();
  }

  Future<bool> deleteAccount() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    setPresence(false);
    final cleanup = <String, dynamic>{'users/$myUid': null, 'avatars/$myUid': null};
    if (currentRoomId.isNotEmpty) cleanup['rooms/$currentRoomId/members/$myUid'] = null;
    try {
      await _db.update(cleanup).timeout(const Duration(seconds: 8));
      await user.delete();
      _detachRoomListeners();
      _userSub?.cancel();
      try {
        await OneSignal.logout().timeout(const Duration(seconds: 4));
      } catch (_) {}
      await _clearSessionCache();
      _resetSessionState();
      notifyListeners();
      return true;
    } catch (_) {
      onToast?.call('নিরাপত্তার কারণে একবার লগআউট করে আবার লগইন করে ডিলিট চেষ্টা করুন');
      return false;
    }
  }

  void _resetSessionState() {
    myUid = '';
    currentRoomId = '';
    currentRoomCode = '';
    partnerUid = '';
    partnerName = 'পার্টনারের অপেক্ষায়...';
    partnerPhotoBase64 = '';
    allMessages = [];
    dailyStatsMap = {};
    unreadCount = 0;
    _lastChatReadTs = 0;
    _locallySeenIds.clear();
    isLocked = false;
  }

  void _persistSessionCache() {
    unawaited(SharedPreferences.getInstance().then((prefs) async {
      await prefs.setString('cached_my_name', myName);
      await prefs.setString('cached_my_email', myEmail);
      await prefs.setString('cached_room_id', currentRoomId);
      await prefs.setString('cached_room_code', currentRoomCode);
      await prefs.setString('cached_partner_uid', partnerUid);
      await prefs.setString('cached_partner_name', partnerName);
      await prefs.setString('cached_partner_mood', partnerMood);
      await prefs.setString('cached_my_mood', myMood);
      await prefs.setString('cached_anniversary', anniversaryDateKey);
      await prefs.setInt('cached_total_miss', totalMissCount);
      await prefs.setString('cached_last_miss', lastMissStatus);
      final t = todayStat;
      await prefs.setString('cached_today_key', clock.todayKey);
      await prefs.setInt('cached_today_my', t.myCount);
      await prefs.setInt('cached_today_partner', t.partnerCount);
    }).catchError((_) {}));
  }

  Future<void> _clearSessionCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final k in [
        'cached_my_name',
        'cached_my_email',
        'cached_room_id',
        'cached_room_code',
        'cached_partner_uid',
        'cached_partner_name',
        'cached_partner_mood',
        'cached_my_mood',
        'cached_anniversary',
        'cached_total_miss',
        'cached_last_miss',
        'cached_today_key',
        'cached_today_my',
        'cached_today_partner',
        'last_chat_read_ts',
      ]) {
        await prefs.remove(k);
      }
    } catch (_) {}
  }

  void _syncThemeToPartner() {
    if (currentRoomId.isEmpty || !themeSyncEnabled) return;
    final now = BanglaUtils.nowServerMillis();
    _lastAppliedRemoteThemeAt = now;
    _db.child('rooms/$currentRoomId/themePreference').set({
      'themeId': themeId,
      'v41': true,
      'updatedBy': myUid,
      'updatedAt': now,
    }).catchError((_) {});
  }

  String? _myNotificationPhotoUrl() {
    if (!notifPhotoEnabled) return null;
    if (myPhotoBase64.isNotEmpty) return AppConfig.avatarUrlFor(myUid, myPhotoUpdatedAt);
    return myPhotoUrl.startsWith('http') ? myPhotoUrl : null;
  }

  void _saveNativeReplyContext() {
    if (myUid.isEmpty) return;
    NativeBridge.saveNotifReplyContext(
      roomId: currentRoomId,
      myUid: myUid,
      myName: myName,
      partnerUid: partnerUid,
      partnerSubId: partnerOneSignalSubId,
      myPhotoUrl: _myNotificationPhotoUrl() ?? '',
      partnerPhotoBase64: partnerPhotoBase64,
      accentHex: palette.primaryHex,
    );
  }

  void _refreshHomeWidget() {
    final t = todayStat;
    final status = t.myCount > t.partnerCount
        ? 'আপনি এগিয়ে আছেন'
        : (t.partnerCount > t.myCount ? '$partnerName এগিয়ে' : 'আজকের স্কোর সমান');
    NativeBridge.updateHomeWidget(
      partnerName: partnerName,
      partnerMood: partnerMood,
      myToday: BanglaUtils.toBangla(t.myCount),
      partnerToday: BanglaUtils.toBangla(t.partnerCount),
      statusLine: status,
    );
  }

  void _haptic({required bool strong, bool force = false}) {
    if (!force && !vibrationEnabled) return;
    if (strong) {
      HapticFeedback.heavyImpact();
    } else {
      HapticFeedback.lightImpact();
    }
  }

  String _generateRoomCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rnd = Random.secure();
    return List.generate(6, (_) => chars[rnd.nextInt(chars.length)]).join();
  }

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map) return value.map((k, v) => MapEntry(k.toString(), v));
    return {};
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _updatePollTimer?.cancel();
    _downloadPollTimer?.cancel();
    _typingTimeoutTimer?.cancel();
    _smartPushTimer?.cancel();
    _connectedSub?.cancel();
    _serverOffsetSub?.cancel();
    _userSub?.cancel();
    _detachRoomListeners();
    super.dispose();
  }
}
