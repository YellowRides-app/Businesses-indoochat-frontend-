// Domain models for IndooChat Business.
//
// Each model notes which dedicated IndooChat Business backend store owns it:
//   • PostgreSQL — business profile, catalog, quick replies,
//                  automation rules, events, call history
//   • ScyllaDB   — high-volume messages, delivery/read status, typing events
//   • Redis      — sessions, presence, caches, greeting/away cooldowns
//
// All models carry toJson/fromJson so the mock layer can later be swapped
// for HTTP/WebSocket repositories without touching the UI.

import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_language.dart';

// ───────────────────────────── PostgreSQL ─────────────────────────────

class BusinessProfile {
  BusinessProfile({
    required this.id,
    required this.name,
    required this.category,
    required this.about,
    required this.hours,
    required this.address,
    required this.phone,
    required this.handle,
    this.verified = true,
    this.openNow = true,
    this.translationLanguage = 'English',
    this.logoPath,
    this.username,
    Map<SocialNetwork, String>? social,
  }) : social = social ?? {};

  final String id;
  String name;
  String category;
  String about;
  String hours;
  String address;
  String phone;
  String handle; // e.g. indoo.biz/@yourshop
  bool verified;
  bool openNow;
  String translationLanguage;

  /// Local file until the media pipeline uploads it (R2 → `logo_url`).
  String? logoPath;

  /// Reserved in Settings; null until then.
  String? username;

  static const usernameRules = '3 to 30 characters: small letters a–z, numbers, dot and underscore.';

  /// [typed] as a username ("@My.Shop" → "my.shop"); null when it breaks [usernameRules].
  static String? usernameFrom(String typed) {
    final name = typed.trim().replaceFirst('@', '').toLowerCase();
    return RegExp(r'^(?=.*[a-z])(?!.*\.\.)[a-z0-9_][a-z0-9._]{1,28}[a-z0-9_]$').hasMatch(name) ? name : null;
  }

  static String handleFor(String username) => 'indoo.biz/@$username';

  /// Usernames of the business's own pages.
  final Map<SocialNetwork, String> social;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'category': category,
    'logo_url': logoPath,
    'about': about,
    'hours': hours,
    'address': address,
    'phone': phone,
    'handle': handle,
    'username': username,
    'verified': verified,
    'open_now': openNow,
    'translation_language': translationLanguage,
    for (final n in SocialNetwork.values) n.name: social[n],
  };
}

/// Pages a business can show on its profile.
enum SocialNetwork {
  instagram('Instagram', Icons.photo_camera_outlined, Color(0xFFC13584), r'^[A-Za-z0-9._]{1,30}$'),
  facebook('Facebook', Icons.facebook_rounded, Color(0xFF1877F2), r'^[A-Za-z0-9.\-]{2,75}$');

  const SocialNetwork(this.title, this.icon, this.color, this._pattern);
  final String title;
  final IconData icon;
  final Color color;
  final String _pattern;

  Uri link(String username) => Uri.https('www.$name.com', '/$username');

  /// The username in "name", "@name" or a link to the page; null when there is none.
  String? usernameFrom(String input) {
    var text = input.trim();
    if (text.contains('/')) {
      final uri = Uri.tryParse(text.contains('://') ? text : 'https://$text');
      if (uri == null || !RegExp('(^|\\.)$name\\.com\$').hasMatch(uri.host)) return null;
      final parts = uri.pathSegments.where((p) => p.isNotEmpty).toList();
      text = uri.queryParameters['id'] ?? (parts.isEmpty ? '' : parts.last);
    }
    if (text.startsWith('@')) text = text.substring(1);
    return RegExp(_pattern).hasMatch(text) ? text : null;
  }
}

class Product {
  Product({
    required this.id,
    required this.name,
    required this.price,
    required this.sku,
    required this.collection,
    this.mrp,
    this.description = '',
    this.stock = 0,
    this.isService = false,
    this.visible = true,
    this.sizes = const [],
    this.icon = Icons.checkroom_rounded,
    this.tint = const Color(0xFFCFE3E1),
    List<String>? photos,
  }) : photos = photos ?? [];

  final String id;
  String name;
  double price;
  double? mrp;
  String sku;
  String collection;
  String description;
  int stock;

  /// Something the business does (stitching, repair); it has no stock.
  bool isService;
  bool visible;
  List<String> sizes;
  IconData icon;
  Color tint;

