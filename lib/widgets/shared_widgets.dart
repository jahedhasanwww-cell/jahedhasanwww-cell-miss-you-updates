import 'dart:collection';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../core/bangla_utils.dart';
import '../core/native_bridge.dart';
import '../core/theme_engine.dart';
import '../state/miss_you_controller.dart';

final LinkedHashMap<int, Uint8List> _b64ImageCache = LinkedHashMap<int, Uint8List>();

Uint8List? decodeBase64Image(String raw) {
  if (raw.trim().isEmpty) return null;
  final key = Object.hash(raw.length, raw.substring(0, raw.length > 32 ? 32 : raw.length), raw.substring(raw.length > 16 ? raw.length - 16 : 0));
  final cached = _b64ImageCache[key];
  if (cached != null) return cached;
  try {
    final clean = raw.contains('base64,') ? raw.split('base64,').last : raw;
    final bytes = base64Decode(clean);
    if (_b64ImageCache.length >= 45) {
      _b64ImageCache.remove(_b64ImageCache.keys.first);
    }
    _b64ImageCache[key] = bytes;
    return bytes;
  } catch (_) {
    return null;
  }
}

class ProfileAvatar extends StatelessWidget {
  final String base64;
  final String url;
  final double size;
  final Color borderColor;
  final Color? secondaryBorderColor;
  final bool showOnlineDot;
  final bool isOnline;

  const ProfileAvatar({
    super.key,
    required this.base64,
    required this.url,
    this.size = 48,
    required this.borderColor,
    this.secondaryBorderColor,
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
            padding: const EdgeInsets.all(2.4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [borderColor, secondaryBorderColor ?? borderColor.withOpacity(0.5)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: borderColor.withOpacity(0.28),
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: ClipOval(child: inner),
          ),
          if (showOnlineDot && isOnline)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: const Color(0xFF34D399),
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFF131130), width: 2.2),
                  boxShadow: [
                    BoxShadow(color: const Color(0xFF34D399).withOpacity(0.6), blurRadius: 6),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      color: const Color(0xFF28244E),
      alignment: Alignment.center,
      child: Icon(Icons.person_rounded, size: size * 0.52, color: Colors.white70),
    );
  }
}

/// Sculpted Multi-Tone Glass Card Frame
class ProCard extends StatelessWidget {
  final Widget child;
  final MissYouPalette palette;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final Color? tint;
  final double? radius;

  const ProCard({
    super.key,
    required this.child,
    required this.palette,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.tint,
    this.radius,
  });

  @override
  Widget build(BuildContext context) {
    final r = radius ?? palette.cardRadius;
    final topColor = tint != null
        ? Color.lerp(palette.cardElevated, tint, palette.isLight ? 0.08 : 0.14)!
        : palette.cardElevated;
    final bottomColor = tint != null
        ? Color.lerp(palette.card, tint, palette.isLight ? 0.04 : 0.07)!
        : palette.card;

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(r),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            palette.isLight ? palette.border.withOpacity(0.9) : Colors.white.withOpacity(0.16),
            palette.border.withOpacity(0.45),
            tint != null ? tint!.withOpacity(0.32) : palette.border.withOpacity(0.55),
          ],
        ),
        boxShadow: palette.isLight
            ? [
                BoxShadow(
                  color: palette.primary.withOpacity(0.08),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ]
            : [
                BoxShadow(
                  color: Colors.black.withOpacity(0.30),
                  blurRadius: 22,
                  offset: const Offset(0, 10),
                ),
              ],
      ),
      padding: const EdgeInsets.all(1.15),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(r - 1.15),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [topColor, bottomColor],
          ),
        ),
        child: child,
      ),
    );
  }
}

/// Refined Gradient Primary Action Button
class ProGradientButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final MissYouPalette palette;
  final Color? startColor;
  final Color? endColor;
  final EdgeInsetsGeometry padding;

  const ProGradientButton({
    super.key,
    required this.label,
    required this.palette,
    this.icon,
    this.onTap,
    this.startColor,
    this.endColor,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
  });

  @override
  Widget build(BuildContext context) {
    final c1 = startColor ?? palette.primary;
    final c2 = endColor ?? palette.secondary;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Ink(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: onTap == null ? [c1.withOpacity(0.45), c2.withOpacity(0.45)] : [c1, c2],
            ),
            border: Border.all(color: Colors.white.withOpacity(0.24), width: 1),
            boxShadow: onTap == null
                ? null
                : [BoxShadow(color: c1.withOpacity(0.30), blurRadius: 14, offset: const Offset(0, 5))],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, color: Colors.white, size: 18),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Refined Outlined Soft Glass Button
class ProGlassButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final MissYouPalette palette;
  final Color? accentColor;
  final EdgeInsetsGeometry padding;

  const ProGlassButton({
    super.key,
    required this.label,
    required this.palette,
    this.icon,
    this.onTap,
    this.accentColor,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
  });

  @override
  Widget build(BuildContext context) {
    final fg = accentColor ?? palette.textPrimary;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: accentColor != null ? accentColor!.withOpacity(0.12) : palette.pillBg,
            border: Border.all(
              color: accentColor != null ? accentColor!.withOpacity(0.36) : palette.border,
              width: 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, color: fg, size: 17),
                const SizedBox(width: 7),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: fg, fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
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
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24), side: BorderSide(color: p.border)),
      title: Text('কাপল রুম সংযোগ করুন', style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w700, fontSize: 18)),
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
          const SizedBox(height: 14),
          ProGradientButton(
            label: 'কোড দিয়ে যুক্ত হোন',
            icon: Icons.link_rounded,
            palette: p,
            onTap: () {
              final c = codeCtrl.text.trim().toUpperCase();
              if (c.length != 6) {
                ctrl.onToast?.call('সঠিক ৬ অক্ষরের কোড লিখুন');
                return;
              }
              Navigator.of(ctx).pop();
              ctrl.connectByRoomCode(c, createNew: false);
            },
          ),
          const SizedBox(height: 8),
          ProGlassButton(
            label: 'নতুন রুম তৈরি করুন',
            icon: Icons.add_rounded,
            palette: p,
            onTap: () {
              Navigator.of(ctx).pop();
              ctrl.connectByRoomCode('', createNew: true);
            },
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
        child: ProCard(
          palette: p,
          tint: p.primary,
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [p.primary.withOpacity(0.24), p.secondary.withOpacity(0.18)]),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: p.primary.withOpacity(0.35)),
                    ),
                    child: Icon(Icons.system_update_rounded, color: p.primary, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('নতুন আপডেট পাওয়া গেছে', style: TextStyle(color: p.textPrimary, fontSize: 16.5, fontWeight: FontWeight.w700)),
                        Text(
                          'সংস্করণ ${BanglaUtils.toBangla(controller.appVersionName)} → ${BanglaUtils.toBangla(upd.versionName)}',
                          style: TextStyle(color: p.primary, fontSize: 12.5, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: p.pillBg, borderRadius: BorderRadius.circular(14), border: Border.all(color: p.border)),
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
                  'এই পপ-আপ বা অ্যাপ বন্ধ করলেও ডাউনলোড চলবে এবং শেষে নোটিফিকেশন পাবেন।',
                  style: TextStyle(color: p.textMuted, fontSize: 11.5),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 14),
                ProGlassButton(
                  label: 'ব্যাকগ্রাউন্ডে চলুক (বন্ধ করুন)',
                  palette: p,
                  onTap: controller.dismissUpdateDialog,
                ),
              ] else if (isReadyForThisVer) ...[
                ProGradientButton(
                  label: 'ডাউনলোড সম্পন্ন — এখনই ইনস্টল করুন',
                  icon: Icons.install_mobile_rounded,
                  palette: p,
                  startColor: p.winMe,
                  endColor: Color.lerp(p.winMe, Colors.teal, 0.35),
                  onTap: controller.installDownloadedUpdate,
                ),
                if (!upd.forceUpdate) ...[
                  const SizedBox(height: 8),
                  TextButton(onPressed: controller.dismissUpdateDialog, child: Text('পরে ইনস্টল করবো', style: TextStyle(color: p.textMuted))),
                ],
              ] else ...[
                ProGradientButton(
                  label: 'ব্যাকগ্রাউন্ডে ডাউনলোড শুরু করুন',
                  icon: Icons.download_rounded,
                  palette: p,
                  onTap: controller.startBackgroundUpdateDownload,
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
