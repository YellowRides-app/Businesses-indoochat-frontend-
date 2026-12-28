import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:indoochat_business/core/theme/app_theme.dart';
import 'package:indoochat_business/data/mock/mock_backend.dart';
import 'package:indoochat_business/data/models/models.dart';
import 'package:indoochat_business/features/chats/starred_screen.dart';
import 'package:indoochat_business/features/settings/settings_screen.dart';
import 'package:indoochat_business/features/tools/events_screen.dart';
import 'package:indoochat_business/features/updates/channel_screens.dart';
import 'package:indoochat_business/features/updates/status_screens.dart';
import 'package:indoochat_business/features/updates/updates_screen.dart';
import 'package:indoochat_business/state/app_state.dart';
import 'package:indoochat_business/state/appearance.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// The Updates tab: status, channels and everything in its "+" menu.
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
        child: MaterialApp(home: const Scaffold(body: UpdatesScreen())),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Lets the mock server answer, then finishes the animations.
  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 700)));
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 20));
  }

  Finder inPage(String text) => find.text(text).last;

  testWidgets('every entry of the + menu opens its page', (tester) async {
    await open(tester);
    const pages = <String, Type>{
      'Create channel': EditChannelScreen,
      'Status privacy': StatusPrivacyScreen,
      'Starred': StarredScreen,
      'Status archive settings': StatusArchiveScreen,
      'Events': EventsScreen,
      'Settings': SettingsScreen,
    };
    for (final MapEntry(key: name, value: page) in pages.entries) {
      await tester.tap(find.byIcon(Icons.add_rounded).first);
      await tester.pumpAndSettle();
      expect(find.byType(PopupMenuItem<int>), findsNWidgets(pages.length));
      await tester.tap(find.widgetWithText(PopupMenuItem<int>, name));
      await tester.pumpAndSettle();
      expect(find.byType(page), findsOneWidget, reason: name);
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('a text status: write, post, look at it, delete it', (tester) async {
    await open(tester);
    expect(find.text('My Business Status'), findsNothing);
    await tester.tap(find.text('Add status'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Write text'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Sale starts today');
    await tester.pump();
    await tester.tap(find.byIcon(Icons.send_rounded));
    await settle(tester);
    expect(state.myStatuses.single.caption, 'Sale starts today');
    await tester.tap(find.text('My Business Status'));
    await tester.pumpAndSettle();
    expect(find.text('Sale starts today'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.delete_outline_rounded).first);
    await settle(tester);
    expect(state.myStatuses, isEmpty);
    expect(find.text('No status posted'), findsOneWidget);
  });

  testWidgets('after 24 hours a status goes to the archive, or away when the archive is off', (tester) async {
    for (final archive in [true, false]) {
      await tester.runAsync(() async {
        backend = MockBackend();
        await backend.saveStatusSettings(StatusSettings(archive: archive));
        final now = DateTime.now();
        await backend.postStatus(StatusPost(id: 'old', caption: 'Old', postedAt: now.subtract(const Duration(hours: 25))));
        await backend.postStatus(StatusPost(id: 'new', caption: 'New', postedAt: now.subtract(const Duration(hours: 23))));
        state = newState();
        await state.loadAll();
      });
      expect([for (final x in state.myStatuses) x.id], ['new']);
      expect(state.archivedStatuses.any((x) => x.id == 'old'), archive);
      state.dispose();
    }
  });

  testWidgets('the archive switch and the privacy choice are kept for the next status', (tester) async {
    await open(tester);
    state.setStatusAudience(const StatusAudience(privacy: StatusPrivacy.selected, customerIds: {'c1', 'c2'}));
    state.setStatusArchive(false);
    state.postStatus(caption: 'For two');
    await settle(tester);
    final post = state.myStatuses.single;
    expect(post.audience.privacy, StatusPrivacy.selected);
    expect(post.audience.customerIds, {'c1', 'c2'});
    // Later changes do not touch a status that is already posted.
    state.setStatusAudience(const StatusAudience());
    expect(post.audience.privacy, StatusPrivacy.selected);
    expect(state.statusSettings.archive, isFalse);
    await settle(tester);
  });

  testWidgets('a channel: create, write in it, change it, delete it', (tester) async {
    await open(tester);
    final before = state.channels.length;
    await tester.tap(find.text('Create channel'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Fresh arrivals');
    await tester.pump();
    await tester.tap(inPage('Create channel'));
    await settle(tester);
    expect(find.byType(ChannelScreen), findsOneWidget);
    expect(state.channels.length, before + 1);
    final channel = state.channels.first;

    await tester.enterText(find.byType(TextField), 'New stock is here');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await settle(tester);
    expect(channel.posts.single.text, 'New stock is here');
    expect(find.text('New stock is here'), findsOneWidget);

    await tester.tap(find.byTooltip('Channel options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit channel'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'New arrivals');
    await tester.pump();
    await tester.tap(find.text('Save Changes'));
    await settle(tester);
    expect(state.channelById(channel.id)!.name, 'New arrivals');
    expect(state.channels.length, before + 1);

    await tester.tap(find.byTooltip('Channel options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete channel'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await settle(tester);
    expect(state.channels.length, before);
    expect(find.byType(UpdatesScreen), findsOneWidget);
    expect(find.text('New arrivals'), findsNothing);
  });
}
