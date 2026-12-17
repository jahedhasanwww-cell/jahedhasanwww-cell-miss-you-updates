import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import '../core/bangla_utils.dart';
import '../core/native_bridge.dart';
import '../core/theme_engine.dart';
import '../models/app_models.dart';
import '../state/miss_you_controller.dart';
import '../widgets/shared_widgets.dart';

class _ChatWallpaperSpec {
  final int id;
  final String name;
  final String tag;
  final List<Color> gradient;
  final Color patternColor;
  final String patternType; // aurora, stars, hearts, waves, bokeh, rings, petals, minimal
  final bool isLightSurface;

  const _ChatWallpaperSpec({
    required this.id,
    required this.name,
    required this.tag,
    required this.gradient,
    required this.patternColor,
    required this.patternType,
    this.isLightSurface = false,
  });
}

class ChatTab extends StatefulWidget {
  final MissYouController controller;
  const ChatTab({super.key, required this.controller});

  @override
  State<ChatTab> createState() => _ChatTabState();
}

class _ChatTabState extends State<ChatTab> {
  final _msgCtrl = TextEditingController();
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _picker = ImagePicker();

  bool _searchOpen = false;
  bool _emojiOpen = false;
  int _emojiCat = 0;
  String? _draftPhotoB64;

  bool _recordingVoice = false;
  int _recordSec = 0;
  Timer? _recordTimer;
  int _lastMsgCount = 0;

  static const _quickMsgs = [
    '❤️ ভালোবাসি',
    '🥺 খুব মিস করছি',
    '🍽️ খেয়েছো?',
    '📞 কল দাও',
    '🫂 কেমন আছো?',
    '🌙 শুভ রাত্রি',
  ];

  static const _emojiCats = [
    ('ভালোবাসা', ['❤️', '🥰', '😘', '😍', '💕', '💖', '🌹', '🫶', '💍', '💌', '🫂', '❤️‍🔥']),
    ('হাসি', ['😂', '🤣', '😊', '😁', '😜', '🤭', '😎', '🥳', '🤩', '🙌', '👏', '🔥']),
    ('আদর', ['🥺', '🥹', '🤗', '🙈', '🌸', '✨', '🌙', '☕', '🍫', '🧸', '💐', '🦋']),
    ('স্টিকার', ['❤️', '🌹', '🧸', '💍', '🎂', '🍫', '💋', '🔥', '👑', '🎉', '🥺', '🥰']),
  ];

  List<_ChatWallpaperSpec> _wallpapers(MissYouPalette p) => [
        _ChatWallpaperSpec(
          id: 0,
          name: 'থিম অরোরা',
          tag: 'ডিফল্ট',
          gradient: [p.bgTop, p.bgMid, p.bgBottom],
          patternColor: p.primary,
          patternType: 'aurora',
          isLightSurface: p.isLight,
        ),
        const _ChatWallpaperSpec(
          id: 1,
          name: 'স্টারলাইট নেভি',
          tag: 'রাতের তারা',
          gradient: [Color(0xFF0E1838), Color(0xFF172554), Color(0xFF0F1B3D)],
          patternColor: Color(0xFF60A5FA),
          patternType: 'stars',
        ),
        const _ChatWallpaperSpec(
          id: 2,
          name: 'রোজ ভেলভেট',
          tag: 'রোমান্টিক',
          gradient: [Color(0xFF331424), Color(0xFF471B30), Color(0xFF26111C)],
          patternColor: Color(0xFFF472B6),
          patternType: 'hearts',
        ),
        const _ChatWallpaperSpec(
          id: 3,
          name: 'কসমিক বেগুনি',
          tag: 'নেবুলা',
          gradient: [Color(0xFF1E1142), Color(0xFF321963), Color(0xFF181038)],
          patternColor: Color(0xFFC084FC),
          patternType: 'bokeh',
        ),
        const _ChatWallpaperSpec(
          id: 4,
          name: 'এমেরাল্ড মিস্ট',
          tag: 'শান্ত সবুজ',
          gradient: [Color(0xFF0B2724), Color(0xFF123B35), Color(0xFF09201E)],
          patternColor: Color(0xFF34D399),
          patternType: 'waves',
        ),
        const _ChatWallpaperSpec(
          id: 5,
          name: 'গোল্ডেন সানসেট',
          tag: 'সোনালি আভা',
          gradient: [Color(0xFF331D14), Color(0xFF47281B), Color(0xFF241510)],
          patternColor: Color(0xFFFBBF24),
          patternType: 'rings',
        ),
        const _ChatWallpaperSpec(
          id: 6,
          name: 'পার্ল ব্লসম',
          tag: 'হালকা গোলাপি',
          gradient: [Color(0xFFFFF0F6), Color(0xFFF6E7FA), Color(0xFFFDEBF3)],
          patternColor: Color(0xFFDB2777),
          patternType: 'petals',
          isLightSurface: true,
        ),
        const _ChatWallpaperSpec(
          id: 7,
          name: 'মিডনাইট লাভ',
          tag: 'হার্ট প্যাটার্ন',
          gradient: [Color(0xFF181533), Color(0xFF2A1942), Color(0xFF1B1430)],
          patternColor: Color(0xFFFB7185),
          patternType: 'hearts',
        ),
      ];

