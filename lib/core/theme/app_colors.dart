import 'package:material_ui/material_ui.dart';

/// IndooChat Business — "Serene Blue Light" design tokens.
/// Source: stitch_indoochat_business_profile_setup/indoochat_business_design_system.md
class AppColors {
  AppColors._();

  // Brand
  static const primary = Color(0xFF245EDB);
  static const primaryDeep = Color(0xFF1949B8);
  static const primaryTint = Color(0xFFD3E2FF);

  // Surfaces
  static const surface = Color(0xFFFFFFFF);
  static const input = Color(0xFFF2F5FA);
  static const border = Color(0xFFE4EAF2);
  static const chatCanvas = Color(0xFFEFF3F8);
  static const bubbleBorder = Color(0xFFE1E7EF);

  // Ink
  static const ink = Color(0xFF17243B);
  static const ink2 = Color(0xFF526176);
  static const ink3 = Color(0xFF596A80);

  // Status
  static const error = Color(0xFFBA1A1A);
  static const badge = Color(0xFFD92D20);
  static const online = Color(0xFF4CAF50);
  static const onlineText = Color(0xFF2E7D32);
  static const pending = Color(0xFFE65100);
  static const pendingText = Color(0xFFB83E00);
  static const pendingBg = Color(0xFFFFF3E0);
  static const paid = Color(0xFF2E7D32);
  static const paidBg = Color(0xFFE8F5E9);
  static const shipped = Color(0xFF006975);
  static const shippedBg = Color(0xFFE0F7FA);
  static const vip = Color(0xFF6A1B9A);
  static const vipBg = Color(0xFFF3E5F5);
  static const oos = Color(0xFFC62828);
  static const oosBg = Color(0xFFFFEBEE);
  static const destructive = Color(0xFFE5484D);
  static const toggleOn = Color(0xFF34C759);
  static const thumbPeach = Color(0xFFFFE5D9);

  // Translation
  static const translationBg = Color(0xFFE0F2F1);
  static const translationText = Color(0xFF00695C);
  static const translationBorder = Color(0xFFB2DFDB);

  // Calls (dark)
  static const callBg = Color(0xFF101923);
  static const callBgDeep = Color(0xFF070B10);
  static const callDock = Color(0xFF1A2735);
  static const callTimer = Color(0xFF00D4AA);
  static const callBorder = Color(0xFF263648);

  static const ctaGradient = LinearGradient(colors: [primary, primaryDeep], begin: Alignment.topLeft, end: Alignment.bottomRight);

  static List<BoxShadow> ctaShadow = [BoxShadow(color: primary.withValues(alpha: 0.32), blurRadius: 20, offset: const Offset(0, 8), spreadRadius: -4)];
}
