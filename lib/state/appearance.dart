import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../core/theme/app_colors.dart';

/// A theme collection: one accent with a coordinated day and night version.
class ThemeCollection {
  const ThemeCollection(this.name, this.ink, this.glow, this.canvas);
  final String name;

  /// Accent in light mode (buttons, sent bubbles, links).
  final Color ink;

  /// Accent in dark mode.
  final Color glow;

  /// Chat background in light mode.
  final Color canvas;

  Color canvasFor(bool dark) => dark ? Color.lerp(ink, AppColors.night, .93)! : canvas;
  Color bubbleFor(bool dark) => !dark
      ? ink
      : ink == AppColors.emeraldTeal
      ? AppColors.mutedTeal
      : Color.lerp(ink, Colors.black, .22)!;
  Color accentFor(bool dark) => dark ? glow : ink;
}

/// A chat wallpaper. [id] is one of:
/// `default` (theme canvas with soft dots), `none` (plain), `solid:AARRGGBB`,
/// `gradient:Name`, `pattern:dots|grid|waves:light|dark` or `image` (see [ChatLook.image]).
class WallpaperPreset {
  const WallpaperPreset(this.name, this.id);
  final String name;
  final String id;
}

/// How one chat looks: wallpaper, dimming and sent-bubble colour.
/// The app-wide look lives in [Appearance.global]; a chat can have its own (Chat theme in the chat menu).
class ChatLook {
  const ChatLook({this.wallpaper = 'default', this.image, this.dim = 0, this.bubble, this.collection});

  final String wallpaper;
  final String? image;

  /// Black overlay over the wallpaper, 0 to 0.8.
  final double dim;

  /// Sent-bubble colour; null = the theme's colour.
  final Color? bubble;

  /// One chat's own theme collection (index into [Appearance.collections]); null = the app's.
  final int? collection;

  ChatLook copyWith({String? wallpaper, String? image, bool clearImage = false, double? dim, Color? bubble, bool clearBubble = false, int? collection}) =>
      ChatLook(
        wallpaper: wallpaper ?? this.wallpaper,
        image: clearImage ? null : (image ?? this.image),
        dim: dim ?? this.dim,
        bubble: clearBubble ? null : (bubble ?? this.bubble),
        collection: collection ?? this.collection,
      );

  Map<String, dynamic> toJson() => {'wallpaper': wallpaper, 'image': image, 'dim': dim, 'bubble': bubble?.toARGB32(), 'collection': collection};

  static ChatLook fromJson(Map<String, dynamic> j) {
    var wallpaper = j['wallpaper'] as String? ?? 'default';
    final image = j['image'] as String?;
    if (!Appearance._knownWallpaper(wallpaper) || (wallpaper == 'image' && (image == null || !File(image).existsSync()))) {
      wallpaper = 'default';
    }
    final b = (j['bubble'] as num?)?.toInt();
    return ChatLook(
      wallpaper: wallpaper,
      image: wallpaper == 'image' ? image : null,
      dim: ((j['dim'] as num?)?.toDouble() ?? 0).clamp(0.0, 0.8),
      bubble: b == null ? null : Color(b),
      collection: switch ((j['collection'] as num?)?.toInt()) {
        final c? when c >= 0 && c < Appearance.collections.length => c,
        _ => null,
      },
    );
  }
}

/// Settings → Chats: theme mode, theme collection, wallpaper, dimming, bubble style and font size,
/// for the whole app and (wallpaper, dimming, bubble) per chat.
///
/// These are device settings: saved in appearance.json in the app's documents folder,
/// never sent to the backend.
class Appearance extends ChangeNotifier {
  Appearance._();

  static final Appearance instance = Appearance._();