  @override
  void dispose() {
    _recordTimer?.cancel();
    _msgCtrl.dispose();
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final ctrl = widget.controller;
    if (ctrl.currentRoomId.isEmpty) {
      await showPairRoomModal(context, ctrl);
      return;
    }
    ctrl.suppressNextLockOnce();
    try {
      final picked = await _picker.pickImage(source: source, maxWidth: 900, maxHeight: 900, imageQuality: 74);
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      setState(() => _draftPhotoB64 = base64Encode(bytes));
    } catch (_) {
      ctrl.onToast?.call('ছবি সিলেক্ট করা যায়নি');
    }
  }

  Future<void> _sendCurrent() async {
    final ctrl = widget.controller;
    if (ctrl.currentRoomId.isEmpty) {
      await showPairRoomModal(context, ctrl);
      return;
    }
    final text = _msgCtrl.text.trim();
    final photo = _draftPhotoB64;
    if (text.isEmpty && (photo == null || photo.isEmpty)) return;

    _msgCtrl.clear();
    setState(() => _draftPhotoB64 = null);

    if (photo != null && photo.isNotEmpty) {
      await ctrl.sendChatMessage(text: text, imageBase64: photo, type: 'image');
    } else {
      await ctrl.sendChatMessage(text: text, type: 'text');
    }
    _scrollToBottom();
  }

