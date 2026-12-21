import 'dart:ui' show PointerDeviceKind;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'data/mock/mock_backend.dart';
import 'features/calls/call_plan.dart';
import 'features/onboarding/phone_login_screen.dart';
import 'state/app_state.dart';

/// Lets app-wide overlays (the call reminder banner) open screens.
final appNavigatorKey = GlobalKey<NavigatorState>();

class IndooChatBusinessApp extends StatelessWidget {
  const IndooChatBusinessApp({super.key});

  @override
  Widget build(BuildContext context) {
    // ── Backend wiring ────────────────────────────────────────────────
    // Today: one in-memory MockBackend implements every repository.
    // Later: replace each argument with the real Api*Repository
    // (PostgreSQL / ScyllaDB / Redis behind the IndooChat Business API).
    final backend = MockBackend();

    return ChangeNotifierProvider(
      create: (_) => AppState(
        auth: backend,
        business: backend,
        catalog: backend,
        labelsRepo: backend,
        quickRepliesRepo: backend,
        automation: backend,
        messagesRepo: backend,
        callsRepo: backend,
        eventsRepo: backend,
        broadcasts: backend,
      ),
      child: MaterialApp(
        title: 'IndooChat Business',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        scrollBehavior: const _AnyPointerScrollBehavior(),
        navigatorKey: appNavigatorKey,
        builder: (context, child) => _KeyboardDismisser(
          child: CallReminderHost(navigatorKey: appNavigatorKey, child: child!),
        ),
        home: const PhoneLoginScreen(),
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