  // ─── theme mode ───
  static const themes = ['system', 'light', 'dark', 'schedule'];
  static const themeLabels = {'system': 'Follow system', 'light': 'Vibrant light', 'dark': 'Onyx dark', 'schedule': 'Smart schedule'};
  static const themeHints = {
    'system': 'Matches your phone’s light / dark setting',
    'light': 'Always light',
    'dark': 'Always dark',
    'schedule': 'Dark from 8 PM to 7 AM, light the rest of the day',
  };

  // ─── theme collections ───
  static const collections = <ThemeCollection>[
    ThemeCollection('IndooChat Teal', AppColors.emeraldTeal, AppColors.emeraldTealNight, AppColors.offWhite),
    ThemeCollection('Emerald', Color(0xFF087354), Color(0xFF65DBB3), Color(0xFFEDF7F2)),
    ThemeCollection('Violet', Color(0xFF6D38C5), Color(0xFFC6A3FF), Color(0xFFF4EFFB)),
    ThemeCollection('Rose', Color(0xFFB62E61), Color(0xFFFFA1C2), Color(0xFFFCF0F5)),
    ThemeCollection('Lagoon', Color(0xFF08747D), Color(0xFF70DCE3), Color(0xFFEDF8F8)),
    ThemeCollection('Amber', Color(0xFF93530B), Color(0xFFF0C078), Color(0xFFFBF5E9)),
    ThemeCollection('Indigo', Color(0xFF414BC0), Color(0xFFAAB2FF), Color(0xFFF0F1FA)),
    ThemeCollection('Terracotta', Color(0xFFA6422C), Color(0xFFFFAD99), Color(0xFFFBF0EB)),
    ThemeCollection('Forest', Color(0xFF426B35), Color(0xFFA6D697), Color(0xFFF1F6EC)),
    ThemeCollection('Graphite', Color(0xFF46566D), Color(0xFFB0C4DF), Color(0xFFF0F3F7)),
    ThemeCollection('Cocoa', Color(0xFF79513D), Color(0xFFE3BDA5), Color(0xFFF8F1EB)),
    ThemeCollection('Ocean', Color(0xFF146AAB), Color(0xFF8ACBFF), Color(0xFFEDF5FC)),
    ThemeCollection('Signature Blue', Color(0xFF245EDB), Color(0xFF4F82EC), Color(0xFFEFF3F8)),
  ];

  // ─── wallpapers ───
  static const solids = <String, int>{
    'Pearl': 0xFFF3F5F8,
    'Linen': 0xFFF4EDE3,
    'Sage': 0xFFE9F0E5,
    'Blush': 0xFFF8E9EE,
    'Lavender': 0xFFF0EBF8,
    'Ice': 0xFFE8F3FA,
    'Sand': 0xFFF0E5D3,
    'Mint': 0xFFE4F4EE,
    'Midnight': 0xFF101B2D,
    'Charcoal': 0xFF171B22,
    'Deep Forest': 0xFF112820,
    'Aubergine': 0xFF291B32,
  };
  static const gradients = <String, List<int>>{
    'Morning Sky': [0xFFE3F0FF, 0xFFF7E8F2],
    'Peach Sunrise': [0xFFFFE5D0, 0xFFF6C9D6],
    'Sea Glass': [0xFFD9F1EC, 0xFFE6EDF9],
    'Lavender Mist': [0xFFE9E2FC, 0xFFF7ECF3],
    'Golden Hour': [0xFFFFE8B5, 0xFFF6D2BE],
    'Mountain Air': [0xFFE5EDE4, 0xFFD8E7ED],
    'Rose Dusk': [0xFF693452, 0xFF24243E],
    'Ocean Glow': [0xFF164D70, 0xFF0C243A],
    'Northern Lights': [0xFF123E43, 0xFF29345F, 0xFF462B5B],
    'Blue Hour': [0xFF243F69, 0xFF141B32],
    'Ember': [0xFF633A2B, 0xFF251E2A],
    'Moonlight': [0xFF333D57, 0xFF131C2D],
  };
  static final wallpapers = <WallpaperPreset>[
    const WallpaperPreset('Default', 'default'),
    const WallpaperPreset('Minimal', 'none'),
    for (final e in solids.entries) WallpaperPreset(e.key, 'solid:${e.value.toRadixString(16).toUpperCase()}'),
    for (final name in gradients.keys) WallpaperPreset(name, 'gradient:$name'),
    for (final pattern in ['dots', 'grid', 'waves'])
      for (final night in [false, true])
        WallpaperPreset('${night ? 'Night' : 'Soft'} ${pattern[0].toUpperCase()}${pattern.substring(1)}', 'pattern:$pattern:${night ? 'dark' : 'light'}'),
  ];

