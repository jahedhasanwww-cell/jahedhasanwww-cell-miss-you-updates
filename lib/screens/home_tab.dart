import 'dart:math';
import 'package:flutter/material.dart';
import '../core/app_config.dart';
import '../core/bangla_utils.dart';
import '../core/theme_engine.dart';
import '../models/app_models.dart';
import '../state/miss_you_controller.dart';
import '../widgets/shared_widgets.dart';

class HomeTab extends StatefulWidget {
  final MissYouController controller;
  const HomeTab({super.key, required this.controller});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> with TickerProviderStateMixin {
  late final AnimationController _bounceCtrl;
  late final AnimationController _shakeCtrl;

  static const _moods = ['🥰 খুশি', '🥺 মিস করছি', '❤️ রোমান্টিক', '💼 ব্যস্ত', '🍽️ খাচ্ছি', '😴 ঘুম আসছে'];
  static const _quickMsgs = ['❤️ ভালোবাসি', '🥺 খুব মিস করছি', '🍽️ খেয়েছো?', '📞 কল দাও', '🌙 শুভ রাত্রি'];

  @override
  void initState() {
    super.initState();
    _bounceCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 220));
    _shakeCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 300));
  }

  @override
  void dispose() {
    _bounceCtrl.dispose();
    _shakeCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleMissTap() async {
    final ctrl = widget.controller;
    if (ctrl.currentRoomId.isEmpty) {
      await showPairRoomModal(context, ctrl);
      return;
    }
    final sent = await ctrl.tapMissYou();
    if (sent) {
      _bounceCtrl.forward(from: 0);
    } else {
      _shakeCtrl.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final p = ctrl.palette;
    final today = ctrl.todayStat;
    final yesterday = ctrl.yesterdayStat;
    final anniv = ctrl.anniversaryDateKey.isNotEmpty ? BanglaUtils.computeAnniversaryInfo(ctrl.anniversaryDateKey) : null;
    final used = ctrl.myClicksThisHour;
    final remaining = ctrl.remainingClicksThisHour;
    final progress = used / AppConfig.maxClicksPerHour;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 108),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ProCard(
            palette: p,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    GestureDetector(
                      onTap: () {
                        if (ctrl.partnerPhotoBase64.isNotEmpty) showFullPhotoModal(context, ctrl, ctrl.partnerPhotoBase64);
                      },
                      child: ProfileAvatar(
                        base64: ctrl.partnerPhotoBase64,
                        url: ctrl.partnerPhotoUrl,
                        size: 54,
                        borderColor: p.primary,
                        showOnlineDot: true,
                        isOnline: ctrl.partnerOnline,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(ctrl.partnerName, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.textPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 2),
                          Text('মোট মিস ইউ: ${BanglaUtils.toBangla(ctrl.totalMissCount)} বার', style: TextStyle(color: p.textSecondary, fontSize: 12.5)),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: (ctrl.partnerUid.isNotEmpty ? p.winMe : p.textMuted).withOpacity(0.14),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: (ctrl.partnerUid.isNotEmpty ? p.winMe : p.textMuted).withOpacity(0.35)),
                      ),
                      child: Text(
                        ctrl.partnerOnline ? '• অনলাইন' : (ctrl.partnerUid.isNotEmpty ? '• কানেক্টেড' : 'অপেক্ষায়'),
                        style: TextStyle(color: ctrl.partnerUid.isNotEmpty ? p.winMe : p.textMuted, fontSize: 11, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                if (ctrl.partnerMood.isNotEmpty || anniv != null) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (ctrl.partnerMood.isNotEmpty) _miniPill('মুড: ${ctrl.partnerMood}', p),
                      if (anniv != null) _miniPill(anniv.shortBadge, p, accent: p.primary),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (ctrl.currentRoomId.isEmpty) ...[
            const SizedBox(height: 12),
            ProCard(
              palette: p,
              tint: p.primary,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('পার্টনার কানেক্ট করুন', style: TextStyle(color: p.textPrimary, fontSize: 15, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text('৬ অক্ষরের কোড দিয়ে দুজনে যুক্ত হোন', style: TextStyle(color: p.textSecondary, fontSize: 12)),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () => showPairRoomModal(context, ctrl),
                    style: ElevatedButton.styleFrom(backgroundColor: p.primary, foregroundColor: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    child: const Text('যুক্ত হোন', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
          ],
          if (yesterday != null && !ctrl.yesterdayBannerDismissed) ...[
            const SizedBox(height: 12),
            ProCard(
              palette: p,
              tint: p.winTie,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  const Text('🏆', style: TextStyle(fontSize: 22)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          yesterday.winner == DayWinner.me
                              ? 'গতকালের ২৪ ঘন্টায় আপনি জিতেছেন!'
                              : (yesterday.winner == DayWinner.partner ? 'গতকালের ২৪ ঘন্টায় ${ctrl.partnerName} জিতেছে!' : 'গতকালের স্কোর সমান ছিল!'),
                          style: TextStyle(color: p.textPrimary, fontSize: 13.5, fontWeight: FontWeight.w700),
                        ),
                        Text('স্কোর: আপনি ${BanglaUtils.toBangla(yesterday.myCount)} — ${ctrl.partnerName} ${BanglaUtils.toBangla(yesterday.partnerCount)}', style: TextStyle(color: p.textSecondary, fontSize: 12)),
                      ],
                    ),
                  ),
                  IconButton(onPressed: ctrl.dismissYesterdayBanner, icon: Icon(Icons.close_rounded, size: 18, color: p.textMuted)),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          ProCard(
            palette: p,
            tint: p.primary,
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('আজকের ২৪ ঘন্টার স্কোর', style: TextStyle(color: p.textPrimary, fontSize: 14, fontWeight: FontWeight.w700)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: p.pillBg, borderRadius: BorderRadius.circular(99)),
                      child: Text('বাকি ${ctrl.clock.dayFormattedHHMMSS}', style: TextStyle(color: p.textSecondary, fontSize: 11.5, fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        children: [
                          Text('আপনি', style: TextStyle(color: p.textSecondary, fontSize: 12.5)),
                          const SizedBox(height: 4),
                          Text(BanglaUtils.toBangla(today.myCount), style: TextStyle(color: p.winMe, fontSize: 32, fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(color: p.pillBg, shape: BoxShape.circle, border: Border.all(color: p.border)),
                      alignment: Alignment.center,
                      child: Text('VS', style: TextStyle(fontFamily: 'LatoDisplay', color: p.textMuted, fontSize: 11, fontWeight: FontWeight.w700)),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          Text(ctrl.partnerName, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.textSecondary, fontSize: 12.5)),
                          const SizedBox(height: 4),
                          Text(BanglaUtils.toBangla(today.partnerCount), style: TextStyle(color: p.winPartner, fontSize: 32, fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  today.total == 0
                      ? 'আজকের প্রথম মিস ইউ পাঠান'
                      : (today.myCount > today.partnerCount
                          ? '২৪ ঘন্টা চলছে — এখন আপনি এগিয়ে আছেন'
                          : (today.partnerCount > today.myCount ? '২৪ ঘন্টা চলছে — ${ctrl.partnerName} এগিয়ে আছে' : '২৪ ঘন্টা চলছে — দুজনের স্কোর সমান!')),
                  style: TextStyle(color: p.textSecondary, fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Center(
            child: AnimatedBuilder(
              animation: Listenable.merge([_bounceCtrl, _shakeCtrl]),
              builder: (_, child) {
                final bounce = 1.0 - sin(_bounceCtrl.value * pi) * 0.08;
                final shakeX = sin(_shakeCtrl.value * pi * 4) * 10;
                return Transform.translate(offset: Offset(shakeX, 0), child: Transform.scale(scale: bounce, child: child));
              },
              child: GestureDetector(
                onTap: _handleMissTap,
                child: SizedBox(
                  width: 224,
                  height: 224,
                  child: CustomPaint(
                    painter: _LoveRingPainter(progress: progress, trackColor: p.border, startColor: p.primary, endColor: p.secondary),
                    child: Center(
                      child: Container(
                        width: 192,
                        height: 192,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: remaining > 0
                              ? LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [p.primary, p.secondary])
                              : LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [Color.lerp(p.primary, p.card, 0.52)!, Color.lerp(p.secondary, p.card, 0.58)!],
                                ),
                          boxShadow: [BoxShadow(color: p.primary.withOpacity(remaining > 0 ? 0.32 : 0.14), blurRadius: 28, offset: const Offset(0, 10))],
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.favorite_rounded, color: Colors.white, size: 46),
                            const SizedBox(height: 6),
                            Text(
                              remaining > 0 ? 'Miss You' : '${BanglaUtils.toBangla(AppConfig.maxClicksPerHour)}/${BanglaUtils.toBangla(AppConfig.maxClicksPerHour)} পূর্ণ',
                              style: const TextStyle(fontFamily: 'LatoDisplay', color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              remaining > 0
                                  ? 'ব্যবহৃত: ${BanglaUtils.toBangla(used)}/১০ • বাকি: ${BanglaUtils.toBangla(remaining)}'
                                  : 'নতুন ক্লিক: ${ctrl.clock.hourFormattedMMSS} পর',
                              style: TextStyle(color: Colors.white.withOpacity(0.92), fontSize: 11.5, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: Column(
              children: [
                _miniPill(
                  remaining > 0
                      ? 'এই ঘন্টায় ${BanglaUtils.toBangla(used)}/১০ ব্যবহৃত • রিসেট: ${ctrl.clock.hourFormattedMMSS}'
                      : 'এই ঘন্টার ১০/১০ শেষ • রিসেট: ${ctrl.clock.hourFormattedMMSS}',
                  p,
                  accent: remaining == 0 ? p.winPartner : null,
                ),
                const SizedBox(height: 8),
                _miniPill(ctrl.lastMissStatus, p),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Text('আপনার এখনকার মুড (পার্টনার দেখতে পাবে)', style: TextStyle(color: p.textPrimary, fontSize: 14, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _moods.map((m) {
                final active = ctrl.myMood == m;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => ctrl.setMood(m),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                      decoration: BoxDecoration(color: active ? p.primary : p.card, borderRadius: BorderRadius.circular(99), border: Border.all(color: active ? p.primary : p.border)),
                      child: Text(m, style: TextStyle(color: active ? Colors.white : p.textSecondary, fontSize: 13, fontWeight: active ? FontWeight.w700 : FontWeight.w500)),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 20),
          Text('এক-ট্যাপে কুইক মেসেজ পাঠান', style: TextStyle(color: p.textPrimary, fontSize: 14, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _quickMsgs.map((q) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () {
                      if (ctrl.currentRoomId.isEmpty) {
                        showPairRoomModal(context, ctrl);
                        return;
                      }
                      ctrl.sendChatMessage(text: q, type: 'quick');
                      ctrl.onToast?.call('পাঠানো হয়েছে: $q');
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                      decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(99), border: Border.all(color: p.border)),
                      child: Text(q, style: TextStyle(color: p.textPrimary, fontSize: 13, fontWeight: FontWeight.w600)),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniPill(String text, MissYouPalette p, {Color? accent}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: accent != null ? accent.withOpacity(0.13) : p.pillBg,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: accent != null ? accent.withOpacity(0.35) : p.border),
      ),
      child: Text(text, style: TextStyle(color: accent ?? p.textSecondary, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }
}

class _LoveRingPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color startColor;
  final Color endColor;

  _LoveRingPainter({required this.progress, required this.trackColor, required this.startColor, required this.endColor});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 6;

    final trackPaint = Paint()..color = trackColor..style = PaintingStyle.stroke..strokeWidth = 6;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress > 0) {
      final rect = Rect.fromCircle(center: center, radius: radius);
      final arcPaint = Paint()
        ..shader = SweepGradient(startAngle: -pi / 2, endAngle: 1.5 * pi, colors: [startColor, endColor, startColor]).createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 6.5;
      canvas.drawArc(rect, -pi / 2, 2 * pi * progress.clamp(0.0, 1.0), false, arcPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _LoveRingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.startColor != startColor || oldDelegate.trackColor != trackColor;
}
