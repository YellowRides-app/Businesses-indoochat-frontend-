import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_language.dart';
import '../../core/layout/adaptive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/brand_logo.dart';
import '../onboarding/phone_login_screen.dart';

/// First screen: the logo with "IndooChat Business" under it.
///
/// The phone's own launch screen shows the same logo, size and background
/// (ios LaunchScreen.storyboard, android splash_logo.xml), so the name simply appears under it.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.duration = const Duration(milliseconds: 1200)});
  final Duration duration;

  static const logoSize = 120.0;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final _intro = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
  late final _name = CurvedAnimation(parent: _intro, curve: Curves.easeOutCubic);
  late final Timer _next;

  @override
  void initState() {
    super.initState();
    _intro.forward();
    _next = Timer(widget.duration, () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder<void>(
          transitionDuration: const Duration(milliseconds: 250),
          pageBuilder: (_, _, _) => const PhoneLoginScreen(),
          transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
        ),
      );
    });
  }

  @override
  void dispose() {
    _next.cancel();
    _name.dispose();
    _intro.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // The launch screen follows the phone's light/dark setting, so this one does too.
    final dark = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final ink = dark ? AppColors.offWhite : AppColors.deepSlate;
    // Same size on screen as the launch screen's logo, also where the app is drawn larger (tablets).
    final logo = SplashScreen.logoSize / FitWindow.of(context);
    return Scaffold(
      backgroundColor: dark ? AppColors.deepSlate : AppColors.offWhite,
      body: PageWidth(
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Exactly centred in the window, where the launch screen drew it.
            Center(child: BrandLogo(size: logo)),
            Align(
              child: FractionalTranslation(
                translation: const Offset(0, 0.5),
                child: Padding(
                  padding: EdgeInsets.only(top: logo / 2 + 22),
                  child: FadeTransition(
                    opacity: _name,
                    child: SlideTransition(
                      position: Tween(begin: const Offset(0, 0.35), end: Offset.zero).animate(_name),
                      child: Text.rich(
                        TextSpan(
                          text: tr('IndooChat '),
                          children: [
                            TextSpan(
                              text: tr('Business'),
                              style: TextStyle(color: dark ? AppColors.saffronGold : AppColors.emeraldTeal),
                            ),
                          ],
                        ),
                        textAlign: TextAlign.center,
                        style: AppText.headlineLg.copyWith(color: ink, fontSize: 26),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