  Future<void> _toggleVoiceRecording() async {
    final ctrl = widget.controller;
    if (ctrl.currentRoomId.isEmpty) {
      await showPairRoomModal(context, ctrl);
      return;
    }
    if (_recordingVoice) {
      await _finishVoiceRecording();
      return;
    }

    ctrl.suppressNextLockOnce();
    final perm = await Permission.microphone.request();
    if (!perm.isGranted) {
      ctrl.onToast?.call('ভয়েস নোট পাঠাতে মাইক্রোফোন অনুমতি প্রয়োজন');
      return;
    }

    final started = await NativeBridge.startVoiceRecord();
    if (!started) {
      ctrl.onToast?.call('ভয়েস রেকর্ড শুরু করা যায়নি');
      return;
    }

    setState(() {
      _recordingVoice = true;
      _recordSec = 0;
    });
    _recordTimer?.cancel();
    _recordTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || !_recordingVoice) {
        t.cancel();
        return;
      }
      setState(() => _recordSec += 1);
      if (_recordSec >= 30) _finishVoiceRecording();
    });
  }

  Future<void> _cancelVoiceRecording() async {
    _recordTimer?.cancel();
    await NativeBridge.cancelVoiceRecord();
    if (mounted) {
      setState(() {
        _recordingVoice = false;
        _recordSec = 0;
      });
    }
  }

  Future<void> _finishVoiceRecording() async {
    _recordTimer?.cancel();
    if (mounted) {
      setState(() {
        _recordingVoice = false;
        _recordSec = 0;
      });
    }
    final res = await NativeBridge.stopVoiceRecord();
    if (res == null) {
      widget.controller.onToast?.call('ভয়েস মেসেজটি খুব ছোট হয়েছে (অন্তত ১ সেকেন্ড বলুন)');
      return;
    }
    await widget.controller.sendVoiceMessage(res.audioBase64, res.durationSec);
    _scrollToBottom();
  }

  void _showWallpaperSheet() {
    final ctrl = widget.controller;
    final p = ctrl.palette;
    final list = _wallpapers(p);

    showModalBottomSheet(
      context: context,
      backgroundColor: p.card,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(color: p.border, borderRadius: BorderRadius.circular(99)),
                ),
              ),
              const SizedBox(height: 14),
              Text('চ্যাট ব্যাকগ্রাউন্ড (৮টি ডিজাইন)', style: TextStyle(color: p.textPrimary, fontSize: 17, fontWeight: FontWeight.w700)),
              const SizedBox(height: 3),
              Text('পছন্দের ব্যাকগ্রাউন্ডে ট্যাপ করলেই সাথে সাথে চ্যাটে সেট হয়ে যাবে', style: TextStyle(color: p.textSecondary, fontSize: 12)),
              const SizedBox(height: 14),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: list.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 2.15,
                ),
                itemBuilder: (_, idx) {
                  final wp = list[idx];
                  final active = ctrl.chatWallpaperId == wp.id;
                  return GestureDetector(
                    onTap: () {
                      ctrl.setChatWallpaperId(wp.id);
                      Navigator.of(ctx).pop();
                      ctrl.onToast?.call('ব্যাকগ্রাউন্ড সেট হয়েছে: ${wp.name}');
                    },
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: wp.gradient,
                              ),
                            ),
                          ),
                          CustomPaint(
                            painter: _ChatPatternPainter(
                              patternType: wp.patternType,
                              color: wp.patternColor,
                              isLight: wp.isLightSurface,
                              compact: true,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: active ? p.primary : Colors.white.withOpacity(0.22),
                                width: active ? 2.2 : 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        wp.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: wp.isLightSurface ? const Color(0xFF1D1528) : Colors.white,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        wp.tag,
                                        style: TextStyle(
                                          color: wp.isLightSurface ? const Color(0xFF6B5B7B) : Colors.white70,
                                          fontSize: 10.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (active)
                                  Container(
                                    width: 22,
                                    height: 22,
                                    decoration: BoxDecoration(color: p.primary, shape: BoxShape.circle),
                                    child: const Icon(Icons.check_rounded, color: Colors.white, size: 14),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showGiftBottomSheet() {
    final ctrl = widget.controller;
    final p = ctrl.palette;
    if (ctrl.currentRoomId.isEmpty) {
      showPairRoomModal(context, ctrl);
      return;
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: p.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: p.border, borderRadius: BorderRadius.circular(99)))),
              const SizedBox(height: 14),
              Text('ভার্চুয়াল গিফট পাঠান', style: TextStyle(color: p.textPrimary, fontSize: 17, fontWeight: FontWeight.w700)),
              const SizedBox(height: 3),
              Text('পার্টনারের ফোনে ফুল-স্ক্রিন অ্যানিমেশনসহ ওপেন হবে', style: TextStyle(color: p.textSecondary, fontSize: 12)),
              const SizedBox(height: 14),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: VirtualGiftItem.catalog.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 0.84),
                itemBuilder: (_, idx) {
                  final g = VirtualGiftItem.catalog[idx];
                  return GestureDetector(
                    onTap: () {
                      Navigator.of(ctx).pop();
                      ctrl.sendVirtualGift(g);
                    },
                    child: Container(
                      decoration: BoxDecoration(color: p.pillBg, borderRadius: BorderRadius.circular(16), border: Border.all(color: p.border)),
                      padding: const EdgeInsets.all(6),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(g.emoji, style: const TextStyle(fontSize: 28)),
                          const SizedBox(height: 5),
                          Text(g.title, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: TextStyle(color: p.textPrimary, fontSize: 11, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showMessageActions(ChatMessage msg) {
    final ctrl = widget.controller;
    final p = ctrl.palette;
    showModalBottomSheet(
      context: context,
      backgroundColor: p.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: ['❤️', '😂', '🥺', '🔥', '👏'].map((e) {
                  return GestureDetector(
                    onTap: () {
                      Navigator.of(ctx).pop();
                      ctrl.reactToMessage(msg, e);
                    },
                    child: Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(color: p.pillBg, shape: BoxShape.circle, border: Border.all(color: p.border)),
                      alignment: Alignment.center,
                      child: Text(e, style: const TextStyle(fontSize: 22)),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              ListTile(
                leading: Icon(Icons.reply_rounded, color: p.textPrimary),
                title: Text('রিপ্লাই দিন', style: TextStyle(color: p.textPrimary)),
                onTap: () {
                  Navigator.of(ctx).pop();
                  ctrl.setReplyingTo(msg);
                },
              ),
              if (msg.text.isNotEmpty)
                ListTile(
                  leading: Icon(Icons.copy_rounded, color: p.textPrimary),
                  title: Text('টেক্সট কপি করুন', style: TextStyle(color: p.textPrimary)),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    Clipboard.setData(ClipboardData(text: msg.text));
                    ctrl.onToast?.call('মেসেজ কপি হয়েছে');
                  },
                ),
              if (msg.senderUid == ctrl.myUid)
                ListTile(
                  leading: Icon(Icons.delete_outline_rounded, color: p.danger),
                  title: Text('ডিলিট করুন', style: TextStyle(color: p.danger)),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    ctrl.deleteMessage(msg);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final p = ctrl.palette;
    final msgs = ctrl.visibleMessages;
    final keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 80;
    final wpList = _wallpapers(p);
    final activeWp = wpList[ctrl.chatWallpaperId.clamp(0, wpList.length - 1)];

    if (msgs.length != _lastMsgCount && ctrl.currentTab == 1 && !_searchOpen) {
      _lastMsgCount = msgs.length;
      _scrollToBottom();
    }

    final isOnlineNow = ctrl.partnerOnline && ctrl.isConnected;
    final statusText = ctrl.partnerTyping
        ? 'টাইপ করছে...'
        : (isOnlineNow
            ? 'সক্রিয় • সুরক্ষিত'
            : (ctrl.partnerLastSeen > 0
                ? 'সর্বশেষ সক্রিয় • ${BanglaUtils.formatTimeBangla(ctrl.partnerLastSeen)}'
                : 'সুরক্ষিত চ্যাট'));

    return Stack(
      children: [
        // Active Chat Wallpaper Background (Gradient + Custom Painted Subtle Art)
        Positioned.fill(
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: activeWp.gradient,
              ),
            ),
            child: CustomPaint(
              painter: _ChatPatternPainter(
                patternType: activeWp.patternType,
                color: activeWp.patternColor,
                isLight: activeWp.isLightSurface,
              ),
            ),
          ),
        ),

        Column(
          children: [
            // 1. Clean Pure-Bangla Chat Header with 3-Dot Menu (⋮)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
              child: ProCard(
                palette: p,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () {
                        if (ctrl.partnerPhotoBase64.isNotEmpty) showFullPhotoModal(context, ctrl, ctrl.partnerPhotoBase64);
                      },
                      child: ProfileAvatar(
                        base64: ctrl.partnerPhotoBase64,
                        url: ctrl.partnerPhotoUrl,
                        size: 44,
                        borderColor: p.primary,
                        secondaryBorderColor: p.secondary,
                        showOnlineDot: true,
                        isOnline: isOnlineNow,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ctrl.partnerName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: p.textPrimary, fontSize: 15.5, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              if (isOnlineNow || ctrl.partnerTyping)
                                Container(
                                  width: 7,
                                  height: 7,
                                  margin: const EdgeInsets.only(right: 5),
                                  decoration: BoxDecoration(color: p.winMe, shape: BoxShape.circle),
                                ),
                              Flexible(
                                child: Text(
                                  statusText,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: ctrl.partnerTyping || isOnlineNow ? p.winMe : p.textSecondary,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(Icons.lock_rounded, size: 11, color: p.textMuted),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    // Circular Search Icon Button
                    _headerCircleBtn(
                      icon: Icons.search_rounded,
                      p: p,
                      active: _searchOpen,
                      onTap: () {
                        setState(() => _searchOpen = !_searchOpen);
                        if (!_searchOpen) {
                          _searchCtrl.clear();
                          ctrl.setChatSearchQuery('');
                        }
                      },
                    ),
                    const SizedBox(width: 6),
                    // 3-Dot Menu (⋮)
                    PopupMenuButton<String>(
                      color: p.card,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: BorderSide(color: p.border),
                      ),
                      offset: const Offset(0, 44),
                      onSelected: (val) {
                        if (val == 'wallpaper') {
                          _showWallpaperSheet();
                        } else if (val == 'quick') {
                          ctrl.setShowQuickMessages(!ctrl.showQuickMessages);
                        } else if (val == 'gift') {
                          _showGiftBottomSheet();
                        } else if (val == 'search') {
                          setState(() => _searchOpen = true);
                        } else if (val == 'copy_room') {
                          if (ctrl.currentRoomCode.isNotEmpty) {
                            Clipboard.setData(ClipboardData(text: ctrl.currentRoomCode));
                            ctrl.onToast?.call('রুম কোড কপি হয়েছে: ${ctrl.currentRoomCode}');
                          }
                        }
                      },
                      itemBuilder: (_) => [
                        _menuItem('wallpaper', Icons.palette_outlined, 'চ্যাট ব্যাকগ্রাউন্ড (৮টি)', p),
                        _menuItem(
                          'quick',
                          Icons.bolt_rounded,
                          ctrl.showQuickMessages ? 'কুইক মেসেজ লুকান' : 'কুইক মেসেজ দেখান',
                          p,
                        ),
                        _menuItem('gift', Icons.card_giftcard_rounded, 'ভার্চুয়াল গিফট পাঠান', p),
                        _menuItem('search', Icons.search_rounded, 'মেসেজ খুঁজুন', p),
                        if (ctrl.currentRoomCode.isNotEmpty)
                          _menuItem('copy_room', Icons.copy_rounded, 'রুম কোড কপি করুন', p),
                      ],
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: p.pillBg,
                          shape: BoxShape.circle,
                          border: Border.all(color: p.border),
                        ),
                        child: Icon(Icons.more_vert_rounded, color: p.textPrimary, size: 20),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 2. Search Bar
            if (_searchOpen)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: p.border)),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchCtrl,
                          autofocus: true,
                          onChanged: ctrl.setChatSearchQuery,
                          style: TextStyle(color: p.textPrimary, fontSize: 13.5),
                          decoration: InputDecoration(hintText: 'পুরনো মেসেজ খুঁজুন...', hintStyle: TextStyle(color: p.textMuted), border: InputBorder.none),
                        ),
                      ),
                      if (ctrl.chatSearchQuery.isNotEmpty)
                        Text('${BanglaUtils.toBangla(msgs.length)}টি', style: TextStyle(color: p.textMuted, fontSize: 11.5)),
                      IconButton(
                        onPressed: () {
                          setState(() => _searchOpen = false);
                          _searchCtrl.clear();
                          ctrl.setChatSearchQuery('');
                        },
                        icon: Icon(Icons.close_rounded, size: 18, color: p.textSecondary),
                      ),
                    ],
                  ),
                ),
              ),

            if (ctrl.canLoadOlderMessages)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: GestureDetector(
                  onTap: ctrl.loadOlderMessages,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                    decoration: BoxDecoration(color: p.card.withOpacity(0.85), borderRadius: BorderRadius.circular(99), border: Border.all(color: p.border)),
                    child: Text('আগের মেসেজ লোড করুন', style: TextStyle(color: p.textSecondary, fontSize: 11.5, fontWeight: FontWeight.w600)),
                  ),
                ),
              ),

            // 3. Messages List
            Expanded(
              child: msgs.isEmpty
                  ? Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: p.card.withOpacity(0.75),
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(color: p.border),
                        ),
                        child: Text(
                          ctrl.currentRoomId.isEmpty ? 'চ্যাট শুরু করতে পার্টনার সংযুক্ত করুন' : 'এখনো কোনো মেসেজ নেই',
                          style: TextStyle(color: p.textSecondary, fontSize: 13),
                        ),
                      ),
                    )
                  : ListView.builder(
                      controller: _scrollCtrl,
                      padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
                      itemCount: msgs.length,
                      itemBuilder: (_, idx) {
                        final msg = msgs[idx];
                        final isMe = msg.senderUid == ctrl.myUid;
                        final curDate = BanglaUtils.dateKeyFromTimestamp(msg.timestamp);
                        final prevDate = idx > 0 ? BanglaUtils.dateKeyFromTimestamp(msgs[idx - 1].timestamp) : '';
                        return _buildBubble(msg, isMe, curDate.isNotEmpty && curDate != prevDate, p, ctrl, activeWp.isLightSurface);
                      },
                    ),
            ),

            // 4. Quoted Reply Bar
            if (ctrl.replyingTo != null)
              Container(
                margin: const EdgeInsets.fromLTRB(12, 0, 12, 6),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(14), border: Border(left: BorderSide(color: p.primary, width: 3))),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(ctrl.replyingTo!.senderUid == ctrl.myUid ? ctrl.myName : ctrl.partnerName, style: TextStyle(color: p.primary, fontSize: 11.5, fontWeight: FontWeight.w700)),
                          Text(ctrl.replyingTo!.text.isNotEmpty ? ctrl.replyingTo!.text : 'ছবি', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.textSecondary, fontSize: 12)),
                        ],
                      ),
                    ),
                    IconButton(onPressed: () => ctrl.setReplyingTo(null), icon: Icon(Icons.close_rounded, size: 18, color: p.textMuted)),
                  ],
                ),
              ),

            // 5. Draft Photo Preview
            if (_draftPhotoB64 != null)
              Container(
                margin: const EdgeInsets.fromLTRB(12, 0, 12, 6),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(14), border: Border.all(color: p.border)),
                child: Row(
                  children: [
                    ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.memory(decodeBase64Image(_draftPhotoB64!)!, width: 46, height: 46, fit: BoxFit.cover)),
                    const SizedBox(width: 10),
                    Expanded(child: Text('১টি ছবি সংযুক্ত হয়েছে — ক্যাপশন লিখে পাঠান', style: TextStyle(color: p.textSecondary, fontSize: 12))),
                    IconButton(onPressed: () => setState(() => _draftPhotoB64 = null), icon: Icon(Icons.close_rounded, size: 18, color: p.textMuted)),
                  ],
                ),
              ),

            // 6. Voice Recording Bar
            if (_recordingVoice)
              Container(
                margin: const EdgeInsets.fromLTRB(12, 0, 12, 6),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: p.danger.withOpacity(0.5))),
                child: Row(
                  children: [
                    Container(width: 10, height: 10, decoration: BoxDecoration(color: p.danger, shape: BoxShape.circle)),
                    const SizedBox(width: 10),
                    Expanded(child: Text('রেকর্ডিং চলছে... ${BanglaUtils.formatDurationBangla(_recordSec)} / ০:৩০', style: TextStyle(color: p.textPrimary, fontSize: 13, fontWeight: FontWeight.w700))),
                    TextButton(onPressed: _cancelVoiceRecording, child: Text('বাতিল', style: TextStyle(color: p.danger, fontWeight: FontWeight.w700))),
                    ProGradientButton(
                      label: 'পাঠান',
                      palette: p,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                      onTap: _finishVoiceRecording,
                    ),
                  ],
                ),
              ),

            // 7. Smart One-Tap Quick Messages Strip (Moved from Home into Chat!)
            if (ctrl.showQuickMessages && !_recordingVoice && _draftPhotoB64 == null && !_emojiOpen)
              SizedBox(
                height: 36,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: _quickMsgs.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 7),
                  itemBuilder: (_, idx) {
                    final q = _quickMsgs[idx];
                    return GestureDetector(
                      onTap: () {
                        if (ctrl.currentRoomId.isEmpty) {
                          showPairRoomModal(context, ctrl);
                          return;
                        }
                        ctrl.sendChatMessage(text: q, type: 'quick');
                        _scrollToBottom();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(
                          color: p.card.withOpacity(0.88),
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(color: p.primary.withOpacity(0.28)),
                        ),
                        alignment: Alignment.center,
                        child: Text(q, style: TextStyle(color: p.textPrimary, fontSize: 12, fontWeight: FontWeight.w600)),
                      ),
                    );
                  },
                ),
              ),

            // 8. Sleek Chat Input Row
            Padding(
              padding: EdgeInsets.fromLTRB(10, 6, 10, keyboardOpen || _emojiOpen ? 8 : MediaQuery.of(context).padding.bottom + 84),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: p.card.withOpacity(0.95),
                        borderRadius: BorderRadius.circular(26),
                        border: Border.all(color: p.border),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withOpacity(p.isLight ? 0.06 : 0.25), blurRadius: 12, offset: const Offset(0, 4)),
                        ],
                      ),
                      child: Row(
                        children: [
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            onPressed: () {
                              FocusScope.of(context).unfocus();
                              setState(() => _emojiOpen = !_emojiOpen);
                            },
                            icon: Icon(Icons.emoji_emotions_outlined, color: p.textSecondary, size: 22),
                          ),
                          Expanded(
                            child: TextField(
                              controller: _msgCtrl,
                              maxLines: 4,
                              minLines: 1,
                              onTap: () {
                                if (_emojiOpen) setState(() => _emojiOpen = false);
                              },
                              onChanged: (v) => ctrl.setTyping(v.trim().isNotEmpty),
                              style: TextStyle(color: p.textPrimary, fontSize: 14.5),
                              decoration: InputDecoration(
                                hintText: 'মেসেজ লিখুন...',
                                hintStyle: TextStyle(color: p.textMuted, fontSize: 14),
                                border: InputBorder.none,
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                              ),
                            ),
                          ),
                          IconButton(visualDensity: VisualDensity.compact, onPressed: _showGiftBottomSheet, icon: Icon(Icons.card_giftcard_rounded, color: p.primary, size: 21)),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            onPressed: _toggleVoiceRecording,
                            icon: Icon(_recordingVoice ? Icons.stop_circle_rounded : Icons.mic_none_rounded, color: _recordingVoice ? p.danger : p.textSecondary, size: 22),
                          ),
                          IconButton(visualDensity: VisualDensity.compact, onPressed: () => _pickPhoto(ImageSource.gallery), icon: Icon(Icons.image_outlined, color: p.textSecondary, size: 21)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: _sendCurrent,
                    child: Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(colors: [p.primary, p.secondary], begin: Alignment.topLeft, end: Alignment.bottomRight),
                        border: Border.all(color: Colors.white.withOpacity(0.26)),
                        boxShadow: [BoxShadow(color: p.primary.withOpacity(0.38), blurRadius: 12, offset: const Offset(0, 4))],
                      ),
                      child: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                    ),
                  ),
                ],
              ),
            ),

            // 9. Emoji / Sticker Drawer
            if (_emojiOpen && !keyboardOpen)
              Container(
                height: 215,
                color: p.card,
                padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom),
                child: Column(
                  children: [
                    Row(
                      children: List.generate(_emojiCats.length, (i) {
                        final active = _emojiCat == i;
                        return Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _emojiCat = i),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(border: Border(bottom: BorderSide(color: active ? p.primary : p.border, width: active ? 2 : 1))),
                              alignment: Alignment.center,
                              child: Text(_emojiCats[i].$1, style: TextStyle(color: active ? p.primary : p.textMuted, fontSize: 12, fontWeight: FontWeight.w700)),
                            ),
                          ),
                        );
                      }),
                    ),
                    Expanded(
                      child: GridView.builder(
                        padding: const EdgeInsets.all(10),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 6, mainAxisSpacing: 8, crossAxisSpacing: 8),
                        itemCount: _emojiCats[_emojiCat].$2.length,
                        itemBuilder: (_, idx) {
                          final item = _emojiCats[_emojiCat].$2[idx];
                          return GestureDetector(
                            onTap: () {
                              if (_emojiCat == 3) {
                                ctrl.sendChatMessage(text: item, type: 'sticker');
                              } else {
                                _msgCtrl.text += item;
                              }
                            },
                            child: Center(child: Text(item, style: const TextStyle(fontSize: 26))),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }

  PopupMenuItem<String> _menuItem(String value, IconData icon, String label, MissYouPalette p) {
    return PopupMenuItem<String>(
      value: value,
      child: Row(
        children: [
          Icon(icon, size: 19, color: p.primary),
          const SizedBox(width: 11),
          Text(label, style: TextStyle(color: p.textPrimary, fontSize: 13.5, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _headerCircleBtn({required IconData icon, required MissYouPalette p, required VoidCallback onTap, bool active = false}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: active ? p.primary.withOpacity(0.18) : p.pillBg,
          shape: BoxShape.circle,
          border: Border.all(color: active ? p.primary : p.border),
        ),
        child: Icon(icon, color: active ? p.primary : p.textPrimary, size: 19),
      ),
    );
  }

  Widget _buildBubble(ChatMessage msg, bool isMe, bool showDivider, MissYouPalette p, MissYouController ctrl, bool lightWp) {
    final isVoice = msg.type == 'voice' && msg.audioBase64.isNotEmpty;
    final isPlaying = isVoice && ctrl.playingVoiceMsgId == msg.id;
    final isSticker = msg.type == 'sticker';
    final photoBytes = msg.imageBase64.isNotEmpty ? decodeBase64Image(msg.imageBase64) : null;
    final time = BanglaUtils.formatTimeBangla(msg.timestamp);
    final tick = isMe ? (msg.seen ? ' ✓✓' : ' ✓') : '';

    final partnerBubbleBg = lightWp ? Colors.white.withOpacity(0.95) : p.partnerBubble.withOpacity(0.92);
    final partnerTextCol = lightWp ? const Color(0xFF1D1528) : p.textPrimary;
    final partnerTimeCol = lightWp ? const Color(0xFF7B6F8E) : p.textMuted;

    return Column(
      crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        if (showDivider)
          Center(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 10),
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 5),
              decoration: BoxDecoration(color: p.card.withOpacity(0.86), borderRadius: BorderRadius.circular(99), border: Border.all(color: p.border)),
              child: Text(BanglaUtils.formatChatDateDivider(msg.timestamp), style: TextStyle(color: p.textSecondary, fontSize: 11, fontWeight: FontWeight.w600)),
            ),
          ),
        Row(
          mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (!isMe) ...[
              ProfileAvatar(base64: ctrl.partnerPhotoBase64, url: ctrl.partnerPhotoUrl, size: 26, borderColor: p.border),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: GestureDetector(
                onLongPress: () => _showMessageActions(msg),
                child: Container(
                  margin: EdgeInsets.only(top: 3, bottom: 3, left: isMe ? 48 : 0, right: isMe ? 0 : 48),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    gradient: isMe ? LinearGradient(colors: [p.myBubbleStart, p.myBubbleEnd], begin: Alignment.topLeft, end: Alignment.bottomRight) : null,
                    color: isMe ? null : partnerBubbleBg,
                    border: isMe
                        ? Border.all(color: Colors.white.withOpacity(0.18), width: 0.8)
                        : Border.all(color: lightWp ? const Color(0xFFE6D4E4) : p.border),
                    boxShadow: [
                      BoxShadow(
                        color: isMe ? p.primary.withOpacity(0.22) : Colors.black.withOpacity(lightWp ? 0.06 : 0.20),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(18),
                      topRight: const Radius.circular(18),
                      bottomLeft: Radius.circular(isMe ? 18 : 5),
                      bottomRight: Radius.circular(isMe ? 5 : 18),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                    children: [
                      if (msg.replyToText.isNotEmpty)
                        Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                          decoration: BoxDecoration(color: Colors.black.withOpacity(0.16), borderRadius: BorderRadius.circular(8)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(msg.replyToSender.isNotEmpty ? msg.replyToSender : 'রিপ্লাই', style: TextStyle(color: isMe ? Colors.white : p.primary, fontSize: 11, fontWeight: FontWeight.w700)),
                              Text(msg.replyToText, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: isMe ? Colors.white70 : p.textSecondary, fontSize: 11.5)),
                            ],
                          ),
                        ),
                      if (photoBytes != null)
                        GestureDetector(
                          onTap: () => showFullPhotoModal(context, ctrl, msg.imageBase64),
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.memory(photoBytes, width: 210, height: 210, fit: BoxFit.cover)),
                          ),
                        ),
                      if (isVoice)
                        GestureDetector(
                          onTap: () => NativeBridge.togglePlayVoice(msg.id, msg.audioBase64),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(color: Colors.white.withOpacity(isMe ? 0.22 : 0.14), shape: BoxShape.circle),
                                child: Icon(isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded, color: isMe ? Colors.white : partnerTextCol, size: 20),
                              ),
                              const SizedBox(width: 10),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(isPlaying ? 'চলছে...' : 'ভয়েস মেসেজ', style: TextStyle(color: isMe ? Colors.white : partnerTextCol, fontSize: 13.5, fontWeight: FontWeight.w700)),
                                  Text(BanglaUtils.formatDurationBangla(msg.audioDurationSec), style: TextStyle(color: isMe ? Colors.white70 : partnerTimeCol, fontSize: 11)),
                                ],
                              ),
                            ],
                          ),
                        ),
                      if (msg.text.isNotEmpty && !isVoice)
                        Text(msg.text, style: TextStyle(color: isMe ? Colors.white : partnerTextCol, fontSize: isSticker ? 34 : 15, height: 1.4)),
                      const SizedBox(height: 3),
                      Text('$time$tick', style: TextStyle(color: isMe ? Colors.white.withOpacity(0.78) : partnerTimeCol, fontSize: 10)),
                    ],
                  ),
                ),
              ),
            ),
            if (isMe) ...[
              const SizedBox(width: 6),
              ProfileAvatar(base64: ctrl.myPhotoBase64, url: ctrl.myPhotoUrl, size: 24, borderColor: p.border),
            ],
          ],
        ),
        if (msg.reaction.isNotEmpty)
          Padding(
            padding: EdgeInsets.only(left: isMe ? 0 : 40, right: isMe ? 36 : 0, bottom: 4),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(99), border: Border.all(color: p.border)),
              child: Text(msg.reaction, style: const TextStyle(fontSize: 12)),
            ),
          ),
      ],
    );
  }
}

