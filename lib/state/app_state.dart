import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show IconData;

import '../data/backend_trace.dart';
import '../data/models/models.dart';
import '../data/repositories/repositories.dart';

/// Single app-wide state holder. Screens read from it via
/// `context.watch<AppState>()` and call its methods; it talks only to the
/// repository interfaces, so swapping MockBackend for the real API is a
/// one-line change in lib/app.dart.
class AppState extends ChangeNotifier {
  AppState({
    required this.auth,
    required this.business,
    required this.catalog,
    required this.labelsRepo,
    required this.quickRepliesRepo,
    required this.automation,
    required this.messagesRepo,
    required this.callsRepo,
    required this.eventsRepo,
    required this.broadcasts,
  });

  final AuthRepository auth;
  final BusinessRepository business;
  final CatalogRepository catalog;
  final LabelRepository labelsRepo;
  final QuickReplyRepository quickRepliesRepo;
  final AutomationRepository automation;
  final MessageRepository messagesRepo;
  final CallRepository callsRepo;
  final EventRepository eventsRepo;
  final BroadcastRepository broadcasts;

  // ─── session ───
  String phone = '';
  bool loggedIn = false;
  bool loaded = false;

  // ─── data ───
  BusinessProfile? profile;
  List<Product> products = [];
  List<QuickReply> quickReplies = [];
  AutomationRules? rules;
  List<Conversation> conversations = [];
  final Map<String, List<Message>> messages = {};
  List<CallLog> calls = [];
  List<ScheduledCall> scheduledCalls = [];
  List<BusinessEvent> events = [];
  List<ChatLabel> labels = [];

  // ─── translation ───
  String translationMode = 'private'; // private | on_demand | smart
  bool autoTranslate = true;
  bool wifiOnlyDownloads = true;
  final Map<String, String> chatTargetLanguage = {}; // convId → language
  final List<LanguagePack> languagePacks = [
    LanguagePack(code: 'en', name: 'English', native: 'English', downloaded: true, isDefault: true),
    LanguagePack(code: 'ur', name: 'Urdu', native: 'اردو', downloaded: true),
    LanguagePack(code: 'hi', name: 'Hindi', native: 'हिन्दी', downloaded: true),
    LanguagePack(code: 'ar', name: 'Arabic', native: 'العربية', downloaded: true),
    LanguagePack(code: 'ta', name: 'Tamil', native: 'தமிழ்', sizeMb: 28),
    LanguagePack(code: 'bn', name: 'Bengali', native: 'বাংলা', sizeMb: 29),
    LanguagePack(code: 'pa', name: 'Punjabi', native: 'ਪੰਜਾਬੀ', sizeMb: 27),
    LanguagePack(code: 'gu', name: 'Gujarati', native: 'ગુજરાતી', sizeMb: 26),
  ];

  final List<LinkedDevice> linkedDevices = [];

  StreamSubscription<Message>? _incomingSub;

  // ───────────────────────────── auth ─────────────────────────────

  Future<void> sendOtp(String newPhone) async {
    phone = newPhone;
    await auth.sendOtp(newPhone);
  }

  Future<bool> verifyOtp(String code) async {
    final ok = await auth.verifyOtp(phone, code);
    if (ok) {
      loggedIn = true;
      await loadAll();
    }
    return ok;
  }

  void logout() {
    loggedIn = false;
    notifyListeners();
  }

  Future<void> loadAll() async {
    final results = await Future.wait([
      business.getProfile(),
      catalog.listProducts(),
      quickRepliesRepo.listQuickReplies(),
      automation.getRules(),
      messagesRepo.listConversations(),
      callsRepo.listCalls(),
      eventsRepo.listEvents(),
      labelsRepo.listLabels(),
      callsRepo.listScheduledCalls(),
    ]);
    profile = results[0] as BusinessProfile;
    products = results[1] as List<Product>;
    quickReplies = results[2] as List<QuickReply>;
    rules = results[3] as AutomationRules;
    conversations = results[4] as List<Conversation>;
    calls = results[5] as List<CallLog>;
    events = results[6] as List<BusinessEvent>;
    labels = results[7] as List<ChatLabel>;
    scheduledCalls = results[8] as List<ScheduledCall>;
    loaded = true;
    _reminderTimer ??= Timer.periodic(const Duration(seconds: 10), (_) => _checkDueCalls());

    _incomingSub ??= messagesRepo.incoming().listen(_onIncoming);
    notifyListeners();
  }

