// Repository contracts for the dedicated IndooChat Business backend.
//
// The UI only talks to these interfaces. Today they are implemented by
// `MockBackend` (lib/data/mock). When the backend is ready, add
// `Api*Repository` classes (HTTP + WebSocket) and swap them in
// lib/app.dart — no screen code needs to change.
//
// Store ownership (see docs/BACKEND_CONTRACT.md):
//   PostgreSQL → Business, Catalog, Labels, QuickReplies, Automation, Calls, Events
//   ScyllaDB   → Messages (+ delivery/read status, typing)
//   Redis      → Auth sessions/OTP, presence, caches, auto-reply cooldowns

import '../models/models.dart';
import '../translation_plan.dart';
import '../translation_subscription.dart';

abstract class AuthRepository {
  /// POST /auth/send-otp  → Redis: SET otp:{phone} EX 300
  Future<void> sendOtp(String phone);

  /// POST /auth/verify-otp → Redis: session:{refreshToken} (30d), returns JWT
  Future<bool> verifyOtp(String phone, String code);
}

abstract class BusinessRepository {
  /// GET /business/profile (Redis cache biz:profile:{id} → PostgreSQL)
  Future<BusinessProfile> getProfile();

  /// POST/PUT /business/profile → PostgreSQL business_profiles + DEL cache
  Future<BusinessProfile> saveProfile(BusinessProfile profile);

  /// GET /business/username/{name} → PostgreSQL; false when another account has it
  Future<bool> usernameAvailable(String name);
}

abstract class CatalogRepository {
  /// GET /business/catalog (Redis biz:catalog:{bizId} → PostgreSQL products)
  Future<List<Product>> listProducts();

  /// PUT /business/catalog/{id} → PostgreSQL, invalidates Redis cache
  Future<Product> saveProduct(Product product);

  Future<void> deleteProduct(String id);
}

/// Chat labels → PostgreSQL `chat_labels`, `chat_label_members`
abstract class LabelRepository {
  Future<List<ChatLabel>> listLabels();

  /// POST/PUT /business/labels[/{id}] — create or rename/recolour
  Future<ChatLabel> saveLabel(ChatLabel label);

  /// DELETE /business/labels/{id} — chats themselves are untouched
  Future<void> deleteLabel(String labelId);

  /// PUT /business/labels/{id}/chats — replace the chats in a label
  Future<void> setLabelChats(String labelId, List<String> conversationIds);

  /// PUT /conversations/{id}/favourite
  Future<void> setFavourite(String conversationId, bool favourite);
}

abstract class QuickReplyRepository {
  Future<List<QuickReply>> listQuickReplies();
  Future<QuickReply> saveQuickReply(QuickReply reply);
  Future<void> deleteQuickReply(String id);
}

abstract class AutomationRepository {
  Future<AutomationRules> getRules();
  Future<void> saveRules(AutomationRules rules);
}

abstract class MessageRepository {
  /// GET /conversations — PostgreSQL metadata + Redis unread counters
  Future<List<Conversation>> listConversations();

  /// GET /conversations/{id}/messages — ScyllaDB messages_by_conversation
  Future<List<Message>> listMessages(String conversationId);

  /// WS send → ScyllaDB insert, status fan-out (sent/delivered/read)
  Future<Message> sendMessage(Message message);

  Future<void> markRead(String conversationId);

  /// WS stream of new incoming messages (ScyllaDB + pub/sub)
  Stream<Message> incoming();

  /// POST /business/groups → PostgreSQL `groups`, `group_members`
  Future<void> createGroup(Conversation group);
}

abstract class TranslationRepository {
  /// [TranslatedBy.phone]: the language packs on this phone. [TranslatedBy.server]: POST /translate,
  /// only called when the user allowed it (Smart Mode, or a yes for this one message).
  /// [from] and [to] are language names. Null when this language pair is not supported; throws when it
  /// could not be reached.
  Future<String?> translate(String text, {String? from, required String to, required TranslatedBy by});

  /// Downloads one language pack to the phone; throws when that fails.
  Future<void> downloadLanguage(String code);

  /// GET /subscription: the plan that pays for online translation.
  Future<TranslationSubscription> subscription();
}

abstract class CallRepository {
  Future<List<CallLog>> listCalls();

  /// Calls the business has planned with customers (call plan).
  Future<List<ScheduledCall>> listScheduledCalls();
  Future<ScheduledCall> saveScheduledCall(ScheduledCall call);
  Future<void> cancelScheduledCall(String id);
}

abstract class EventRepository {
  Future<List<BusinessEvent>> listEvents();
  Future<BusinessEvent> createEvent(BusinessEvent event);
}

/// Updates tab. Statuses → PostgreSQL `status_posts` + R2 media; channels → the IndooChat channel service.
abstract class UpdatesRepository {
  /// GET /business/status — own statuses, the archived ones included
  Future<List<StatusPost>> listStatuses();
  Future<void> postStatus(StatusPost status);
  Future<void> deleteStatus(String id);

  /// GET/PUT /business/status/settings — who sees new statuses, and the archive
  Future<StatusSettings> statusSettings();
  Future<void> saveStatusSettings(StatusSettings settings);

  /// GET /users/me/channels, with the latest updates of each
  Future<List<Channel>> listChannels();

  /// POST /channels, or PUT /channels/{id} when it exists
  Future<Channel> saveChannel(Channel channel);
  Future<void> deleteChannel(String id);

  /// POST/DELETE /channels/{id}/updates[/{updateId}]
  Future<void> postToChannel(String channelId, ChannelPost post);
  Future<void> deleteChannelPost(String channelId, String postId);
}

abstract class BroadcastRepository {
  /// POST /business/broadcasts → PostgreSQL + fan-out queue
  Future<int> sendBroadcast(Broadcast broadcast);
}
