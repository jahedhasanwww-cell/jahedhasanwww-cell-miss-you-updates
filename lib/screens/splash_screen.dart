import 'dart:math';
import 'package:flutter/material.dart';
import '../state/miss_you_controller.dart';
import 'auth_screen.dart';
import 'main_shell.dart';

class SplashScreen extends StatefulWidget {
  final MissYouController controller;
  const SplashScreen({super.key, required this.controller});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late final AnimationController _introCtrl;
  late final AnimationController _pulseCtrl;
  late final Animation<double> _logoScale;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _logoRotate;
  late final Animation<double> _textOpacity;
  late final Animation<Offset> _textSlide;
  late final Animation<double> _progress;

  @override
  void initState() {
    super.initState();
    _introCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1850));
    _pulseCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

    _logoScale = Tween<double>(begin: 0.35, end: 1.0).animate(
      CurvedAnimation(parent: _introCtrl, curve: const Interval(0.0, 0.38, curve: Curves.easeOutBack)),
    );
    _logoOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _introCtrl, curve: const Interval(0.0, 0.28, curve: Curves.easeOut)),
    );
    _logoRotate = Tween<double>(begin: -0.14, end: 0.0).animate(
      CurvedAnimation(parent: _introCtrl, curve: const Interval(0.0, 0.38, curve: Curves.easeOutCubic)),
    );
    _textOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _introCtrl, curve: const Interval(0.24, 0.56, curve: Curves.easeOut)),
    );
    _textSlide = Tween<Offset>(begin: const Offset(0, 0.35), end: Offset.zero).animate(
      CurvedAnimation(parent: _introCtrl, curve: const Interval(0.24, 0.56, curve: Curves.easeOutCubic)),
    );
    _progress = Tween<double>(begin: 0.05, end: 1.0).animate(
      CurvedAnimation(parent: _introCtrl, curve: const Interval(0.22, 0.96, curve: Curves.easeInOutCubic)),
    );

    _introCtrl.forward();
    Future.delayed(const Duration(milliseconds: 620), () {
      if (mounted) _pulseCtrl.repeat(reverse: true);
    });
    Future.delayed(const Duration(milliseconds: 2050), () {
      if (!mounted) return;
      final dest = widget.controller.isLoggedIn
          ? MainShell(controller: widget.controller)
          : AuthScreen(controller: widget.controller);
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 360),
          pageBuilder: (_, __, ___) => dest,
          transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
        ),
      );
    });
  }

  @override
  void dispose() {
    _introCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.controller.palette;
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [p.bgTop, p.bgMid, p.bgBottom]),
        ),
        child: SafeArea(
          child: AnimatedBuilder(
            animation: Listenable.merge([_introCtrl, _pulseCtrl]),
            builder: (context, _) {
              final beat = 1.0 + sin(_pulseCtrl.value * pi) * 0.06;
              return Stack(
                children: [
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 210,
                          height: 210,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Opacity(
                                opacity: (_logoOpacity.value * 0.55).clamp(0.0, 1.0),
                                child: Transform.scale(
                                  scale: _logoScale.value * (1.0 + _pulseCtrl.value * 0.16),
                                  child: Container(
                                    width: 196,
                                    height: 196,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: RadialGradient(
                                        colors: [
                                          const Color(0xFFEC4899).withOpacity(0.32),
                                          const Color(0xFFA855F7).withOpacity(0.18),
                                          Colors.transparent,
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Opacity(
                                opacity: (_logoOpacity.value * 0.85).clamp(0.0, 1.0),
                                child: Transform.scale(
                                  scale: _logoScale.value * beat,
                                  child: Container(
                                    width: 150,
                                    height: 150,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.white.withOpacity(p.isLight ? 0.55 : 0.16), width: 1.2),
                                      gradient: LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          const Color(0xFFF472B6).withOpacity(0.22),
                                          const Color(0xFF60A5FA).withOpacity(0.20),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Opacity(
                                opacity: _logoOpacity.value,
                                child: Transform.rotate(
                                  angle: _logoRotate.value,
                                  child: Transform.scale(
                                    scale: _logoScale.value * beat,
                                    child: Container(
                                      width: 122,
                                      height: 122,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(30),
                                        boxShadow: [
                                          BoxShadow(color: const Color(0xFFA855F7).withOpacity(0.34), blurRadius: 28, spreadRadius: 2),
                                        ],
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(28),
                                        child: Image.asset('assets/images/logo_7.png', fit: BoxFit.cover),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        SlideTransition(
                          position: _textSlide,
                          child: Opacity(
                            opacity: _textOpacity.value,
                            child: Column(
                              children: [
                                Text(
                                  'Miss You',
                                  style: TextStyle(fontFamily: 'LatoDisplay', fontSize: 32, fontWeight: FontWeight.w700, letterSpacing: 0.8, color: p.textPrimary),
                                ),
                                const SizedBox(height: 6),
                                Text('তোমার ভালোবাসার প্রাইভেট স্পেস', style: TextStyle(fontSize: 13.5, color: p.textSecondary)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 42,
                    child: Opacity(
                      opacity: _textOpacity.value,
                      child: Column(
                        children: [
                          Container(
                            width: 130,
                            height: 4,
                            decoration: BoxDecoration(color: p.border, borderRadius: BorderRadius.circular(99)),
                            alignment: Alignment.centerLeft,
                            child: FractionallySizedBox(
                              widthFactor: _progress.value,
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(99),
                                  gradient: const LinearGradient(colors: [Color(0xFFF472B6), Color(0xFFA855F7), Color(0xFF60A5FA)]),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text('এন্ড-টু-এন্ড এনক্রিপ্টেড', style: TextStyle(fontSize: 11, color: p.textMuted)),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