  // ─────────────────────────── profile ───────────────────────────

  Future<void> saveProfile(BusinessProfile p) async {
    profile = await business.saveProfile(p);
    notifyListeners();
  }

  void setBusinessLanguage(String lang) {
    profile?.translationLanguage = lang;
    notifyListeners();
  }

  String get businessLanguage => profile?.translationLanguage ?? 'English';

  // ─────────────────────────── catalog ───────────────────────────

  Product? productById(String? id) {
    if (id == null) return null;
    for (final p in products) {
      if (p.id == id) return p;
    }
    return null;
  }

  int get inStockCount => products.where((p) => p.inStock).length;

  // ─── counts the app knows locally (the backend's analytics rollups replace these) ───
  Iterable<Message> get _allMessages => messages.values.expand((l) => l);
  int get messagesSentCount => _allMessages.where((m) => m.fromMe).length;
  int get messagesReceivedCount => _allMessages.where((m) => !m.fromMe).length;
  int get ordersCreatedCount => conversations.where((c) => c.orderRef != null).length;

  /// Share of received messages that arrived auto-translated, or null when none arrived yet.
  int? get autoTranslatedPercent {
    final received = _allMessages.where((m) => !m.fromMe).toList();
    if (received.isEmpty) return null;
    return (received.where((m) => m.originalText != null).length * 100 / received.length).round();
  }

  List<String> get collections {
    final set = <String>{};
    set.addAll(products.map((p) => p.collection));
    return set.toList();
  }

  Future<void> saveProduct(Product p) async {
    final saved = await catalog.saveProduct(p);
    final i = products.indexWhere((x) => x.id == saved.id);
    if (i >= 0) {
      products[i] = saved;
    } else {
      products.insert(0, saved);
    }
    notifyListeners();
  }

  Future<void> deleteProduct(String id) async {
    await catalog.deleteProduct(id);
    products.removeWhere((p) => p.id == id);
    notifyListeners();
  }

  String newId(String prefix) => '$prefix-${DateTime.now().microsecondsSinceEpoch}';

  // ─────────────────────── media / groups / status ───────────────────────

  /// Sends a photo, video or voice note into a chat.
  Future<void> sendMedia(String convId, MessageKind kind, String path, {String caption = '', int durationSec = 0}) async {
    final msg = Message(
      id: newId('m'),
      conversationId: convId,
      fromMe: true,
      time: _nowLabel(),
      kind: kind,
      text: caption,
      mediaPath: path,
      durationSec: durationSec,
      status: MessageStatus.sending,
    );
    final label = switch (kind) {
      MessageKind.image => '📷 Photo',
      MessageKind.video => '🎥 Video',
      MessageKind.voice => '🎤 Voice note (${formatDuration(durationSec)})',
      MessageKind.document => '📄 ${caption.split('\n').first}',
      _ => caption,
    };
    _appendLocal(msg, preview: caption.isEmpty || kind == MessageKind.document ? label : '$label · $caption');
    await messagesRepo.sendMessage(msg);
    notifyListeners();
  }

  /// Creates a real group chat in the inbox and returns its conversation id.
  Future<String> createGroup({required String name, required List<String> memberIds, String? photoPath, bool announceOnly = false}) async {
    final id = newId('conv-g');
    final g = Conversation(
      id: id,
      customer: Customer(id: newId('g'), name: name, phone: '${memberIds.length} members'),
      preview: 'You created this group',
      time: _nowLabel(),
      previewIsMine: true,
      isGroup: true,
      memberCount: memberIds.length,
      memberIds: List.of(memberIds),
      photoPath: photoPath,
    );
    await messagesRepo.createGroup(g);
    if (!conversations.contains(g)) conversations.insert(conversations.where((x) => x.pinned).length, g);
    final names = [
      for (final c in customerChats)
        if (memberIds.contains(c.customer.id)) c.customer.name,
    ];
    final sys = Message(
      id: newId('m'),
      conversationId: id,
      fromMe: true,
      time: _nowLabel(),
      kind: MessageKind.system,
      text: 'You created "$name"${names.isEmpty ? '' : ' and added ${names.join(', ')}'}${announceOnly ? ' · only admins can send messages' : ''}',
    );
    (messages[id] ??= []).add(sys);
    await messagesRepo.sendMessage(sys);
    notifyListeners();
    return id;
  }

