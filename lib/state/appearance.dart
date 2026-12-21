import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../core/theme/app_colors.dart';

/// Settings → Chats: theme, chat colour, wallpaper and font size.
///
/// These are device settings: they are saved in a small file on the phone
/// (appearance.json in the app's documents folder) and never sent to the backend.
class Appearance extends ChangeNotifier {
  Appearance._();

  static final Appearance instance = Appearance._();

  // ─── choices ───
  static const themes = ['system', 'light', 'dark'];
  static const themeLabels = {'system': 'System default', 'light': 'Light', 'dark': 'Dark'};

  /// Colours for your own (sent) chat bubbles.
  static const bubbleColors = <(String, Color)>[
    ('Blue', Color(0xFF245EDB)),
    ('Teal', Color(0xFF00897B)),
    ('Green', Color(0xFF2E9E5B)),
    ('Indigo', Color(0xFF3F51B5)),
    ('Purple', Color(0xFF7B3FC4)),
    ('Pink', Color(0xFFD6336C)),
    ('Orange', Color(0xFFE8590C)),
    ('Slate', Color(0xFF455A64)),
  ];

  /// Solid chat wallpapers: name, light colour, dark colour.
  static const wallpaperColors = <(String, Color, Color)>[
    ('Sky', Color(0xFFDCEBFA), Color(0xFF0E1E30)),
    ('Mint', Color(0xFFDDF3E8), Color(0xFF0F241B)),
    ('Sand', Color(0xFFF5ECDD), Color(0xFF241D12)),
    ('Blush', Color(0xFFF8E1E7), Color(0xFF261A1E)),
    ('Lavender', Color(0xFFE9E3F7), Color(0xFF1C1630)),
    ('Stone', Color(0xFFE5E8EC), Color(0xFF16191E)),
    ('Peach', Color(0xFFFCE6D6), Color(0xFF2B1B10)),
    ('Ocean', Color(0xFFD5EEF2), Color(0xFF0C2328)),
  ];

  static const fontSizes = ['small', 'medium', 'large'];
  static const fontLabels = {'small': 'Small', 'medium': 'Medium', 'large': 'Large'};
  static const _fontScale = {'small': 0.9, 'medium': 1.0, 'large': 1.15};

  // ─── state ───
  String theme = 'system';
  int bubble = 0;

  /// 'default' (design canvas), 'none' (plain), 'color:N' (N = index in [wallpaperColors]) or 'image' (see [wallpaperImage]).
  String wallpaper = 'default';
  String? wallpaperImage;

  /// Dims a photo wallpaper so messages stay readable (0 = none, 0.6 = strong).
  double wallpaperDim = 0.2;
  String fontSize = 'medium';

  Brightness _platform = Brightness.light;

  bool get isDark => theme == 'dark' || (theme == 'system' && _platform == Brightness.dark);
  double get fontScale => _fontScale[fontSize] ?? 1.0;
  Color get bubbleColor => bubbleColors[bubble.clamp(0, bubbleColors.length - 1)].$2;
  String get bubbleName => bubbleColors[bubble.clamp(0, bubbleColors.length - 1)].$1;

  /// Background colour of the chat screen (a photo wallpaper is drawn on top of it).
  Color get wallpaperColor {
    if (wallpaper == 'none') return AppColors.surface;
    if (wallpaper.startsWith('color:')) {
      final i = int.tryParse(wallpaper.substring(6)) ?? 0;
      final w = wallpaperColors[i.clamp(0, wallpaperColors.length - 1)];
      return AppColors.dark ? w.$3 : w.$2;
    }
    return AppColors.chatCanvas;
  }

  String get wallpaperLabel {
    if (wallpaper == 'none') return 'No wallpaper';
    if (wallpaper == 'image') return 'Photo';
    if (wallpaper.startsWith('color:')) {
      final i = int.tryParse(wallpaper.substring(6)) ?? 0;
      return wallpaperColors[i.clamp(0, wallpaperColors.length - 1)].$1;
    }
    return 'Default';
  }

  /// Applies the active palette to [AppColors]. Returns true when light/dark flipped.
  bool apply() {
    final changed = AppColors.dark != isDark;
    AppColors.dark = isDark;
    AppColors.bubbleOutColor = bubbleColor;
    return changed;
  }

  void setPlatformBrightness(Brightness b) {
    if (_platform == b) return;
    _platform = b;
    if (theme == 'system') notifyListeners();
  }

  void setTheme(String v) => _set(() => theme = v);
  void setBubble(int v) => _set(() => bubble = v);
  void setFontSize(String v) => _set(() => fontSize = v);
  void setWallpaperDim(double v) => _set(() => wallpaperDim = v);

  void setWallpaper(String v) => _set(() {
    wallpaper = v;
    if (v != 'image') wallpaperImage = null;
  });

  /// Copies the picked photo into the app's own folder so it stays after the gallery file moves.
  Future<void> setWallpaperImage(String pickedPath) async {
    var path = pickedPath;
    try {
      final dir = await getApplicationDocumentsDirectory();
      final ext = pickedPath.contains('.') ? pickedPath.substring(pickedPath.lastIndexOf('.')) : '.jpg';
      final dest = File('${dir.path}/chat_wallpaper_${DateTime.now().millisecondsSinceEpoch}$ext');
      await File(pickedPath).copy(dest.path);
      final old = wallpaperImage;
      if (old != null && old != dest.path && old.contains('chat_wallpaper_')) {
        File(old).delete().ignore();
      }
      path = dest.path;
    } catch (_) {
      // keep the picked path if the copy fails
    }
    _set(() {
      wallpaper = 'image';
      wallpaperImage = path;
    });
  }

  void resetChatLook() => _set(() {
    bubble = 0;
    wallpaper = 'default';
    wallpaperImage = null;
    wallpaperDim = 0.2;
    fontSize = 'medium';
  });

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
        bubble = (j['bubble'] as num?)?.toInt() ?? 0;
        wallpaper = j['wallpaper'] as String? ?? 'default';
        wallpaperImage = j['wallpaperImage'] as String?;
        wallpaperDim = (j['wallpaperDim'] as num?)?.toDouble() ?? 0.2;
        fontSize = fontSizes.contains(j['fontSize']) ? j['fontSize'] as String : 'medium';
        if (wallpaper == 'image' && (wallpaperImage == null || !File(wallpaperImage!).existsSync())) {
          wallpaper = 'default';
          wallpaperImage = null;
        }
      }
    } catch (_) {
      // unreadable file: keep defaults
    }
    apply();
  }

  Future<void> _save() async {
    try {
      final f = await _file();
      await f.writeAsString(
        jsonEncode({
          'theme': theme,
          'bubble': bubble,
          'wallpaper': wallpaper,
          'wallpaperImage': wallpaperImage,
          'wallpaperDim': wallpaperDim,
          'fontSize': fontSize,
        }),
      );
    } catch (_) {
      // not critical: the choice still applies for this session
    }
  }
}