/// Custom Painter for the 8 Unique Chat Backgrounds (Visibly distinct patterns & ambient art!)
class _ChatPatternPainter extends CustomPainter {
  final String patternType;
  final Color color;
  final bool isLight;
  final bool compact;

  _ChatPatternPainter({
    required this.patternType,
    required this.color,
    required this.isLight,
    this.compact = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final alpha = isLight ? 0.14 : 0.16;

    if (patternType == 'stars') {
      final dotPaint = Paint()..color = color.withOpacity(0.45);
      final linePaint = Paint()..color = color.withOpacity(0.12)..strokeWidth = 0.8;
      final pts = <Offset>[
        Offset(size.width * 0.15, size.height * 0.14),
        Offset(size.width * 0.38, size.height * 0.22),
        Offset(size.width * 0.72, size.height * 0.18),
        Offset(size.width * 0.85, size.height * 0.36),
        Offset(size.width * 0.24, size.height * 0.52),
        Offset(size.width * 0.62, size.height * 0.60),
        Offset(size.width * 0.80, size.height * 0.78),
        Offset(size.width * 0.18, size.height * 0.82),
      ];
      for (int i = 0; i < pts.length; i++) {
        canvas.drawCircle(pts[i], compact ? 1.5 : (i % 2 == 0 ? 2.6 : 1.6), dotPaint);
        if (i > 0 && i % 2 == 1) {
          canvas.drawLine(pts[i - 1], pts[i], linePaint);
        }
      }
    } else if (patternType == 'hearts') {
      final stroke = Paint()
        ..color = color.withOpacity(alpha + 0.05)
        ..style = PaintingStyle.stroke
        ..strokeWidth = compact ? 1.1 : 1.4;
      final stepX = compact ? 44.0 : 88.0;
      final stepY = compact ? 40.0 : 94.0;
      for (double y = 26; y < size.height; y += stepY) {
        final offsetX = ((y ~/ stepY) % 2 == 0) ? 24.0 : 62.0;
        for (double x = offsetX; x < size.width; x += stepX) {
          _drawHeart(canvas, Offset(x, y), compact ? 7.0 : 12.0, stroke);
        }
      }
    } else if (patternType == 'waves') {
      final wavePaint = Paint()
        ..color = color.withOpacity(alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = compact ? 1.4 : 2.0;
      final count = compact ? 3 : 6;
      for (int i = 0; i < count; i++) {
        final path = Path();
        final baseY = (size.height / (count + 1)) * (i + 1);
        path.moveTo(0, baseY);
        for (double x = 0; x <= size.width; x += 24) {
          final y = baseY + sin((x / size.width) * pi * 2 + i) * (compact ? 8 : 16);
          path.lineTo(x, y);
        }
        canvas.drawPath(path, wavePaint);
      }
    } else if (patternType == 'rings') {
      final ringPaint = Paint()
        ..color = color.withOpacity(alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = compact ? 1.2 : 1.8;
      canvas.drawCircle(Offset(size.width * 0.85, size.height * 0.22), compact ? 28 : 96, ringPaint);
      canvas.drawCircle(Offset(size.width * 0.85, size.height * 0.22), compact ? 42 : 148, ringPaint);
      canvas.drawCircle(Offset(size.width * 0.14, size.height * 0.78), compact ? 26 : 92, ringPaint);
      canvas.drawCircle(Offset(size.width * 0.14, size.height * 0.78), compact ? 40 : 140, ringPaint);
    } else {
      // aurora, bokeh, petals -> soft overlapping luminous orbs
      final orb1 = Paint()
        ..shader = RadialGradient(
          colors: [color.withOpacity(alpha + 0.10), Colors.transparent],
        ).createShader(Rect.fromCircle(center: Offset(size.width * 0.82, size.height * 0.20), radius: compact ? 46 : 160));
      canvas.drawCircle(Offset(size.width * 0.82, size.height * 0.20), compact ? 46 : 160, orb1);

      final orb2 = Paint()
        ..shader = RadialGradient(
          colors: [color.withOpacity(alpha + 0.06), Colors.transparent],
        ).createShader(Rect.fromCircle(center: Offset(size.width * 0.18, size.height * 0.76), radius: compact ? 42 : 150));
      canvas.drawCircle(Offset(size.width * 0.18, size.height * 0.76), compact ? 42 : 150, orb2);
    }
  }

  void _drawHeart(Canvas canvas, Offset c, double s, Paint paint) {
    final p = Path()
      ..moveTo(c.dx, c.dy + s * 0.35)
      ..cubicTo(c.dx - s, c.dy - s * 0.35, c.dx - s * 0.55, c.dy - s * 1.05, c.dx, c.dy - s * 0.35)
      ..cubicTo(c.dx + s * 0.55, c.dy - s * 1.05, c.dx + s, c.dy - s * 0.35, c.dx, c.dy + s * 0.35);
    canvas.drawPath(p, paint);
  }

  @override
  bool shouldRepaint(covariant _ChatPatternPainter oldDelegate) =>
      oldDelegate.patternType != patternType || oldDelegate.color != color || oldDelegate.isLight != isLight;
}
