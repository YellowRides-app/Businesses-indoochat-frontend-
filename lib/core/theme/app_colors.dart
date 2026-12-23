import 'package:material_ui/material_ui.dart';

/// IndooChat Business design tokens.
///
/// Everything is built from the six brand colours ([emeraldTeal] … [offWhite]).
/// Light mode uses them as they are; dark mode puts lifted teals on Deep Slate.
/// [dark] and the accent (Settings → Conversation Experience → Theme collections) are set by
/// state/appearance.dart; every getter then returns the colour for the active palette.
class AppColors {
  AppColors._();

  // ─── brand palette (same as the logo) ───
  static const emeraldTeal = Color(0xFF0B6E69);
  static const midnightBlue = Color(0xFF073B4C);
  static const saffronGold = Color(0xFFF4A62A);
  static const mutedTeal = Color(0xFF134E4A);
  static const deepSlate = Color(0xFF0E161A);
  static const offWhite = Color(0xFFE8EEF0);

  /// [emeraldTeal] lifted for dark mode, where the original is too dark to read.
  static const emeraldTealNight = Color(0xFF1F938C);

  /// True while the dark palette is active.
  static bool dark = false;

  static Color _p(int light, int night) => Color(dark ? night : light);

  // Accent. IndooChat Teal is the brand's own palette; the other theme
  // collections give a deep "ink" (light mode), a bright "glow" (dark mode) and a chat canvas.
  static Color accentInk = emeraldTeal;
  static Color accentGlow = emeraldTealNight;
  static Color accentCanvas = offWhite;
  static bool get _brand => accentInk == emeraldTeal;

  /// Chat background in dark mode, before the accent is mixed in.
  static const night = Color(0xFF0A1013);

  static Color get primary => dark ? accentGlow : accentInk;

  /// Text on tinted chips (light in dark mode).
  static Color get primaryDeep => AccentColors.app.deep;
  static Color get primaryTint => AccentColors.app.tint;

  // Surfaces
  static Color get surface => _p(0xFFFFFFFF, 0xFF0E161A);
  static Color get input => _p(0xFFEFF3F4, 0xFF1A262B);
  static Color get border => _p(0xFFDCE4E7, 0xFF27363C);

  /// Very light accent wash (selected rows, pinned chats, info boxes).
  static Color get primaryWash => dark ? Color.lerp(accentInk, deepSlate, .8)! : Color.lerp(accentInk, Colors.white, .93)!;

  static Color get chatCanvas => _brand
      ? _p(0xFFE8EEF0, 0xFF0A1013)
      : dark
      ? Color.lerp(accentInk, night, .93)!
      : accentCanvas;
  static Color get bubbleBorder => _p(0xFFD9E1E4, 0xFF27363C);

  /// Incoming chat bubble.
  static Color get bubbleIn => _p(0xFFFFFFFF, 0xFF1A262B);

  /// Your own (sent) chat bubble in the theme's colour. A bubble style picked in
  /// Settings → Conversation Experience replaces it (see Appearance.bubbleFor).
  static Color get bubbleOut => dark && _brand
      ? mutedTeal
      : dark
      ? Color.lerp(accentInk, Colors.black, .22)!
      : accentInk;

  // Ink
  static Color get ink => _p(0xFF0E161A, 0xFFE8EEF0);
  static Color get ink2 => _p(0xFF43565C, 0xFFA8B7BC);
  static Color get ink3 => _p(0xFF56696F, 0xFF8A9BA1);

  // Status
  static Color get error => _p(0xFFBA1A1A, 0xFFFF8A80);

  /// Unread counts: the logo's saffron dot, with [onBadge] text.
  static Color get badge => saffronGold;
  static Color get onBadge => deepSlate;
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
  static Color get toggleOn => _p(0xFF0B6E69, 0xFF1F938C);
  static Color get thumbPeach => _p(0xFFFFE5D9, 0xFF3A2A22);

  // Translation
  static Color get translationBg => _p(0xFFE0F2F1, 0xFF10302D);
  static Color get translationText => _p(0xFF00695C, 0xFF7EDDD0);
  static Color get translationBorder => _p(0xFFB2DFDB, 0xFF1F4D48);

  // Calls (always dark)
  static const callBg = deepSlate;
  static const callBgDeep = midnightBlue;
  static const callDock = Color(0xFF1B2A2F);
  static const callTimer = saffronGold;
  static const callAccept = Color(0xFF2E9E5B);
  static const callBorder = Color(0xFF2B3D43);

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

  /// The app's accent (Settings → Conversation Experience → Theme collections).
  static AccentColors get app => AccentColors(AppColors.accentInk, AppColors.accentGlow);

  final Color ink;
  final Color glow;
  final bool dark;

  /// IndooChat Teal has its own hand-picked shades.
  bool get _brand => ink == AppColors.emeraldTeal;

  Color get primary => dark ? glow : ink;

  /// Text on tinted chips (light in dark mode).
  Color get deep => _brand
      ? (dark ? const Color(0xFF8ED8D1) : AppColors.mutedTeal)
      : dark
      ? Color.lerp(glow, Colors.white, .35)!
      : Color.lerp(ink, Colors.black, .2)!;

  Color get tint => _brand
      ? (dark ? AppColors.mutedTeal : const Color(0xFFCFE3E1))
      : dark
      ? Color.lerp(ink, AppColors.deepSlate, .72)!
      : Color.lerp(ink, Colors.white, .84)!;

  /// The brand's gradient is the logo's: Deep Emerald Teal into Midnight Blue.
  LinearGradient get ctaGradient => LinearGradient(
    colors: [primary, _brand ? (dark ? AppColors.emeraldTeal : AppColors.midnightBlue) : Color.lerp(primary, Colors.black, dark ? .3 : .2)!],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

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
