import 'package:flutter/material.dart';

class MissYouPalette {
  final int id;
  final String name;
  final String subtitle;
  final String modeTag;
  final bool isLight;

  final Color bgTop;
  final Color bgMid;
  final Color bgBottom;
  final Color bgAuraTop;
  final Color bgAuraBottom;
  final Color chatBg;

  final Color card;
  final Color cardElevated;
  final Color border;
  final Color pillBg;

  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;

  final Color primary;
  final Color secondary;
  final String primaryHex;

  final Color winMe;
  final Color winPartner;
  final Color winTie;
  final Color danger;

  final Color myBubbleStart;
  final Color myBubbleEnd;
  final Color partnerBubble;
  final Color navBarBg;
  final double cardRadius;

  // 3D Jewel-Glass Orb & 10-Segment Crystal Ring Colors (Preserved 100%!)
  final Color orbCenter;
  final Color orbMid;
  final Color orbEdge;
  final Color orbGlow;
  final Color ringActiveStart;
  final Color ringActiveEnd;
  final Color ringTrack;
  final List<Color> previewDots;

  const MissYouPalette({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.modeTag,
    required this.isLight,
    required this.bgTop,
    required this.bgMid,
    required this.bgBottom,
    required this.bgAuraTop,
    required this.bgAuraBottom,
    required this.chatBg,
    required this.card,
    required this.cardElevated,
    required this.border,
    required this.pillBg,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.primary,
    required this.secondary,
    required this.primaryHex,
    required this.winMe,
    required this.winPartner,
    required this.winTie,
    required this.danger,
    required this.myBubbleStart,
    required this.myBubbleEnd,
    required this.partnerBubble,
    required this.navBarBg,
    required this.cardRadius,
    required this.orbCenter,
    required this.orbMid,
    required this.orbEdge,
    required this.orbGlow,
    required this.ringActiveStart,
    required this.ringActiveEnd,
    required this.ringTrack,
    required this.previewDots,
  });
}

