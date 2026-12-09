import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../core/bangla_utils.dart';
import '../core/native_bridge.dart';
import '../core/theme_engine.dart';
import '../state/miss_you_controller.dart';

Uint8List? decodeBase64Image(String raw) {
  if (raw.trim().isEmpty) return null;
  try {
    final clean = raw.contains('base64,') ? raw.split('base64,').last : raw;
    return base64Decode(clean);
  } catch (_) {
    return null;
  }
}

class ProfileAvatar extends StatelessWidget {
  final String base64;
  final String url;
  final double size;
  final Color borderColor;
  final bool showOnlineDot;
  final bool isOnline;

  const ProfileAvatar({
    super.key,
    required this.base64,
    required this.url,
    this.size = 48,
    required this.borderColor,
    this.showOnlineDot = false,
    this.isOnline = false,
  });

  @override
  Widget build(BuildContext context) {
    final bytes = decodeBase64Image(base64);
    Widget inner;
    if (bytes != null) {
      inner = Image.memory(bytes, fit: BoxFit.cover, width: size, height: size, gaplessPlayback: true);
    } else if (url.startsWith('http')) {
      inner = Image.network(url, fit: BoxFit.cover, width: size, height: size, errorBuilder: (_, __, ___) => _placeholder());
    } else {
      inner = _placeholder();
    }

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: [borderColor, borderColor.withOpacity(0.45)], begin: Alignment.topLeft, end: Alignment.bottomRight),
            ),
            child: ClipOval(child: inner),
          ),
          if (showOnlineDot && isOnline)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: 13,
                height: 13,
                decoration: BoxDecoration(
                  color: const Color(0xFF34D399),
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFF0E1118), width: 2),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      color: const Color(0xFF232A3B),
      alignment: Alignment.center,
      child: Icon(Icons.person_rounded, size: size * 0.52, color: Colors.white60),
    );
  }
}

class ProCard extends StatelessWidget {
  final Widget child;
  final MissYouPalette palette;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final Color? tint;

  const ProCard({
    super.key,
    required this.child,
    required this.palette,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.tint,
  });

  @override
  Widget build(BuildContext context) {
    final bg = tint != null ? Color.lerp(palette.card, tint, palette.isLight ? 0.06 : 0.12)! : palette.card;
    return Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(palette.cardRadius),
        border: Border.all(color: palette.border, width: 1),
        boxShadow: palette.isLight
            ? [BoxShadow(color: const Color(0xFF141B2D).withOpacity(0.05), blurRadius: 16, offset: const Offset(0, 6))]
            : [BoxShadow(color: Colors.black.withOpacity(0.24), blurRadius: 18, offset: const Offset(0, 8))],
      ),
      child: child,
    );
  }
}

Future<void> showPairRoomModal(BuildContext context, MissYouController ctrl) async {
  final codeCtrl = TextEditingController();
  final p = ctrl.palette;
  await showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: p.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: BorderSide(color: p.border)),
      title: Text('কাপল রুম কানেক্ট করুন', style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w700, fontSize: 18)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('নতুন ৬ অক্ষরের কোড তৈরি করুন অথবা পার্টনারের দেওয়া কোডটি নিচে লিখে যুক্ত হোন।', style: TextStyle(color: p.textSecondary, fontSize: 13)),
          const SizedBox(height: 14),
          TextField(
            controller: codeCtrl,
            textCapitalization: TextCapitalization.characters,
            maxLength: 6,
            textAlign: TextAlign.center,
            style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w700, letterSpacing: 4, fontSize: 18),
            decoration: InputDecoration(
              counterText: '',
              hintText: '৬ অক্ষরের কোড',
              hintStyle: TextStyle(color: p.textMuted, letterSpacing: 1, fontSize: 14),
              filled: true,
              fillColor: p.pillBg,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.border)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.border)),
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () {
              final c = codeCtrl.text.trim().toUpperCase();
              if (c.length != 6) {
                ctrl.onToast?.call('সঠিক ৬ অক্ষরের কোড লিখুন');
                return;
              }
              Navigator.of(ctx).pop();
              ctrl.connectByRoomCode(c, createNew: false);
            },
            style: ElevatedButton.styleFrom(backgroundColor: p.primary, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: const Text('কোড দিয়ে যুক্ত হোন', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              ctrl.connectByRoomCode('', createNew: true);
            },
            style: OutlinedButton.styleFrom(side: BorderSide(color: p.border), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: Text('নতুন রুম তৈরি করুন', style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    ),
  );
  codeCtrl.dispose();
}