  void setGroupPhoto(String convId, String? path) {
    conversationById(convId)?.photoPath = path;
    notifyListeners();
  }

  void setLogo(String? path) {
    profile?.logoPath = path;
    notifyListeners();
  }

  final List<StatusPost> myStatuses = [];

  void postStatus({required String caption, String? imagePath, IconData? icon}) {
    myStatuses.insert(0, StatusPost(id: newId('st'), caption: caption, time: _nowLabel(), imagePath: imagePath, icon: icon));
    notifyListeners();
  }

  void deleteStatus(String id) {
    myStatuses.removeWhere((x) => x.id == id);
    notifyListeners();
  }

  // ─────────────────────── settings (account / privacy / alerts / storage) ───────────────────────

  /// Applies a settings change and refreshes the UI.
  void updateSettings(VoidCallback change) {
    change();
    notifyListeners();
  }

  String? twoStepPin;
  String recoveryEmail = '';
  String lastSeenVisibility = 'Everyone';
  String profilePhotoVisibility = 'Everyone';
  String aboutVisibility = 'Everyone';
  bool readReceipts = true;
  bool appLock = false;
  String appLockAfter = 'Immediately';
  String defaultTimer = 'Off';
  final List<Customer> blocked = [];

  String messageTone = 'Indoo Chime';
  String callRingtone = 'Classic Ring';
  bool vibrate = true;
  bool showPreviews = true;
  bool newCustomerAlerts = true;
  bool orderAlerts = true;
  bool groupAlerts = true;

  final Map<String, String> autoDownload = {
    'Photos': 'Wi-Fi and mobile data',
    'Audio': 'Wi-Fi and mobile data',
    'Videos': 'Wi-Fi only',
    'Documents': 'Wi-Fi only',
  };
  String backupFrequency = 'Daily';
  bool backupIncludeVideos = false;
  DateTime? lastBackup; // null until the first backup
  final Map<String, double> chatStorageMb = {}; // convId → MB, filled by the backend

  double get usedStorageMb => chatStorageMb.values.fold(0.0, (a, b) => a + b);

  Future<void> backupNow() async {
    BackendTrace.instance.log('POST /business/backup', BackendStore.postgres, 'Encrypted backup → R2 (videos=$backupIncludeVideos)');
    await Future<void>.delayed(const Duration(seconds: 2));
    lastBackup = DateTime.now();
    notifyListeners();
  }

  void clearChatMedia(String convId) {
    chatStorageMb[convId] = 0;
    notifyListeners();
  }

  // ─────────────────────── favourites / groups / labels ───────────────────────

  /// 1:1 customer chats only (groups excluded) — for broadcast, events, new group.
  List<Conversation> get customerChats => conversations.where((c) => !c.isGroup).toList();

  Future<void> toggleFavourite(String convId) async {
    final c = conversationById(convId);
    if (c == null) return;
    c.favourite = !c.favourite;
    notifyListeners();
    await labelsRepo.setFavourite(convId, c.favourite);
  }

  ChatLabel? labelById(String id) {
    for (final l in labels) {
      if (l.id == id) return l;
    }
    return null;
  }

  Future<void> saveLabel(ChatLabel label) async {
    final i = labels.indexWhere((l) => l.id == label.id);
    if (i < 0) {
      labels.add(label);
    } else {
      labels[i] = label;
    }
    notifyListeners();
    await labelsRepo.saveLabel(label);
  }

  Future<void> deleteLabel(String labelId) async {
    labels.removeWhere((l) => l.id == labelId);
    notifyListeners();
    await labelsRepo.deleteLabel(labelId);
  }

  Future<void> setLabelChats(String labelId, List<String> conversationIds) async {
    final l = labelById(labelId);
    if (l == null) return;
    l.conversationIds = List.of(conversationIds);
    notifyListeners();
    await labelsRepo.setLabelChats(labelId, conversationIds);
  }

  // ───────────────────────── quick replies ─────────────────────────

  List<QuickReply> matchingQuickReplies(String query) {
    final q = query.replaceFirst('/', '').toLowerCase();
    // Shortcut prefix matches first (by usage); fall back to text search.
    final prefix = quickReplies.where((r) => r.shortcut.toLowerCase().startsWith(q)).toList()..sort((a, b) => b.useCount.compareTo(a.useCount));
    if (prefix.isNotEmpty || q.length < 3) return prefix;
    return quickReplies.where((r) => r.text.toLowerCase().contains(q)).toList()..sort((a, b) => b.useCount.compareTo(a.useCount));
  }

