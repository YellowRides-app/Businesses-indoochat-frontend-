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
      builder: (context, child) => FitWindow(child: sameLayout(context, child)),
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

  testWidgets('translation: the button beside Inbox and the entry in "+" open Language Intelligence, on every size', (tester) async {
    await tester.runAsync(() async {
      state = newState();
      await state.loadAll();
    });
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    final button = find.byTooltip('Language Intelligence').hitTestable();
    final plus = find.byTooltip('Business quick actions').hitTestable();
    for (final size in const [
      Size(320, 568),
      Size(402, 874),
      Size(874, 402),
      Size(360, 330),
      Size(466, 678),
      Size(951, 669),
      Size(744, 1133),
      Size(1376, 1032),
    ]) {
      for (final fromMenu in [false, true]) {
        tester.view.physicalSize = size;
        await tester.pumpWidget(app(const HomeShell()));
        await settle(tester);
        expect(button, findsOneWidget, reason: '$size');
        expect(tester.getCenter(button).dy, closeTo(tester.getCenter(plus).dy, 1), reason: '$size');
        expect(tester.getRect(button).right, lessThan(tester.getRect(plus).left), reason: '$size');
        // The search box keeps room for a few words.
        expect(tester.getSize(find.byType(SearchField).hitTestable().first).width, greaterThan(100), reason: '$size');
        if (fromMenu) {
          await tester.tap(plus);
          await settle(tester);
          await tester.tap(find.text('Language Intelligence').hitTestable());
        } else {
          await tester.tap(button);
        }
        await settle(tester);
        expect(find.byType(LanguageIntelligenceScreen).hitTestable(), findsOneWidget, reason: '$size, menu: $fromMenu');
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 5));
      }
    }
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

  testWidgets('Flip cover screen: whole "+" menu visible, and the open page stays when the phone is opened', (tester) async {
    await tester.runAsync(() async {
      state = newState();
      await state.sendOtp('+91 9876543210');
      await state.verifyOtp('1234');
      await state.loadAll();
    });
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 330);
    await tester.pumpWidget(app(const HomeShell()));
    await settle(tester);
    final compose = tester.getRect(find.byTooltip('New message'));
    expect(find.byTooltip('New message').hitTestable(), findsOneWidget);
    // On the filter row, so it covers no chat.
    expect((compose.center.dy - tester.getCenter(find.text('All')).dy).abs(), lessThan(4));
    await tester.tap(find.byTooltip('Business quick actions').first);
    await settle(tester);
    for (final entry in [
      'New Group',
      'Business Broadcast',
      'Business Communities',
      'Linked Devices',
      'Starred Messages',
      'Events',
      'Language Intelligence',
      'Settings',
    ]) {
      expect(find.text(entry).hitTestable(), findsOneWidget, reason: entry);
      expect(tester.getRect(find.text(entry)).bottom, lessThan(330), reason: entry);
    }
    await tester.tap(find.text('Settings'));
    await settle(tester);
    final page = tester.element(find.byType(SettingsScreen));
    for (final size in const [Size(360, 840), Size(360, 330), Size(840, 360)]) {
      tester.view.physicalSize = size;
      await settle(tester);
      expect(tester.element(find.byType(SettingsScreen)), same(page), reason: '$size');
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
    tester.view.reset();
  });

  testWidgets('Flip cover screen: every box that is typed in stays visible above the keyboard', (tester) async {
    await tester.runAsync(() async {
      state = newState();
      await state.sendOtp('+91 9876543210');
      await state.verifyOtp('1234');
      await state.loadAll();
    });
    const top = 24.0;
    const keyboard = 224.0;
    final problems = <String>{};
    final old = FlutterError.onError;
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 330);
    tester.view.viewPadding = const FakeViewPadding(top: top, bottom: 24);

    Future<void> check(String name, Future<void> Function() open, {String? type}) async {
      FlutterError.onError = (e) => problems.add('$name: ${e.exceptionAsString().split('\n').first}');
      Future<void> fresh() async {
        tester.view.padding = const FakeViewPadding(top: top, bottom: 24);
        tester.view.viewInsets = FakeViewPadding.zero;
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 5));
        await open();
      }

      await fresh();
      final boxes = find.byType(EditableText).evaluate().length;
      for (var i = 0; i < boxes; i++) {
        if (i > 0) await fresh();
        final box = find.byType(EditableText).at(i);
        final field = tester.widget<EditableText>(box);
        if (field.readOnly || !field.focusNode.canRequestFocus) continue; // folded away while its switch is off
        await tester.ensureVisible(box);
        await tester.showKeyboard(box);
        tester.view.padding = const FakeViewPadding(top: top);
        tester.view.viewInsets = const FakeViewPadding(bottom: keyboard);
        await settle(tester);
        if (type != null) await tester.enterText(box, type);
        await settle(tester);
        final now = find.byWidgetPredicate((w) => w is EditableText && w.focusNode.hasFocus);
        if (now.evaluate().isEmpty) {
          problems.add('$name, box $i: lost the cursor');
          continue;
        }
        // The line with the cursor; a tall box may continue below it.
        final editable = tester.state<EditableTextState>(now.first).renderEditable;
        final caret = MatrixUtils.transformRect(
          editable.getTransformTo(null),
          editable.getLocalRectForCaret(editable.selection?.extent ?? const TextPosition(offset: 0)),
        );
        if (caret.top < top - 1 || caret.bottom > 330 - keyboard + 1) {
          problems.add('$name, box $i: cursor at ${caret.top.round()}–${caret.bottom.round()}, free is ${top.round()}–${(330 - keyboard).round()}');
        }
      }
    }

    for (final p in pages.entries) {
      await check(p.key, () async {
        await tester.pumpWidget(app(p.value()));
        await settle(tester);
      });
    }
    for (final s in sheets.entries) {
      await check('sheet ${s.key}', () => openSheet(tester, s.value));
    }
    Future<void> Function() tapping(Widget Function() page, List<Finder> taps) => () async {
      await tester.pumpWidget(app(page()));
      await settle(tester);
      for (final t in taps) {
        for (var i = 0; i < 20 && t.evaluate().isEmpty; i++) {
          await tester.drag(find.byType(Scrollable).first, const Offset(0, -120));
          await tester.pump();
        }
        if (t.evaluate().isEmpty) {
          problems.add('nothing to tap: $t');
          return;
        }
        await tester.ensureVisible(t.first);
        await tester.pump();
        await tester.tap(t.first);
        await settle(tester);
      }
    };
    final chatId = state.conversations.firstOrNull?.id;
    Widget chat() => ChatScreen(key: UniqueKey(), conversationId: chatId!);
    if (chatId != null) {
      await check('chat, quick replies', tapping(chat, []), type: '/');
      await check('chat, long message', tapping(chat, []), type: 'A long message. ' * 20);
      await check('poll', tapping(chat, [find.byTooltip('Attach file'), find.text('Poll')]));
    }
    await check('quick reply', tapping(() => const QuickRepliesScreen(), [find.byIcon(Icons.add_rounded)]));
    await check('photo caption', tapping(() => const CapturedScreen(path: 'none.jpg', isVideo: true), []));
    await check('number', tapping(() => const AccountScreen(), [find.text('Business number')]));
    await check('delete account', tapping(() => const AccountScreen(), [find.text('Delete business account')]));
    await check('log out', tapping(() => const SettingsScreen(), [find.byTooltip('Log out')]));
    await check('support', tapping(() => const HelpScreen(), [find.text('Contact support')]));
    await check('email', tapping(() => const AccountScreen(), [find.text('Recovery email')]));
    await check('PIN', tapping(() => const AccountScreen(), [find.byType(Toggle)]));
    FlutterError.onError = old;
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
    tester.view.reset();
    expect(problems, isEmpty, reason: problems.join('\n'));
  });

  testWidgets('Flip cover screen: search shows its result above the keyboard, and the keyboard stays closed after a sheet', (tester) async {
    await tester.runAsync(() async {
      state = newState();
      await state.sendOtp('+91 9876543210');
      await state.verifyOtp('1234');
      await state.loadAll();
    });
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 330);
    tester.view.padding = const FakeViewPadding(top: 24);
    tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 24);
    await tester.pumpWidget(app(const HomeShell()));
    await settle(tester);
    final box = find.byType(EditableText).first;
    bool typing() => tester.widget<EditableText>(box).focusNode.hasFocus;
    await tester.showKeyboard(box);
    tester.view.viewInsets = const FakeViewPadding(bottom: 224);
    await settle(tester);
    expect(typing(), isTrue);
    final name = state.conversations.lastOrNull?.customer.name;
    if (name != null) {
      await tester.enterText(box, name);
      await settle(tester);
      expect(typing(), isTrue);
      expect(tester.getRect(find.text(name).last).bottom, lessThan(330 - 224 + 1));
      await tester.enterText(box, '');
    }
    tester.view.viewInsets = FakeViewPadding.zero;
    await settle(tester);
    await tester.tap(find.byTooltip('New message'));
    await settle(tester);
    Navigator.of(tester.element(find.text('New Message'))).pop();
    await settle(tester);
    expect(find.text('New Message'), findsNothing);
    expect(typing(), isFalse);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
    tester.view.reset();
  });

  for (final (name, size, keyboard) in [
    ('iPad 13 upright', const Size(1032, 1376), 420.0),
    ('iPad 13 on its side', const Size(1376, 1032), 500.0),
    ('iPad mini', const Size(744, 1133), 380.0),
    ('iPhone Duo open', const Size(951, 669), 300.0),
  ]) {
    testWidgets('sign up on $name: a card in the middle, and the box being typed in stays above the keyboard', (tester) async {
      await tester.runAsync(() async {
        state = newState();
        await state.loadAll();
      });
      addTearDown(tester.view.reset);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      for (final page in [const PhoneLoginScreen(), const OtpScreen(), const LanguageSelectScreen(), const ProfileSetupScreen()]) {
        tester.view.viewInsets = FakeViewPadding.zero;
        await tester.pumpWidget(app(page));
        await settle(tester);
        final button = tester.getRect(find.byType(PrimaryButton));
        expect(button.center.dx, closeTo(size.width / 2, 1), reason: '$page');
        expect(button.width, lessThan(640), reason: '$page');
        expect(button.bottom, lessThan(size.height - 15), reason: '$page');
        final seen = <TextEditingController>{};
        final boxes = find.byWidgetPredicate((w) => w is EditableText && !seen.contains(w.controller));
        final typedIn = find.byWidgetPredicate((w) => w is EditableText && w.focusNode.hasFocus);
        final count = page is ProfileSetupScreen ? 3 : 1;
        for (var i = 0; i < count; i++) {
          // Boxes further down a long form exist only once it is scrolled to them.
          for (var drags = 0; boxes.evaluate().isEmpty && drags < 6; drags++) {
            await tester.drag(find.byType(Scrollable).first, const Offset(0, -120));
            await settle(tester);
          }
          final box = boxes.first;
          final controller = tester.widget<EditableText>(box).controller;
          await tester.ensureVisible(box);
          await tester.showKeyboard(box);
          seen.add(controller);
          // The keyboard slides up, as on a real device.
          for (var step = 1; step <= 10; step++) {
            tester.view.viewInsets = FakeViewPadding(bottom: keyboard * step / 10);
            await tester.pump(const Duration(milliseconds: 25));
          }
          await settle(tester);
          expect(typedIn, findsOneWidget, reason: '$page box $i');
          final at = tester.getRect(typedIn);
          expect(at.top, greaterThanOrEqualTo(0), reason: '$page box $i');
          expect(at.bottom, lessThanOrEqualTo(tester.getRect(find.byType(PrimaryButton)).top + 1), reason: '$page box $i is behind the button');
          expect(tester.getRect(find.byType(PrimaryButton)).bottom, lessThanOrEqualTo(size.height - keyboard), reason: '$page button');
          closeKeyboard();
          tester.view.viewInsets = FakeViewPadding.zero;
          await settle(tester);
          await tester.drag(find.byType(Scrollable).first, const Offset(0, 900));
          await settle(tester);
        }
        expect(tester.takeException(), isNull, reason: '$page');
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 5));
      }
    });
  }

  testWidgets('the profile photo is at the bottom left on wide windows, and opens the business profile', (tester) async {
    await tester.runAsync(() async {
      state = newState();
      await state.loadAll();
    });
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    final photo = find.byTooltip('Business Profile');
    for (final size in [const Size(951, 669), const Size(1032, 1376), const Size(1376, 1032), const Size(690, 830), const Size(874, 402)]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(app(const HomeShell()));
      await settle(tester);
      final at = tester.getRect(photo);
      expect(at.bottom, inInclusiveRange(size.height - 30, size.height), reason: '$size');
      expect(at.right, lessThan(110), reason: '$size');
      await tester.tap(photo);
      await settle(tester);
      expect(find.byType(BusinessProfileHubScreen).hitTestable(), findsOneWidget, reason: '$size');
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    }
    tester.view.physicalSize = const Size(402, 874);
    await tester.pumpWidget(app(const HomeShell()));
    await settle(tester);
    expect(photo, findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('sign up: what was typed, and the keyboard, survive folding the phone', (tester) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(951, 669);
    await tester.runAsync(() async => state = newState());
    await tester.pumpWidget(app(const LanguageSelectScreen()));
    await settle(tester);
    await tester.enterText(find.byType(EditableText), 'hin');
    for (final size in [const Size(466, 678), const Size(951, 669)]) {
      tester.view.physicalSize = size;
      await settle(tester);
      final box = tester.widget<EditableText>(find.byType(EditableText));
      expect(box.controller.text, 'hin');
      expect(box.focusNode.hasFocus, isTrue);
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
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
