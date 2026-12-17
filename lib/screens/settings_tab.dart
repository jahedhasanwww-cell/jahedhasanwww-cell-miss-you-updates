import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../core/bangla_utils.dart';
import '../core/theme_engine.dart';
import '../state/miss_you_controller.dart';
import '../widgets/shared_widgets.dart';

class SettingsTab extends StatefulWidget {
  final MissYouController controller;
  const SettingsTab({super.key, required this.controller});

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  final _nameCtrl = TextEditingController();
  final _picker = ImagePicker();
  bool _syncedName = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    final ctrl = widget.controller;
    ctrl.suppressNextLockOnce();
    try {
      final file = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 420, maxHeight: 420, imageQuality: 78);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      await ctrl.updateProfilePhoto(base64Encode(bytes));
    } catch (_) {
      ctrl.onToast?.call('প্রোফাইল ছবি সিলেক্ট করা যায়নি');
    }
  }

  Future<void> _pickAnniversary() async {
    final ctrl = widget.controller;
    if (ctrl.currentRoomId.isEmpty) {
      await showPairRoomModal(context, ctrl);
      return;
    }
    final picked = await showDatePicker(context: context, initialDate: DateTime.now(), firstDate: DateTime(1990), lastDate: DateTime(2040));
    if (picked != null) await ctrl.setAnniversaryDate(picked);
  }

  void _showPrivacyPolicy() {
    final p = widget.controller.palette;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('প্রাইভেসি পলিসি', style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w700)),
        content: SingleChildScrollView(
          child: Text(
            '১. সংগৃহীত তথ্য:\nআপনার নাম, ইমেইল, প্রোফাইল ছবি এবং কাপল রুমের চ্যাট/স্কোর শুধু আপনাদের দুজনের প্রাইভেট যোগাযোগের জন্য Firebase-এ সংরক্ষিত হয়।\n\n'
            '২. এন্ড-টু-এন্ড এনক্রিপশন (AES-256-GCM):\nআপনার পাঠানো চ্যাট মেসেজ ফোনে এনক্রিপ্ট হয়ে সার্ভারে যায় এবং শুধু পার্টনারের ফোনে ডিক্রিপ্ট হয়।\n\n'
            '৩. ডেটা মুছে ফেলার অধিকার:\nযেকোনো সময় নিচের "একাউন্ট ডিলিট" বাটন দিয়ে স্থায়ীভাবে একাউন্ট মুছে ফেলতে পারবেন।',
            style: TextStyle(color: p.textSecondary, fontSize: 13, height: 1.5),
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text('বুঝেছি', style: TextStyle(color: p.primary)))],
      ),
    );
  }

  void _confirmDeleteAccount() {
    final ctrl = widget.controller;
    final p = ctrl.palette;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('একাউন্ট স্থায়ীভাবে মুছবেন?', style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w700)),
        content: Text('এটি করলে আপনার প্রোফাইল, ছবি এবং লগইন একাউন্ট স্থায়ীভাবে মুছে যাবে।', style: TextStyle(color: p.textSecondary, fontSize: 13)),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text('বাতিল', style: TextStyle(color: p.textMuted))),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              ctrl.deleteAccount();
            },
            style: ElevatedButton.styleFrom(backgroundColor: p.danger, foregroundColor: Colors.white),
            child: const Text('মুছে ফেলুন'),
          ),
        ],
      ),
    );
  }

  void _confirmLogout() {
    final ctrl = widget.controller;
    final p = ctrl.palette;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('লগআউট করবেন?', style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w700)),
        content: Text('আপনি কি আপনার একাউন্ট থেকে লগআউট করতে চান?', style: TextStyle(color: p.textSecondary, fontSize: 13)),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text('না', style: TextStyle(color: p.textMuted))),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              ctrl.logout();
            },
            style: ElevatedButton.styleFrom(backgroundColor: p.danger, foregroundColor: Colors.white),
            child: const Text('হ্যাঁ, লগআউট'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final p = ctrl.palette;
    final dl = ctrl.downloadStatus;

    if (!_syncedName && ctrl.myName.isNotEmpty) {
      _nameCtrl.text = ctrl.myName;
      _syncedName = true;
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('সেটিংস ও প্রোফাইল', style: TextStyle(color: p.textPrimary, fontSize: 22, fontWeight: FontWeight.w700)),
          const SizedBox(height: 14),

          // 1. Profile Card
          ProCard(
            palette: p,
            child: Column(
              children: [
                Row(
                  children: [
                    GestureDetector(
                      onTap: _pickAvatar,
                      child: Stack(
                        children: [
                          ProfileAvatar(base64: ctrl.myPhotoBase64, url: ctrl.myPhotoUrl, size: 64, borderColor: p.primary),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(color: p.primary, shape: BoxShape.circle, border: Border.all(color: p.card, width: 2)),
                              child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(ctrl.myName, style: TextStyle(color: p.textPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
                          Text(ctrl.myEmail, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.textSecondary, fontSize: 12)),
                          const SizedBox(height: 6),
                          GestureDetector(
                            onTap: _pickAvatar,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(color: p.pillBg, borderRadius: BorderRadius.circular(99), border: Border.all(color: p.border)),
                              child: Text('প্রোফাইল ছবি পরিবর্তন করুন', style: TextStyle(color: p.textSecondary, fontSize: 11)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _nameCtrl,
                        style: TextStyle(color: p.textPrimary, fontSize: 14),
                        decoration: InputDecoration(
                          hintText: 'নতুন নাম লিখুন',
                          hintStyle: TextStyle(color: p.textMuted),
                          filled: true,
                          fillColor: p.pillBg,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.border)),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.border)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      onPressed: () => ctrl.updateDisplayName(_nameCtrl.text),
                      style: ElevatedButton.styleFrom(backgroundColor: p.primary, foregroundColor: Colors.white, elevation: 0, padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                      child: const Text('সেভ', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // 2. Exclusive 3 Premium Themes Studio Card
          ProCard(
            palette: p,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('অ্যাপের থিম (৩টি প্রিমিয়াম থিম)', style: TextStyle(color: p.textPrimary, fontSize: 15.5, fontWeight: FontWeight.w700)),
                const SizedBox(height: 3),
                Text('যেকোনো একটি বেছে নিন — পুরো অ্যাপের ব্যাকগ্রাউন্ড, বাটন ও চ্যাট বদলে যাবে', style: TextStyle(color: p.textMuted, fontSize: 11.5)),
                const SizedBox(height: 14),
                ...ThemeEngine.themes.map((t) {
                  final active = ctrl.themeId == t.id;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: GestureDetector(
                      onTap: () => ctrl.setThemeId(t.id),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [t.bgTop, t.card],
                          ),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: active ? t.primary : t.border,
                            width: active ? 2.0 : 1.0,
                          ),
                          boxShadow: active
                              ? [BoxShadow(color: t.primary.withOpacity(0.24), blurRadius: 14, offset: const Offset(0, 4))]
                              : null,
                        ),
                        child: Row(
                          children: [
                            // Mini 3D Orb Preview
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  center: const Alignment(-0.3, -0.35),
                                  colors: [t.orbCenter, t.orbMid, t.orbEdge],
                                ),
                                border: Border.all(color: Colors.white.withOpacity(0.35), width: 1.2),
                                boxShadow: [BoxShadow(color: t.orbGlow.withOpacity(0.45), blurRadius: 12)],
                              ),
                              child: const Icon(Icons.favorite_rounded, color: Colors.white, size: 22),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          t.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(color: t.textPrimary, fontSize: 15, fontWeight: FontWeight.w700),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: t.primary.withOpacity(0.18),
                                          borderRadius: BorderRadius.circular(99),
                                        ),
                                        child: Text(
                                          t.modeTag,
                                          style: TextStyle(color: t.primary, fontSize: 9.5, fontWeight: FontWeight.w700),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    t.subtitle,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(color: t.textSecondary, fontSize: 11.5),
                                  ),
                                  const SizedBox(height: 7),
                                  Row(
                                    children: t.previewDots
                                        .map((c) => Container(
                                              width: 14,
                                              height: 14,
                                              margin: const EdgeInsets.only(right: 6),
                                              decoration: BoxDecoration(
                                                color: c,
                                                shape: BoxShape.circle,
                                                border: Border.all(color: Colors.white.withOpacity(0.4), width: 1),
                                              ),
                                            ))
                                        .toList(),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              width: 26,
                              height: 26,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: active ? t.primary : Colors.transparent,
                                border: Border.all(color: active ? t.primary : t.border, width: 1.8),
                              ),
                              child: active ? const Icon(Icons.check_rounded, color: Colors.white, size: 16) : null,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
                Divider(color: p.border, height: 18),
                _switchRow('পার্টনারের সাথে থিম সিঙ্ক', 'আপনি থিম বদলালে পার্টনারের অ্যাপেও অটো বদলে যাবে', ctrl.themeSyncEnabled, ctrl.setThemeSyncEnabled, p),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // 3. Couple Room Code & Anniversary
          ProCard(
            palette: p,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('৬ অক্ষরের কাপল রুম কোড', style: TextStyle(color: p.textPrimary, fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(color: p.pillBg, borderRadius: BorderRadius.circular(14), border: Border.all(color: p.border)),
                        alignment: Alignment.center,
                        child: Text(
                          ctrl.currentRoomCode.isNotEmpty ? ctrl.currentRoomCode : '------',
                          style: TextStyle(fontFamily: 'LatoDisplay', color: p.textPrimary, fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: 5),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: () {
                        if (ctrl.currentRoomCode.isEmpty) return;
                        Clipboard.setData(ClipboardData(text: ctrl.currentRoomCode));
                        ctrl.onToast?.call('কোড কপি হয়েছে: ${ctrl.currentRoomCode}');
                      },
                      icon: Icon(Icons.copy_rounded, color: p.textPrimary),
                      style: IconButton.styleFrom(backgroundColor: p.pillBg),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => showPairRoomModal(context, ctrl),
                    style: OutlinedButton.styleFrom(side: BorderSide(color: p.border), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    child: Text('নতুন ৬ অক্ষরের কোড দিয়ে কানেক্ট করুন', style: TextStyle(color: p.textPrimary, fontSize: 13)),
                  ),
                ),
                Divider(color: p.border, height: 24),
                Text('বিশেষ দিন ও অ্যানিভার্সারি', style: TextStyle(color: p.textPrimary, fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(
                  ctrl.anniversaryDateKey.isNotEmpty ? BanglaUtils.formatDateKeyBangla(ctrl.anniversaryDateKey) : 'এখনো কোনো বিশেষ তারিখ সেট করা হয়নি',
                  style: TextStyle(color: p.textSecondary, fontSize: 12.5),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: _pickAnniversary,
                    style: OutlinedButton.styleFrom(side: BorderSide(color: p.border), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    child: Text('বিশেষ তারিখ সেট / পরিবর্তন করুন', style: TextStyle(color: p.primary, fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // 4. Security & Privacy
          ProCard(
            palette: p,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('সিকিউরিটি ও প্রাইভেসি', style: TextStyle(color: p.textPrimary, fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                _switchRow('বায়োমেট্রিক অ্যাপ লক', 'অ্যাপ খোলার সময় ফিঙ্গারপ্রিন্ট / ফেস লক / পিন চাইবে', ctrl.biometricLockEnabled, ctrl.setBiometricLockEnabled, p),
                const SizedBox(height: 8),
                _switchRow('স্ক্রিনশট ও রেকর্ডিং ব্লক', 'চ্যাটের স্ক্রিনশট বা স্ক্রিন রেকর্ডিং আটকে রাখবে', ctrl.screenshotBlockEnabled, ctrl.setScreenshotBlockEnabled, p),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(color: p.winMe.withOpacity(0.12), borderRadius: BorderRadius.circular(12), border: Border.all(color: p.winMe.withOpacity(0.35))),
                  child: Text('এন্ড-টু-এন্ড এনক্রিপশন (AES-256-GCM) সক্রিয় আছে', textAlign: TextAlign.center, style: TextStyle(color: p.winMe, fontSize: 12, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // 5. Notifications & Haptics
          ProCard(
            palette: p,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('নোটিফিকেশন ও ভাইব্রেশন', style: TextStyle(color: p.textPrimary, fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                _switchRow('নোটিফিকেশনে প্রোফাইল ছবি', 'পার্টনারের নোটিফিকেশনের বাম দিকে গোল ছবি দেখাবে', ctrl.notifPhotoEnabled, ctrl.setNotifPhotoEnabled, p),
                const SizedBox(height: 8),
                _switchRow('ট্যাপ করলে ভাইব্রেশন', 'বাটন ও মেসেজে হ্যাপটিক ফিডব্যাক', ctrl.vibrationEnabled, ctrl.setVibrationEnabled, p),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: ctrl.testVibration,
                        style: OutlinedButton.styleFrom(side: BorderSide(color: p.border), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                        child: Text('ভাইব্রেশন টেস্ট', style: TextStyle(color: p.textPrimary, fontSize: 12.5)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          final report = await ctrl.runPushDiagnostic();
                          if (!mounted) return;
                          showDialog(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              backgroundColor: p.card,
                              title: Text('পুশ ডায়াগনস্টিক', style: TextStyle(color: p.textPrimary)),
                              content: Text(report, style: TextStyle(color: p.textSecondary, fontSize: 13)),
                              actions: [TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text('ঠিক আছে', style: TextStyle(color: p.primary)))],
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(backgroundColor: p.winMe.withOpacity(0.18), foregroundColor: p.winMe, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                        child: const Text('পুশ টেস্ট করুন', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // 6. GitHub Background Auto-Update Card
          ProCard(
            palette: p,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('অ্যাপ আপডেট (GitHub ব্যাকগ্রাউন্ড সিঙ্ক)', style: TextStyle(color: p.textPrimary, fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text('বর্তমান ভার্সন: v${ctrl.appVersionName} (কোড: ${BanglaUtils.toBangla(ctrl.appVersionCode)})', style: TextStyle(color: p.textSecondary, fontSize: 12.5)),
                const SizedBox(height: 2),
                Text('অ্যাপ থেকে বের হয়ে গেলেও ব্যাকগ্রাউন্ডে আপডেট ডাউনলোড চলবে', style: TextStyle(color: p.winMe, fontSize: 11.5, fontWeight: FontWeight.w600)),
                if (dl.isRunning) ...[
                  const SizedBox(height: 12),
                  ClipRRect(borderRadius: BorderRadius.circular(99), child: LinearProgressIndicator(value: dl.progress > 0 ? dl.progress / 100.0 : null, minHeight: 7, backgroundColor: p.pillBg, color: p.primary)),
                  const SizedBox(height: 6),
                  Text('ব্যাকগ্রাউন্ডে ডাউনলোড চলছে: ${BanglaUtils.toBangla(dl.progress)}% (v${dl.versionName})', style: TextStyle(color: p.textSecondary, fontSize: 12)),
                ],
                if (dl.isReady) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: ctrl.installDownloadedUpdate,
                      icon: const Icon(Icons.install_mobile_rounded, size: 18),
                      label: Text('ডাউনলোড রেডি (v${dl.versionName}) — ইনস্টল করুন', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                      style: ElevatedButton.styleFrom(backgroundColor: p.winMe, foregroundColor: Colors.white, elevation: 0, padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: ctrl.isCheckingUpdate ? null : () => ctrl.checkForUpdate(manual: true),
                    style: ElevatedButton.styleFrom(backgroundColor: p.primary.withOpacity(0.16), foregroundColor: p.primary, elevation: 0, padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    child: Text(ctrl.isCheckingUpdate ? 'চেক করা হচ্ছে...' : 'এখনই নতুন আপডেট চেক করুন', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // 7. Legal & Account
          ProCard(
            palette: p,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('প্রাইভেসি ও একাউন্ট', style: TextStyle(color: p.textPrimary, fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _showPrivacyPolicy,
                        style: OutlinedButton.styleFrom(side: BorderSide(color: p.border), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                        child: Text('প্রাইভেসি পলিসি', style: TextStyle(color: p.textPrimary, fontSize: 12.5)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _confirmDeleteAccount,
                        style: OutlinedButton.styleFrom(side: BorderSide(color: p.danger.withOpacity(0.5)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                        child: Text('একাউন্ট ডিলিট', style: TextStyle(color: p.danger, fontSize: 12.5, fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ElevatedButton(
                  onPressed: _confirmLogout,
                  style: ElevatedButton.styleFrom(backgroundColor: p.danger.withOpacity(0.18), foregroundColor: p.danger, elevation: 0, padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  child: const Text('লগআউট করুন', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _switchRow(String title, String sub, bool val, ValueChanged<bool> onChanged, MissYouPalette p) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(color: p.textPrimary, fontSize: 13.5, fontWeight: FontWeight.w700)),
              Text(sub, style: TextStyle(color: p.textMuted, fontSize: 11.5)),
            ],
          ),
        ),
        Switch(value: val, activeColor: p.primary, onChanged: onChanged),
      ],
    );
  }
}