  static bool _knownWallpaper(String id) => id == 'image' || wallpapers.any((w) => w.id == id);

  // ─── bubble style ───
  /// Sent-bubble colours; the first tile ("Theme") uses the theme collection's colour.
  static const bubbleColors = <(String, Color)>[
    ('Blue', Color(0xFF2563EB)),
    ('Emerald', Color(0xFF059669)),
    ('Amber', Color(0xFFD97706)),
    ('Violet', Color(0xFF7C3AED)),
    ('Rose', Color(0xFFE11D48)),
    ('Teal', Color(0xFF00897B)),
    ('Indigo', Color(0xFF3F51B5)),
    ('Pink', Color(0xFFD6336C)),
    ('Slate', Color(0xFF455A64)),
  ];

  // ─── font size ───
  static const fontSizes = ['small', 'medium', 'large'];
  static const fontLabels = {'small': 'Small', 'medium': 'Medium', 'large': 'Large'};
  static const _fontScale = {'small': 0.9, 'medium': 1.0, 'large': 1.15};

  // ─── state ───
  String theme = 'system';
  int collection = 0;
  String fontSize = 'medium';
  ChatLook global = const ChatLook();
  final Map<String, ChatLook> _perChat = {};

  Brightness _platform = Brightness.light;
  Timer? _clock;

  static bool get _nightHours {
    final h = DateTime.now().hour;
    return h >= 20 || h < 7;
  }

  bool get isDark => switch (theme) {
    'dark' => true,
    'light' => false,
    'schedule' => _nightHours,
    _ => _platform == Brightness.dark,
  };

  ThemeCollection get currentCollection => collections[collection.clamp(0, collections.length - 1)];
  double get fontScale => _fontScale[fontSize] ?? 1.0;

  bool hasOwnLook(String conversationId) => _perChat.containsKey(conversationId);

  /// The look of a chat: its own if set, otherwise the app-wide one.
  ChatLook lookFor(String? conversationId) => (conversationId == null ? null : _perChat[conversationId]) ?? global;

  /// Colour of your sent bubbles in a chat.
  Color bubbleFor(String? conversationId) => bubbleOf(lookFor(conversationId));

  /// Accent of a chat's buttons and links: its own collection, or the app's.
  AccentColors accentFor(String? conversationId) {
    final c = collectionOf(lookFor(conversationId));
    return AccentColors(c.ink, c.glow);
  }

  /// The collection a look uses: its own, or the app's.
  ThemeCollection collectionOf(ChatLook look) => look.collection == null ? currentCollection : collections[look.collection!];

  /// Sent-bubble colour of a look: its bubble style, its own collection, or the app theme.
  static Color bubbleOf(ChatLook look) =>
      look.bubble ?? (look.collection == null ? AppColors.bubbleOut : collections[look.collection!].bubbleFor(AppColors.dark));

  /// Plain chat background of a look (Default / Minimal wallpaper).
  static Color canvasOf(ChatLook look) => look.collection == null ? AppColors.chatCanvas : collections[look.collection!].canvasFor(AppColors.dark);

  static String wallpaperName(ChatLook look) {
    if (look.wallpaper == 'image') return 'Photo';
    return wallpapers.firstWhere((w) => w.id == look.wallpaper, orElse: () => wallpapers.first).name;
  }

