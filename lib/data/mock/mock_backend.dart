import 'dart:async';

import '../backend_trace.dart';
import '../models/languages.dart';
import '../models/models.dart';
import '../repositories/repositories.dart';
import '../translation_plan.dart';
import '../translation_subscription.dart';

/// In-memory stand-in for the dedicated IndooChat Business backend.
///
/// It implements every repository contract in memory and starts with no data.
/// Nothing here talks to the live consumer IndooChat backend. Each call is logged to [BackendTrace] with the
/// store it maps to in production.
class MockBackend
    implements
        AuthRepository,
        BusinessRepository,
        CatalogRepository,
        LabelRepository,
        QuickReplyRepository,
        AutomationRepository,
        MessageRepository,
        TranslationRepository,
        CallRepository,
        EventRepository,
        UpdatesRepository,
        BroadcastRepository {
  MockBackend() {
    _seed();
  }

  final _trace = BackendTrace.instance;
  final _incoming = StreamController<Message>.broadcast();
  int _idSeq = 1000;

  String _id(String prefix) => '$prefix-${_idSeq++}';

  /// Answers at once: demo data must not make the app look slow.
  Future<void> _latency() => Future<void>.delayed(Duration.zero);

  // ─────────────────────────── in-memory store ───────────────────────────

  late BusinessProfile _profile;
  late List<Product> _products;
  late List<QuickReply> _quickReplies;
  late AutomationRules _rules;
  late List<Conversation> _conversations;
  final Map<String, List<Message>> _messages = {};
  late List<CallLog> _calls;
  late List<ScheduledCall> _scheduledCalls;
  late List<BusinessEvent> _events;
  late List<Channel> _channels;
  late List<StatusPost> _statuses;
  late StatusSettings _statusSettings;
  late List<ChatLabel> _labels;

  /// Starts empty: no demo business, customers, chats, products or history.
  /// Everything shown in the app is what the user creates. The real backend
  /// replaces this class (see lib/app.dart and docs/BACKEND_CONTRACT.md).
  void _seed() {
    _profile = BusinessProfile(id: 'biz-local', name: '', category: '', about: '', hours: '', address: '', phone: '', handle: '', verified: false);
    _products = [];
    _quickReplies = [];
    _rules = AutomationRules(
      greetingEnabled: false,
      greetingText: 'Thanks for messaging us! How can we help you today?',
      greetingCooldownDays: 7,
      awayEnabled: false,
      awayText: "Thanks for your message. We're closed right now and will reply when we're back.",
      awaySchedule: 'Outside Business Hours',
    );
    _conversations = [];
    _labels = [];
    _calls = [];
    _scheduledCalls = [];
    _events = [];
    _channels = [];
    _statuses = [];
    _statusSettings = const StatusSettings();
  }

  // ─────────────────────────── Auth (Redis) ───────────────────────────

  @override
  Future<void> sendOtp(String phone) async {
    _trace.log('POST /auth/send-otp', BackendStore.redis, 'SET otp:$phone EX 300');
    await _latency();
  }

  @override
  Future<bool> verifyOtp(String phone, String code) async {
    await _latency();
    final ok = code.length == 4;
    _trace.log('POST /auth/verify-otp', BackendStore.redis, ok ? 'Issued JWT + session:{refreshToken} EX 30d' : 'OTP mismatch');
    return ok;
  }

  // ─────────────────────── Business (PostgreSQL) ───────────────────────

  @override
  Future<BusinessProfile> getProfile() async {
    _trace.log('GET /business/profile', BackendStore.redis, 'HIT biz:profile:${_profile.id}');
    await _latency();
    return _profile;
  }

  @override
  Future<BusinessProfile> saveProfile(BusinessProfile profile) async {
    _trace.log('PUT /business/profile', BackendStore.postgres, 'UPSERT business_profiles + business_hours · DEL biz:profile:${profile.id}');
    await _latency();
    _profile = profile;
    return _profile;
  }

  static const _takenUsernames = {'indoochat', 'indoo', 'admin', 'support', 'help'};

  @override
  Future<bool> usernameAvailable(String name) async {
    _trace.log('GET /business/username/$name', BackendStore.postgres, 'SELECT 1 FROM business_profiles WHERE username = …');
    await _latency();
    return !_takenUsernames.contains(name);
  }

  // ─────────────────────── Catalog (PostgreSQL) ───────────────────────

  @override
  Future<List<Product>> listProducts() async {
    _trace.log('GET /business/catalog', BackendStore.redis, 'HIT biz:catalog:${_profile.id} (${_products.length} items)');
    await _latency();
    return List.of(_products);
  }

  @override
  Future<Product> saveProduct(Product product) async {
    _trace.log('PUT /business/catalog/${product.id}', BackendStore.postgres, 'UPSERT products · DEL biz:catalog:${_profile.id}');
    await _latency();
    final i = _products.indexWhere((p) => p.id == product.id);
    if (i >= 0) {
      _products[i] = product;
    } else {
      _products.insert(0, product);
    }
    return product;
  }

  @override
  Future<void> deleteProduct(String id) async {
    _trace.log('DELETE /business/catalog/$id', BackendStore.postgres, 'Soft-delete product · DEL cache');
    await _latency();
    _products.removeWhere((p) => p.id == id);
  }

  String newProductId() => _id('p');

  // ─────────────────────── Labels (PostgreSQL) ───────────────────────

  @override
  Future<List<ChatLabel>> listLabels() async {
    _trace.log('GET /business/labels', BackendStore.postgres, 'SELECT * FROM chat_labels JOIN chat_label_members');
    return [for (final l in _labels) ChatLabel(id: l.id, name: l.name, color: l.color, conversationIds: List.of(l.conversationIds))];
  }

  @override
  Future<ChatLabel> saveLabel(ChatLabel label) async {
    final i = _labels.indexWhere((l) => l.id == label.id);
    _trace.log(
      i < 0 ? 'POST /business/labels' : 'PUT /business/labels/${label.id}',
      BackendStore.postgres,
      '${i < 0 ? 'INSERT' : 'UPDATE'} chat_labels "${label.name}"',
    );
    await _latency();
    if (i < 0) {
      _labels.add(label);
    } else {
      _labels[i] = label;
    }
    return label;
  }

  @override
  Future<void> deleteLabel(String labelId) async {
    _trace.log('DELETE /business/labels/$labelId', BackendStore.postgres, 'DELETE chat_labels + chat_label_members');
    _labels.removeWhere((l) => l.id == labelId);
  }

  @override
  Future<void> setLabelChats(String labelId, List<String> conversationIds) async {
    _trace.log('PUT /business/labels/$labelId/chats', BackendStore.postgres, 'REPLACE chat_label_members → ${conversationIds.length} chats');
    for (final l in _labels) {
      if (l.id == labelId) l.conversationIds = List.of(conversationIds);
    }
  }

  @override
  Future<void> setFavourite(String conversationId, bool favourite) async {
    _trace.log('PUT /conversations/$conversationId/favourite', BackendStore.postgres, 'UPDATE conversations SET favourite=$favourite');
  }

  // ───────────────────── Quick replies (PostgreSQL) ─────────────────────

  @override
  Future<List<QuickReply>> listQuickReplies() async {
    _trace.log('GET /business/quick-replies', BackendStore.redis, 'HIT biz:quick_replies:${_profile.id}');
    return List.of(_quickReplies);
  }

  @override
  Future<QuickReply> saveQuickReply(QuickReply reply) async {
    _trace.log('PUT /business/quick-replies/${reply.id}', BackendStore.postgres, 'UPSERT quick_replies "/${reply.shortcut}" · DEL cache');
    await _latency();
    final i = _quickReplies.indexWhere((q) => q.id == reply.id);
    if (i >= 0) {
      _quickReplies[i] = reply;
    } else {
      _quickReplies.add(reply);
    }
    return reply;
  }

  @override
  Future<void> deleteQuickReply(String id) async {
    _trace.log('DELETE /business/quick-replies/$id', BackendStore.postgres, 'DELETE quick_replies');
    _quickReplies.removeWhere((q) => q.id == id);
  }

  String newQuickReplyId() => _id('qr');

  // ───────────────────── Automation (PostgreSQL) ─────────────────────

  @override
  Future<AutomationRules> getRules() async => _rules;

  @override
  Future<void> saveRules(AutomationRules rules) async {
    _trace.log('PUT /business/automation', BackendStore.postgres, 'UPDATE automation_rules (greeting=${rules.greetingEnabled}, away=${rules.awayEnabled})');
    _trace.log('cooldown config', BackendStore.redis, 'greet_cd:{customerId} EX ${rules.greetingCooldownDays}d · away_cd:{customerId} EX 24h');
    await _latency();
    _rules = rules;
  }

  // ─────────────────────── Messages (ScyllaDB) ───────────────────────

  @override
  Future<List<Conversation>> listConversations() async {
    _trace.log('GET /conversations', BackendStore.postgres, 'Loaded ${_conversations.length} threads + Redis unread:{bizId} counters');
    await _latency();
    return List.of(_conversations);
  }

  @override
  Future<List<Message>> listMessages(String conversationId) async {
    _trace.log('GET /conversations/$conversationId/messages', BackendStore.scylla, 'SELECT * FROM messages_by_conversation WHERE conversation_id=? LIMIT 50');
    await _latency();
    return List.of(_messages[conversationId] ?? const <Message>[]);
  }

  @override
  Future<Message> sendMessage(Message message) async {
    _trace.log('WS message.send', BackendStore.scylla, 'INSERT messages_by_conversation (${message.kind.name}) · status=sent');
    await _latency();
    message.status = MessageStatus.delivered;
    (_messages[message.conversationId] ??= []).add(message);
    return message;
  }

  @override
  Future<void> markRead(String conversationId) async {
    _trace.log('WS message.read', BackendStore.scylla, 'UPDATE message_status SET read · DEL unread:$conversationId (Redis)');
  }

  @override
  Stream<Message> incoming() => _incoming.stream;

  // ─────────────────────── Translation ───────────────────────

  @override
  Future<String?> translate(String text, {String? from, required String to, required TranslatedBy by}) async {
    if (by == TranslatedBy.server) _trace.log('POST /translate', BackendStore.redis, 'GET translation:{hash}:${languageTag(to)} · one message only');
    await _latency();
    return null; // no translation service yet
  }

  @override
  Future<void> downloadLanguage(String code) => Future<void>.delayed(const Duration(milliseconds: 400));

  @override
  Future<TranslationSubscription> subscription() async {
    _trace.log('GET /subscription', BackendStore.postgres, 'SELECT * FROM translation_subscriptions WHERE business_id = …');
    await _latency();
    return const TranslationSubscription(active: false, charLimit: 45000, price: 149); // no plan bought
  }

  @override
  Future<void> createGroup(Conversation group) async {
    _trace.log('POST /business/groups', BackendStore.postgres, 'INSERT groups "${group.customer.name}" + ${group.memberIds.length} group_members');
    await _latency();
    _conversations.insert(0, group);
  }

  // ───────────────────── Calls / Events / Broadcast ─────────────────────

  @override
  Future<List<CallLog>> listCalls() async {
    _trace.log('GET /calls/history', BackendStore.postgres, 'SELECT * FROM call_logs ORDER BY started_at DESC');
    return List.of(_calls);
  }

  @override
  Future<List<ScheduledCall>> listScheduledCalls() async {
    _trace.log(
      'GET /calls/scheduled',
      BackendStore.postgres,
      'SELECT * FROM scheduled_calls WHERE scheduled_at > now() - interval 15 min ORDER BY scheduled_at',
    );
    return List.of(_scheduledCalls);
  }

  @override
  Future<ScheduledCall> saveScheduledCall(ScheduledCall call) async {
    _trace.log('PUT /calls/scheduled/${call.id}', BackendStore.postgres, 'UPSERT scheduled_calls ${call.toJson()}');
    _trace.log('reminder', BackendStore.redis, 'ZADD call_reminders ${call.at.millisecondsSinceEpoch} ${call.id}');
    _scheduledCalls
      ..removeWhere((c) => c.id == call.id)
      ..add(call);
    return call;
  }

  @override
  Future<void> cancelScheduledCall(String id) async {
    _trace.log('DELETE /calls/scheduled/$id', BackendStore.postgres, 'DELETE FROM scheduled_calls WHERE id = $id');
    _trace.log('reminder', BackendStore.redis, 'ZREM call_reminders $id');
    _scheduledCalls.removeWhere((c) => c.id == id);
  }

  @override
  Future<List<BusinessEvent>> listEvents() async {
    _trace.log('GET /business/events', BackendStore.postgres, 'SELECT * FROM business_events');
    return List.of(_events);
  }

  @override
  Future<BusinessEvent> createEvent(BusinessEvent event) async {
    _trace.log('POST /business/events', BackendStore.postgres, 'INSERT business_events "${event.title}"');
    await _latency();
    _events.insert(0, event);
    return event;
  }

  @override
  Future<List<StatusPost>> listStatuses() async {
    _trace.log('GET /business/status', BackendStore.postgres, 'SELECT * FROM status_posts ORDER BY posted_at DESC');
    return List.of(_statuses);
  }

  @override
  Future<void> postStatus(StatusPost status) async {
    _trace.log('POST /business/status', BackendStore.postgres, 'INSERT status_posts · ${status.audience.privacy.name} · visible for 24 h');
    _statuses.insert(0, status);
  }

  @override
  Future<void> deleteStatus(String id) async {
    _trace.log('DELETE /business/status/$id', BackendStore.postgres, 'DELETE FROM status_posts WHERE id = $id');
    _statuses.removeWhere((x) => x.id == id);
  }

  @override
  Future<StatusSettings> statusSettings() async => _statusSettings;

  @override
  Future<void> saveStatusSettings(StatusSettings settings) async {
    _trace.log('PUT /business/status/settings', BackendStore.postgres, 'UPDATE business_settings ${settings.toJson()}');
    _statusSettings = settings;
  }

  @override
  Future<List<Channel>> listChannels() async {
    _trace.log('GET /users/me/channels', BackendStore.postgres, 'SELECT * FROM channels JOIN channel_updates');
    return List.of(_channels);
  }

  @override
  Future<Channel> saveChannel(Channel channel) async {
    _trace.log('PUT /channels/${channel.id}', BackendStore.postgres, 'UPSERT channels "${channel.name}"');
    await _latency();
    if (!_channels.any((c) => c.id == channel.id)) _channels.insert(0, channel);
    return channel;
  }

  @override
  Future<void> deleteChannel(String id) async {
    _trace.log('DELETE /channels/$id', BackendStore.postgres, 'DELETE FROM channels WHERE id = $id');
    _channels.removeWhere((c) => c.id == id);
  }

  @override
  Future<void> postToChannel(String channelId, ChannelPost post) async {
    _trace.log('POST /channels/$channelId/updates', BackendStore.postgres, 'INSERT channel_updates → fan-out to followers');
  }

  @override
  Future<void> deleteChannelPost(String channelId, String postId) async {
    _trace.log('DELETE /channels/$channelId/updates/$postId', BackendStore.postgres, 'DELETE FROM channel_updates WHERE id = $postId');
  }

  String newEventId() => _id('ev');
  String newMessageId() => _id('m');

  @override
  Future<int> sendBroadcast(Broadcast broadcast) async {
    final count = broadcast.customerIds.length;
    _trace.log('POST /business/broadcasts', BackendStore.postgres, 'INSERT broadcasts → fan-out $count recipients into ScyllaDB');
    await _latency();
    return count;
  }
}
