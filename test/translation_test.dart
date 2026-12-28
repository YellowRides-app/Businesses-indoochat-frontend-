import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:indoochat_business/core/theme/app_theme.dart';
import 'package:indoochat_business/data/mock/mock_backend.dart';
import 'package:indoochat_business/data/models/models.dart';
import 'package:indoochat_business/data/repositories/repositories.dart';
import 'package:indoochat_business/data/translation_plan.dart';
import 'package:indoochat_business/data/translation_subscription.dart';
import 'package:indoochat_business/features/chats/chat_screen.dart';
import 'package:indoochat_business/features/chats/inbox_screen.dart';
import 'package:indoochat_business/features/settings/language_intelligence_screen.dart';
import 'package:indoochat_business/features/settings/translation_languages_screen.dart';
import 'package:indoochat_business/state/app_state.dart';
import 'package:indoochat_business/state/appearance.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Answers "[language] text" and remembers what was sent where.
class FakeTranslator implements TranslationRepository {
  final server = <String>[];
  final phone = <String>[];
  bool broken = false;
  bool knowsLanguage = true;

  @override
  Future<String?> translate(String text, {String? from, required String to, required TranslatedBy by}) async {
    (by == TranslatedBy.server ? server : phone).add(text);
    if (broken) throw Exception('no internet');
    return knowsLanguage ? '[$to] $text' : null;
  }

  @override
  Future<void> downloadLanguage(String code) async {
    if (broken) throw Exception('no internet');
  }

  @override
  Future<TranslationSubscription> subscription() async => const TranslationSubscription(active: true, charLimit: 45000);
}

const urdu = 'کیا یہ دستیاب ہے؟';
const spanish = '¿Cuánto cuesta el envío?';
const hinglish = 'Bhaiya kya ye size M mein milega?';
const english = 'Is it in stock?';

