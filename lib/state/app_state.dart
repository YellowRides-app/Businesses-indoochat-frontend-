import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart' show Color, IconData, Icons;
import 'package:path_provider/path_provider.dart';

import '../core/l10n/app_language.dart';
import '../data/backend_trace.dart';
import '../data/models/languages.dart';
import '../data/models/models.dart';
import '../data/repositories/repositories.dart';
import '../data/translation_plan.dart';
import '../data/translation_subscription.dart';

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
    required this.translator,
    required this.callsRepo,
    required this.eventsRepo,
    required this.broadcasts,
    required this.updatesRepo,
  });

  final AuthRepository auth;
  final BusinessRepository business;
  final CatalogRepository catalog;
  final LabelRepository labelsRepo;
  final QuickReplyRepository quickRepliesRepo;
  final AutomationRepository automation;
  final MessageRepository messagesRepo;
  final TranslationRepository translator;
  final CallRepository callsRepo;
  final EventRepository eventsRepo;
  final BroadcastRepository broadcasts;
  final UpdatesRepository updatesRepo;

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
  bool wifiOnlyDownloads = true;
  final Map<String, String> chatTargetLanguage = {}; // convId → language
  final List<LanguagePack> languagePacks = [
    for (final l in languages)
      if (l.offline) LanguagePack(code: l.code, name: l.name, native: l.native, downloaded: l.code == 'en'),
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
    // The next person to log in must not see these.
    messages.clear();
    _openedChats.clear();
    _hiddenMessages.clear();
    _translations.clear();
    _translationStatus.clear();
    subscription = null;
    chatTargetLanguage.clear();
    archivedStatuses.clear();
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
      updatesRepo.listStatuses(),
      updatesRepo.statusSettings(),
      updatesRepo.listChannels(),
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
    myStatuses = results[9] as List<StatusPost>;
    statusSettings = results[10] as StatusSettings;
    channels = results[11] as List<Channel>;
    _archiveOldStatuses(DateTime.now());
    loaded = true;
    _reminderTimer ??= Timer.periodic(const Duration(seconds: 10), (_) => _checkDueCalls());

    _incomingSub ??= messagesRepo.incoming().listen(_onIncoming);
    notifyListeners();
    _translateAll();
    _loadNewestChats();
  }

  // ─────────────────────────── profile ───────────────────────────

  Future<void> saveProfile(BusinessProfile p) async {
    profile = await business.saveProfile(p);
    notifyListeners();
  }

  /// Adds, changes or (null) removes the business's page on [network].
  Future<void> setSocial(SocialNetwork network, String? username) async {
    final p = profile;
    if (p == null) return;
    username == null ? p.social.remove(network) : p.social[network] = username;
    await saveProfile(p);
  }

  Future<bool> usernameAvailable(String name) => business.usernameAvailable(name);

  /// Gives the business the username [name]; its chat link and QR code use it from then on.
  Future<void> reserveUsername(String name) async {
    final p = profile;
    if (p == null) return;
    p
      ..username = name
      ..handle = BusinessProfile.handleFor(name);
    await saveProfile(p);
  }

  void setBusinessLanguage(String lang) {
    profile?.translationLanguage = lang;
    notifyListeners();
    _translateAll();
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

  /// Share of received messages that were translated, or null when none arrived yet.
  int? get translatedPercent {
    final received = _allMessages.where((m) => !m.fromMe).toList();
    if (received.isEmpty) return null;
    return (received.where((m) => translationOf(m) != null).length * 100 / received.length).round();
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

  /// Statuses customers can see now, newest first.
  List<StatusPost> myStatuses = [];

  /// Statuses whose 24 hours are over; only the business sees them.
  final List<StatusPost> archivedStatuses = [];
  StatusSettings statusSettings = const StatusSettings();

  void postStatus({required String caption, String? imagePath, String? videoPath, Color? background, IconData? icon}) {
    final post = StatusPost(
      id: newId('st'),
      caption: caption,
      postedAt: DateTime.now(),
      imagePath: imagePath,
      videoPath: videoPath,
      background: background,
      icon: icon,
      audience: statusSettings.audience,
    );
    myStatuses.insert(0, post);
    notifyListeners();
    updatesRepo.postStatus(post);
  }

  void deleteStatus(String id) {
    myStatuses.removeWhere((x) => x.id == id);
    archivedStatuses.removeWhere((x) => x.id == id);
    notifyListeners();
    updatesRepo.deleteStatus(id);
  }

  void setStatusAudience(StatusAudience audience) => _saveStatusSettings(StatusSettings(audience: audience, archive: statusSettings.archive));

  void setStatusArchive(bool on) => _saveStatusSettings(StatusSettings(audience: statusSettings.audience, archive: on));

  void _saveStatusSettings(StatusSettings settings) {
    statusSettings = settings;
    notifyListeners();
    updatesRepo.saveStatusSettings(settings);
  }

  /// Takes statuses older than 24 hours away from customers: into the archive, or deleted when it is off.
  bool _archiveOldStatuses(DateTime now) {
    final old = myStatuses.where((x) => x.isOver(now)).toList();
    if (old.isEmpty) return false;
    myStatuses.removeWhere(old.contains);
    if (statusSettings.archive) {
      final known = {for (final x in archivedStatuses) x.id};
      archivedStatuses.insertAll(0, old.where((x) => !known.contains(x.id)));
    } else {
      for (final x in old) {
        updatesRepo.deleteStatus(x.id);
      }
    }
    return true;
  }

  // ─────────────────────── channels ───────────────────────

  List<Channel> channels = [];

  Channel? channelById(String id) => channels.where((c) => c.id == id).firstOrNull;

  String channelLink(Channel c) {
    final handle = profile?.handle ?? '';
    return 'https://${handle.isEmpty ? 'indoo.biz' : handle}/channel/${c.id}';
  }

  /// Creates a channel, or changes [existing]; returns its id.
  Future<String> saveChannel({Channel? existing, required String name, required String description, String? photoPath}) async {
    final c = existing ?? Channel(id: newId('ch'), name: name);
    c
      ..name = name
      ..description = description
      ..photoPath = photoPath;
    await updatesRepo.saveChannel(c);
    if (!channels.contains(c)) channels.insert(0, c);
    notifyListeners();
    return c.id;
  }

  Future<void> deleteChannel(String id) async {
    await updatesRepo.deleteChannel(id);
    channels.removeWhere((c) => c.id == id);
    notifyListeners();
  }

  void postToChannel(Channel c, {required String text, String? imagePath}) {
    final post = ChannelPost(id: newId('cp'), text: text, postedAt: DateTime.now(), imagePath: imagePath);
    c.posts.insert(0, post);
    notifyListeners();
    updatesRepo.postToChannel(c.id, post);
  }

  void deleteChannelPost(Channel c, String postId) {
    c.posts.removeWhere((p) => p.id == postId);
    notifyListeners();
    updatesRepo.deleteChannelPost(c.id, postId);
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

  final _openedChats = <String>{};
  final _hiddenMessages = <String>{}; // "Delete for me"

  /// True once a chat has been loaded: its messages stay in memory, so opening it again needs no wait.
  bool hasMessages(String convId) => _openedChats.contains(convId);

  /// Puts the messages of the newest chats in memory, so they open without a wait.
  Future<void> _loadNewestChats() async {
    for (final c in conversations.take(12).toList()) {
      if (hasMessages(c.id)) continue;
      final List<Message> loaded;
      try {
        loaded = await messagesRepo.listMessages(c.id);
      } catch (_) {
        return; // Offline: each chat loads when it is opened.
      }
      // Logged out, or opened by the user in the meantime.
      if (!loggedIn || hasMessages(c.id) || (messages[c.id]?.isNotEmpty ?? false)) continue;
      messages[c.id] = [
        for (final m in loaded)
          if (!_hiddenMessages.contains(m.id)) m,
      ];
      _openedChats.add(c.id);
    }
  }

  /// Loads a chat's messages, or refreshes the ones already in memory.
  Future<List<Message>> openConversation(String convId) async {
    final loaded = await messagesRepo.listMessages(convId);
    final known = messages[convId] ?? const <Message>[];
    final ids = {for (final m in loaded) m.id};
    final list = [
      for (final m in loaded)
        if (!_hiddenMessages.contains(m.id)) m,
      // Still being sent: the backend does not have these yet.
      for (final m in known)
        if (m.status == MessageStatus.sending && !ids.contains(m.id)) m,
    ];
    final c = conversationById(convId);
    final unread = (c?.unread ?? 0) > 0;
    final changed = _openedChats.add(convId) || unread || !listEquals(list, known);
    messages[convId] = list;
    if (unread) {
      c!.unread = 0;
      messagesRepo.markRead(convId);
    }
    if (changed) notifyListeners(); // nothing new: leave the screens alone
    _translateChat(convId);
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
      c.unread++;
    }
    notifyListeners();
    if (_smart) translateMessage(m);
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
        ..language = null
        ..mediaPath = null
        ..productId = null
        ..starred = false
        ..myReaction = null
        ..customerReaction = null
        ..replyToText = null
        ..replyToName = null;
    } else {
      list.remove(m);
      _hiddenMessages.add(m.id);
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
          out.insert(0, StarredItem(customerName: c?.customer.name ?? '', when: m.time, text: translationOf(m)?.text ?? m.text, conversationId: entry.key));
        }
      }
    }
    return out;
  }

  String targetLanguageFor(String convId) => chatTargetLanguage[convId] ?? businessLanguage;

  void setChatTargetLanguage(String convId, String lang) {
    chatTargetLanguage[convId] = lang;
    notifyListeners();
    _translateChat(convId);
  }

  // ─────────────────────────── translation ───────────────────────────

  bool get _smart => translationMode == 'smart';

  void setTranslationMode(String mode) {
    if (mode == translationMode) return;
    translationMode = mode;
    notifyListeners();
    _saveTranslationSettings();
    _translateAll();
  }

  String get translationModeLabel => switch (translationMode) {
    'smart' => 'Smart Mode',
    'on_demand' => 'On-demand',
    _ => 'Private Mode',
  };

  IconData get translationModeIcon => switch (translationMode) {
    'smart' => Icons.auto_awesome_outlined,
    'on_demand' => Icons.touch_app_outlined,
    _ => Icons.lock_outline_rounded,
  };

  // Kept by text and target language, so the chat list, the chat and a refreshed chat share one
  // translation. In memory only; cleared at log out.
  final _translations = <String, Translation>{};
  final _translationStatus = <String, TranslationStatus>{};

  String _key(String text, String to) => '$to|$text';
  String _keyOf(Message m) => _key(m.text, targetLanguageFor(m.conversationId));

  TranslationPlan _plan(String text, String to, String? from) =>
      planTranslation(text, to, from: from, onPhone: (name) => languagePacks.any((p) => p.downloaded && p.name == name));

  bool _isCustomerText(Message m) => !m.fromMe && !m.deleted && m.kind == MessageKind.text;

  /// How [m] can be translated right now (route, language, packs to download first).
  TranslationPlan translationPlan(Message m) => _plan(m.text, targetLanguageFor(m.conversationId), m.language);

  /// A customer's text that is not in the language this chat is read in.
  bool canTranslate(Message m) => _isCustomerText(m) && translationPlan(m).route != TranslationRoute.none;

  Translation? translationOf(Message m) => _isCustomerText(m) ? _translations[_keyOf(m)] : null;
  TranslationStatus? translationStatusOf(Message m) => _isCustomerText(m) ? _translationStatus[_keyOf(m)] : null;

  /// Translation of the text shown under a chat's name in the chat list.
  Translation? previewTranslation(Conversation c) => c.previewIsMine ? null : _translations[_key(c.preview, targetLanguageFor(c.id))];

  /// The user says which language [m] is in; an earlier translation of it no longer counts.
  void setMessageLanguage(Message m, String language) {
    m.language = language;
    _translations.remove(_keyOf(m));
    _translationStatus.remove(_keyOf(m));
    notifyListeners();
  }

  void forgetFailedTranslation(Message m) {
    if (_translationStatus.remove(_keyOf(m)) != null) notifyListeners();
  }

  /// Translates one message, on the phone when possible. Its text goes to the server only in Smart Mode,
  /// or when the user said yes for this message ([askedOnline]). Does nothing when neither is possible.
  Future<void> translateMessage(Message m, {bool askedOnline = false}) async {
    if (_isCustomerText(m)) await _translate(m.text, targetLanguageFor(m.conversationId), from: m.language, askedOnline: askedOnline);
  }

  Future<void> _translate(String text, String to, {String? from, bool askedOnline = false}) async {
    final key = _key(text, to);
    if (_translations.containsKey(key) || _translationStatus[key] == TranslationStatus.working) return;
    final plan = _plan(text, to, from);
    if (plan.route == TranslationRoute.none) return;
    final online = _smart || askedOnline;
    final ways = [
      if (online && plan.prefersServer) TranslatedBy.server,
      if (plan.route == TranslationRoute.onPhone) TranslatedBy.phone,
      if (online && !plan.prefersServer) TranslatedBy.server,
    ];
    if (ways.isEmpty) return;

    _translationStatus[key] = TranslationStatus.working;
    notifyListeners();
    Translation? done;
    var result = TranslationStatus.unsupported;
    for (final by in ways) {
      // Smart Mode was switched off while the phone was trying: do not send it after all.
      if (by == TranslatedBy.server && !_smart && !askedOnline) continue;
      try {
        final out = await translator.translate(text, from: plan.from, to: to, by: by);
        if (out != null) {
          done = Translation(text: out, language: plan.from, from: plan.fromLabel, by: by);
          break;
        }
      } catch (_) {
        result = TranslationStatus.failed;
      }
    }
    // Logged out, or the user picked another source language, while waiting.
    if (_translationStatus[key] != TranslationStatus.working) return;
    if (done != null) {
      _translations[key] = done;
      _translationStatus.remove(key);
    } else {
      _translationStatus[key] = result;
    }
    notifyListeners();
  }

  /// Smart Mode: the chat's newest customer messages.
  void _translateChat(String convId) {
    if (!_smart) return;
    final list = (messages[convId] ?? const <Message>[]).where(_isCustomerText).toList();
    for (final m in list.skip(math.max(0, list.length - 50))) {
      if (translationStatusOf(m) != TranslationStatus.unsupported) translateMessage(m);
    }
  }

  /// Smart Mode: the chat list and every chat that is in memory.
  void _translateAll() {
    if (!_smart) return;
    for (final c in conversations) {
      _translateChat(c.id);
      if (!c.previewIsMine) _translate(c.preview, targetLanguageFor(c.id));
    }
  }

  /// The plan for online translation; null until it is first loaded.
  TranslationSubscription? subscription;

  /// False when it could not be loaded.
  Future<bool> refreshSubscription() async {
    try {
      subscription = await translator.subscription();
    } catch (_) {
      return subscription != null;
    }
    notifyListeners();
    return true;
  }

  void setWifiOnlyDownloads(bool on) {
    wifiOnlyDownloads = on;
    notifyListeners();
    _saveTranslationSettings();
  }

  /// False when the download failed.
  Future<bool> downloadPack(LanguagePack p) async {
    try {
      await translator.downloadLanguage(p.code);
    } catch (_) {
      return false;
    }
    p.downloaded = true;
    notifyListeners();
    _saveTranslationSettings();
    return true;
  }

  void removePack(LanguagePack p) {
    p.downloaded = false;
    notifyListeners();
    _saveTranslationSettings();
  }

  // Mode, Wi-Fi only and downloaded packs belong to this phone, so they are saved here.
  static Future<File> _translationFile() async => File('${(await getApplicationDocumentsDirectory()).path}/translation.json');

  Future<void> loadTranslationSettings() async {
    try {
      final f = await _translationFile();
      if (!await f.exists()) return;
      final j = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
      if (const {'private', 'on_demand', 'smart'}.contains(j['mode'])) translationMode = j['mode'] as String;
      wifiOnlyDownloads = j['wifiOnly'] != false;
      if (j['packs'] case final List<dynamic> codes) {
        for (final p in languagePacks) {
          p.downloaded = codes.contains(p.code);
        }
      }
      notifyListeners();
    } catch (_) {
      // Unreadable: keep the defaults.
    }
  }

  Future<void> _saveTranslationSettings() async {
    try {
      final f = await _translationFile();
      await f.writeAsString(
        jsonEncode({
          'mode': translationMode,
          'wifiOnly': wifiOnlyDownloads,
          'packs': [
            for (final p in languagePacks)
              if (p.downloaded) p.code,
          ],
        }),
      );
    } catch (_) {
      // Not saved: the choice still holds until the app closes.
    }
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
    '🕒 ${forCustomer(() => e.when)}',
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
    var changed = _archiveOldStatuses(DateTime.now());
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
          '🕒 ${forCustomer(() => call.when)}',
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
    if (notifyCustomer && convId != null) await sendText(convId, '❌ Call on ${forCustomer(() => call.when)} cancelled. We will reach out again soon.');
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

  /// Ends the call reminders and new messages of an account that left this phone.
  void stop() {
    _reminderTimer?.cancel();
    _incomingSub?.cancel();
  }

  @override
  void dispose() {
    stop();
    super.dispose();
  }
}
