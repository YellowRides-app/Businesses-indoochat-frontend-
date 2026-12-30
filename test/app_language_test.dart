import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:indoochat_business/core/l10n/app_language.dart';
import 'package:indoochat_business/core/theme/app_theme.dart';
import 'package:indoochat_business/data/mock/mock_backend.dart';
import 'package:indoochat_business/data/translation_subscription.dart';
import 'package:indoochat_business/features/settings/app_language_screen.dart';
import 'package:indoochat_business/features/settings/settings_screen.dart';
import 'package:indoochat_business/features/settings/translation_plan_screen.dart';
import 'package:indoochat_business/state/app_state.dart';
import 'package:indoochat_business/state/appearance.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class _PlanBackend extends MockBackend {
  _PlanBackend(this.plan);
  TranslationSubscription? plan;

  @override
  Future<TranslationSubscription> subscription() async => plan ?? (throw Exception('no internet'));
}

/// Settings → App Language and Settings → Translation plan.
void main() {
  late Directory folder;
  final locale = AppLocale.instance;
  AppLanguage language(String code) => appLanguages.firstWhere((l) => l.code == code);

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    GoogleFonts.config.allowRuntimeFetching = false;
    AppText.preload();
    await GoogleFonts.pendingFonts();
  });

  setUp(() {
    folder = Directory.systemTemp.createTempSync('app_language');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => folder.path,
    );
  });
  tearDown(() async {
    await locale.choose(language('en'));
    folder.deleteSync(recursive: true);
  });

  Future<void> show(WidgetTester tester, Widget home, {MockBackend? backend}) async {
    final b = backend ?? MockBackend();
    final state = AppState(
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
    addTearDown(state.dispose);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(420, 1600);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: state),
          ChangeNotifierProvider.value(value: Appearance.instance),
        ],
        child: ListenableBuilder(
          listenable: locale,
          builder: (_, _) => MaterialApp(
            key: ValueKey(locale.language.code),
            locale: locale.language.locale,
            supportedLocales: [for (final l in appLanguages) l.locale],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            builder: sameLayout,
            home: home,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> choose(WidgetTester tester, String code) async {
    await tester.runAsync(() => locale.choose(language(code)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  test('every language file fits the app', () {
    final slots = RegExp(r'\{\d\}');
    List<String> slotsIn(String s) => [for (final m in slots.allMatches(s)) m[0]!]..sort();
    // The app's own source, with strings over several lines joined and Dart's escapes undone, to find texts that no longer exist.
    final source = [
      for (final f in Directory('lib').listSync(recursive: true).whereType<File>())
        if (f.path.endsWith('.dart')) f.readAsStringSync(),
    ].join('\n').replaceAll(RegExp(r"'\n\s*'"), '').replaceAll(r"\'", "'").replaceAll(r'\n', '\n').replaceAll(r'\$', r'$');
    final wanted = {
      for (final l in appLanguages)
        if (l.code != 'en') '${l.file ?? l.code}.json',
    };
    final files = {for (final f in Directory('assets/l10n').listSync().whereType<File>()) f.uri.pathSegments.last: f};
    expect(files.keys.toSet(), wanted);
    final problems = <String>[];
    for (final MapEntry(key: name, value: file) in files.entries) {
      final words = (jsonDecode(file.readAsStringSync()) as Map).cast<String, String>();
      if (words.length < 120) problems.add('$name: only ${words.length} texts');
      for (final MapEntry(key: english, value: text) in words.entries) {
        if (!source.contains(english)) problems.add('$name: "$english" is not in the app');
        if (text.trim().isEmpty || '${slotsIn(english)}' != '${slotsIn(text)}') problems.add('$name: "$english" → "$text"');
      }
    }
    expect(problems, isEmpty, reason: problems.join('\n'));
  });

  test('42 languages, each known to the date picker and other built-in parts', () {
    expect(appLanguages.length, 42);
    expect({for (final l in appLanguages) l.code}.length, 42);
    for (final l in appLanguages) {
      expect(GlobalMaterialLocalizations.delegate.isSupported(l.locale), isTrue, reason: l.name);
    }
  });

  test("starts in the phone's language, then remembers the chosen one", () async {
    await locale.load(const Locale('ta', 'IN'));
    expect(locale.language.code, 'ta');
    await locale.load(const Locale('pt', 'PT'));
    expect(locale.language.code, 'pt-PT');
    await locale.load(const Locale('zh', 'TW'));
    expect(locale.language.code, 'zh-Hant');
    await locale.load(const Locale('is'));
    expect(locale.language.code, 'en');

    await locale.choose(language('hi'));
    await locale.load(const Locale('ta', 'IN'));
    expect(locale.language.code, 'hi');
  });

  test('the last of two quick choices wins', () async {
    await Future.wait([locale.choose(language('hi')), locale.choose(language('de'))]);
    expect(locale.language.code, 'de');
    expect(tr('Settings'), 'Einstellungen');
  });

  test('missing text stays English, filled-in text cannot be mistaken for a slot, customers get English', () async {
    await locale.choose(language('es'));
    expect(tr('Settings'), 'Ajustes');
    expect(tr('No such text {0}', ['x']), 'No such text x');
    expect(tr('{0} · {1} views', ['{1}', 5]), '{1} · 5 vistas');
    expect(forCustomer(() => tr('Settings')), 'Settings');
    expect(tr('Settings'), 'Ajustes');
  });

  test('right to left: names, prices and messages keep their own direction', () async {
    expect(tr('Order {0}', ['#ORD-882']), 'Order #ORD-882');
    await locale.choose(language('ur'));
    expect(tr('{0} days left', [27]), '\u2067\u206827\u2069 دن باقی\u2069');
    expect(forCustomer(() => tr('{0} days left', [27])), '27 days left');
    expect(tr('No such text {0}\nwith two lines.', [1]), 'No such text 1\nwith two lines.');
    expect(tr('✓✓ You: '), '✓✓ \u2067آپ:\u2069 ');
    expect(directionOf('👍 Is it in stock?'), TextDirection.ltr);
    expect(directionOf('2 کرتے چاہیے'), TextDirection.rtl);
    expect(directionOf('नमस्ते'), TextDirection.ltr);
    expect(directionOf('123 👍'), isNull);
  });

  testWidgets('App Language: search, choose, and the menus change', (tester) async {
    await show(tester, const AppLanguageScreen());
    expect(find.text('App Language'), findsOneWidget);
    expect(find.text('हिन्दी'), findsOneWidget);
    expect(find.text('HINDI'), findsOneWidget);
    final back = tester.getTopLeft(find.byIcon(Icons.arrow_back_rounded));
    await tester.enterText(find.byType(TextField), 'urd');
    await tester.pump();
    expect(find.text('हिन्दी'), findsNothing);
    await tester.runAsync(() async {
      await tester.tap(find.text('اردو'));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(locale.language.code, 'ur');
    expect(find.text(tr('App Language')), findsOneWidget);
    // Only the words change: the back button and the ticks stay where they were.
    expect(tester.getTopLeft(find.byIcon(Icons.arrow_back_rounded)), back);
    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pump();
    expect(find.text(tr('No language matches "{0}"', ['zzz'])), findsOneWidget);
  });

  testWidgets('Settings is in the chosen language', (tester) async {
    await show(tester, const SettingsScreen());
    expect(find.text('App Language'), findsOneWidget);
    await choose(tester, 'hi');
    expect(find.text('ऐप की भाषा'), findsOneWidget);
    expect(find.text('Notifications'), findsNothing);
  });

  testWidgets('Translation plan: running, used up, not bought, and no internet', (tester) async {
    final end = DateTime.now().add(const Duration(days: 27, hours: 12));
    TranslationSubscription plan({bool active = true, int used = 420}) =>
        TranslationSubscription(active: active, charLimit: 45000, charsUsed: used, periodEnd: active ? end : null, price: 99);
    FilledButton button() => tester.widget<FilledButton>(find.byType(FilledButton));

    await show(tester, TranslationPlanScreen(key: UniqueKey()), backend: _PlanBackend(plan()));
    for (final text in ['Translation Plan', 'Premium · Active', '44,580', '/ 45,000', '27 days left', '400+ Languages', 'Cancel Anytime']) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(find.textContaining('Plan active till'), findsOneWidget);
    expect(button().onPressed, isNull);

    await show(tester, TranslationPlanScreen(key: UniqueKey()), backend: _PlanBackend(plan(used: 45000)));
    expect(find.text('Renew · ₹99'), findsOneWidget);
    expect(button().onPressed, isNotNull);

    await show(tester, TranslationPlanScreen(key: UniqueKey()), backend: _PlanBackend(plan(active: false)));
    expect(find.text('Characters left'), findsNothing);
    for (final text in [
      'IndooChat Premium',
      'Talk to anyone, in any language.',
      '₹99',
      'per month',
      'About ₹3.3 a day',
      'Renews every month until you stop it',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    await tester.tap(find.text('Subscribe · ₹99/month'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Payment is not available yet'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));

    final offline = _PlanBackend(null);
    await show(tester, TranslationPlanScreen(key: UniqueKey()), backend: offline);
    offline.plan = plan();
    await tester.tap(find.text('Could not load. Tap to retry'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('44,580'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });
}