/// The rules of Settings → Language Intelligence: what is translated when, and what may leave the phone.
void main() {
  late AppState state;
  late FakeTranslator translator;
  var next = 0;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    GoogleFonts.config.allowRuntimeFetching = false;
    AppText.preload();
    await GoogleFonts.pendingFonts();
  });

  Message customer(String text) => Message(id: 'in-${next++}', conversationId: 'c', fromMe: false, time: '9:41 AM', text: text);

  Future<List<Message>> start(WidgetTester tester, List<String> texts) async {
    final list = [for (final t in texts) customer(t)];
    await tester.runAsync(() async {
      final b = MockBackend();
      translator = FakeTranslator();
      state = AppState(
        auth: b,
        business: b,
        catalog: b,
        labelsRepo: b,
        quickRepliesRepo: b,
        automation: b,
        messagesRepo: b,
        translator: translator,
        callsRepo: b,
        eventsRepo: b,
        broadcasts: b,
        updatesRepo: b,
      );
      await state.loadAll();
      state.conversations
        ..clear()
        ..add(
          Conversation(
            id: 'c',
            customer: Customer(id: 'cu', name: 'Test Customer', phone: ''),
            preview: texts.last,
            time: '',
          ),
        );
      for (final m in list) {
        await state.messagesRepo.sendMessage(m);
      }
      await state.openConversation('c');
    });
    addTearDown(state.dispose);
    return list;
  }

  void have(List<String> names) {
    for (final p in state.languagePacks) {
      p.downloaded = names.contains(p.name);
    }
  }

  Widget app(Widget home) => MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: state),
      ChangeNotifierProvider.value(value: Appearance.instance),
    ],
    child: MaterialApp(home: home),
  );

  test('tells languages apart by their letters', () {
    expect(detectLanguage(urdu), 'Urdu');
    expect(detectLanguage('नमस्ते'), 'Hindi');
    expect(detectLanguage('مرحبا'), 'Arabic');
    expect(detectLanguage(hinglish), 'Hindi');
    expect(detectLanguage(english), 'English');
    expect(detectLanguage(spanish), isNull);
    expect(detectLanguage('ありがとう'), 'Japanese');
    expect(detectLanguage('👍 100'), isNull);
    bool all(String _) => true;
    expect(planTranslation('👍 100', 'English', onPhone: all).route, TranslationRoute.none);
    expect(planTranslation(english, 'English', onPhone: all).route, TranslationRoute.none);
    expect(planTranslation(hinglish, 'English', onPhone: all).route, TranslationRoute.onlineOnly);
    expect(planTranslation(urdu, 'English', onPhone: all).route, TranslationRoute.onPhone);
    expect(planTranslation(urdu, 'English', onPhone: (n) => n == 'English').missing, ['Urdu']);
  });

  for (final mode in ['private', 'on_demand']) {
    testWidgets('$mode: nothing on its own, and never online without a yes', (tester) async {
      final [m, h] = await start(tester, [urdu, hinglish]);
      have(['English', 'Urdu']);
      state.setTranslationMode(mode);
      await tester.pump();
      expect(translator.phone + translator.server, isEmpty);
      await state.translateMessage(m);
      expect(translator.phone, [urdu]);
      expect(state.translationOf(m)!.by, TranslatedBy.phone);
      await state.translateMessage(h);
      expect(translator.server, isEmpty);
      await state.translateMessage(h, askedOnline: true);
      expect(translator.server, [hinglish]);
      expect(state.translationOf(h)!.text, '[English] $hinglish');
    });
  }

  testWidgets('smart: everything that needs it, the chat list too, and again in a new language', (tester) async {
    final [u, e] = await start(tester, [urdu, english]);
    state.setTranslationMode('smart');
    await tester.pump();
    expect(translator.server, [urdu]); // the English one is fine as it is
    expect(state.translationOf(e), isNull);
    state.setBusinessLanguage('Tamil');
    await tester.pump();
    expect(state.translationOf(u)!.text, '[Tamil] $urdu');
    expect(state.translationOf(e)!.text, '[Tamil] $english');
    expect(state.previewTranslation(state.conversations.first)!.text, '[Tamil] $english');
    expect(translator.server, [urdu, urdu, english]); // each text once per language
    state.logout();
    expect(state.translationOf(u), isNull);
  });

  testWidgets('failures can be tried again', (tester) async {
    final [m] = await start(tester, [urdu]);
    have(['English', 'Urdu']);
    translator.broken = true;
    await state.translateMessage(m);
    expect(state.translationStatusOf(m), TranslationStatus.failed);
    translator
      ..broken = false
      ..knowsLanguage = false;
    await state.translateMessage(m);
    expect(state.translationStatusOf(m), TranslationStatus.unsupported);
    translator.knowsLanguage = true;
    await state.translateMessage(m);
    expect(state.translationStatusOf(m), isNull);
    expect(state.translationOf(m), isNotNull);
  });

  testWidgets('tap a message: download the language, then read it, then see the original', (tester) async {
    await start(tester, [urdu]);
    await tester.pumpWidget(app(const ChatScreen(conversationId: 'c')));
    await tester.pumpAndSettle();
    expect(find.text('Translate'), findsOneWidget);
    await tester.tap(find.text(urdu));
    await tester.pumpAndSettle();
    expect(find.text('Mode: Private Mode'), findsOneWidget);
    await tester.tap(find.text('Download Urdu'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Translated on your phone'), findsOneWidget);
    expect(translator.server, isEmpty);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('[English] $urdu'), findsOneWidget);
    await tester.tap(find.text('· Show original'));
    await tester.pumpAndSettle();
    expect(find.text(urdu), findsOneWidget);
    expect(find.text('· Show translation'), findsOneWidget);
  });

  testWidgets('Hinglish: asks first, Cancel sends nothing', (tester) async {
    await start(tester, [hinglish]);
    await tester.pumpWidget(app(const ChatScreen(conversationId: 'c')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Translate'));
    await tester.pumpAndSettle();
    expect(find.text('Translate this message online?'), findsOneWidget);
    await tester.ensureVisible(find.text('Cancel'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(translator.server, isEmpty);
    await tester.tap(find.text('Translate'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Translate this message online'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Translate this message online'));
    await tester.pumpAndSettle();
    expect(translator.server, [hinglish]);
    expect(find.textContaining("sent to IndooChat's translation service"), findsOneWidget);
  });

  testWidgets('the page: pick Smart Mode and a language; the chat list follows', (tester) async {
    await start(tester, [urdu]);
    await tester.pumpWidget(app(const LanguageIntelligenceScreen()));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Smart Mode'), 200);
    await tester.tap(find.text('Smart Mode'));
    await tester.pumpAndSettle();
    expect(state.translationMode, 'smart');
    await tester.scrollUntilVisible(find.text('Translate to'), 200);
    await tester.tap(find.text('Translate to'));
    await tester.pumpAndSettle();
    expect(find.text('Target Language'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'hindi');
    await tester.pumpAndSettle();
    await tester.tap(find.text('हिन्दी'));
    await tester.pumpAndSettle();
    expect(state.businessLanguage, 'Hindi');
    await tester.pumpWidget(app(const Scaffold(body: InboxScreen())));
    await tester.pumpAndSettle();
    expect(find.textContaining('[UR→HI]', findRichText: true), findsOneWidget);
  });

  testWidgets('translation languages: get one, remove one', (tester) async {
    await start(tester, [urdu]);
    await tester.pumpWidget(app(const TranslationLanguagesScreen()));
    await tester.pumpAndSettle();
    expect(find.text('1 on phone · ~30 MB'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'hindi');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Get'));
    await tester.pumpAndSettle();
    expect(find.text('2 on phone · ~60 MB'), findsOneWidget);
    await tester.tap(find.byTooltip('Remove Hindi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(find.text('1 on phone · ~30 MB'), findsOneWidget);
  });
}
