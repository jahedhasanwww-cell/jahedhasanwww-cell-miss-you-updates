import 'dart:ui';
import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import '../core/bangla_utils.dart';
import '../models/app_models.dart';
import '../state/miss_you_controller.dart';
import '../widgets/shared_widgets.dart';
import 'auth_screen.dart';
import 'chat_tab.dart';
import 'history_tab.dart';
import 'home_tab.dart';
import 'settings_tab.dart';

class MainShell extends StatefulWidget {
  final MissYouController controller;
  const MainShell({super.key, required this.controller});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late final ConfettiController _confettiCtrl;

  @override
  void initState() {
    super.initState();
    _confettiCtrl = ConfettiController(duration: const Duration(seconds: 2));
    widget.controller.onToast = (msg) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(msg, style: const TextStyle(fontFamily: 'MissYouFont')),
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.fromLTRB(18, 0, 18, 88),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            duration: const Duration(seconds: 2),
          ),
        );
    };
    widget.controller.onTriggerConfetti = () => _confettiCtrl.play();
    if (widget.controller.isLocked) {
      Future.delayed(const Duration(milliseconds: 350), () {
        if (mounted && widget.controller.isLocked) {
          widget.controller.authenticateToUnlock();
        }
      });
    }
  }

  @override
  void dispose() {
    _confettiCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        if (!widget.controller.isLoggedIn) {
          return AuthScreen(controller: widget.controller);
        }

        final ctrl = widget.controller;
        final p = ctrl.palette;
        final keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 80;

        return Scaffold(
          resizeToAvoidBottomInset: true,
          body: Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [p.bgTop, p.bgMid, p.bgBottom],
                stops: const [0.0, 0.52, 1.0],
              ),
            ),
            child: Stack(
              children: [
                // Rich Atmospheric Theme-Matched Color Auras
                Positioned(
                  top: -85,
                  right: -60,
                  child: IgnorePointer(
                    child: Container(
                      width: 290,
                      height: 290,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            p.bgAuraTop.withOpacity(p.isLight ? 0.22 : 0.28),
                            p.bgAuraTop.withOpacity(p.isLight ? 0.06 : 0.08),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 220,
                  left: -95,
                  child: IgnorePointer(
                    child: Container(
                      width: 260,
                      height: 260,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            p.secondary.withOpacity(p.isLight ? 0.16 : 0.22),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 20,
                  right: -80,
                  child: IgnorePointer(
                    child: Container(
                      width: 270,
                      height: 270,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            p.bgAuraBottom.withOpacity(p.isLight ? 0.18 : 0.24),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                SafeArea(
                  bottom: false,
                  child: IndexedStack(
                    index: ctrl.currentTab,
                    children: [
                      HomeTab(controller: ctrl),
                      ChatTab(controller: ctrl),
                      HistoryTab(controller: ctrl),
                      SettingsTab(controller: ctrl),
                    ],
                  ),
                ),

                // Refined Frosted Floating Bottom Navigation Capsule with Active Pill
                if (!keyboardOpen)
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: MediaQuery.of(context).padding.bottom + 12,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(32),
                        gradient: LinearGradient(
                          colors: [
                            p.primary.withOpacity(0.35),
                            p.border,
                            p.secondary.withOpacity(0.32),
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(p.isLight ? 0.10 : 0.42),
                            blurRadius: 24,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.all(1.1),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(31),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                          child: Container(
                            height: 64,
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                            decoration: BoxDecoration(
                              color: p.navBarBg,
                              borderRadius: BorderRadius.circular(31),
                            ),
                            child: Row(
                              children: [
                                _navItem(0, Icons.favorite_rounded, 'হোম', ctrl),
                                _navItem(1, Icons.chat_bubble_rounded, 'মেসেজ', ctrl, badge: ctrl.unreadCount),
                                _navItem(2, Icons.calendar_month_rounded, 'হিস্টোরি', ctrl),
                                _navItem(3, Icons.tune_rounded, 'সেটিংস', ctrl),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                Align(
                  alignment: Alignment.topCenter,
                  child: ConfettiWidget(
                    confettiController: _confettiCtrl,
                    blastDirectionality: BlastDirectionality.explosive,
                    numberOfParticles: 26,
                    gravity: 0.28,
                    colors: [p.primary, p.secondary, p.winMe, p.ringActiveEnd],
                  ),
                ),
                if (ctrl.activeGiftCelebration != null)
                  _GiftCelebrationOverlay(
                    event: ctrl.activeGiftCelebration!,
                    controller: ctrl,
                    onCelebrate: () => _confettiCtrl.play(),
                  ),
                if (ctrl.updateDialogVisible && ctrl.availableUpdate != null)
                  BackgroundUpdateBannerModal(controller: ctrl),
                if (ctrl.isLocked) _BiometricLockOverlay(controller: ctrl),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _navItem(int idx, IconData icon, String label, MissYouController ctrl, {int badge = 0}) {
    final p = ctrl.palette;
    final selected = ctrl.currentTab == idx;
    final color = selected ? p.primary : p.textMuted;

    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => ctrl.selectTab(idx),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.symmetric(horizontal: 3),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: selected
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      p.primary.withOpacity(p.isLight ? 0.16 : 0.24),
                      p.secondary.withOpacity(p.isLight ? 0.10 : 0.16),
                    ],
                  )
                : null,
            border: selected ? Border.all(color: p.primary.withOpacity(0.32), width: 1) : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedScale(scale: selected ? 1.1 : 1.0, duration: const Duration(milliseconds: 180), child: Icon(icon, size: 20, color: color)),
                  if (badge > 0)
                    Positioned(
                      right: -11,
                      top: -5,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: [p.primary, p.secondary]),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          badge > 9 ? '৯+' : BanglaUtils.toBangla(badge),
                          style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 2),
              Text(label, style: TextStyle(color: color, fontSize: 10.5, fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
            ],
          ),
        ),
      ),
    );
  }
}

class _BiometricLockOverlay extends StatelessWidget {
  final MissYouController controller;
  const _BiometricLockOverlay({required this.controller});

  @override
  Widget build(BuildContext context) {
    final p = controller.palette;
    return Positioned.fill(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          color: Colors.black.withOpacity(0.62),
          alignment: Alignment.center,
          padding: const EdgeInsets.all(28),
          child: ProCard(
            palette: p,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRRect(borderRadius: BorderRadius.circular(22), child: Image.asset('assets/images/logo_7.png', width: 72, height: 72)),
                const SizedBox(height: 14),
                Text('মিস ইউ', style: TextStyle(color: p.textPrimary, fontSize: 22, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text('প্রাইভেট স্পেস সুরক্ষিত আছে', style: TextStyle(color: p.textSecondary, fontSize: 13)),
                const SizedBox(height: 22),
                GestureDetector(
                  onTap: controller.authenticateToUnlock,
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: p.primary.withOpacity(0.15),
                      border: Border.all(color: p.primary.withOpacity(0.5), width: 1.5),
                    ),
                    child: Icon(Icons.fingerprint_rounded, size: 40, color: p.primary),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ProGradientButton(
                    label: 'আনলক করুন',
                    icon: Icons.lock_open_rounded,
                    palette: p,
                    onTap: controller.authenticateToUnlock,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GiftCelebrationOverlay extends StatefulWidget {
  final PendingGiftEvent event;
  final MissYouController controller;
  final VoidCallback onCelebrate;

  const _GiftCelebrationOverlay({required this.event, required this.controller, required this.onCelebrate});

  @override
  State<_GiftCelebrationOverlay> createState() => _GiftCelebrationOverlayState();
}

class _GiftCelebrationOverlayState extends State<_GiftCelebrationOverlay> with SingleTickerProviderStateMixin {
  late final AnimationController _shakeCtrl;
  bool _opened = false;

  @override
  void initState() {
    super.initState();
    _shakeCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 350))..repeat(reverse: true);
    Future.delayed(const Duration(milliseconds: 950), () {
      if (!mounted) return;
      _shakeCtrl.stop();
      setState(() => _opened = true);
      widget.onCelebrate();
    });
  }

  @override
  void dispose() {
    _shakeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.controller.palette;
    final gift = VirtualGiftItem.findById(widget.event.giftTypeId);

    return Positioned.fill(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          color: Colors.black.withOpacity(0.72),
          alignment: Alignment.center,
          padding: const EdgeInsets.all(28),
          child: ProCard(
            palette: p,
            tint: p.primary,
            padding: const EdgeInsets.all(26),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedBuilder(
                  animation: _shakeCtrl,
                  builder: (_, child) => Transform.rotate(angle: _opened ? 0.0 : (_shakeCtrl.value - 0.5) * 0.25, child: child),
                  child: Container(
                    width: 112,
                    height: 112,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: p.primary.withOpacity(0.16), border: Border.all(color: p.primary.withOpacity(0.45))),
                    alignment: Alignment.center,
                    child: Text(_opened ? gift.emoji : '🎁', style: const TextStyle(fontSize: 54)),
                  ),
                ),
                const SizedBox(height: 18),
                Text(_opened ? widget.event.title : 'সারপ্রাইজ গিফট খুলছে...', style: TextStyle(color: p.textPrimary, fontSize: 21, fontWeight: FontWeight.w700), textAlign: TextAlign.center),
                const SizedBox(height: 6),
                Text('${widget.event.senderName} ভালোবাসা দিয়ে পাঠিয়েছে', style: TextStyle(color: p.textSecondary, fontSize: 13.5), textAlign: TextAlign.center),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  child: ProGradientButton(
                    label: 'ধন্যবাদ ও গ্রহণ করুন ❤️',
                    palette: p,
                    onTap: widget.controller.claimActiveGift,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