  Future<void> saveQuickReply(QuickReply r) async {
    await quickRepliesRepo.saveQuickReply(r);
    final i = quickReplies.indexWhere((x) => x.id == r.id);
    if (i >= 0) {
      quickReplies[i] = r;
    } else {
      quickReplies.add(r);
    }
    notifyListeners();
  }

  Future<void> deleteQuickReply(String id) async {
    await quickRepliesRepo.deleteQuickReply(id);
    quickReplies.removeWhere((q) => q.id == id);
    notifyListeners();
  }

  // ─────────────────────────── automation ───────────────────────────

  Future<void> saveRules() async {
    if (rules == null) return;
    await automation.saveRules(rules!);
    notifyListeners();
  }

  // ─────────────────────────── chats ───────────────────────────

  int get totalUnread => conversations.fold(0, (s, c) => s + c.unread);
  int get unreadThreads => conversations.where((c) => c.unread > 0).length;

  Conversation? conversationById(String id) {
    for (final c in conversations) {
      if (c.id == id) return c;
    }
    return null;
  }

  Future<List<Message>> openConversation(String convId) async {
    final list = await messagesRepo.listMessages(convId);
    messages[convId] = list;
    final c = conversationById(convId);
    if (c != null && c.unread > 0) {
      c.unread = 0;
      messagesRepo.markRead(convId);
    }
    notifyListeners();
    return list;
  }

  Future<void> sendText(String convId, String text, {Message? replyTo, bool forwarded = false}) async {
    final msg = Message(
      id: newId('m'),
      conversationId: convId,
      fromMe: true,
      time: _nowLabel(),
      text: text,
      status: MessageStatus.sending,
      forwarded: forwarded,
      replyToName: replyTo == null ? null : (replyTo.fromMe ? 'You' : conversationById(replyTo.conversationId)?.customer.name ?? ''),
      replyToText: replyTo == null ? null : messageSummary(replyTo),
    );
    _appendLocal(msg);
    await messagesRepo.sendMessage(msg);
    notifyListeners();
  }

  Future<void> sendProduct(String convId, Product p) async {
    final msg = Message(
      id: newId('m'),
      conversationId: convId,
      fromMe: true,
      time: _nowLabel(),
      kind: MessageKind.product,
      productId: p.id,
      status: MessageStatus.sending,
    );
    _appendLocal(msg, preview: 'Sent 1 product card · ${p.name}');
    await messagesRepo.sendMessage(msg);
    notifyListeners();
  }

  void useQuickReply(QuickReply r) {
    r.useCount++;
    notifyListeners();
  }

  void _appendLocal(Message msg, {String? preview}) {
    (messages[msg.conversationId] ??= []).add(msg);
    final c = conversationById(msg.conversationId);
    if (c != null) {
      c.preview = preview ?? msg.text;
      c.previewIsMine = true;
      c.time = msg.time;
      c.translatedFrom = null;
      conversations
        ..remove(c)
        ..insert(c.pinned ? 0 : conversations.where((x) => x.pinned).length, c);
    }
    notifyListeners();
  }

  void _onIncoming(Message m) {
    (messages[m.conversationId] ??= []);
    if (!messages[m.conversationId]!.any((x) => x.id == m.id)) {
      messages[m.conversationId]!.add(m);
    }
    final c = conversationById(m.conversationId);
    if (c != null) {
      c.preview = m.text;
      c.previewIsMine = false;
      c.time = m.time;
      c.translatedFrom = m.originalLanguage != null ? 'UR' : null;
      c.unread++;
    }
    notifyListeners();
  }

  void toggleStar(Message m) {
    m.starred = !m.starred;
    notifyListeners();
  }

  /// Short one-line text for a message (reply quotes, previews).
  String messageSummary(Message m) => switch (m.kind) {
    MessageKind.image => m.text.isEmpty ? '📷 Photo' : '📷 ${m.text}',
    MessageKind.video => m.text.isEmpty ? '🎥 Video' : '🎥 ${m.text}',
    MessageKind.voice => '🎤 Voice note (${formatDuration(m.durationSec)})',
    MessageKind.document => '📄 ${m.text.split('\n').first}',
    MessageKind.product => '🛍️ ${productById(m.productId)?.name ?? 'Product'}',
    _ => m.text,
  };

