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
  final _picker = ImagePicker();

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

  Future<void> _showEditNameDialog() async {
    final ctrl = widget.controller;
    final p = ctrl.palette;
    final nameCtrl = TextEditingController(text: ctrl.myName);
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: BorderSide(color: p.border)),
        title: Text('নাম পরিবর্তন করুন', style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w700, fontSize: 17)),
        content: TextField(
          controller: nameCtrl,
          autofocus: true,
          style: TextStyle(color: p.textPrimary, fontSize: 15),
          decoration: InputDecoration(
            hintText: 'আপনার নাম লিখুন',
            hintStyle: TextStyle(color: p.textMuted),
            filled: true,
            fillColor: p.pillBg,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.border)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.border)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text('বাতিল', style: TextStyle(color: p.textMuted))),
          ProGradientButton(
            label: 'সেভ করুন',
            palette: p,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            onTap: () {
              Navigator.of(ctx).pop();
              ctrl.updateDisplayName(nameCtrl.text);
            },
          ),
        ],
      ),
    );
    nameCtrl.dispose();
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: BorderSide(color: p.border)),
        title: Text('প্রাইভেসি পলিসি', style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w700)),
        content: SingleChildScrollView(
          child: Text(
            '১. সংগৃহীত তথ্য:\nআপনার নাম, ইমেইল, প্রোফাইল ছবি এবং কাপল রুমের চ্যাট/স্কোর শুধু আপনাদের দুজনের প্রাইভেট যোগাযোগের জন্য সংরক্ষিত হয়।\n\n'
            '২. সম্পূর্ণ এনক্রিপ্টেড সুরক্ষা:\nআপনার পাঠানো প্রতিটি মেসেজ ফোনেই এনক্রিপ্ট হয়ে সার্ভারে যায় এবং শুধু পার্টনারের ফোনে খোলে।\n\n'
            '৩. ডেটা মুছে ফেলার অধিকার:\nযেকোনো সময় "একাউন্ট ডিলিট" বাটন দিয়ে স্থায়ীভাবে একাউন্ট মুছে ফেলতে পারবেন।',
            style: TextStyle(color: p.textSecondary, fontSize: 13, height: 1.55),
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text('বুঝেছি', style: TextStyle(color: p.primary, fontWeight: FontWeight.w700)))],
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: BorderSide(color: p.border)),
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: BorderSide(color: p.border)),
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

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 118),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Settings Header
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [p.primary.withOpacity(0.24), p.secondary.withOpacity(0.18)]),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: p.primary.withOpacity(0.35)),
                ),
                child: Icon(Icons.tune_rounded, color: p.primary, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('সেটিংস ও প্রোফাইল', style: TextStyle(color: p.textPrimary, fontSize: 20, fontWeight: FontWeight.w700)),
                    Text('থিম, নিরাপত্তা, কাপল রুম ও আপডেট', style: TextStyle(color: p.textSecondary, fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // GROUP 1: PROFILE HERO CARD (Clean — No Bulky Always-Open TextField!)
          ProCard(
            palette: p,
            tint: p.primary,
            padding: const EdgeInsets.all(15),
            child: Row(
              children: [
                GestureDetector(
                  onTap: _pickAvatar,
                  child: Stack(
                    children: [
                      ProfileAvatar(base64: ctrl.myPhotoBase64, url: ctrl.myPhotoUrl, size: 62, borderColor: p.primary, secondaryBorderColor: p.secondary),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(color: p.primary, shape: BoxShape.circle, border: Border.all(color: p.card, width: 2)),
                          child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 12),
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
                      Text(ctrl.myName, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.textPrimary, fontSize: 17.5, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(ctrl.myEmail, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.textSecondary, fontSize: 12)),
                      const SizedBox(height: 6),
                      GestureDetector(
                        onTap: _pickAvatar,
                        child: Text('ছবি পরিবর্তন করুন', style: TextStyle(color: p.primary, fontSize: 11.5, fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: _showEditNameDialog,
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(color: p.pillBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: p.border)),
                    child: Icon(Icons.edit_rounded, color: p.primary, size: 18),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),
          _sectionTitle('অ্যাপের থিম', p),
          const SizedBox(height: 8),

          // GROUP 2: 3 EXCLUSIVE THEMES SELECTOR
          ProCard(
            palette: p,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ...ThemeEngine.themes.map((t) {
                  final active = ctrl.themeId == t.id;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: GestureDetector(
                      onTap: () => ctrl.setThemeId(t.id),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [t.bgTop, t.bgMid, t.card],
                          ),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: active ? t.primary : t.border, width: active ? 2.0 : 1.0),
                          boxShadow: active ? [BoxShadow(color: t.primary.withOpacity(0.25), blurRadius: 14, offset: const Offset(0, 4))] : null,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(center: const Alignment(-0.3, -0.35), colors: [t.orbCenter, t.orbMid, t.orbEdge]),
                                border: Border.all(color: Colors.white.withOpacity(0.35), width: 1.2),
                                boxShadow: [BoxShadow(color: t.orbGlow.withOpacity(0.45), blurRadius: 10)],
                              ),
                              child: const Icon(Icons.favorite_rounded, color: Colors.white, size: 20),
                            ),
                            const SizedBox(width: 13),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(t.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: t.textPrimary, fontSize: 14.5, fontWeight: FontWeight.w700)),
                                      ),
                                      const SizedBox(width: 7),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                        decoration: BoxDecoration(color: t.primary.withOpacity(0.18), borderRadius: BorderRadius.circular(99)),
                                        child: Text(t.modeTag, style: TextStyle(color: t.primary, fontSize: 9.5, fontWeight: FontWeight.w700)),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Text(t.subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: t.textSecondary, fontSize: 11.5)),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: active ? t.primary : Colors.transparent,
                                border: Border.all(color: active ? t.primary : t.border, width: 1.8),
                              ),
                              child: active ? const Icon(Icons.check_rounded, color: Colors.white, size: 15) : null,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
                Divider(color: p.border, height: 14),
                _iconSwitchRow(Icons.sync_rounded, 'পার্টনারের সাথে থিম সিঙ্ক', 'থিম বদলালে দুজনের অ্যাপেই বদলে যাবে', ctrl.themeSyncEnabled, ctrl.setThemeSyncEnabled, p),
              ],
            ),
          ),

          const SizedBox(height: 18),
          _sectionTitle('কাপল রুম ও বিশেষ দিন', p),
          const SizedBox(height: 8),

          // GROUP 3: COUPLE ROOM & ANNIVERSARY
          ProCard(
            palette: p,
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  children: [
                    _leadingIcon(Icons.vpn_key_rounded, p.primary, p),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('৬ অক্ষরের কাপল রুম কোড', style: TextStyle(color: p.textSecondary, fontSize: 11.5)),
                          const SizedBox(height: 2),
                          Text(
                            ctrl.currentRoomCode.isNotEmpty ? ctrl.currentRoomCode : 'সংযুক্ত নয়',
                            style: TextStyle(fontFamily: 'LatoDisplay', color: p.textPrimary, fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: 3.5),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        if (ctrl.currentRoomCode.isEmpty) return;
                        Clipboard.setData(ClipboardData(text: ctrl.currentRoomCode));
                        ctrl.onToast?.call('কোড কপি হয়েছে: ${ctrl.currentRoomCode}');
                      },
                      icon: Icon(Icons.copy_rounded, color: p.primary, size: 19),
                      style: IconButton.styleFrom(backgroundColor: p.pillBg),
                    ),
                    const SizedBox(width: 6),
                    IconButton(
                      onPressed: () => showPairRoomModal(context, ctrl),
                      icon: Icon(Icons.swap_horiz_rounded, color: p.textPrimary, size: 20),
                      style: IconButton.styleFrom(backgroundColor: p.pillBg),
                    ),
                  ],
                ),
                Divider(color: p.border, height: 22),
                InkWell(
                  onTap: _pickAnniversary,
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        _leadingIcon(Icons.favorite_border_rounded, p.secondary, p),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('বিশেষ দিন ও অ্যানিভার্সারি', style: TextStyle(color: p.textPrimary, fontSize: 13.5, fontWeight: FontWeight.w700)),
                              Text(
                                ctrl.anniversaryDateKey.isNotEmpty ? BanglaUtils.formatDateKeyBangla(ctrl.anniversaryDateKey) : 'তারিখ সেট করতে ট্যাপ করুন',
                                style: TextStyle(color: p.textSecondary, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, color: p.textMuted),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),
          _sectionTitle('নিরাপত্তা ও নোটিফিকেশন', p),
          const SizedBox(height: 8),

          // GROUP 4: SECURITY + NOTIFICATIONS + HAPTICS UNIFIED CARD
          ProCard(
            palette: p,
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                _iconSwitchRow(Icons.fingerprint_rounded, 'বায়োমেট্রিক অ্যাপ লক', 'ফিঙ্গারপ্রিন্ট / ফেস লক / পিন সুরক্ষা', ctrl.biometricLockEnabled, ctrl.setBiometricLockEnabled, p),
                Divider(color: p.border, height: 18),
                _iconSwitchRow(Icons.screenshot_outlined, 'স্ক্রিনশট ও রেকর্ডিং ব্লক', 'গোপন চ্যাট সুরক্ষিত রাখুন', ctrl.screenshotBlockEnabled, ctrl.setScreenshotBlockEnabled, p),
                Divider(color: p.border, height: 18),
                _iconSwitchRow(Icons.account_circle_outlined, 'নোটিফিকেশনে প্রোফাইল ছবি', 'নোটিফিকেশনের বাম পাশে গোল ছবি', ctrl.notifPhotoEnabled, ctrl.setNotifPhotoEnabled, p),
                Divider(color: p.border, height: 18),
                _iconSwitchRow(Icons.vibration_rounded, 'হ্যাপটিক ভাইব্রেশন', 'বাটন ও মেসেজে সূক্ষ্ম ভাইব্রেশন', ctrl.vibrationEnabled, ctrl.setVibrationEnabled, p),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(color: p.winMe.withOpacity(0.12), borderRadius: BorderRadius.circular(12), border: Border.all(color: p.winMe.withOpacity(0.32))),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.verified_user_rounded, size: 15, color: p.winMe),
                      const SizedBox(width: 6),
                      Text('সম্পূর্ণ এনক্রিপ্টেড ও সুরক্ষিত যোগাযোগ চালু আছে', style: TextStyle(color: p.winMe, fontSize: 11.5, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: ProGlassButton(
                        label: 'ভাইব্রেশন টেস্ট',
                        icon: Icons.vibration_rounded,
                        palette: p,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                        onTap: ctrl.testVibration,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ProGlassButton(
                        label: 'পুশ টেস্ট',
                        icon: Icons.notifications_active_outlined,
                        palette: p,
                        accentColor: p.winMe,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                        onTap: () async {
                          final report = await ctrl.runPushDiagnostic();
                          if (!mounted) return;
                          showDialog(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              backgroundColor: p.card,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: p.border)),
                              title: Text('পুশ ডায়াগনস্টিক', style: TextStyle(color: p.textPrimary)),
                              content: Text(report, style: TextStyle(color: p.textSecondary, fontSize: 13)),
                              actions: [TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text('ঠিক আছে', style: TextStyle(color: p.primary)))],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),
          _sectionTitle('অ্যাপ আপডেট ও একাউন্ট', p),
          const SizedBox(height: 8),

          // GROUP 5: UPDATE & ACCOUNT CARD
          ProCard(
            palette: p,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    _leadingIcon(Icons.system_update_rounded, p.winMe, p),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('ব্যাকগ্রাউন্ড অটো-আপডেট', style: TextStyle(color: p.textPrimary, fontSize: 14, fontWeight: FontWeight.w700)),
                          Text(
                            'বর্তমান সংস্করণ: ${BanglaUtils.toBangla(ctrl.appVersionName)} (কোড ${BanglaUtils.toBangla(ctrl.appVersionCode)})',
                            style: TextStyle(color: p.textSecondary, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (dl.isRunning) ...[
                  const SizedBox(height: 12),
                  ClipRRect(borderRadius: BorderRadius.circular(99), child: LinearProgressIndicator(value: dl.progress > 0 ? dl.progress / 100.0 : null, minHeight: 7, backgroundColor: p.pillBg, color: p.primary)),
                  const SizedBox(height: 6),
                  Text('ব্যাকগ্রাউন্ডে ডাউনলোড চলছে: ${BanglaUtils.toBangla(dl.progress)}%', style: TextStyle(color: p.textSecondary, fontSize: 12)),
                ],
                if (dl.isReady) ...[
                  const SizedBox(height: 12),
                  ProGradientButton(
                    label: 'আপডেট রেডি (${BanglaUtils.toBangla(dl.versionName)}) — ইনস্টল করুন',
                    icon: Icons.install_mobile_rounded,
                    palette: p,
                    startColor: p.winMe,
                    endColor: Color.lerp(p.winMe, Colors.teal, 0.35),
                    onTap: ctrl.installDownloadedUpdate,
                  ),
                ],
                const SizedBox(height: 12),
                ProGlassButton(
                  label: ctrl.isCheckingUpdate ? 'আপডেট খোঁজা হচ্ছে...' : 'নতুন আপডেট চেক করুন',
                  icon: Icons.refresh_rounded,
                  palette: p,
                  accentColor: p.primary,
                  onTap: ctrl.isCheckingUpdate ? null : () => ctrl.checkForUpdate(manual: true),
                ),
                Divider(color: p.border, height: 24),
                Row(
                  children: [
                    Expanded(
                      child: ProGlassButton(
                        label: 'প্রাইভেসি পলিসি',
                        icon: Icons.shield_outlined,
                        palette: p,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
                        onTap: _showPrivacyPolicy,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ProGlassButton(
                        label: 'একাউন্ট ডিলিট',
                        icon: Icons.delete_outline_rounded,
                        palette: p,
                        accentColor: p.danger,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
                        onTap: _confirmDeleteAccount,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ProGlassButton(
                  label: 'লগআউট করুন',
                  icon: Icons.logout_rounded,
                  palette: p,
                  accentColor: p.danger,
                  onTap: _confirmLogout,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String text, MissYouPalette p) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text,
        style: TextStyle(color: p.textSecondary, fontSize: 12.5, fontWeight: FontWeight.w700, letterSpacing: 0.3),
      ),
    );
  }

  Widget _leadingIcon(IconData icon, Color accent, MissYouPalette p) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: accent.withOpacity(0.16),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: accent.withOpacity(0.28)),
      ),
      child: Icon(icon, color: accent, size: 19),
    );
  }

  Widget _iconSwitchRow(IconData icon, String title, String sub, bool val, ValueChanged<bool> onChanged, MissYouPalette p) {
    return Row(
      children: [
        _leadingIcon(icon, val ? p.primary : p.textMuted, p),
        const SizedBox(width: 12),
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
