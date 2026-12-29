import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:indoochat_business/core/theme/app_theme.dart';
import 'package:indoochat_business/core/widgets/language_picker.dart';
import 'package:indoochat_business/data/mock/mock_backend.dart';
import 'package:indoochat_business/data/models/languages.dart';
import 'package:indoochat_business/data/models/models.dart';
import 'package:indoochat_business/features/chats/chat_screen.dart';
import 'package:indoochat_business/features/home/home_shell.dart';
import 'package:indoochat_business/state/app_state.dart';
import 'package:indoochat_business/state/appearance.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Checks that the chat list, the message cache, the tabs and the language list behave.
void main() {
  late AppState state;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    GoogleFonts.config.allowRuntimeFetching = false;
    AppText.preload();
    await GoogleFonts.pendingFonts();
  });

  Future<void> addChat(String id, int messages) async {
    state.conversations.add(
      Conversation(
        id: id,
        customer: Customer(id: 'c-$id', name: 'Customer $id', phone: '+91 90000 00000'),
        preview: '',
        time: '',
      ),
    );
    await Future.wait([
      for (var i = 0; i < messages; i++)
        state.messagesRepo.sendMessage(Message(id: '$id-$i', conversationId: id, fromMe: i.isEven, time: '9:41 AM', text: 'Message number $i')),
    ]);
  }

  Widget app(Widget home) => MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: state),
      ChangeNotifierProvider.value(value: Appearance.instance),
    ],
    child: MaterialApp(home: home),
  );

  Future<void> start(WidgetTester tester) async {
    await tester.runAsync(() async {
      final b = MockBackend();
      state = AppState(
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
      await state.loadAll();
    });
    addTearDown(state.dispose);
  }

  testWidgets('a long chat opens at the newest message and builds only what shows', (tester) async {
    await start(tester);
    await tester.runAsync(() => addChat('long', 200));
    await tester.pumpWidget(app(const ChatScreen(conversationId: 'long')));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.text('Message number 199'), findsOneWidget);
    expect(find.text('Message number 0'), findsNothing);

    state.sendText('long', 'Just sent');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Just sent').hitTestable(), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));

    // Opened again: the messages are there in the first frame, without a spinner.
    await tester.pumpWidget(app(const SizedBox()));
    await tester.pumpWidget(app(const ChatScreen(conversationId: 'long')));
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Just sent'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('after login the newest chats open at once, and stay unread until then', (tester) async {
    await start(tester);
    await tester.runAsync(() async {
      await state.sendOtp('+91 98290 12345');
      await state.verifyOtp('1234');
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    for (final c in state.conversations.take(12)) {
      expect(state.hasMessages(c.id), isTrue, reason: c.id);
    }
    final c = state.conversations.where((c) => c.unread > 0).firstOrNull;
    if (c == null) return; // the copy without demo data
    await tester.pumpWidget(app(ChatScreen(conversationId: c.id)));
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await tester.pump(const Duration(seconds: 1));
    expect(c.unread, 0);
    await tester.pumpWidget(app(const SizedBox()));
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('a short chat starts at the top, oldest first', (tester) async {
    await start(tester);
    await tester.runAsync(() => addChat('short', 2));
    await tester.pumpWidget(app(const ChatScreen(conversationId: 'short')));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    final first = tester.getTopLeft(find.text('Message number 0')).dy;
    final second = tester.getTopLeft(find.text('Message number 1')).dy;
    expect(first, lessThan(second));
    expect(first, lessThan(150));
  });

  testWidgets('deleted for me stays deleted, and log out forgets the messages', (tester) async {
    await start(tester);
    await tester.runAsync(() async {
      await addChat('d', 3);
      final list = await state.openConversation('d');
      state.deleteMessage(list.first, forEveryone: false);
      expect((await state.openConversation('d')).map((m) => m.id), ['d-1', 'd-2']);
    });
    state.logout();
    expect(state.hasMessages('d'), isFalse);
    expect(state.messages, isEmpty);
  });

  testWidgets('a hidden tab waits, then shows the newest data', (tester) async {
    await start(tester);
    await tester.pumpWidget(app(const HomeShell()));
    await tester.pump(const Duration(milliseconds: 300));
    HomeShell.tab.value = 3;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    state.updateSettings(
      () => state.conversations.insert(
        0,
        Conversation(
          id: 'new',
          customer: Customer(id: 'n', name: 'Brand New Customer', phone: ''),
          preview: 'Hi',
          time: 'now',
          pinned: true,
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Brand New Customer', skipOffstage: false), findsNothing);
    HomeShell.tab.value = 0;
    await tester.pump();
    expect(find.text('Brand New Customer'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 300));
  });

  testWidgets('the language sheet finds and returns a language', (tester) async {
    late BuildContext ctx;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (c) {
              ctx = c;
              return const SizedBox.expand();
            },
          ),
        ),
      ),
    );
    final picked = pickLanguage(ctx, title: 'Translate incoming messages to', current: 'English');
    await tester.pumpAndSettle();
    expect(find.text('${languages.length} languages available'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'తెలు');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Telugu'));
    await tester.pumpAndSettle();
    expect(await picked, 'Telugu');
  });

  test('every language has its own name and code', () {
    expect(languages.length, greaterThan(400));
    expect(languages.map((l) => l.name).toSet(), hasLength(languages.length));
    expect(languages.map((l) => l.code).toSet(), hasLength(languages.length));
    expect(languages[mainLanguageCount - 1].name, 'Ukrainian');
    expect(languageTag('Urdu'), 'UR');
  });
}