  /// Local photos until uploaded (R2 → image_urls); the first one is primary.
  List<String> photos;
  String? get imagePath => photos.isEmpty ? null : photos.first;

  bool get inStock => isService || stock > 0;
  String get availability => isService
      ? tr('Service')
      : inStock
      ? tr('In Stock ({0})', [stock])
      : tr('Out of Stock');

  Product copy() => Product(
    id: id,
    name: name,
    price: price,
    mrp: mrp,
    sku: sku,
    collection: collection,
    description: description,
    stock: stock,
    isService: isService,
    visible: visible,
    sizes: List.of(sizes),
    icon: icon,
    tint: tint,
    photos: List.of(photos),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'price': price,
    'mrp': mrp,
    'sku': sku,
    'collection': collection,
    'description': description,
    'type': isService ? 'service' : 'product',
    'stock': stock,
    'visible': visible,
    'sizes': sizes,
  };
}

class QuickReply {
  QuickReply({required this.id, required this.shortcut, required this.text, this.useCount = 0, this.hasAttachment = false});

  final String id;
  String shortcut; // without leading slash
  String text;
  int useCount;
  bool hasAttachment;

  Map<String, dynamic> toJson() => {'id': id, 'shortcut': shortcut, 'text': text, 'use_count': useCount, 'has_attachment': hasAttachment};
}

class AutomationRules {
  AutomationRules({
    required this.greetingEnabled,
    required this.greetingText,
    required this.greetingCooldownDays,
    required this.awayEnabled,
    required this.awayText,
    required this.awaySchedule,
  });

  bool greetingEnabled;
  String greetingText;
  int greetingCooldownDays; // cooldown state itself lives in Redis
  bool awayEnabled;
  String awayText;
  String awaySchedule;

  Map<String, dynamic> toJson() => {
    'greeting_enabled': greetingEnabled,
    'greeting_text': greetingText,
    'greeting_cooldown_days': greetingCooldownDays,
    'away_enabled': awayEnabled,
    'away_text': awayText,
    'away_schedule': awaySchedule,
  };
}

enum CallDirection { incoming, outgoing, missed }

class CallLog {
  CallLog({required this.id, required this.customer, required this.direction, required this.when, this.video = false, this.duration});
  final String id;
  final Customer customer;
  final CallDirection direction;
  final String when;
  final bool video;
  final String? duration;
}

/// A call the business has planned with a customer (Calls tab → call plan).
class ScheduledCall {
  ScheduledCall({required this.id, required this.customer, required this.at, this.video = false, this.note = ''});
  final String id;
  final Customer customer;
  DateTime at;
  bool video;
  String note;

  /// Reminder already shown for the current [at] (reset when rescheduled / snoozed).
  bool reminded = false;

  bool get isDue => !at.isAfter(DateTime.now());

  /// "in 25 min", "in 1 hr 10 min", "Tomorrow", "Due now"
  String get countdown {
    final d = at.difference(DateTime.now());
    if (d.inSeconds <= 0) return tr('Due now');
    final mins = (d.inSeconds / 60).ceil();
    if (mins < 60) return tr('in {0} min', [mins]);
    final h = mins ~/ 60, m = mins % 60;
    if (!isSameDay(at, DateTime.now())) return formatEventDay(at);
    return m == 0 ? tr('in {0} hr', [h]) : tr('in {0} hr {1} min', [h, m]);
  }

  /// "Today · 4:35 PM"
  String get when => '${formatEventDay(at)} · ${formatClock(at)}';

  Map<String, dynamic> toJson() => {'id': id, 'customer_id': customer.id, 'scheduled_at': at.toIso8601String(), 'video': video, 'note': note};
}

class BusinessEvent {
  BusinessEvent({
    required this.id,
    required this.title,
    required this.start,
    required this.end,
    this.place,
    this.online = false,
    this.description = '',
    this.invitedCustomerIds = const [],
  });
  final String id;
  String title;
  DateTime start;
  DateTime end;
  String? place; // store address, or the link/platform when [online]
  bool online;
  String description;
  List<String> invitedCustomerIds;

  /// e.g. "Sat, 20 Dec · 11:00 AM – 1:00 PM"
  String get when => '${formatEventDay(start)} · ${formatClock(start)} – ${formatClock(end)}';

  bool get isOver => end.isBefore(DateTime.now());

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'start_at': start.toIso8601String(),
    'end_at': end.toIso8601String(),
    'location': place,
    'online': online,
    'customer_ids': invitedCustomerIds,
  };
}

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