Future<void> showFullPhotoModal(BuildContext context, MissYouController ctrl, String base64) async {
  final bytes = decodeBase64Image(base64);
  if (bytes == null) return;
  await showDialog(
    context: context,
    barrierColor: Colors.black.withOpacity(0.92),
    builder: (ctx) => Stack(
      children: [
        Center(child: InteractiveViewer(minScale: 0.7, maxScale: 4.0, child: Image.memory(bytes, fit: BoxFit.contain))),
        Positioned(
          top: 40,
          right: 16,
          child: Row(
            children: [
              IconButton(
                onPressed: () async {
                  final ok = await NativeBridge.saveImageToGallery(base64);
                  ctrl.onToast?.call(ok ? 'ছবিটি গ্যালারিতে সেভ হয়েছে' : 'ছবি সেভ করা যায়নি');
                },
                icon: const Icon(Icons.download_rounded, color: Colors.white),
                style: IconButton.styleFrom(backgroundColor: Colors.white12),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: () => Navigator.of(ctx).pop(),
                icon: const Icon(Icons.close_rounded, color: Colors.white),
                style: IconButton.styleFrom(backgroundColor: Colors.white12),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class BackgroundUpdateBannerModal extends StatelessWidget {
  final MissYouController controller;
  const BackgroundUpdateBannerModal({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final p = controller.palette;
    final upd = controller.availableUpdate;
    final dl = controller.downloadStatus;
    if (upd == null) return const SizedBox.shrink();

    final isReadyForThisVer = dl.isReady && (dl.versionName.isEmpty || dl.versionName == upd.versionName);

    return Container(
      color: Colors.black.withOpacity(0.65),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 22),
      child: Material(
        color: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: p.primary.withOpacity(0.45)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(color: p.primary.withOpacity(0.16), borderRadius: BorderRadius.circular(14)),
                    child: Icon(Icons.system_update_rounded, color: p.primary, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('নতুন আপডেট পাওয়া গেছে', style: TextStyle(color: p.textPrimary, fontSize: 16.5, fontWeight: FontWeight.w700)),
                        Text('v${controller.appVersionName} → v${upd.versionName}', style: TextStyle(color: p.primary, fontSize: 12.5, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: p.pillBg, borderRadius: BorderRadius.circular(14)),
                child: Text(upd.changelog, style: TextStyle(color: p.textSecondary, fontSize: 13, height: 1.45)),
              ),
              const SizedBox(height: 14),
              if (dl.isRunning) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: dl.progress > 0 ? dl.progress / 100.0 : null,
                    minHeight: 7,
                    backgroundColor: p.pillBg,
                    color: p.primary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'ব্যাকগ্রাউন্ডে ডাউনলোড চলছে: ${BanglaUtils.toBangla(dl.progress)}% (${BanglaUtils.formatMbBangla(dl.downloadedBytes)})',
                  style: TextStyle(color: p.textSecondary, fontSize: 12),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  'আপনি চাইলে এখন এই পপ-আপ বা অ্যাপ বন্ধ করলেও ডাউনলোড চলতে থাকবে এবং শেষে নোটিফিকেশন পাবেন।',
                  style: TextStyle(color: p.textMuted, fontSize: 11.5),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 14),
                OutlinedButton(
                  onPressed: controller.dismissUpdateDialog,
                  style: OutlinedButton.styleFrom(side: BorderSide(color: p.border), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                  child: Text('ব্যাকগ্রাউন্ডে চলুক (বন্ধ করুন)', style: TextStyle(color: p.textPrimary)),
                ),
              ] else if (isReadyForThisVer) ...[
                ElevatedButton.icon(
                  onPressed: controller.installDownloadedUpdate,
                  icon: const Icon(Icons.install_mobile_rounded, size: 19),
                  label: const Text('ডাউনলোড সম্পন্ন — এখনই ইনস্টল করুন', style: TextStyle(fontWeight: FontWeight.w700)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: p.winMe,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
                if (!upd.forceUpdate) ...[
                  const SizedBox(height: 8),
                  TextButton(onPressed: controller.dismissUpdateDialog, child: Text('পরে ইনস্টল করবো', style: TextStyle(color: p.textMuted))),
                ],
              ] else ...[
                ElevatedButton.icon(
                  onPressed: controller.startBackgroundUpdateDownload,
                  icon: const Icon(Icons.download_rounded, size: 19),
                  label: const Text('ব্যাকগ্রাউন্ডে ডাউনলোড শুরু করুন', style: TextStyle(fontWeight: FontWeight.w700)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: p.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
                if (!upd.forceUpdate) ...[
                  const SizedBox(height: 8),
                  TextButton(onPressed: controller.dismissUpdateDialog, child: Text('পরে আপডেট করবো', style: TextStyle(color: p.textMuted))),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}
