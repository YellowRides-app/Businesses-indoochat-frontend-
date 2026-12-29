// Opens every screen at the window size of every supported device, upright and sideways,
// and fails if anything is cut off ("overflowed by … pixels") or throws.
//
//   flutter test test/responsive_test.dart
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:indoochat_business/core/l10n/app_language.dart';
import 'package:indoochat_business/core/layout/adaptive.dart';
import 'package:indoochat_business/core/media/media.dart';
import 'package:indoochat_business/core/theme/app_theme.dart';
import 'package:indoochat_business/core/widgets/widgets.dart';
import 'package:indoochat_business/data/mock/mock_backend.dart';
import 'package:indoochat_business/data/models/models.dart';
import 'package:indoochat_business/features/calls/active_call_screen.dart';
import 'package:indoochat_business/features/calls/call_plan.dart';
import 'package:indoochat_business/features/calls/incoming_call_screen.dart';
import 'package:indoochat_business/features/camera/camera_screen.dart';
import 'package:indoochat_business/features/chats/chat_screen.dart';
import 'package:indoochat_business/features/chats/inbox_screen.dart';
import 'package:indoochat_business/features/chats/labels_screen.dart';
import 'package:indoochat_business/features/chats/starred_screen.dart';
import 'package:indoochat_business/features/chats/translation_sheets.dart';
import 'package:indoochat_business/features/home/home_shell.dart';
import 'package:indoochat_business/features/onboarding/language_select_screen.dart';
import 'package:indoochat_business/features/onboarding/otp_screen.dart';
import 'package:indoochat_business/features/onboarding/phone_login_screen.dart';
import 'package:indoochat_business/features/onboarding/profile_setup_screen.dart';
import 'package:indoochat_business/features/settings/app_language_screen.dart';
import 'package:indoochat_business/features/settings/backend_trace_screen.dart';
import 'package:indoochat_business/features/settings/business_profile_hub_screen.dart';
import 'package:indoochat_business/features/settings/chats_settings_screen.dart';
import 'package:indoochat_business/features/settings/linked_devices_screen.dart';
import 'package:indoochat_business/features/settings/translation_languages_screen.dart';
import 'package:indoochat_business/features/settings/translation_plan_screen.dart';
import 'package:indoochat_business/features/settings/settings_pages.dart';
import 'package:indoochat_business/features/settings/settings_screen.dart';
import 'package:indoochat_business/features/settings/language_intelligence_screen.dart';
import 'package:indoochat_business/features/splash/splash_screen.dart';
import 'package:indoochat_business/features/tools/broadcast_screen.dart';
import 'package:indoochat_business/features/tools/catalog_screen.dart';
import 'package:indoochat_business/features/tools/create_event_screen.dart';
import 'package:indoochat_business/features/tools/edit_product_screen.dart';
import 'package:indoochat_business/features/tools/events_screen.dart';
import 'package:indoochat_business/features/tools/greeting_away_screen.dart';
import 'package:indoochat_business/features/tools/insights_screen.dart';
import 'package:indoochat_business/features/tools/social_account_screen.dart';
import 'package:indoochat_business/features/tools/new_group_screen.dart';
import 'package:indoochat_business/features/tools/quick_replies_screen.dart';
import 'package:indoochat_business/features/updates/channel_screens.dart';
import 'package:indoochat_business/features/updates/status_screens.dart';
import 'package:indoochat_business/features/settings/accounts_sheet.dart';
import 'package:indoochat_business/features/settings/username_screen.dart';
import 'package:indoochat_business/state/accounts.dart';
import 'package:indoochat_business/state/app_state.dart';
import 'package:indoochat_business/state/appearance.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Window sizes in points / dp, upright. Every one is also tested sideways.
const devices = <String, Size>{
  'small phone': Size(320, 568),
  'iPhone 17e': Size(390, 844),
  'iPhone 17 / 18 Pro': Size(402, 874),
  'iPhone Air': Size(420, 912),
  'iPhone 18 Pro Max': Size(440, 956),
  'Galaxy Z Flip open': Size(360, 840),
  'Galaxy Z Flip cover': Size(360, 330),
  'Galaxy Z Flip half folded': Size(360, 420),
  'foldable open': Size(690, 830),
  'iPhone Duo open': Size(951, 669),
  'iPhone Duo closed': Size(466, 678),
  'iPad mini': Size(744, 1133),
  'iPad / iPad Air 11': Size(820, 1180),
  'iPad Pro 11': Size(834, 1210),
  'iPad Air 13': Size(1024, 1366),
  'iPad Pro 13': Size(1032, 1376),
  'Android tablet': Size(800, 1280),
  'iPad split screen': Size(507, 1180),
};

