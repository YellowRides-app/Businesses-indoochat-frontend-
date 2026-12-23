import 'dart:ui' show PointerDeviceKind;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'core/l10n/app_language.dart';
import 'core/layout/adaptive.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'data/mock/mock_backend.dart';
import 'features/calls/call_plan.dart';
import 'features/splash/splash_screen.dart';
import 'state/app_state.dart';
import 'state/appearance.dart';

class IndooChatBusinessApp extends StatefulWidget {
  const IndooChatBusinessApp({super.key});

  @override
  State<IndooChatBusinessApp> createState() => _IndooChatBusinessAppState();
}

class _IndooChatBusinessAppState extends State<IndooChatBusinessApp> with WidgetsBindingObserver {
  // ── Backend wiring ────────────────────────────────────────────────
  // Today: one in-memory MockBackend implements every repository.
  // Later: replace each argument with the real Api*Repository
  // (PostgreSQL / ScyllaDB / Redis behind the IndooChat Business API).
  static final _backend = MockBackend();
  final _state = AppState(
    auth: _backend,
    business: _backend,
    catalog: _backend,
    labelsRepo: _backend,
    quickRepliesRepo: _backend,
    automation: _backend,
    messagesRepo: _backend,
    translator: _backend,
    callsRepo: _backend,
    eventsRepo: _backend,
    broadcasts: _backend,
  );

  final _appearance = Appearance.instance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _state.loadTranslationSettings();
    _appearance.addListener(_onAppearance);
    AppLocale.instance.addListener(_rebuildAll);
    applySystemBars();
  }

  @override
  void dispose() {
    _appearance.removeListener(_onAppearance);
    AppLocale.instance.removeListener(_rebuildAll);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _appearance.tick(); // Smart schedule may have passed 8 PM / 7 AM
  }

  @override
  void didChangePlatformBrightness() {
    _appearance.setPlatformBrightness(WidgetsBinding.instance.platformDispatcher.platformBrightness);
  }

  /// Theme, chat colour, wallpaper or font size changed: switch the palette and
  /// rebuild every open screen so each one picks up the new colours at once.
  void _onAppearance() {
    _appearance.apply();
    applySystemBars();
    _rebuildAll();
  }

  /// Also when the app language changed: every open screen picks up the new words.
  void _rebuildAll() {
    setState(() {});
    void rebuild(Element e) {
      e.markNeedsBuild();
      e.visitChildren(rebuild);
    }

    (context as Element).visitChildren(rebuild);
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _state),
        ChangeNotifierProvider.value(value: _appearance),
      ],
      child: MaterialApp(
        title: 'IndooChat Business',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.current(),
        scrollBehavior: const _AnyPointerScrollBehavior(),
        locale: AppLocale.instance.language.locale,
        supportedLocales: [for (final l in appLanguages) l.locale],
        // Date and time pickers, copy / paste menus, and right-to-left layout for Urdu, Arabic and Hebrew.
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        navigatorKey: appNavigatorKey,
        builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: systemBarStyle(),
          child: _KeyboardDismisser(
            child: CallReminderHost(navigatorKey: appNavigatorKey, child: child!),
          ),
        ),
        home: const SplashScreen(),
      ),
    );
  }
}

/// Lets lists scroll by dragging with a mouse or trackpad as well as a finger,
/// so the app also scrolls inside the iOS Simulator / Android emulator windows.
class _AnyPointerScrollBehavior extends MaterialScrollBehavior {
  const _AnyPointerScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => PointerDeviceKind.values.toSet();
}

/// Closes the keyboard the way people expect on both phones: tap anywhere
/// outside a text field, or start dragging a list / page.
/// (iOS has no "hide keyboard" key, so without this it stays open.)
class _KeyboardDismisser extends StatelessWidget {
  const _KeyboardDismisser({required this.child});
  final Widget child;

  static void _close() => FocusManager.instance.primaryFocus?.unfocus();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: _close,
      child: NotificationListener<ScrollStartNotification>(
        onNotification: (n) {
          // A finger drag on a list closes the keyboard; scrolling inside the text field itself does not.
          final insideField = n.context?.findAncestorWidgetOfExactType<EditableText>() != null;
          if (n.dragDetails != null && !insideField) _close();
          return false;
        },
        child: child,
      ),
    );
  }
}

/// Status bar and navigation bar colours for the active light/dark palette.
void applySystemBars() => SystemChrome.setSystemUIOverlayStyle(systemBarStyle());

SystemUiOverlayStyle systemBarStyle() {
  final dark = AppColors.dark;
  return SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
    statusBarBrightness: dark ? Brightness.dark : Brightness.light,
    systemNavigationBarColor: AppColors.surface,
    systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark,
  );
}