String weekdayShort(DateTime d) => tr(_weekdays[d.weekday - 1]);
String monthShort(DateTime d) => tr(_months[d.month - 1]);

bool isSameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

/// "Today", "Tomorrow" or "Sat, 20 Dec".
String formatEventDay(DateTime d) {
  final today = DateTime.now();
  if (isSameDay(d, today)) return tr('Today');
  if (isSameDay(d, today.add(const Duration(days: 1)))) return tr('Tomorrow');
  return '${weekdayShort(d)}, ${d.day} ${monthShort(d)}';
}

/// "4:30 PM"
String formatClock(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  return '$h:${d.minute.toString().padLeft(2, '0')} ${d.hour < 12 ? 'AM' : 'PM'}';
}

class LanguagePack {
  LanguagePack({required this.code, required this.name, required this.native, this.sizeMb = 30, this.downloaded = false});
  final String code;
  final String name;
  final String native;
  final int sizeMb;
  bool downloaded;

  String get display => native == name ? name : '$native ($name)';
}

class LinkedDevice {
  LinkedDevice({required this.name, required this.status, this.icon = Icons.laptop_mac_rounded});
  final String name;
  final String status;
  final IconData icon;
}

class Broadcast {
  Broadcast({required this.customerIds, required this.text, this.productId});
  final List<String> customerIds;
  final String text;
  final String? productId;
}

// ───────────────────────────── ScyllaDB ─────────────────────────────

class Customer {
  Customer({required this.id, required this.name, required this.phone, this.language = 'English', this.languageCode = 'EN'});
  final String id;
  final String name;
  final String phone;
  final String language;
  final String languageCode;

  String get initials {
    if (name.trim().isEmpty) return '?';
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }
}

class Conversation {
  Conversation({
    required this.id,
    required this.customer,
    required this.preview,
    required this.time,
    this.unread = 0,
    this.pinned = false,
    this.orderRef,
    this.orderProductId,
    this.previewIsMine = false,
    this.favourite = false,
    this.isGroup = false,
    this.memberCount = 0,
    this.photoPath,
    List<String>? memberIds,
  }) : memberIds = memberIds ?? [];

  final String id;
  final Customer customer; // for a group: the group's name/avatar
  String preview;
  String time;
  int unread;
  bool pinned;
  String? orderRef;
  String? orderProductId; // product the open order is for
  bool previewIsMine;
  bool favourite;
  final bool isGroup;
  final int memberCount;
  String? photoPath; // group photo
  final List<String> memberIds; // group members (customer ids)
}

/// A business-defined label for organising chats (PostgreSQL `chat_labels`
/// + `chat_label_members`). Only reachable from the Inbox "+" filter.
class ChatLabel {
  ChatLabel({required this.id, required this.name, required this.color, List<String>? conversationIds}) : conversationIds = conversationIds ?? [];
  final String id;
  String name;
  Color color;
  List<String> conversationIds;

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'color': color.toARGB32(), 'conversation_ids': conversationIds};
}

/// Colours a business can pick for a label.
const labelPalette = <Color>[
  Color(0xFF0B6E69), // IndooChat teal
  Color(0xFF2E7D32), // green
  Color(0xFFE65100), // orange
  Color(0xFFC62828), // red
  Color(0xFF6A1B9A), // purple
  Color(0xFF1565C0), // blue
  Color(0xFFAD1457), // pink
  Color(0xFF8A6D00), // mustard
];

enum MessageStatus { sending, sent, delivered, read }

enum MessageKind { text, product, system, image, video, voice, document }

class Message {
  Message({
    required this.id,
    required this.conversationId,
    required this.fromMe,
    required this.time,
    this.text = '',
    this.language,
    this.kind = MessageKind.text,
    this.productId,
    this.status = MessageStatus.read,
    this.starred = false,
    this.mediaPath,
    this.durationSec = 0,
    this.myReaction,
    this.customerReaction,
    this.replyToName,
    this.replyToText,
    this.forwarded = false,
    this.deleted = false,
  });

  final String id;
  final String conversationId;
  final bool fromMe;
  final String time;
  String text; // as it was written; translations are kept in AppState
  String? language; // the language it was written in, when the sender's app or the user said so
  MessageKind kind;
  String? productId;
  MessageStatus status;
  bool starred;
  String? mediaPath; // image / video / voice file
  int durationSec; // voice & video length
  String? myReaction; // business's emoji reaction (null = none)
  String? customerReaction; // the customer's reaction
  String? replyToName; // quoted message author when this is a reply
  String? replyToText;
  bool forwarded;
  bool deleted; // "deleted for everyone" placeholder