AppState newState() {
  final b = MockBackend();
  return AppState(
    auth: b,
    business: b,
    catalog: b,
    labelsRepo: b,
    quickRepliesRepo: b,
    automation: b,
    messagesRepo: b,
    translator: b,
    callsRepo: b,
    eventsRepo: b,
    broadcasts: b,
    updatesRepo: b,
  );
}

void main() {
  late AppState state;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    GoogleFonts.config.allowRuntimeFetching = false;
    // Voice notes: the recorder is part of the phone.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('com.llfbandit.record/messages'),
      (_) async => null,
    );
    for (final w in [FontWeight.w400, FontWeight.w500, FontWeight.w600, FontWeight.w700]) {
      GoogleFonts.plusJakartaSans(fontWeight: w);
    }
    GoogleFonts.jetBrainsMono(fontWeight: FontWeight.w600);
    await GoogleFonts.pendingFonts();
  });

  Widget app(Widget home) => MultiProvider(
    providers: [
      ChangeNotifierProvider(
        create: (_) => Accounts(first: state, create: newState),
      ),
      ChangeNotifierProvider.value(value: state),
      ChangeNotifierProvider.value(value: Appearance.instance),
    ],
    child: MaterialApp(
      navigatorKey: appNavigatorKey,
      theme: AppTheme.current(),
      locale: AppLocale.instance.language.locale,
      supportedLocales: [for (final l in appLanguages) l.locale],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: sameLayout,
      home: home,
    ),
  );

  /// Runs [check] at every size (or only on the devices named in [only]) and reports all problems at once,
  /// or adds them to [collect].
  Future<void> everywhere(WidgetTester tester, Future<void> Function() check, {Set<String>? only, Set<String>? collect}) async {
    final problems = collect ?? <String>{};
    final old = FlutterError.onError;
    await tester.runAsync(() async {
      state = newState();
      await state.sendOtp('+91 9876543210');
      await state.verifyOtp('1234');
      await state.loadAll();
    });
    for (final d in devices.entries.where((d) => only?.contains(d.key) ?? true)) {
      for (final size in {d.value, d.value.flipped}) {
        FlutterError.onError = (e) {
          final where = RegExp(r'[\w/]+\.dart:\d+').firstMatch(e.toString())?.group(0) ?? '';
          problems.add('${d.key} ${size.width.toInt()}x${size.height.toInt()}: ${e.exceptionAsString().split('\n').first} $where');
        };
        tester.view.devicePixelRatio = 3;
        tester.view.physicalSize = size * 3;
        // iPhone Duo keeps the clock and wifi in a strip down the right side.
        tester.view.padding = d.key.contains('Duo') ? const FakeViewPadding(right: 84 * 3, bottom: 34 * 3) : FakeViewPadding.zero;
        await check();
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 5));
      }
    }
    FlutterError.onError = old;
    tester.view.reset();
    if (collect == null) expect(problems, isEmpty, reason: problems.join('\n'));
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
  }

  final pages = <String, Widget Function()>{
    'splash': () => const SplashScreen(),
    'login': () => const PhoneLoginScreen(),
    'otp': () => const OtpScreen(),
    'language': () => const LanguageSelectScreen(),
    'profile setup': () => const ProfileSetupScreen(),
    for (var i = 0; i < 4; i++) 'tab $i': () => HomeShell(initialTab: i),
    'chat': () => ChatScreen(conversationId: state.conversations.firstOrNull?.id ?? '-'),
    'labels': () => const LabelsScreen(),
    'starred': () => const StarredScreen(),
    'schedule call': () => const ScheduleCallScreen(),
    'camera': () => const CameraScreen(),
    'linked devices': () => const LinkedDevicesScreen(),
    'appearance': () => const AppearanceScreen(),
    'chats settings': () => const ChatsSettingsScreen(),
    'username': () => const UsernameScreen(),
    'facebook and instagram': () => const SocialAccountsScreen(),
    'add account': () => PhoneLoginScreen(onCancel: () {}),
    'chat theme': () => const ChatsSettingsScreen(conversationId: 'x', chatName: 'A customer with a long name'),
    'backend trace': () => const BackendTraceScreen(),
    'account': () => const AccountScreen(),
    'privacy': () => const PrivacyScreen(),
    'notifications': () => const NotificationsScreen(),
    'storage': () => const StorageScreen(),
    'help': () => const HelpScreen(),
    'settings': () => const SettingsScreen(),
    'settings search': () => const SettingsSearchScreen(),
    'profile': () => const BusinessProfileHubScreen(),
    'translation languages': () => const TranslationLanguagesScreen(),
    'language intelligence': () => const LanguageIntelligenceScreen(),
    'app language': () => const AppLanguageScreen(),
    'translation plan': () => const TranslationPlanScreen(),
    'events': () => const EventsScreen(),
    'new event': () => const CreateEventScreen(),
    'greeting': () => const GreetingAwayScreen(away: false),
    'away': () => const GreetingAwayScreen(away: true),
    'instagram': () => const SocialAccountScreen(network: SocialNetwork.instagram),
    'new service': () => EditProductScreen(
      product: Product(id: 'sv', name: '', price: 0, sku: '', collection: '', isService: true),
    ),
    'broadcast': () => const BroadcastScreen(),
    'catalog': () => const CatalogScreen(),
    'new product': () => const EditProductScreen(),
    'insights': () => const InsightsScreen(),
    'new group': () => const NewGroupScreen(),
    'quick replies': () => const QuickRepliesScreen(),
    'my status': () => const MyStatusScreen(),
    'text status': () => const TextStatusScreen(),
    'status privacy': () => const StatusPrivacyScreen(),
    'status archive': () => const StatusArchiveScreen(),
    'new channel': () => const EditChannelScreen(),
    'channel': () => ChannelScreen(channelId: state.channels.firstOrNull?.id ?? '-'),
  };
  Future<void> look(WidgetTester tester, Widget page, {VoidCallback? each}) async {
    await tester.pumpWidget(app(page));
    await settle(tester);
    each?.call();
    // Scroll through long pages so everything on them is laid out once.
    final lists = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down);
    for (var i = 0; i < 4 && lists.evaluate().isNotEmpty; i++) {
      await tester.drag(lists.first, const Offset(0, -400), warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 100));
      each?.call();
    }
  }

  for (final p in pages.entries) {
    testWidgets('page: ${p.key}', (tester) => everywhere(tester, () => look(tester, p.value())));
  }

  for (final incoming in [true, false]) {
    testWidgets('page: ${incoming ? 'incoming' : 'active'} call', (tester) async {
      await everywhere(tester, () async {
        final id = state.conversations.firstOrNull?.id;
        if (id == null) return; // no chats without demo data
        for (final video in incoming ? [false] : [false, true]) {
          await tester.pumpWidget(
            app(incoming ? IncomingCallScreen(conversationId: id) : ActiveCallScreen(key: ValueKey(video), conversationId: id, video: video)),
          );
          await settle(tester);
        }
      });
    });
  }

  Message customerSays(String text) => Message(id: 'x', conversationId: '-', fromMe: false, time: '9:41 AM', text: text);
  final sheets = <String, void Function(BuildContext)>{
    'business QR': showBusinessQr,
    'accounts': showAccounts,
    'call plan': showCallPlan,
    'new label': showLabelEditor,
    'add status': showAddStatus,
    'choose photo': (c) => choosePhoto(c, title: 'Product photo', canRemove: true),
    'pick one': (c) => pickOne(c, title: 'Pick', options: [for (var i = 0; i < 9; i++) 'Option $i'], current: 'Option 1'),
    'chat language': (c) => showTargetLanguagePicker(c, state.conversations.firstOrNull?.id ?? '-'),
    'translate message: download first': (c) => showTranslationSheet(c, customerSays('Assalam-o-Alaikum! کیا شاہی نیلے رنگ کا کرتا دستیاب ہے؟')),
    'translate message: ask first': (c) => showTranslationSheet(c, customerSays('Bhaiya kya ye kurta size M mein milega? Kal tak chahiye.')),
    'translation mode': showTranslationModeSheet,
    'toast': (c) => showToast(c, 'A longer message that has to wrap on small phones without being cut off'),
  };
  Future<void> openSheet(WidgetTester tester, void Function(BuildContext) open) async {
    late BuildContext ctx;
    await tester.pumpWidget(
      app(
        Scaffold(
          body: Builder(
            builder: (c) {
              ctx = c;
              return const SizedBox.expand();
            },
          ),
        ),
      ),
    );
    open(ctx);
    await settle(tester);
  }

  for (final s in sheets.entries) {
    testWidgets('sheet: ${s.key}', (tester) => everywhere(tester, () => openSheet(tester, s.value)));
  }

  // Six languages with long words, wide letters or right-to-left text. Others: --dart-define=LANGS=fr,ja
  const codes = String.fromEnvironment('LANGS', defaultValue: 'hi,ur,de,ta,ru,hu');
  for (final code in codes.split(',')) {
    testWidgets('all pages in: $code', (tester) async {
      final language = appLanguages.firstWhere((l) => l.code == code);
      await tester.runAsync(() => AppLocale.instance.choose(language));
      final words = (jsonDecode(File('assets/l10n/${language.file ?? code}.json').readAsStringSync()) as Map).cast<String, String>();
      final tooLong = <String>{};
      final forgotten = <String>{}; // shown in English although there is a translation
      try {
        for (final p in pages.entries) {
          await everywhere(
            tester,
            () => look(
              tester,
              p.value(),
              each: () {
                if (p.key.contains('language')) return; // lists of languages show each English name
                for (final t in tester.widgetList<RichText>(find.byType(RichText))) {
                  final text = t.text.toPlainText();
                  if ((words[text] ?? text) != text) forgotten.add('${p.key}: $text');
                }
              },
            ),
            only: {'small phone', 'iPhone Duo closed'},
            collect: tooLong,
          );
        }
        for (final s in sheets.values) {
          await everywhere(tester, () => openSheet(tester, s), only: {'small phone', 'iPhone Duo closed'}, collect: tooLong);
        }
        expect(tooLong, isEmpty, reason: tooLong.join('\n'));
        expect(forgotten, isEmpty, reason: forgotten.join('\n'));
      } finally {
        await tester.runAsync(() => AppLocale.instance.choose(appLanguages.firstWhere((l) => l.code == 'en')));
      }
    }, tags: 'languages');
  }

  testWidgets('sheets: chat menu, attach, message menu', (tester) async {
    await everywhere(tester, () async {
      final c = state.conversations.firstOrNull;
      if (c == null) return;
      for (final open in [find.byTooltip('More options'), find.byIcon(Icons.add_rounded)]) {
        await tester.pumpWidget(app(ChatScreen(key: UniqueKey(), conversationId: c.id)));
        await settle(tester);
        await tester.tap(open.first, warnIfMissed: false);
        await settle(tester);
        await tester.pumpWidget(const SizedBox());
      }
    });
  });

  testWidgets('an open "+" menu stays with its button when the phone is folded or opened', (tester) async {
    await tester.runAsync(() async {
      state = newState();
      await state.sendOtp('+91 9876543210');
      await state.verifyOtp('1234');
      await state.loadAll();
    });
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(466, 678);
    await tester.pumpWidget(app(const HomeShell()));
    await settle(tester);
    final plus = find.byTooltip('Business quick actions').first;
    await tester.tap(plus);
    await settle(tester);
    for (final size in const [Size(466, 678), Size(951, 669), Size(360, 840), Size(690, 830)]) {
      tester.view.physicalSize = size;
      await settle(tester);
      final menu = tester.getRect(find.ancestor(of: find.text('Linked Devices'), matching: find.byType(IntrinsicWidth)).first);
      final button = tester.getRect(plus);
      // It opens to the side with more room: same right edge as the button, or same left edge.
      expect(math.min((menu.right - button.right).abs(), (menu.left - button.left).abs()), lessThan(12), reason: '$size: $menu, $button');
      expect(menu.top, closeTo(button.bottom + 6, 12), reason: '$size: $menu, $button');
    }
    await tester.tap(find.text('Linked Devices'));
    await settle(tester);
    expect(find.byType(LinkedDevicesScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
    tester.view.reset();
  });

  testWidgets('code page on the Flip cover screen: boxes visible, keyboard comes back on a tap', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 330);
    await tester.runAsync(() async => state = newState());
    await tester.pumpWidget(app(const OtpScreen()));
    await settle(tester);
    final field = tester.getRect(find.byType(TextField));
    expect(field.bottom, lessThanOrEqualTo(tester.getRect(find.byType(BottomCta)).top));
    expect(tester.testTextInput.isVisible, isTrue);
    tester.testTextInput.hide(); // closed with the back key, the field keeps the focus
    expect(tester.testTextInput.isVisible, isFalse);
    await tester.tapAt(field.center);
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
    tester.view.reset();
  });

  testWidgets('open chat survives folding and unfolding', (tester) async {
    await tester.runAsync(() async {
      state = newState();
      await state.sendOtp('+91 9876543210');
      await state.verifyOtp('1234');
      await state.loadAll();
    });
    final c = state.conversations.firstOrNull;
    if (c == null) return;
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 860);
    await tester.pumpWidget(app(const HomeShell()));
    await settle(tester);
    await tester.tap(find.text(c.customer.name).first);
    await settle(tester);
    expect(find.byType(ChatScreen), findsOneWidget);
    expect(find.byTooltip('Back'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'half typed');

    tester.view.physicalSize = const Size(1024, 800); // unfold
    await settle(tester);
    expect(find.text('half typed'), findsOneWidget);
    expect(find.byType(InboxScreen).hitTestable(), findsOneWidget);
    expect(find.byTooltip('Back'), findsNothing); // the list is next to it

    tester.view.physicalSize = const Size(400, 860); // fold
    await settle(tester);
    expect(find.text('half typed'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    expect(find.byType(ChatScreen), findsNothing);
    expect(find.byType(InboxScreen).hitTestable(), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
    tester.view.reset();
  });
}