  /// Like / react to a message. Same emoji again (or null) removes it.
  void setReaction(Message m, String? emoji) {
    m.myReaction = (emoji == null || emoji == m.myReaction) ? null : emoji;
    BackendTrace.instance.log(
      'WS message.react',
      BackendStore.scylla,
      m.myReaction == null ? 'DELETE reaction ${m.id}' : 'UPSERT reactions(${m.id}, business) = ${m.myReaction}',
    );
    notifyListeners();
  }

  /// Delete for me removes it from this phone; delete for everyone leaves a placeholder.
  void deleteMessage(Message m, {required bool forEveryone}) {
    final list = messages[m.conversationId];
    if (list == null) return;
    if (forEveryone) {
      m
        ..deleted = true
        ..kind = MessageKind.text
        ..text = 'You deleted this message'
        ..originalText = null
        ..mediaPath = null
        ..productId = null
        ..starred = false
        ..myReaction = null
        ..customerReaction = null
        ..replyToText = null
        ..replyToName = null;
    } else {
      list.remove(m);
    }
    final c = conversationById(m.conversationId);
    if (c != null && (list.isEmpty || list.last == m || !forEveryone)) {
      c.preview = list.isEmpty ? '' : (list.last.deleted ? '🚫 ${list.last.text}' : messageSummary(list.last));
    }
    BackendTrace.instance.log(
      forEveryone ? 'WS message.delete' : 'DELETE /messages/${m.id}/for-me',
      BackendStore.scylla,
      forEveryone ? 'UPDATE messages SET deleted=true WHERE id=${m.id}' : 'hidden_messages(${m.id}) for this device',
    );
    notifyListeners();
  }

  /// Forward a copy of any message kind to another chat.
  Future<void> forwardMessage(Message m, String toConvId) async {
    switch (m.kind) {
      case MessageKind.product:
        final p = productById(m.productId);
        if (p != null) await sendProduct(toConvId, p);
      case MessageKind.image || MessageKind.video || MessageKind.voice || MessageKind.document:
        if (m.mediaPath != null) {
          await sendMedia(toConvId, m.kind, m.mediaPath!, caption: m.text, durationSec: m.durationSec);
        } else {
          await sendText(toConvId, messageSummary(m), forwarded: true);
        }
      default:
        await sendText(toConvId, m.text, forwarded: true);
    }
  }

  List<StarredItem> get starred {
    final out = <StarredItem>[];
    for (final entry in messages.entries) {
      for (final m in entry.value) {
        if (m.starred && m.kind == MessageKind.text) {
          final c = conversationById(entry.key);
          out.insert(0, StarredItem(customerName: c?.customer.name ?? '', when: m.time, text: m.text, conversationId: entry.key));
        }
      }
    }
    return out;
  }

  String targetLanguageFor(String convId) => chatTargetLanguage[convId] ?? businessLanguage;

  void setChatTargetLanguage(String convId, String lang) {
    chatTargetLanguage[convId] = lang;
    notifyListeners();
  }

  // ─────────────────────────── translation ───────────────────────────

  void setTranslationMode(String mode) {
    translationMode = mode;
    notifyListeners();
  }

  String get translationModeLabel => switch (translationMode) {
    'smart' => 'Smart Cloud AI',
    'on_demand' => 'On-Demand',
    _ => 'Private (On-Device)',
  };