  Map<String, dynamic> toJson() => {
    'message_id': id,
    'conversation_id': conversationId,
    'from_me': fromMe,
    'text': text,
    'language': language,
    'kind': kind.name,
    'product_id': productId,
    'media_url': mediaPath,
    'duration_sec': durationSec,
    'status': status.name,
    'my_reaction': myReaction,
    'customer_reaction': customerReaction,
    'reply_to_name': replyToName,
    'reply_to_text': replyToText,
    'forwarded': forwarded,
    'deleted': deleted,
  };
}

class StarredItem {
  StarredItem({required this.customerName, required this.when, required this.text, this.conversationId});
  final String customerName;
  final String when;
  final String text;
  final String? conversationId;
}

/// A business status update (Updates tab). Media goes to R2, row to PostgreSQL.
class StatusPost {
  StatusPost({
    required this.id,
    required this.caption,
    required this.postedAt,
    this.imagePath,
    this.videoPath,
    this.background,
    this.icon,
    this.audience = const StatusAudience(),
    this.views = 0,
  });
  final String id;
  final String caption;
  final DateTime postedAt;
  final String? imagePath;
  final String? videoPath;

  /// Set for a text status: the colour behind [caption].
  final Color? background;
  final IconData? icon;

  /// Who may see it, fixed when it was posted.
  final StatusAudience audience;
  int views;

  static const lifetime = Duration(hours: 24);

  bool isOver(DateTime now) => !postedAt.add(lifetime).isAfter(now);

  /// "Today · 4:35 PM"
  String get time => formatPosted(postedAt);

  Map<String, dynamic> toJson() => {
    'id': id,
    'caption': caption,
    'posted_at': postedAt.toIso8601String(),
    'background': background?.toARGB32(),
    ...audience.toJson(),
  };
}

/// "Today · 4:35 PM", "Yesterday · 4:35 PM" or "Sat, 20 Dec · 4:35 PM"
String formatPosted(DateTime d) {
  final yesterday = DateTime.now().subtract(const Duration(days: 1));
  return '${isSameDay(d, yesterday) ? tr('Yesterday') : formatEventDay(d)} · ${formatClock(d)}';
}

/// Same three choices as the IndooChat status service.
enum StatusPrivacy { contacts, except, selected }

/// Who sees a status: every contact, everyone but [customerIds], or only [customerIds].
class StatusAudience {
  const StatusAudience({this.privacy = StatusPrivacy.contacts, this.customerIds = const {}});
  final StatusPrivacy privacy;
  final Set<String> customerIds;

  Map<String, dynamic> toJson() => {
    'privacy': privacy.name.toUpperCase(),
    if (privacy == StatusPrivacy.except) 'except_viewer_ids': [...customerIds],
    if (privacy == StatusPrivacy.selected) 'selected_viewer_ids': [...customerIds],
  };
}

/// Updates → + → Status privacy and Status archive settings.
class StatusSettings {
  const StatusSettings({this.audience = const StatusAudience(), this.archive = true});
  final StatusAudience audience;

  /// Keep statuses in the archive when their 24 hours are over.
  final bool archive;

  Map<String, dynamic> toJson() => {...audience.toJson(), 'archive': archive};
}

/// A channel the business posts updates to; customers follow it and only read.
class Channel {
  Channel({required this.id, required this.name, this.description = '', this.photoPath, this.followers = 0, List<ChannelPost>? posts}) : posts = posts ?? [];
  final String id;
  String name;
  String description;
  String? photoPath;
  int followers;

  /// Newest first.
  final List<ChannelPost> posts;

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'description': description, 'followers': followers};
}

class ChannelPost {
  ChannelPost({required this.id, required this.text, required this.postedAt, this.imagePath});
  final String id;
  final String text;
  final DateTime postedAt;
  final String? imagePath;
  String get time => formatPosted(postedAt);

  Map<String, dynamic> toJson() => {'id': id, 'text': text, 'posted_at': postedAt.toIso8601String()};
}

/// 75 → "1:15"
String formatDuration(int sec) => '${sec ~/ 60}:${(sec % 60).toString().padLeft(2, '0')}';