  static String bubbleName(ChatLook look) {
    if (look.bubble == null) return 'Theme colour';
    return bubbleColors.firstWhere((b) => b.$2 == look.bubble, orElse: () => ('Custom', look.bubble!)).$1;
  }

  /// Applies the palette to [AppColors]. Returns true when light/dark flipped.
  bool apply() {
    final dark = isDark;
    final changed = AppColors.dark != dark;
    final c = currentCollection;
    AppColors.dark = dark;
    AppColors.accentInk = c.ink;
    AppColors.accentGlow = c.glow;
    AppColors.accentCanvas = c.canvas;
    return changed;
  }

  void setPlatformBrightness(Brightness b) {
    if (_platform == b) return;
    _platform = b;
    if (theme == 'system') notifyListeners();
  }

  /// Smart schedule: called every minute and when the app comes back; flips the theme at 8 PM / 7 AM.
  void tick() {
    if (theme == 'schedule' && AppColors.dark != isDark) notifyListeners();
  }

  void setTheme(String v) => _set(() => theme = v);
  void setCollection(int v) => _set(() => collection = v);
  void setFontSize(String v) => _set(() => fontSize = v);

  /// Changes the app-wide look, or one chat's look when [conversationId] is given.
  void setLook(String? conversationId, ChatLook look) => _set(() {
    if (conversationId == null) {
      global = look;
    } else {
      _perChat[conversationId] = look;
    }
  });

  /// Removes a chat's own look so it follows the app-wide one again.
  void useAppDefault(String conversationId) => _set(() => _perChat.remove(conversationId));

  void resetChatLook() => _set(() {
    global = const ChatLook();
    fontSize = 'medium';
  });

  /// Copies a picked photo into the app's own folder (the picker's file can be cleared by the OS).
  static Future<String> keepPhoto(String pickedPath) async {
    try {
      final dir = Directory('${(await getApplicationDocumentsDirectory()).path}/wallpapers');
      await dir.create(recursive: true);
      final dot = pickedPath.lastIndexOf('.');
      final ext = dot > pickedPath.lastIndexOf('/') ? pickedPath.substring(dot) : '.jpg';
      final dest = await File(pickedPath).copy('${dir.path}/${DateTime.now().millisecondsSinceEpoch}$ext');
      return dest.path;
    } catch (_) {
      return pickedPath;
    }
  }

  void _set(VoidCallback f) {
    f();
    notifyListeners();
    _save();
  }

  // ─── storage ───
  static Future<File> _file() async => File('${(await getApplicationDocumentsDirectory()).path}/appearance.json');

  Future<void> load(Brightness platform) async {
    _platform = platform;
    try {
      final f = await _file();
      if (await f.exists()) {
        final j = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
        theme = themes.contains(j['theme']) ? j['theme'] as String : 'system';
        collection = ((j['collection'] as num?)?.toInt() ?? 0).clamp(0, collections.length - 1);
        fontSize = fontSizes.contains(j['fontSize']) ? j['fontSize'] as String : 'medium';
        if (j['global'] is Map<String, dynamic>) global = ChatLook.fromJson(j['global'] as Map<String, dynamic>);
        final per = j['chats'];
        if (per is Map<String, dynamic>) {
          for (final e in per.entries) {
            if (e.value is Map<String, dynamic>) _perChat[e.key] = ChatLook.fromJson(e.value as Map<String, dynamic>);
          }
        }
      }
    } catch (_) {
      // unreadable file: keep defaults
    }
    apply();
    _clock ??= Timer.periodic(const Duration(minutes: 1), (_) => tick());
  }

  Future<void> _save() async {
    try {
      final f = await _file();
      await f.writeAsString(
        jsonEncode({
          'theme': theme,
          'collection': collection,
          'fontSize': fontSize,
          'global': global.toJson(),
          'chats': {for (final e in _perChat.entries) e.key: e.value.toJson()},
        }),
      );
    } catch (_) {
      // not critical: the choice still applies for this session
    }
  }
}
