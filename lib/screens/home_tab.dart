import 'dart:math';
import 'package:flutter/material.dart';
import '../core/app_config.dart';
import '../core/bangla_utils.dart';
import '../core/theme_engine.dart';
import '../models/app_models.dart';
import '../state/miss_you_controller.dart';
import '../widgets/shared_widgets.dart';

class _FloatingHeart {
  final int id;
  final double startX;
  final double driftX;
  final double size;
  final AnimationController controller;

  _FloatingHeart({
    required this.id,
    required this.startX,
    required this.driftX,
    required this.size,
    required this.controller,
  });
}

class HomeTab extends StatefulWidget {
  final MissYouController controller;
  const HomeTab({super.key, required this.controller});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> with TickerProviderStateMixin {
  late final AnimationController _breathCtrl;
  late final AnimationController _bounceCtrl;
  late final AnimationController _shakeCtrl;
  late final AnimationController _rippleCtrl;

  bool _isPressed = false;
  int _heartCounter = 0;
  final List<_FloatingHeart> _hearts = [];
  final Random _rnd = Random();

  static const _moods = ['🥰 খুশি', '🥺 মিস করছি', '❤️ রোমান্টিক', '💼 ব্যস্ত', '🍽️ খাচ্ছি', '😴 ঘুম আসছে'];
  static const _quickMsgs = ['❤️ ভালোবাসি', '🥺 খুব মিস করছি', '🍽️ খেয়েছো?', '📞 কল দাও', '🌙 শুভ রাত্রি'];

  @override
  void initState() {
    super.initState();
    _breathCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))
      ..repeat(reverse: true);
    _bounceCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 280));
    _shakeCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 320));
    _rippleCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 680));
  }

  @override
  void dispose() {
    _breathCtrl.dispose();
    _bounceCtrl.dispose();
    _shakeCtrl.dispose();
    _rippleCtrl.dispose();
    for (final h in _hearts) {
      h.controller.dispose();
    }
    super.dispose();
  }

  void _spawnFloatingHearts() {
    for (int i = 0; i < 3; i++) {
      final ac = AnimationController(
        vsync: this,
        duration: Duration(milliseconds: 850 + _rnd.nextInt(320)),
      );
      final heart = _FloatingHeart(
        id: ++_heartCounter,
        startX: (_rnd.nextDouble() - 0.5) * 86,
        driftX: (_rnd.nextDouble() - 0.5) * 44,
        size: 16 + _rnd.nextDouble() * 10,
        controller: ac,
      );
      setState(() => _hearts.add(heart));
      ac.forward().then((_) {
        if (!mounted) return;
        setState(() => _hearts.removeWhere((h) => h.id == heart.id));
        ac.dispose();
      });
    }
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
      _rippleCtrl.forward(from: 0);
      _spawnFloatingHearts();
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

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 126),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!ctrl.isConnected) ...[
            Center(
              child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: p.winTie.withOpacity(0.16),
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: p.winTie.withOpacity(0.45)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.cloud_off_rounded, size: 14, color: p.winTie),
                    const SizedBox(width: 6),
                    Text(
                      'অফলাইন মোড — ক্যাশ করা ডেটা দেখাচ্ছে',
                      style: TextStyle(color: p.winTie, fontSize: 11.5, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ),
          ],

          // 1. Partner Status Header Card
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
                        isOnline: ctrl.partnerOnline && ctrl.isConnected,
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
                        (ctrl.partnerOnline && ctrl.isConnected)
                            ? '• অনলাইন'
                            : (ctrl.partnerUid.isNotEmpty ? '• কানেক্টেড' : 'অপেক্ষায়'),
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

          // 2. Today's 24-Hour Live Scoreboard Card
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
                      decoration: BoxDecoration(color: p.pillBg, borderRadius: BorderRadius.circular(99), border: Border.all(color: p.border)),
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
                      width: 38,
                      height: 38,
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

          // 3. Luxury 3D Jewel-Glass Orb "Miss You" Button with 10-Segment Crystal Ring!
          Center(
            child: SizedBox(
              width: 274,
              height: 274,
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  // Breathing Ambient Aura Behind Orb
                  AnimatedBuilder(
                    animation: _breathCtrl,
                    builder: (_, __) {
                      final breathScale = 0.94 + (_breathCtrl.value * 0.12);
                      final breathAlpha = (remaining > 0 ? 0.24 : 0.10) + (_breathCtrl.value * 0.14);
                      return Transform.scale(
                        scale: breathScale,
                        child: Container(
                          width: 244,
                          height: 244,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                p.orbGlow.withOpacity(breathAlpha),
                                p.secondary.withOpacity(breathAlpha * 0.45),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),

                  // Expanding Shockwave Ripple Ring on Every Tap
                  AnimatedBuilder(
                    animation: _rippleCtrl,
                    builder: (_, __) {
                      if (!_rippleCtrl.isAnimating && _rippleCtrl.value == 0) {
                        return const SizedBox.shrink();
                      }
                      final t = Curves.easeOutCubic.transform(_rippleCtrl.value);
                      final opacity = (1.0 - t).clamp(0.0, 1.0);
                      return Opacity(
                        opacity: opacity * 0.85,
                        child: Container(
                          width: 196 + (t * 84),
                          height: 196 + (t * 84),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: p.ringActiveStart,
                              width: 3.0 * (1.0 - t * 0.6),
                            ),
                          ),
                        ),
                      );
                    },
                  ),

                  // 10-Segment Crystal Ring + 3D Jewel-Glass Orb Body
                  AnimatedBuilder(
                    animation: Listenable.merge([_bounceCtrl, _shakeCtrl, _breathCtrl]),
                    builder: (_, child) {
                      final spring = 1.0 - sin(_bounceCtrl.value * pi) * 0.075;
                      final pressScale = _isPressed ? 0.95 : 1.0;
                      final shakeX = sin(_shakeCtrl.value * pi * 4) * 10;
                      return Transform.translate(
                        offset: Offset(shakeX, 0),
                        child: Transform.scale(scale: spring * pressScale, child: child),
                      );
                    },
                    child: GestureDetector(
                      onTapDown: (_) => setState(() => _isPressed = true),
                      onTapUp: (_) {
                        setState(() => _isPressed = false);
                        _handleMissTap();
                      },
                      onTapCancel: () => setState(() => _isPressed = false),
                      child: SizedBox(
                        width: 242,
                        height: 242,
                        child: CustomPaint(
                          painter: _CrystalSegmentsPainter(
                            filledSegments: used,
                            totalSegments: AppConfig.maxClicksPerHour,
                            activeStart: p.ringActiveStart,
                            activeEnd: p.ringActiveEnd,
                            trackColor: p.ringTrack,
                          ),
                          child: Center(
                            child: Container(
                              width: 196,
                              height: 196,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: remaining > 0
                                    ? RadialGradient(
                                        center: const Alignment(-0.32, -0.38),
                                        radius: 0.96,
                                        colors: [p.orbCenter, p.orbMid, p.orbEdge],
                                        stops: const [0.0, 0.48, 1.0],
                                      )
                                    : RadialGradient(
                                        center: const Alignment(-0.28, -0.35),
                                        radius: 0.95,
                                        colors: [
                                          Color.lerp(p.orbMid, p.card, 0.45)!,
                                          Color.lerp(p.orbEdge, p.card, 0.58)!,
                                          p.card,
                                        ],
                                      ),
                                border: Border.all(
                                  color: Colors.white.withOpacity(remaining > 0 ? 0.34 : 0.15),
                                  width: 1.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: p.orbGlow.withOpacity(remaining > 0 ? 0.44 : 0.16),
                                    blurRadius: 34,
                                    spreadRadius: 1,
                                    offset: const Offset(0, 12),
                                  ),
                                  BoxShadow(
                                    color: Colors.black.withOpacity(p.isLight ? 0.16 : 0.42),
                                    blurRadius: 18,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: ClipOval(
                                child: CustomPaint(
                                  painter: _GlassShinePainter(),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      // Animated Heartbeat Glowing Heart
                                      AnimatedBuilder(
                                        animation: _breathCtrl,
                                        builder: (_, child) {
                                          final heartBeat = 1.0 + sin(_breathCtrl.value * pi) * 0.085;
                                          return Transform.scale(scale: heartBeat, child: child);
                                        },
                                        child: Container(
                                          width: 56,
                                          height: 56,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: Colors.white.withOpacity(0.16),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.white.withOpacity(0.32),
                                                blurRadius: 16,
                                              ),
                                            ],
                                          ),
                                          child: const Icon(Icons.favorite_rounded, color: Colors.white, size: 34),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        remaining > 0
                                            ? 'Miss You'
                                            : '${BanglaUtils.toBangla(AppConfig.maxClicksPerHour)}/${BanglaUtils.toBangla(AppConfig.maxClicksPerHour)} পূর্ণ',
                                        style: const TextStyle(
                                          fontFamily: 'LatoDisplay',
                                          color: Colors.white,
                                          fontSize: 22,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.4,
                                          shadows: [
                                            Shadow(color: Colors.black26, blurRadius: 8, offset: Offset(0, 2)),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 7),
                                      // Frosted Glass Pill Badge Inside Orb
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: Colors.black.withOpacity(0.22),
                                          borderRadius: BorderRadius.circular(99),
                                          border: Border.all(color: Colors.white.withOpacity(0.22), width: 0.8),
                                        ),
                                        child: Text(
                                          remaining > 0
                                              ? '${BanglaUtils.toBangla(used)}/১০ • বাকি ${BanglaUtils.toBangla(remaining)}'
                                              : 'রিসেট ${ctrl.clock.hourFormattedMMSS}',
                                          style: TextStyle(
                                            color: Colors.white.withOpacity(0.95),
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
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
                  ),

                  // Floating Glowing Hearts Rising on Every Tap
                  ..._hearts.map((h) => AnimatedBuilder(
                        animation: h.controller,
                        builder: (_, __) {
                          final t = Curves.easeOutCubic.transform(h.controller.value);
                          final dy = -24.0 - (t * 125.0);
                          final dx = h.startX + sin(t * pi * 2) * h.driftX * 0.5;
                          final op = t < 0.2 ? (t / 0.2) : (1.0 - ((t - 0.2) / 0.8)).clamp(0.0, 1.0);
                          return Transform.translate(
                            offset: Offset(dx, dy),
                            child: Opacity(
                              opacity: op,
                              child: Icon(
                                Icons.favorite_rounded,
                                size: h.size,
                                color: p.ringActiveStart,
                                shadows: [Shadow(color: p.orbGlow, blurRadius: 10)],
                              ),
                            ),
                          );
                        },
                      )),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Quota & Last Activity Pills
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

          // 4. Live Mood Picker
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

          // 5. One-Tap Quick Messages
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

/// 10-Segment Crystal Progress Ring Painter
class _CrystalSegmentsPainter extends CustomPainter {
  final int filledSegments;
  final int totalSegments;
  final Color activeStart;
  final Color activeEnd;
  final Color trackColor;

  _CrystalSegmentsPainter({
    required this.filledSegments,
    required this.totalSegments,
    required this.activeStart,
    required this.activeEnd,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 8;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final segmentAngle = (2 * pi) / totalSegments;
    const gapAngle = 0.11;
    final sweep = segmentAngle - gapAngle;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 6.5;

    for (int i = 0; i < totalSegments; i++) {
      final start = -pi / 2 + (i * segmentAngle) + (gapAngle / 2);
      if (i < filledSegments) {
        final t = totalSegments > 1 ? i / (totalSegments - 1) : 0.0;
        final segColor = Color.lerp(activeStart, activeEnd, t)!;

        // Soft crystal glow behind lit segment
        final glowPaint = Paint()
          ..color = segColor.withOpacity(0.42)
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 11.5
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
        canvas.drawArc(rect, start, sweep, false, glowPaint);

        // Crisp bright lit segment
        final litPaint = Paint()
          ..color = segColor
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 6.8;
        canvas.drawArc(rect, start, sweep, false, litPaint);
      } else {
        canvas.drawArc(rect, start, sweep, false, trackPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CrystalSegmentsPainter oldDelegate) =>
      oldDelegate.filledSegments != filledSegments ||
      oldDelegate.activeStart != activeStart ||
      oldDelegate.activeEnd != activeEnd ||
      oldDelegate.trackColor != trackColor;
}

/// Top-left Curved Specular Crystal Reflection inside the 3D Orb
class _GlassShinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final shineRect = Rect.fromLTWH(
      size.width * 0.14,
      size.height * 0.05,
      size.width * 0.72,
      size.height * 0.40,
    );
    final shinePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withOpacity(0.36),
          Colors.white.withOpacity(0.06),
          Colors.transparent,
        ],
      ).createShader(shineRect);

    canvas.drawOval(shineRect, shinePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