  Future<void> downloadPack(LanguagePack p) async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    p.downloaded = true;
    notifyListeners();
  }

  void removePack(LanguagePack p) {
    p.downloaded = false;
    notifyListeners();
  }

  void toggle(void Function() change) {
    change();
    notifyListeners();
  }

  // ─────────────────────── events / broadcast ───────────────────────

  /// Events from today on, earliest first.
  List<BusinessEvent> get upcomingEvents => events.where((e) => !e.isOver).toList()..sort((a, b) => a.start.compareTo(b.start));

  /// Saves the event, then (optionally) sends each invited customer the invite in their chat.
  Future<void> createEvent(BusinessEvent e, {bool sendInvites = true}) async {
    await eventsRepo.createEvent(e);
    events.add(e);
    notifyListeners();
    if (!sendInvites) return;
    final invite = eventInviteText(e);
    for (final c in conversations.where((c) => e.invitedCustomerIds.contains(c.customer.id)).toList()) {
      await sendText(c.id, invite);
    }
  }

  String eventInviteText(BusinessEvent e) => [
    '📅 You are invited: ${e.title}',
    '🕒 ${e.when}',
    if (e.place != null && e.place!.isNotEmpty) '${e.online ? '💻' : '📍'} ${e.place}',
    if (e.description.isNotEmpty) e.description,
  ].join('\n');

  Future<int> sendBroadcast(Broadcast b) => broadcasts.sendBroadcast(b);

  String _nowLabel() {
    final now = DateTime.now();
    final h = now.hour % 12 == 0 ? 12 : now.hour % 12;
    final m = now.minute.toString().padLeft(2, '0');
    return '$h:$m ${now.hour < 12 ? 'AM' : 'PM'}';
  }

  // ─────────────────────── call plan ───────────────────────

  Timer? _reminderTimer;

  /// The scheduled call whose time has come; the app shows a "Call now" banner for it.
  ScheduledCall? dueCall;

  /// Planned calls, earliest first.
  List<ScheduledCall> get upcomingCalls => List.of(scheduledCalls)..sort((a, b) => a.at.compareTo(b.at));

  /// How many planned calls start within the next hour (or are due now).
  int get callsInNextHour => scheduledCalls.where((c) => c.at.isBefore(DateTime.now().add(const Duration(hours: 1)))).length;

  String? conversationIdFor(Customer c) {
    for (final conv in conversations) {
      if (conv.customer.id == c.id) return conv.id;
    }
    return null;
  }

  String _lastCountdowns = '';

  /// Runs every 10 s, but only rebuilds screens when something visible changes:
  /// a call becomes due, or a countdown label changes ("in 25 min" → "in 24 min").
  void _checkDueCalls() {
    var changed = false;
    if (dueCall == null && scheduledCalls.isNotEmpty) {
      for (final c in upcomingCalls) {
        if (c.isDue && !c.reminded) {
          c.reminded = true;
          dueCall = c;
          changed = true;
          break;
        }
      }
    }
    final countdowns = scheduledCalls.map((c) => c.countdown).join('|');
    if (countdowns != _lastCountdowns) changed = true;
    _lastCountdowns = countdowns;
    if (changed) notifyListeners();
  }

  /// Creates or reschedules a call; optionally tells the customer in their chat.
  Future<void> scheduleCall(ScheduledCall call, {bool notifyCustomer = true}) async {
    final rescheduled = scheduledCalls.any((c) => c.id == call.id);
    call.reminded = false;
    await callsRepo.saveScheduledCall(call);
    scheduledCalls
      ..removeWhere((c) => c.id == call.id)
      ..add(call);
    if (dueCall?.id == call.id) dueCall = null;
    notifyListeners();
    final convId = conversationIdFor(call.customer);
    if (notifyCustomer && convId != null) {
      await sendText(
        convId,
        [
          rescheduled ? '📞 Call rescheduled' : '📞 ${call.video ? 'Video' : 'Voice'} call scheduled',
          '🕒 ${call.when}',
          if (call.note.isNotEmpty) '📝 ${call.note}',
          'We will call you on IndooChat at this time.',
        ].join('\n'),
      );
    }
  }

  Future<void> cancelScheduledCall(ScheduledCall call, {bool notifyCustomer = true}) async {
    await callsRepo.cancelScheduledCall(call.id);
    scheduledCalls.removeWhere((c) => c.id == call.id);
    if (dueCall?.id == call.id) dueCall = null;
    notifyListeners();
    final convId = conversationIdFor(call.customer);
    if (notifyCustomer && convId != null) await sendText(convId, '❌ Call on ${call.when} cancelled. We will reach out again soon.');
  }

  /// The planned call is being made now: take it off the plan.
  Future<void> startScheduledCall(ScheduledCall call) async {
    await callsRepo.cancelScheduledCall(call.id);
    scheduledCalls.removeWhere((c) => c.id == call.id);
    if (dueCall?.id == call.id) dueCall = null;
    notifyListeners();
  }

  /// "Later" on the reminder banner: remind again in 5 minutes.
  Future<void> snoozeDueCall() async {
    final c = dueCall;
    if (c == null) return;
    dueCall = null;
    c.at = DateTime.now().add(const Duration(minutes: 5));
    c.reminded = false;
    await callsRepo.saveScheduledCall(c);
    notifyListeners();
  }

  @override
  void dispose() {
    _reminderTimer?.cancel();
    _incomingSub?.cancel();
    super.dispose();
  }
}
