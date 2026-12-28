import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:indoochat_business/core/theme/app_theme.dart';
import 'package:indoochat_business/core/widgets/widgets.dart';
import 'package:indoochat_business/data/mock/mock_backend.dart';
import 'package:indoochat_business/data/models/models.dart';
import 'package:indoochat_business/features/chats/labels_screen.dart';
import 'package:indoochat_business/features/onboarding/profile_setup_screen.dart';
import 'package:indoochat_business/features/settings/business_profile_hub_screen.dart';
import 'package:indoochat_business/features/settings/settings_pages.dart';
import 'package:indoochat_business/features/tools/broadcast_screen.dart';
import 'package:indoochat_business/features/tools/catalog_screen.dart';
import 'package:indoochat_business/features/tools/edit_product_screen.dart';
import 'package:indoochat_business/features/tools/greeting_away_screen.dart';
import 'package:indoochat_business/features/tools/insights_screen.dart';
import 'package:indoochat_business/features/tools/quick_replies_screen.dart';
import 'package:indoochat_business/features/tools/social_account_screen.dart';
import 'package:indoochat_business/features/tools/tools_hub_screen.dart';
import 'package:indoochat_business/state/app_state.dart';
import 'package:indoochat_business/state/appearance.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// The Tools tab: the order of its sections, every option, services in the catalog and the social pages.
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

  Future<void> open(WidgetTester tester) async {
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
          ChangeNotifierProvider.value(value: state),
          ChangeNotifierProvider.value(value: Appearance.instance),
        ],
        child: MaterialApp(home: const Scaffold(body: ToolsHubScreen())),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Lets the mock server answer, then finishes the animations.
  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 700)));
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 20));
  }

  Future<void> show(WidgetTester tester, Finder row) async {
    await tester.scrollUntilVisible(row, 200, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
  }

  testWidgets('sections and options in order, and every option opens its page', (tester) async {
    await open(tester);
    const sections = <String, Map<String, Type>>{
      'Grow your business': {'Business Profile': BusinessProfileHubScreen, 'Catalog': CatalogScreen, 'Business Broadcast': BroadcastScreen},
      'Organise your chats': {
        'Lists': LabelsScreen,
        'Greeting Message': GreetingAwayScreen,
        'Away Message': GreetingAwayScreen,
        'Quick Replies': QuickRepliesScreen,
      },
      'Manage your account': {'Profile': ProfileSetupScreen, 'Instagram': SocialAccountScreen, 'Facebook': SocialAccountScreen},
      'Help center': {'Help center': HelpScreen},
    };
    // A tall window shows the whole page at once, so the order can be compared.
    tester.view.physicalSize = const Size(1170, 4800);
    await tester.pumpAndSettle();
    var y = tester.getTopLeft(find.text('Orders Created')).dy;
    for (final MapEntry(key: heading, value: options) in sections.entries) {
      for (final text in [find.widgetWithText(SectionHeading, heading), for (final o in options.keys) find.widgetWithText(NavRow, o)]) {
        final next = tester.getTopLeft(text).dy;
        expect(next, greaterThan(y), reason: heading);
        y = next;
      }
    }
    tester.view.physicalSize = const Size(1170, 2532);
    await tester.pumpAndSettle();

    await tester.tap(find.text('View Insights'));
    await tester.pumpAndSettle();
    expect(find.byType(InsightsScreen), findsOneWidget);
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();
    for (final options in sections.values) {
      for (final MapEntry(key: name, value: page) in options.entries) {
        final row = find.widgetWithText(NavRow, name);
        await show(tester, row);
        await tester.tap(row);
        await tester.pumpAndSettle();
        expect(find.byType(page), findsOneWidget, reason: name);
        // The page is about this option, not a shared one.
        if (page == GreetingAwayScreen || page == SocialAccountScreen) expect(find.widgetWithText(TopBar, name), findsOneWidget);
        tester.state<NavigatorState>(find.byType(Navigator).first).pop();
        await tester.pumpAndSettle();
      }
    }
  });

  testWidgets('greeting and away: each page saves its own message and keeps the other', (tester) async {
    await open(tester);
    final away = state.rules!.awayText;
    state.rules!.greetingEnabled = true;
    await show(tester, find.widgetWithText(NavRow, 'Greeting Message'));
    await tester.tap(find.widgetWithText(NavRow, 'Greeting Message'));
    await tester.pumpAndSettle();
    expect(find.text('Away Message'), findsNothing);
    await tester.enterText(find.byType(TextField), 'Welcome!');
    await tester.tap(find.widgetWithText(PrimaryButton, 'Save'));
    await settle(tester);
    expect(state.rules!.greetingText, 'Welcome!');
    expect(state.rules!.awayText, away);
  });

  testWidgets('Instagram: a link is saved as the username, shown to customers, and can be removed', (tester) async {
    await open(tester);
    final row = find.widgetWithText(NavRow, 'Instagram');
    await show(tester, row);
    await tester.tap(row);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'https://example.com/shop');
    await tester.pump();
    await tester.tap(find.widgetWithText(PrimaryButton, 'Save'));
    await tester.pumpAndSettle();
    expect(find.text('Check the username and try again.'), findsOneWidget);
    expect(state.profile!.social, isEmpty);
    await tester.enterText(find.byType(TextField), 'https://www.instagram.com/my.shop/?hl=en');
    await tester.pump();
    await tester.tap(find.widgetWithText(PrimaryButton, 'Save'));
    await settle(tester);
    expect(state.profile!.social, {SocialNetwork.instagram: 'my.shop'});
    expect(state.profile!.toJson()['instagram'], 'my.shop');
    await tester.tap(find.widgetWithText(NavRow, 'Remove'));
    await settle(tester);
    expect(state.profile!.social, isEmpty);
  });

  test('usernames and links of the two networks', () {
    const ig = SocialNetwork.instagram;
    const fb = SocialNetwork.facebook;
    expect(ig.usernameFrom(' @my_shop '), 'my_shop');
    expect(ig.usernameFrom('instagram.com/my_shop'), 'my_shop');
    expect(ig.usernameFrom('https://facebook.com/my_shop'), isNull);
    expect(ig.usernameFrom('https://notinstagram.com/my_shop'), isNull);
    expect(ig.usernameFrom('my shop'), isNull);
    expect(ig.usernameFrom('https://instagram.com/'), isNull);
    expect(fb.usernameFrom('https://m.facebook.com/my.shop'), 'my.shop');
    expect(fb.usernameFrom('https://www.facebook.com/profile.php?id=10005'), '10005');
    expect('${fb.link('my.shop')}', 'https://www.facebook.com/my.shop');
  });

  testWidgets('a service: no stock to fill in, and it is in the catalog', (tester) async {
    await open(tester);
    final before = state.products.where((p) => p.isService).length;
    await show(tester, find.widgetWithText(NavRow, 'Catalog'));
    await tester.tap(find.widgetWithText(NavRow, 'Catalog'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add to catalog'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterPill, 'Service'));
    await tester.pumpAndSettle();
    expect(find.byType(EditProductScreen), findsOneWidget);
    expect(find.text('Stock Quantity', skipOffstage: false), findsNothing);
    await tester.enterText(find.byType(TextField).at(0), 'Home delivery');
    await tester.enterText(find.byType(TextField).at(1), '150');
    await tester.pump();
    await tester.tap(find.text('Save Service'));
    await settle(tester);
    final service = state.products.firstWhere((p) => p.name == 'Home delivery');
    expect(service.isService && service.inStock, isTrue);
    expect(service.availability, 'Service');
    expect(service.toJson()['type'], 'service');
    expect(state.products.where((p) => p.isService).length, before + 1);
    expect(service.copy().isService, isTrue);
  });
}
