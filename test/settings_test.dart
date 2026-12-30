import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:indoochat_business/core/theme/app_theme.dart';
import 'package:indoochat_business/data/mock/mock_backend.dart';
import 'package:indoochat_business/app.dart';
import 'package:indoochat_business/features/chats/inbox_screen.dart';
import 'package:indoochat_business/features/chats/labels_screen.dart';
import 'package:indoochat_business/features/home/home_shell.dart';
import 'package:indoochat_business/features/onboarding/phone_login_screen.dart';
import 'package:indoochat_business/features/settings/app_language_screen.dart';
import 'package:indoochat_business/features/settings/chats_settings_screen.dart';
import 'package:indoochat_business/features/settings/language_intelligence_screen.dart';
import 'package:indoochat_business/features/settings/linked_devices_screen.dart';
import 'package:indoochat_business/features/settings/settings_pages.dart';
import 'package:indoochat_business/features/settings/settings_screen.dart';
import 'package:indoochat_business/features/settings/username_screen.dart';
import 'package:indoochat_business/features/tools/events_screen.dart';
import 'package:indoochat_business/features/tools/social_account_screen.dart';
import 'package:indoochat_business/core/widgets/widgets.dart';
import 'package:indoochat_business/core/media/media.dart';
import 'package:indoochat_business/data/models/models.dart';
import 'package:indoochat_business/state/accounts.dart';
import 'package:indoochat_business/state/app_state.dart';
import 'package:indoochat_business/state/appearance.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Settings: the profile on top, every row, search, the username and more than one account.
void main() {
  late AppState state;
  late MockBackend backend;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    GoogleFonts.config.allowRuntimeFetching = false;
    AppText.preload();
    await GoogleFonts.pendingFonts();
  });

  AppState newState() => AppState(
    auth: backend,
    business: backend,
    catalog: backend,
    labelsRepo: backend,
    quickRepliesRepo: backend,
    automation: backend,
    messagesRepo: backend,
    translator: backend,
    callsRepo: backend,
    eventsRepo: backend,
    broadcasts: backend,
    updatesRepo: backend,
  );

  Future<void> open(WidgetTester tester, {String home = 'settings'}) async {
    await tester.runAsync(() async {
      backend = MockBackend();
      state = newState();
      await state.loadAll();
    });
    addTearDown(state.dispose);
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(
            create: (_) => Accounts(first: state, create: newState),
          ),
          ChangeNotifierProvider.value(value: state),
          ChangeNotifierProvider.value(value: Appearance.instance),
        ],
        child: MaterialApp(home: home == 'settings' ? const SettingsScreen() : const HomeShell()),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Lets the mock server answer, then finishes the animations.
  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 700)));
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 20));
  }

  void back(WidgetTester tester) => tester.state<NavigatorState>(find.byType(Navigator).first).pop();

  testWidgets('no Settings in the bottom bar', (tester) async {
    await open(tester, home: 'shell');
    for (final tab in ['Chats', 'Updates', 'Calls', 'Tools']) {
      expect(find.text(tab), findsWidgets, reason: tab);
    }
    expect(find.text('Settings'), findsNothing);
    // It is still in the "+" menu.
    await tester.tap(find.byIcon(Icons.add_rounded).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
  });

  testWidgets('profile on top: photo left, QR and + right, username below in the middle', (tester) async {
    await open(tester);
    final photo = tester.getCenter(find.byType(BusinessLogo));
    final qr = tester.getCenter(find.byTooltip('Business QR code'));
    final plus = tester.getCenter(find.byTooltip('Add another account'));
    final username = tester.getCenter(find.text('Reserve username'));
    expect(photo.dx < username.dx && username.dx < qr.dx && qr.dx < plus.dx, isTrue);
    expect(username.dy, greaterThan(tester.getBottomLeft(find.byType(BusinessLogo)).dy));
    expect(tester.getCenter(find.byTooltip('Search settings')).dx, greaterThan(300));
  });

  testWidgets('every row in order, and each opens its page', (tester) async {
    await open(tester);
    const rows = <String, Type?>{
      'Linked Devices': LinkedDevicesScreen,
      'Account': AccountScreen,
      'Privacy': PrivacyScreen,
      'Lists': LabelsScreen,
      'Chats': ChatsSettingsScreen,
      'Appearance': AppearanceScreen,
      'Events': EventsScreen,
      'Notifications': NotificationsScreen,
      'Storage and data': StorageScreen,
      'Facebook and Instagram': SocialAccountsScreen,
      'App Language': AppLanguageScreen,
      'Language Intelligence': LanguageIntelligenceScreen,
      'Help and feedback': HelpScreen,
      'Invite a contact': null, // the phone's own share sheet
    };
    tester.view.physicalSize = const Size(1170, 4800);
    await tester.pumpAndSettle();
    var y = 0.0;
    for (final MapEntry(key: name, value: page) in rows.entries) {
      final row = find.widgetWithText(NavRow, name);
      expect(tester.getTopLeft(row).dy, greaterThan(y), reason: name);
      y = tester.getTopLeft(row).dy;
      if (page == null) continue;
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(find.byType(page), findsOneWidget, reason: name);
      back(tester);
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byTooltip('Search settings'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'dark mode');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Appearance'));
    await tester.pumpAndSettle();
    expect(find.byType(AppearanceScreen), findsOneWidget);
  });

  testWidgets('username: rules, taken, then from Instagram', (tester) async {
    await open(tester);
    await tester.tap(find.text('Reserve username'));
    await tester.pumpAndSettle();
    Future<void> next(String name) async {
      await tester.enterText(find.byType(TextField), name);
      await tester.pump();
      await tester.tap(find.widgetWithText(PrimaryButton, 'Next'));
      await settle(tester);
    }

    await next('a b');
    expect(find.text(BusinessProfile.usernameRules), findsOneWidget);
    await next('admin');
    expect(find.text('This username is taken. Try another one.'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilterPill, 'Instagram'));
    await tester.pumpAndSettle();
    await next('https://www.instagram.com/My.Shop/');
    expect(find.text('@my.shop'), findsOneWidget);
    expect(find.text('indoo.biz/@my.shop'), findsOneWidget);
    expect(state.profile!.username, isNull);
    await tester.tap(find.widgetWithText(PrimaryButton, 'Reserve username'));
    await settle(tester);
    expect(find.byType(UsernameScreen), findsNothing);
    expect(state.profile!.username, 'my.shop');
    expect(state.profile!.handle, 'indoo.biz/@my.shop');
    expect(find.text('my.shop'), findsOneWidget);
    expect(state.profile!.social, isEmpty);
  });

  test('what counts as a username', () {
    for (final ok in {'@My.Shop': 'my.shop', ' azaan_1 ': 'azaan_1', 'abc': 'abc'}.entries) {
      expect(BusinessProfile.usernameFrom(ok.key), ok.value);
    }
    for (final bad in ['ab', '12345', '.shop', 'shop.', 'my..shop', 'my shop', 'दुकान', 'a' * 31]) {
      expect(BusinessProfile.usernameFrom(bad), isNull, reason: bad);
    }
  });

  testWidgets('a second account: add, cancel, switch and log out', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const IndooChatBusinessApp());
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    Accounts accounts() => Provider.of<Accounts>(tester.element(find.byType(MaterialApp)), listen: false);

    Future<void> login(String number, String name) async {
      await tester.enterText(find.byType(TextField), number);
      await tester.pump();
      await tester.tap(find.text('Next'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      await tester.enterText(find.byType(TextField), '1234');
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      await tester.tap(find.text('Complete Setup'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      await tester.enterText(find.byType(TextField).first, name);
      await tester.pump();
      await tester.tap(find.text('Create Business Account'));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      expect(find.byType(InboxScreen), findsOneWidget);
    }

    Future<void> openAccounts() async {
      await tester.tap(find.byIcon(Icons.add_rounded).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Add another account'));
      await tester.pumpAndSettle();
    }

    await login('98290 12345', 'First Shop');
    final first = accounts().current;
    final chats = first.conversations.length;

    await openAccounts();
    await tester.tap(find.text('Add another account'));
    await tester.pumpAndSettle();
    expect(accounts().adding, isTrue);
    // The same number twice is refused, and "back" returns to the first account.
    await tester.enterText(find.byType(TextField), '9829012345');
    await tester.pump();
    await tester.tap(find.text('Next'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('This number is already on this phone'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(accounts().current, first);
    expect(accounts().all, hasLength(1));
    expect(find.byType(InboxScreen), findsOneWidget);

    await openAccounts();
    await tester.tap(find.text('Add another account'));
    await tester.pumpAndSettle();
    expect(find.byType(PhoneLoginScreen), findsOneWidget);
    await login('90000 11111', 'Second Shop');
    final second = accounts().current;
    expect(second, isNot(first));
    expect(second.profile!.phone, '+91 90000 11111');
    expect(second.conversations, isEmpty);
    expect(second.linkedDevices, isEmpty);

    await openAccounts();
    await tester.tap(find.text('First Shop'));
    await tester.pumpAndSettle();
    expect(accounts().current, first);
    expect(first.profile!.name, 'First Shop');
    expect(first.conversations, hasLength(chats));

    // Logging out of one opens the other; logging out of the last one opens the login page.
    for (final left in [second, null]) {
      await tester.tap(find.byIcon(Icons.add_rounded).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      // It asks first, from each of the three places; "Cancel" changes nothing.
      final before = accounts().current;
      final confirm = find.widgetWithText(TextButton, 'Log out');
      Future<void> cancel() async {
        await tester.pumpAndSettle();
        expect(confirm, findsOneWidget);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(accounts().current, before);
        expect(before.loggedIn, isTrue);
      }

      await tester.tap(find.byTooltip('Log out').hitTestable());
      await cancel();
      await tester.tap(find.text('Account'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Log out'), 300, scrollable: find.byType(Scrollable).last);
      await tester.tap(find.text('Log out'));
      await cancel();
      await tester.tap(find.byTooltip('Back').hitTestable());
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Log out'), 300, scrollable: find.byType(Scrollable).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Log out'));
      await tester.pumpAndSettle();
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      if (left != null) expect(accounts().current, left);
    }
    expect(find.byType(PhoneLoginScreen), findsOneWidget);
    for (final a in accounts().all) {
      a.stop();
    }
  });
}
