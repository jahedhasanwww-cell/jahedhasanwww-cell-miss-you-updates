import 'dart:async';
import 'dart:convert';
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

  static const _emojiCats = [
    ('ভালোবাসা', ['❤️', '🥰', '😘', '😍', '💕', '💖', '🌹', '🫶', '💍', '💌', '🫂', '❤️‍🔥']),
    ('হাসি', ['😂', '🤣', '😊', '😁', '😜', '🤭', '😎', '🥳', '🤩', '🙌', '👏', '🔥']),
    ('আদর', ['🥺', '🥹', '🤗', '🙈', '🌸', '✨', '🌙', '☕', '🍫', '🧸', '💐', '🦋']),
    ('স্টিকার', ['❤️', '🌹', '🧸', '💍', '🎂', '🍫', '💋', '🔥', '👑', '🎉', '🥺', '🥰']),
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
        _scrollCtrl.animateTo(_scrollCtrl.position.maxScrollExtent, duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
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

  void _showWallpaperPicker() {
    final ctrl = widget.controller;
    final p = ctrl.palette;
    const names = ['ডিফল্ট ডার্ক', 'মিডনাইট চারকোল', 'সফট ভায়োলেট', 'ডিপ নেভি'];
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('চ্যাট ব্যাকগ্রাউন্ড', style: TextStyle(color: p.textPrimary, fontSize: 17)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(names.length, (i) {
            return RadioListTile<int>(
              value: i,
              groupValue: ctrl.chatWallpaperId,
              activeColor: p.primary,
              title: Text(names[i], style: TextStyle(color: p.textPrimary, fontSize: 14)),
              onChanged: (v) {
                if (v != null) ctrl.setChatWallpaperId(v);
                Navigator.of(ctx).pop();
              },
            );
          }),
        ),
      ),
    );
  }

  Color _chatSurfaceColor(MissYouPalette p, int wpId) {
    if (p.isLight) return p.chatBg;
    switch (wpId) {
      case 1: return const Color(0xFF0C0E13);
      case 2: return const Color(0xFF100F19);
      case 3: return const Color(0xFF0B1220);
      default: return p.chatBg;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final p = ctrl.palette;
    final msgs = ctrl.visibleMessages;
    final keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 80;

    if (msgs.length != _lastMsgCount && ctrl.currentTab == 1 && !_searchOpen) {
      _lastMsgCount = msgs.length;
      _scrollToBottom();
    }

    final statusText = ctrl.partnerTyping
        ? 'টাইপ করছে...'
        : (ctrl.partnerOnline
            ? 'অনলাইন'
            : (ctrl.partnerLastSeen > 0 ? 'সর্বশেষ সক্রিয় • ${BanglaUtils.formatTimeBangla(ctrl.partnerLastSeen)}' : 'প্রাইভেট চ্যাট'));

    return Container(
      color: _chatSurfaceColor(p, ctrl.chatWallpaperId),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
            child: ProCard(
              palette: p,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      if (ctrl.partnerPhotoBase64.isNotEmpty) showFullPhotoModal(context, ctrl, ctrl.partnerPhotoBase64);
                    },
                    child: ProfileAvatar(base64: ctrl.partnerPhotoBase64, url: ctrl.partnerPhotoUrl, size: 42, borderColor: p.primary, showOnlineDot: true, isOnline: ctrl.partnerOnline),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(ctrl.partnerName, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.textPrimary, fontSize: 15.5, fontWeight: FontWeight.w700)),
                        Text(statusText, style: TextStyle(color: ctrl.partnerTyping || ctrl.partnerOnline ? p.winMe : p.textSecondary, fontSize: 11.5, fontWeight: FontWeight.w500)),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      setState(() => _searchOpen = !_searchOpen);
                      if (!_searchOpen) {
                        _searchCtrl.clear();
                        ctrl.setChatSearchQuery('');
                      }
                    },
                    icon: Icon(Icons.search_rounded, color: p.textSecondary, size: 22),
                  ),
                  IconButton(onPressed: _showWallpaperPicker, icon: Icon(Icons.wallpaper_rounded, color: p.textSecondary, size: 20)),
                ],
              ),
            ),
          ),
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
                  decoration: BoxDecoration(color: p.pillBg, borderRadius: BorderRadius.circular(99), border: Border.all(color: p.border)),
                  child: Text('আগের মেসেজ লোড করুন', style: TextStyle(color: p.textSecondary, fontSize: 11.5, fontWeight: FontWeight.w600)),
                ),
              ),
            ),
          Expanded(
            child: msgs.isEmpty
                ? Center(child: Text(ctrl.currentRoomId.isEmpty ? 'চ্যাট শুরু করতে পার্টনার কানেক্ট করুন' : 'এখনো কোনো মেসেজ নেই', style: TextStyle(color: p.textMuted, fontSize: 13.5)))
                : ListView.builder(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
                    itemCount: msgs.length,
                    itemBuilder: (_, idx) {
                      final msg = msgs[idx];
                      final isMe = msg.senderUid == ctrl.myUid;
                      final curDate = BanglaUtils.dateKeyFromTimestamp(msg.timestamp);
                      final prevDate = idx > 0 ? BanglaUtils.dateKeyFromTimestamp(msgs[idx - 1].timestamp) : '';
                      return _buildBubble(msg, isMe, curDate.isNotEmpty && curDate != prevDate, p, ctrl);
                    },
                  ),
          ),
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
          if (_draftPhotoB64 != null)
            Container(
              margin: const EdgeInsets.fromLTRB(12, 0, 12, 6),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(14), border: Border.all(color: p.border)),
              child: Row(
                children: [
                  ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.memory(decodeBase64Image(_draftPhotoB64!)!, width: 46, height: 46, fit: BoxFit.cover)),
                  const SizedBox(width: 10),
                  Expanded(child: Text('১টি ছবি সংযুক্ত হয়েছে — ক্যাপশন লিখে সেন্ড করুন', style: TextStyle(color: p.textSecondary, fontSize: 12))),
                  IconButton(onPressed: () => setState(() => _draftPhotoB64 = null), icon: Icon(Icons.close_rounded, size: 18, color: p.textMuted)),
                ],
              ),
            ),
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
                  ElevatedButton(
                    onPressed: _finishVoiceRecording,
                    style: ElevatedButton.styleFrom(backgroundColor: p.primary, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                    child: const Text('পাঠান', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                  ),
                ],
              ),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(10, 4, 10, keyboardOpen || _emojiOpen ? 8 : MediaQuery.of(context).padding.bottom + 82),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(26), border: Border.all(color: p.border)),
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
                            decoration: InputDecoration(hintText: 'মেসেজ লিখুন...', hintStyle: TextStyle(color: p.textMuted, fontSize: 14), border: InputBorder.none, isDense: true, contentPadding: const EdgeInsets.symmetric(vertical: 10)),
                          ),
                        ),
                        IconButton(visualDensity: VisualDensity.compact, onPressed: _showGiftBottomSheet, icon: Icon(Icons.card_giftcard_rounded, color: p.primary, size: 21)),
                        IconButton(visualDensity: VisualDensity.compact, onPressed: _toggleVoiceRecording, icon: Icon(_recordingVoice ? Icons.stop_circle_rounded : Icons.mic_none_rounded, color: _recordingVoice ? p.danger : p.textSecondary, size: 22)),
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
                    decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [p.primary, p.secondary])),
                    child: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                  ),
                ),
              ],
            ),
          ),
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
    );
  }

  Widget _buildBubble(ChatMessage msg, bool isMe, bool showDivider, MissYouPalette p, MissYouController ctrl) {
    final isVoice = msg.type == 'voice' && msg.audioBase64.isNotEmpty;
    final isPlaying = isVoice && ctrl.playingVoiceMsgId == msg.id;
    final isSticker = msg.type == 'sticker';
    final photoBytes = msg.imageBase64.isNotEmpty ? decodeBase64Image(msg.imageBase64) : null;
    final time = BanglaUtils.formatTimeBangla(msg.timestamp);
    final tick = isMe ? (msg.seen ? ' ✓✓' : ' ✓') : '';

    return Column(
      crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        if (showDivider)
          Center(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 10),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(color: p.pillBg, borderRadius: BorderRadius.circular(99), border: Border.all(color: p.border)),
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
                    color: isMe ? null : p.partnerBubble,
                    border: isMe ? null : Border.all(color: p.border),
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
                          decoration: BoxDecoration(color: Colors.black.withOpacity(0.18), borderRadius: BorderRadius.circular(8)),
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
                                decoration: BoxDecoration(color: Colors.white.withOpacity(isMe ? 0.22 : 0.12), shape: BoxShape.circle),
                                child: Icon(isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded, color: isMe ? Colors.white : p.textPrimary, size: 20),
                              ),
                              const SizedBox(width: 10),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(isPlaying ? 'চলছে...' : 'ভয়েস মেসেজ', style: TextStyle(color: isMe ? Colors.white : p.textPrimary, fontSize: 13.5, fontWeight: FontWeight.w700)),
                                  Text(BanglaUtils.formatDurationBangla(msg.audioDurationSec), style: TextStyle(color: isMe ? Colors.white70 : p.textSecondary, fontSize: 11)),
                                ],
                              ),
                            ],
                          ),
                        ),
                      if (msg.text.isNotEmpty && !isVoice)
                        Text(msg.text, style: TextStyle(color: isMe ? Colors.white : p.textPrimary, fontSize: isSticker ? 34 : 15, height: 1.4)),
                      const SizedBox(height: 3),
                      Text('$time$tick', style: TextStyle(color: isMe ? Colors.white.withOpacity(0.75) : p.textMuted, fontSize: 10)),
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