class ThemeEngine {
  static const List<MissYouPalette> themes = [
    // Theme 0: Aurora Glass — Rich Indigo-Violet-Cosmic Gradient (Not Plain Black!)
    MissYouPalette(
      id: 0,
      name: 'অরোরা গ্লাস',
      subtitle: 'রঙিন কসমিক বেগুনি-নীল ব্যাকগ্রাউন্ড ও অরোরা গ্লো',
      modeTag: 'রঙিন গ্লাস',
      isLight: false,
      bgTop: Color(0xFF17133B),
      bgMid: Color(0xFF23164B),
      bgBottom: Color(0xFF121C42),
      bgAuraTop: Color(0xFFEC4899),
      bgAuraBottom: Color(0xFF38BDF8),
      chatBg: Color(0xFF131130),
      card: Color(0xFF1D1B42),
      cardElevated: Color(0xFF262354),
      border: Color(0xFF3A3570),
      pillBg: Color(0x1EFFFFFF),
      textPrimary: Color(0xFFF6F7FF),
      textSecondary: Color(0xFFC2C9E6),
      textMuted: Color(0xFF8B95BA),
      primary: Color(0xFFEC4899),
      secondary: Color(0xFF8B5CF6),
      primaryHex: '#EC4899',
      winMe: Color(0xFF34D399),
      winPartner: Color(0xFFF472B6),
      winTie: Color(0xFFFBBF24),
      danger: Color(0xFFFB7185),
      myBubbleStart: Color(0xFFD9468F),
      myBubbleEnd: Color(0xFF7C3AED),
      partnerBubble: Color(0xFF24214F),
      navBarBg: Color(0xEB1A173B),
      cardRadius: 22,
      orbCenter: Color(0xFFF9A8D4),
      orbMid: Color(0xFFEC4899),
      orbEdge: Color(0xFF6D28D9),
      orbGlow: Color(0xFFEC4899),
      ringActiveStart: Color(0xFFF472B6),
      ringActiveEnd: Color(0xFF38BDF8),
      ringTrack: Color(0x2EFFFFFF),
      previewDots: [Color(0xFFEC4899), Color(0xFF8B5CF6), Color(0xFF38BDF8)],
    ),

    // Theme 1: Velvet Rose Gold — Rich Warm Wine-Plum-Burgundy Gradient (Not Plain Black!)
    MissYouPalette(
      id: 1,
      name: 'ভেলভেট রোজ গোল্ড',
      subtitle: 'ওয়ার্ম ওয়াইন-প্লাম ব্যাকগ্রাউন্ড ও লাক্সারি রোজ গোল্ড আভা',
      modeTag: 'রোজ লাক্সারি',
      isLight: false,
      bgTop: Color(0xFF2A1620),
      bgMid: Color(0xFF351B27),
      bgBottom: Color(0xFF1F131B),
      bgAuraTop: Color(0xFFD89A8A),
      bgAuraBottom: Color(0xFFE8C3A8),
      chatBg: Color(0xFF22121A),
      card: Color(0xFF311B25),
      cardElevated: Color(0xFF3D222E),
      border: Color(0xFF593845),
      pillBg: Color(0x1EF5D5C6),
      textPrimary: Color(0xFFFCF6F3),
      textSecondary: Color(0xFFDCC4BC),
      textMuted: Color(0xFFA78A84),
      primary: Color(0xFFD89A8A),
      secondary: Color(0xFFE8C3A8),
      primaryHex: '#D89A8A',
      winMe: Color(0xFF56C596),
      winPartner: Color(0xFFE8A295),
      winTie: Color(0xFFEAC27B),
      danger: Color(0xFFEA7D84),
      myBubbleStart: Color(0xFFB86D63),
      myBubbleEnd: Color(0xFF8F4E56),
      partnerBubble: Color(0xFF3B222D),
      navBarBg: Color(0xEB2B1721),
      cardRadius: 22,
      orbCenter: Color(0xFFF5D8C6),
      orbMid: Color(0xFFD58C7D),
      orbEdge: Color(0xFF7D3E48),
      orbGlow: Color(0xFFD89A8A),
      ringActiveStart: Color(0xFFF1C7AE),
      ringActiveEnd: Color(0xFFD48176),
      ringTrack: Color(0x2EF5D8C6),
      previewDots: [Color(0xFFD89A8A), Color(0xFFE8C3A8), Color(0xFF8F4E56)],
    ),

    // Theme 2: Pearl Blossom — Soft Blush-Rose & Lavender Pearl Luminous Background
    MissYouPalette(
      id: 2,
      name: 'পার্ল ব্লসম',
      subtitle: 'নরম গোলাপি-ল্যাভেন্ডার পার্ল ব্যাকগ্রাউন্ড ও ডিপ বেরি-রোজ',
      modeTag: 'প্রিমিয়াম লাইট',
      isLight: true,
      bgTop: Color(0xFFFFF1F6),
      bgMid: Color(0xFFF6EAFA),
      bgBottom: Color(0xFFFCECF3),
      bgAuraTop: Color(0xFFE879A6),
      bgAuraBottom: Color(0xFFA78BFA),
      chatBg: Color(0xFFFBF0F6),
      card: Color(0xFFFFFFFF),
      cardElevated: Color(0xFFFFF8FB),
      border: Color(0xFFEAD4E4),
      pillBg: Color(0xFFF7E9F3),
      textPrimary: Color(0xFF1D1528),
      textSecondary: Color(0xFF5D506E),
      textMuted: Color(0xFF8E7FA1),
      primary: Color(0xFFB83B6A),
      secondary: Color(0xFFE06D92),
      primaryHex: '#B83B6A',
      winMe: Color(0xFF1E8764),
      winPartner: Color(0xFFC23B6B),
      winTie: Color(0xFFB5822B),
      danger: Color(0xFFC5394A),
      myBubbleStart: Color(0xFFC74375),
      myBubbleEnd: Color(0xFF9F2F68),
      partnerBubble: Color(0xFFFFFFFF),
      navBarBg: Color(0xF5FFFFFF),
      cardRadius: 22,
      orbCenter: Color(0xFFF9A8C6),
      orbMid: Color(0xFFD14479),
      orbEdge: Color(0xFF881D4F),
      orbGlow: Color(0xFFD14479),
      ringActiveStart: Color(0xFFE86091),
      ringActiveEnd: Color(0xFF9F2F68),
      ringTrack: Color(0x28881D4F),
      previewDots: [Color(0xFFB83B6A), Color(0xFFE06D92), Color(0xFFF6EAFA)],
    ),
  ];

  static MissYouPalette getTheme(int themeId) {
    return themes[themeId.clamp(0, themes.length - 1)];
  }

  static ThemeData buildMaterialTheme(MissYouPalette p) {
    return ThemeData(
      useMaterial3: true,
      brightness: p.isLight ? Brightness.light : Brightness.dark,
      fontFamily: 'MissYouFont',
      scaffoldBackgroundColor: p.bgTop,
      colorScheme: ColorScheme.fromSeed(
        seedColor: p.primary,
        brightness: p.isLight ? Brightness.light : Brightness.dark,
        primary: p.primary,
        secondary: p.secondary,
        surface: p.card,
      ),
      textTheme: TextTheme(
        bodyMedium: TextStyle(color: p.textPrimary, height: 1.4),
        bodySmall: TextStyle(color: p.textSecondary, height: 1.35),
      ),
    );
  }
}
