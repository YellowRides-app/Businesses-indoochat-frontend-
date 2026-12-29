import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPageTransitionsBuilder;
import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

class AppTheme {
  AppTheme._();

  /// Theme for the active palette (light or dark, see [AppColors.dark]).
  /// [primary] replaces the app accent (one chat's own theme).
  static ThemeData current({Color? primary}) {
    final accent = primary ?? AppColors.primary;
    // Building a theme is slow (Flutter works out about 40 colours from the accent), so keep the last few.
    final key = (accent, AppColors.dark);
    if (_built.length > 8 && !_built.containsKey(key)) _built.clear();
    return _built[key] ??= _build(accent);
  }

  static final _built = <(Color, bool), ThemeData>{};

  static ThemeData _build(Color accent) {
    final family = GoogleFonts.plusJakartaSans().fontFamily;
    final base = ThemeData(
      useMaterial3: true,
      fontFamily: family,
      fontFamilyFallback: AppText.fallback,
      brightness: AppColors.dark ? Brightness.dark : Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: accent,
        brightness: AppColors.dark ? Brightness.dark : Brightness.light,
        primary: accent,
        onPrimary: Colors.white,
        surface: AppColors.surface,
        onSurface: AppColors.ink,
        error: AppColors.error,
      ),
      scaffoldBackgroundColor: AppColors.surface,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {TargetPlatform.android: _QuickAndroidTransition(), TargetPlatform.iOS: _QuickIosTransition(), TargetPlatform.macOS: _QuickIosTransition()},
      ),
      splashFactory: InkSparkle.splashFactory,
    );

    final text = base.textTheme.apply(bodyColor: AppColors.ink, displayColor: AppColors.ink);

    return base.copyWith(
      textTheme: text,
      textSelectionTheme: TextSelectionThemeData(cursorColor: accent, selectionColor: accent.withValues(alpha: 0.35), selectionHandleColor: accent),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: AppColors.ink,
        titleTextStyle: GoogleFonts.plusJakartaSans(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ).copyWith(fontFamilyFallback: AppText.fallback),
      ),
      dialogTheme: DialogThemeData(backgroundColor: AppColors.surface, surfaceTintColor: Colors.transparent),
      popupMenuTheme: PopupMenuThemeData(color: AppColors.surface, surfaceTintColor: Colors.transparent),
      dividerTheme: DividerThemeData(color: AppColors.border, thickness: 1, space: 1),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.dark ? const Color(0xFF22323A) : AppColors.ink,
        contentTextStyle: GoogleFonts.plusJakartaSans(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ).copyWith(fontFamilyFallback: AppText.fallback),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.input,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        hintStyle: GoogleFonts.plusJakartaSans(color: AppColors.ink3, fontSize: 15, fontWeight: FontWeight.w500).copyWith(fontFamilyFallback: AppText.fallback),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: accent, width: 1.5),
        ),
      ),
    );
  }
}

/// Typography shortcuts from the design system.
/// Each phone's own page change (also the swipe back), only quicker: the standard ones take about half a second.
const _pageChange = Duration(milliseconds: 280);

class _QuickAndroidTransition extends PredictiveBackPageTransitionsBuilder {
  const _QuickAndroidTransition();
  @override
  Duration get transitionDuration => _pageChange;
}

class _QuickIosTransition extends CupertinoPageTransitionsBuilder {
  const _QuickIosTransition();
  @override
  Duration get transitionDuration => _pageChange;
}

class AppText {
  AppText._();

  /// Plus Jakarta Sans has no Greek or Cyrillic. Without this, Android writes Greek in its Coptic font, with the accents
  /// in the wrong place. iPhones have no Roboto and choose a good font on their own.
  static const fallback = ['Roboto', 'sans-serif'];

  // One font lookup per size and weight, not one per text on every rebuild.
  static final _fonts = <(double, FontWeight), TextStyle>{};
  static TextStyle _s(double size, FontWeight w, [Color? c]) => (_fonts[(size, w)] ??= GoogleFonts.plusJakartaSans(
    fontSize: size,
    fontWeight: w,
  ).copyWith(fontFamilyFallback: fallback)).copyWith(color: c ?? AppColors.ink);
  static final _mono = GoogleFonts.jetBrainsMono(fontSize: 12.5, fontWeight: FontWeight.w600);

  /// Starts reading the bundled fonts, so the first screen already has them.
  static void preload() => [bodyLg, bodyMd, titleLg, labelLg, mono];

  static TextStyle get headlineLg => _s(24, FontWeight.w700).copyWith(height: 30 / 24, letterSpacing: -0.3);
  static TextStyle get titleXl => _s(22, FontWeight.w700).copyWith(letterSpacing: -0.2);
  static TextStyle get titleLg => _s(17, FontWeight.w600);
  static TextStyle get bodyLg => _s(16, FontWeight.w400);
  static TextStyle get labelLg => _s(15, FontWeight.w700);
  static TextStyle get bodyMd => _s(14, FontWeight.w500);
  static TextStyle get labelMd => _s(13, FontWeight.w600);
  static TextStyle get labelSm => _s(12, FontWeight.w700);
  static TextStyle get labelXs => _s(11, FontWeight.w500, AppColors.ink3);
  static TextStyle get sub => _s(12.5, FontWeight.w500, AppColors.ink2);
  static TextStyle get mono => _mono.copyWith(color: AppColors.primary);
}
