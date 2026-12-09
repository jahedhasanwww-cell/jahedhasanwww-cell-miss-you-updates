import 'package:flutter/material.dart';

class AccentPalette {
  final int id;
  final String name;
  final Color primary;
  final Color secondary;
  final String primaryHex;

  const AccentPalette({
    required this.id,
    required this.name,
    required this.primary,
    required this.secondary,
    required this.primaryHex,
  });
}

class SurfaceStyle {
  final int id;
  final String name;
  final String symbol;
  final double radius;
  final Color darkBgTop;
  final Color darkBgBottom;
  final Color darkCard;
  final Color darkBorder;

  const SurfaceStyle({
    required this.id,
    required this.name,
    required this.symbol,
    required this.radius,
    required this.darkBgTop,
    required this.darkBgBottom,
    required this.darkCard,
    required this.darkBorder,
  });
}

class MissYouPalette {
  final bool isLight;
  final AccentPalette accent;
  final SurfaceStyle style;

  const MissYouPalette({
    required this.isLight,
    required this.accent,
    required this.style,
  });

  Color get bgTop => isLight ? const Color(0xFFF6F8FC) : style.darkBgTop;
  Color get bgBottom => isLight ? const Color(0xFFEDF1F7) : style.darkBgBottom;
  Color get chatBg => isLight ? const Color(0xFFF2F4F9) : const Color(0xFF0A0D14);
  Color get card => isLight ? Colors.white : style.darkCard;
  Color get cardElevated => isLight ? const Color(0xFFF9FAFD) : Color.lerp(style.darkCard, Colors.white, 0.04)!;
  Color get border => isLight ? const Color(0xFFE2E7F0) : style.darkBorder;
  Color get pillBg => isLight ? const Color(0xFFEEF2F8) : Colors.white.withOpacity(0.07);

  Color get textPrimary => isLight ? const Color(0xFF141B2D) : const Color(0xFFF4F6FA);
  Color get textSecondary => isLight ? const Color(0xFF526078) : const Color(0xFFAAB4C6);
  Color get textMuted => isLight ? const Color(0xFF8390A6) : const Color(0xFF748096);

  Color get primary => accent.primary;
  Color get secondary => accent.secondary;

  Color get winMe => isLight ? const Color(0xFF288B6A) : const Color(0xFF4EC29A);
  Color get winPartner => isLight ? const Color(0xFFB85469) : const Color(0xFFDF7E91);
  Color get winTie => isLight ? const Color(0xFFB58636) : const Color(0xFFD9AE5F);
  Color get danger => isLight ? const Color(0xFFC53C46) : const Color(0xFFEB757E);

  Color get myBubbleStart => isLight ? primary : Color.lerp(primary, Colors.black, 0.16)!;
  Color get myBubbleEnd => isLight ? Color.lerp(primary, secondary, 0.35)! : Color.lerp(primary, Colors.black, 0.05)!;
  Color get partnerBubble => isLight ? Colors.white : const Color(0xFF1E2433);
  Color get navBarBg => isLight ? Colors.white.withOpacity(0.96) : const Color(0xFF151924).withOpacity(0.95);
  double get cardRadius => style.radius;
}

class ThemeEngine {
  static const List<AccentPalette> accents = [
    AccentPalette(id: 0, name: 'মিউটেড রোজ', primary: Color(0xFFD06A7E), secondary: Color(0xFFE69D7F), primaryHex: '#D06A7E'),
    AccentPalette(id: 1, name: 'ডাস্টি মভ', primary: Color(0xFF9C7FAE), secondary: Color(0xFFC0A9CF), primaryHex: '#9C7FAE'),
    AccentPalette(id: 2, name: 'সফট ইন্ডিগো', primary: Color(0xFF6374DF), secondary: Color(0xFF8E9CEA), primaryHex: '#6374DF'),
    AccentPalette(id: 3, name: 'স্লেট ব্লু', primary: Color(0xFF4E82B4), secondary: Color(0xFF7DA9D1), primaryHex: '#4E82B4'),
    AccentPalette(id: 4, name: 'সেজ এমেরাল্ড', primary: Color(0xFF43987C), secondary: Color(0xFF72BAA2), primaryHex: '#43987C'),
    AccentPalette(id: 5, name: 'ওয়ার্ম টেরাকোটা', primary: Color(0xFFC97E62), secondary: Color(0xFFE2A289), primaryHex: '#C97E62'),
    AccentPalette(id: 6, name: 'সফট অ্যাম্বার', primary: Color(0xFFC79B4B), secondary: Color(0xFFDFBB77), primaryHex: '#C79B4B'),
    AccentPalette(id: 7, name: 'ডাস্টি কোরাল', primary: Color(0xFFD17873), secondary: Color(0xFFE6A29E), primaryHex: '#D17873'),
    AccentPalette(id: 8, name: 'মিস্ট টিল', primary: Color(0xFF4995A6), secondary: Color(0xFF7AB9C7), primaryHex: '#4995A6'),
    AccentPalette(id: 9, name: 'কুল ল্যাভেন্ডার', primary: Color(0xFF7E78C7), secondary: Color(0xFFA7A2DF), primaryHex: '#7E78C7'),
  ];

  static const List<SurfaceStyle> styles = [
    SurfaceStyle(id: 0, name: 'মডার্ন গ্লাস', symbol: '◐', radius: 22, darkBgTop: Color(0xFF0E1118), darkBgBottom: Color(0xFF151A26), darkCard: Color(0xFF171C28), darkBorder: Color(0xFF283044)),
    SurfaceStyle(id: 1, name: 'অবসিডিয়ান প্রো', symbol: '▣', radius: 18, darkBgTop: Color(0xFF0C0E13), darkBgBottom: Color(0xFF12151D), darkCard: Color(0xFF151822), darkBorder: Color(0xFF242938)),
    SurfaceStyle(id: 2, name: 'ডিপ স্লেট', symbol: '◎', radius: 20, darkBgTop: Color(0xFF0F172A), darkBgBottom: Color(0xFF131D34), darkCard: Color(0xFF1C263B), darkBorder: Color(0xFF303E59)),
    SurfaceStyle(id: 3, name: 'শ্যাম্পেইন', symbol: '◇', radius: 20, darkBgTop: Color(0xFF121115), darkBgBottom: Color(0xFF1A181E), darkCard: Color(0xFF1B1921), darkBorder: Color(0xFF3A3429)),
    SurfaceStyle(id: 4, name: 'মিনিমাল ফ্ল্যাট', symbol: '▢', radius: 16, darkBgTop: Color(0xFF101319), darkBgBottom: Color(0xFF101319), darkCard: Color(0xFF181C24), darkBorder: Color(0xFF232936)),
  ];

  static MissYouPalette buildPalette({required int accentId, required int styleId, required bool isLight}) {
    final accent = accents[accentId.clamp(0, accents.length - 1)];
    final style = styles[styleId.clamp(0, styles.length - 1)];
    return MissYouPalette(isLight: isLight, accent: accent, style: style);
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
