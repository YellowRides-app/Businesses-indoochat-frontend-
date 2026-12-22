import 'package:material_ui/material_ui.dart';

/// IndooChat Business design tokens.
///
/// Light is the "Serene Blue Light" palette from
/// stitch_indoochat_business_profile_setup/indoochat_business_design_system.md.
/// Dark is its night version (same blue brand, dark slate surfaces).
/// [dark] and the accent (Settings → Chats → Theme collections) are set by
/// state/appearance.dart; every getter then returns the colour for the active palette.
class AppColors {
  AppColors._();

  /// True while the dark palette is active.
  static bool dark = false;

  static Color _p(int light, int night) => Color(dark ? night : light);

  // Brand accent. Signature Blue is the design's own palette; the other theme
  // collections give a deep "ink" (light mode), a bright "glow" (dark mode) and a chat canvas.
  static Color accentInk = const Color(0xFF245EDB);
  static Color accentGlow = const Color(0xFF4F82EC);
  static Color accentCanvas = const Color(0xFFEFF3F8);
  static bool get _signature => accentInk == const Color(0xFF245EDB);
  static const _night = Color(0xFF080F18);

  static Color get primary => dark ? accentGlow : accentInk;

  /// Text on tinted chips (light in dark mode).
  static Color get primaryDeep => AccentColors.app.deep;
  static Color get primaryTint => AccentColors.app.tint;

  // Surfaces
  static Color get surface => _p(0xFFFFFFFF, 0xFF0F1724);
  static Color get input => _p(0xFFF2F5FA, 0xFF1A2433);
  static Color get border => _p(0xFFE4EAF2, 0xFF263244);

  /// Very light accent wash (selected rows, pinned chats, info boxes).
  static Color get primaryWash => dark ? Color.lerp(accentInk, const Color(0xFF0F1724), .84)! : Color.lerp(accentInk, Colors.white, .93)!;

  static Color get chatCanvas => _signature
      ? _p(0xFFEFF3F8, 0xFF0A111B)
      : dark
      ? Color.lerp(accentInk, _night, .93)!
      : accentCanvas;
  static Color get bubbleBorder => _p(0xFFE1E7EF, 0xFF263244);

  /// Incoming chat bubble.
  static Color get bubbleIn => _p(0xFFFFFFFF, 0xFF1A2433);

  /// Your own (sent) chat bubble in the theme's colour. A bubble style picked in
  /// Settings → Chats replaces it (see Appearance.bubbleFor).
  static Color get bubbleOut => dark ? Color.lerp(accentInk, Colors.black, .22)! : accentInk;

  // Ink
  static Color get ink => _p(0xFF17243B, 0xFFE8EDF5);
  static Color get ink2 => _p(0xFF526176, 0xFFA9B4C4);
  static Color get ink3 => _p(0xFF596A80, 0xFF8C98AA);

  // Status
  static Color get error => _p(0xFFBA1A1A, 0xFFFF8A80);
  static Color get badge => _p(0xFFD92D20, 0xFFF04438);
  static Color get online => _p(0xFF4CAF50, 0xFF4CAF50);
  static Color get onlineText => _p(0xFF2E7D32, 0xFF6CCB73);
  static Color get pending => _p(0xFFE65100, 0xFFFF8A3D);
  static Color get pendingText => _p(0xFFB83E00, 0xFFFFB37A);
  static Color get pendingBg => _p(0xFFFFF3E0, 0xFF3A2412);
  static Color get paid => _p(0xFF2E7D32, 0xFF5BC26A);
  static Color get paidBg => _p(0xFFE8F5E9, 0xFF15301B);
  static Color get shipped => _p(0xFF006975, 0xFF4FC3D1);
  static Color get shippedBg => _p(0xFFE0F7FA, 0xFF0E2D33);
  static Color get vip => _p(0xFF6A1B9A, 0xFFCE93D8);
  static Color get vipBg => _p(0xFFF3E5F5, 0xFF2E1A36);
  static Color get oos => _p(0xFFC62828, 0xFFEF5350);
  static Color get oosBg => _p(0xFFFFEBEE, 0xFF3A1717);
  static Color get destructive => _p(0xFFE5484D, 0xFFF0666A);
  static Color get toggleOn => _p(0xFF34C759, 0xFF30D158);
  static Color get thumbPeach => _p(0xFFFFE5D9, 0xFF3A2A22);

  // Translation
  static Color get translationBg => _p(0xFFE0F2F1, 0xFF10302D);
  static Color get translationText => _p(0xFF00695C, 0xFF7EDDD0);
  static Color get translationBorder => _p(0xFFB2DFDB, 0xFF1F4D48);

  // Calls (always dark)
  static const callBg = Color(0xFF101923);
  static const callBgDeep = Color(0xFF070B10);
  static const callDock = Color(0xFF1A2735);
  static const callTimer = Color(0xFF00D4AA);
  static const callBorder = Color(0xFF263648);

  static LinearGradient get ctaGradient => AccentColors.app.ctaGradient;
  static List<BoxShadow> get ctaShadow => AccentColors.app.ctaShadow;

  /// A pastel background colour from the light designs, as a matching deep tint in dark mode.
  static Color soft(Color pastel) {
    if (!dark) return pastel;
    final hsl = HSLColor.fromColor(pastel);
    return hsl.withSaturation((hsl.saturation * 0.55).clamp(0.0, 0.6)).withLightness(0.17).toColor();
  }

  /// A deep foreground colour from the light designs, lifted so it reads on dark surfaces.
  static Color vivid(Color deep) {
    if (!dark) return deep;
    final hsl = HSLColor.fromColor(deep);
    return hsl.lightness >= 0.62 ? deep : hsl.withLightness(0.68).toColor();
  }
}

/// An accent and the shades made from it, for the active light/dark mode.
@immutable
class AccentColors {
  const AccentColors._(this.ink, this.glow, this.dark);

  /// [ink] is the accent in light mode, [glow] in dark mode.
  factory AccentColors(Color ink, Color glow) => AccentColors._(ink, glow, AppColors.dark);

  /// The app's accent (Settings → Chats → Theme collections).
  static AccentColors get app => AccentColors(AppColors.accentInk, AppColors.accentGlow);

  final Color ink;
  final Color glow;
  final bool dark;

  /// Signature Blue has its own hand-picked shades.
  bool get _signature => ink == const Color(0xFF245EDB);

  Color get primary => dark ? glow : ink;

  /// Text on tinted chips (light in dark mode).
  Color get deep => _signature
      ? Color(dark ? 0xFF9DBBFF : 0xFF1949B8)
      : dark
      ? Color.lerp(glow, Colors.white, .35)!
      : Color.lerp(ink, Colors.black, .2)!;

  Color get tint => _signature
      ? Color(dark ? 0xFF1C2D4F : 0xFFD3E2FF)
      : dark
      ? Color.lerp(ink, const Color(0xFF0F1724), .72)!
      : Color.lerp(ink, Colors.white, .84)!;

  LinearGradient get ctaGradient =>
      LinearGradient(colors: [primary, Color.lerp(primary, Colors.black, dark ? .3 : .2)!], begin: Alignment.topLeft, end: Alignment.bottomRight);

  List<BoxShadow> get ctaShadow => [
    BoxShadow(
      color: primary.withValues(alpha: dark ? 0.2 : 0.32),
      blurRadius: 20,
      offset: const Offset(0, 8),
      spreadRadius: -4,
    ),
  ];

  @override
  bool operator ==(Object other) => other is AccentColors && other.ink == ink && other.glow == glow && other.dark == dark;

  @override
  int get hashCode => Object.hash(ink, glow, dark);
}
