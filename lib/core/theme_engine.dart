import 'package:flutter/material.dart';

class MissYouPalette {
  final int id;
  final String name;
  final String subtitle;
  final String modeTag;
  final bool isLight;

  final Color bgTop;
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

  // 3D Jewel-Glass Orb & 10-Segment Crystal Ring Colors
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
    // Theme 0: Aurora Glass (Deep Cosmic Navy + Logo #7 Pink-Purple-Blue Glow)
    MissYouPalette(
      id: 0,
      name: 'অরোরা গ্লাস',
      subtitle: 'ডিপ কসমিক নেভি ও ৭ নম্বর লোগোর পিংক-পার্পল-ব্লু আভা',
      modeTag: 'ডার্ক গ্লাস',
      isLight: false,
      bgTop: Color(0xFF090D1A),
      bgBottom: Color(0xFF10162B),
      bgAuraTop: Color(0xFFEC4899),
      bgAuraBottom: Color(0xFF6366F1),
      chatBg: Color(0xFF080B16),
      card: Color(0xFF131A2E),
      cardElevated: Color(0xFF1B233D),
      border: Color(0xFF2B3558),
      pillBg: Color(0x14FFFFFF),
      textPrimary: Color(0xFFF5F7FF),
      textSecondary: Color(0xFFB3BDD9),
      textMuted: Color(0xFF7B87A8),
      primary: Color(0xFFEC4899),
      secondary: Color(0xFF8B5CF6),
      primaryHex: '#EC4899',
      winMe: Color(0xFF34D399),
      winPartner: Color(0xFFF472B6),
      winTie: Color(0xFFFBBF24),
      danger: Color(0xFFFB7185),
      myBubbleStart: Color(0xFFD9468F),
      myBubbleEnd: Color(0xFF7C3AED),
      partnerBubble: Color(0xFF1A223A),
      navBarBg: Color(0xF212182C),
      cardRadius: 22,
      orbCenter: Color(0xFFF9A8D4),
      orbMid: Color(0xFFEC4899),
      orbEdge: Color(0xFF6D28D9),
      orbGlow: Color(0xFFEC4899),
      ringActiveStart: Color(0xFFF472B6),
      ringActiveEnd: Color(0xFF38BDF8),
      ringTrack: Color(0x28FFFFFF),
      previewDots: [Color(0xFFEC4899), Color(0xFF8B5CF6), Color(0xFF38BDF8)],
    ),

    // Theme 1: Velvet Rose Gold (Charcoal Obsidian + Luxury Rose Gold & Champagne)
    MissYouPalette(
      id: 1,
      name: 'ভেলভেট রোজ গোল্ড',
      subtitle: 'গাঢ় অবসিডিয়ান চারকোল ও লাক্সারি রোজ গোল্ড ফিনিশ',
      modeTag: 'লাক্সারি ডার্ক',
      isLight: false,
      bgTop: Color(0xFF0E0C10),
      bgBottom: Color(0xFF18131B),
      bgAuraTop: Color(0xFFD89A8A),
      bgAuraBottom: Color(0xFFB87B6C),
      chatBg: Color(0xFF0C0A0E),
      card: Color(0xFF19151D),
      cardElevated: Color(0xFF231D28),
      border: Color(0xFF3B2E36),
      pillBg: Color(0x14F5D5C6),
      textPrimary: Color(0xFFFAF5F2),
      textSecondary: Color(0xFFCBB9B3),
      textMuted: Color(0xFF8F7D78),
      primary: Color(0xFFD89A8A),
      secondary: Color(0xFFE8C3A8),
      primaryHex: '#D89A8A',
      winMe: Color(0xFF56C596),
      winPartner: Color(0xFFE39B8F),
      winTie: Color(0xFFE5BD77),
      danger: Color(0xFFE6787E),
      myBubbleStart: Color(0xFFB86D63),
      myBubbleEnd: Color(0xFF8F4E56),
      partnerBubble: Color(0xFF221C26),
      navBarBg: Color(0xF217121B),
      cardRadius: 20,
      orbCenter: Color(0xFFF5D8C6),
      orbMid: Color(0xFFD58C7D),
      orbEdge: Color(0xFF7D3E48),
      orbGlow: Color(0xFFD89A8A),
      ringActiveStart: Color(0xFFF1C7AE),
      ringActiveEnd: Color(0xFFD48176),
      ringTrack: Color(0x28F5D8C6),
      previewDots: [Color(0xFFD89A8A), Color(0xFFE8C3A8), Color(0xFF8F4E56)],
    ),

    // Theme 2: Pearl Blossom (Soft Ivory Pearl + Deep Berry Rose — Premium Light)
    MissYouPalette(
      id: 2,
      name: 'পার্ল ব্লসম',
      subtitle: 'নরম আইভরি-পার্ল সাদা ও ডিপ বেরি-রোজ ডে-লাইট থিম',
      modeTag: 'প্রিমিয়াম লাইট',
      isLight: true,
      bgTop: Color(0xFFF9F7FB),
      bgBottom: Color(0xFFF0EAF5),
      bgAuraTop: Color(0xFFE879A6),
      bgAuraBottom: Color(0xFFA78BFA),
      chatBg: Color(0xFFF4EFF8),
      card: Color(0xFFFFFFFF),
      cardElevated: Color(0xFFFCF9FE),
      border: Color(0xFFE6DDEB),
      pillBg: Color(0xFFF2ECF7),
      textPrimary: Color(0xFF1A1526),
      textSecondary: Color(0xFF5A516B),
      textMuted: Color(0xFF8A809C),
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
      ringTrack: Color(0x26881D4F),
      previewDots: [Color(0xFFB83B6A), Color(0xFFE06D92), Color(0xFFF9F7FB)],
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
