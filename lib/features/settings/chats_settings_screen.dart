import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../state/appearance.dart';

/// Settings → Chats: theme (system / light / dark), chat colour, wallpaper, font size.
class ChatsSettingsScreen extends StatelessWidget {
  const ChatsSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final a = context.watch<Appearance>();
    return Scaffold(
      appBar: const TopBar(title: 'Chats'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          const ChatPreview(),
          const SizedBox(height: 18),
          SmallCaps('Display'),
          const SizedBox(height: 8),
          SectionCard(
            child: Column(
              children: [
                NavRow(
                  icon: a.isDark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
                  iconBg: AppColors.primaryTint,
                  iconColor: AppColors.primary,
                  title: 'Theme',
                  subtitle: Appearance.themeLabels[a.theme],
                  onTap: () => _pickTheme(context),
                ),
                NavRow(
                  icon: Icons.palette_outlined,
                  iconBg: a.bubbleColor.withValues(alpha: 0.15),
                  iconColor: AppColors.bubbleOut,
                  title: 'Chat colour',
                  subtitle: '${a.bubbleName} · your sent messages',
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ChatColourScreen())),
                ),
                NavRow(
                  icon: Icons.wallpaper_rounded,
                  title: 'Wallpaper',
                  subtitle: a.wallpaperLabel,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WallpaperScreen())),
                ),
                NavRow(
                  icon: Icons.format_size_rounded,
                  title: 'Font size',
                  subtitle: '${Appearance.fontLabels[a.fontSize]} · messages in chats',
                  showDivider: false,
                  onTap: () => _pickFontSize(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Center(
            child: TextButton.icon(
              onPressed: () {
                a.resetChatLook();
                showToast(context, 'Chat colour, wallpaper and font size reset', icon: Icons.restart_alt_rounded);
              },
              icon: Icon(Icons.restart_alt_rounded, color: AppColors.ink2),
              label: Text('Reset chat look', style: AppText.labelMd.copyWith(color: AppColors.ink2)),
            ),
          ),
          const SizedBox(height: 4),
          Text('Theme and chat look are saved on this phone only.', textAlign: TextAlign.center, style: AppText.labelXs),
        ],
      ),
    );
  }

  static void _pickTheme(BuildContext context) {
    final a = context.read<Appearance>();
    _choiceSheet(
      context,
      title: 'Theme',
      options: [
        for (final t in Appearance.themes)
          (
            t,
            Appearance.themeLabels[t]!,
            switch (t) {
              'light' => Icons.light_mode_outlined,
              'dark' => Icons.dark_mode_outlined,
              _ => Icons.brightness_auto_outlined,
            },
            t == 'system' ? 'Follows your phone’s light / dark setting' : null,
          ),
      ],
      selected: a.theme,
      onPick: a.setTheme,
    );
  }

  static void _pickFontSize(BuildContext context) {
    final a = context.read<Appearance>();
    _choiceSheet(
      context,
      title: 'Font size',
      options: [for (final f in Appearance.fontSizes) (f, Appearance.fontLabels[f]!, Icons.text_fields_rounded, null)],
      selected: a.fontSize,
      onPick: a.setFontSize,
    );
  }

  static void _choiceSheet(
    BuildContext context, {
    required String title,
    required List<(String, String, IconData, String?)> options,
    required String selected,
    required void Function(String) onPick,
  }) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(title, style: AppText.titleLg),
            ),
            for (final o in options)
              ListTile(
                leading: Icon(o.$3, color: o.$1 == selected ? AppColors.primary : AppColors.ink2),
                title: Text(o.$2, style: AppText.bodyLg.copyWith(fontWeight: o.$1 == selected ? FontWeight.w700 : FontWeight.w500)),
                subtitle: o.$4 == null ? null : Text(o.$4!, style: AppText.labelXs),
                trailing: o.$1 == selected ? Icon(Icons.check_circle_rounded, color: AppColors.primary) : null,
                onTap: () {
                  Navigator.pop(ctx);
                  onPick(o.$1);
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

/// Small chat mock-up that shows the current theme, chat colour, wallpaper and font size.
class ChatPreview extends StatelessWidget {
  const ChatPreview({super.key, this.minHeight = 190});

  /// The preview grows past this when a large font size needs more room.
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final a = context.watch<Appearance>();
    Widget bubble(String text, String time, bool mine) => Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.fromLTRB(12, 8, 10, 6),
        constraints: const BoxConstraints(maxWidth: 230),
        decoration: BoxDecoration(
          color: mine ? AppColors.bubbleOut : AppColors.bubbleIn,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(mine ? 16 : 5),
            bottomRight: Radius.circular(mine ? 5 : 16),
          ),
          border: mine ? null : Border.all(color: AppColors.bubbleBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              text,
              style: AppText.bodyLg.copyWith(color: mine ? Colors.white : AppColors.ink, fontSize: 15.5 * a.fontScale, height: 1.3),
            ),
            const SizedBox(height: 2),
            Text(time, style: AppText.labelXs.copyWith(color: mine ? Colors.white70 : AppColors.ink3, fontSize: 10.5)),
          ],
        ),
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: ChatWallpaper(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: minHeight),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 16, 14, 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [bubble('Hello! Is this available in blue?', '10:41 AM', false), bubble('Yes, in stock. Shall I share the catalog?', '10:42 AM', true)],
            ),
          ),
        ),
      ),
    );
  }
}

/// Chat background: the chosen colour, or the chosen photo (dimmed so messages stay readable).
class ChatWallpaper extends StatelessWidget {
  const ChatWallpaper({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final a = context.watch<Appearance>();
    final path = a.wallpaper == 'image' ? a.wallpaperImage : null;
    final dim = (a.wallpaperDim + (AppColors.dark ? 0.25 : 0)).clamp(0.0, 0.85);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: a.wallpaperColor,
        image: path == null
            ? null
            : DecorationImage(
                image: FileImage(File(path)),
                fit: BoxFit.cover,
                colorFilter: ColorFilter.mode(Colors.black.withValues(alpha: dim), BlendMode.darken),
              ),
      ),
      child: child,
    );
  }
}

/// Settings → Chats → Chat colour.
class ChatColourScreen extends StatelessWidget {
  const ChatColourScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final a = context.watch<Appearance>();
    return Scaffold(
      appBar: const TopBar(title: 'Chat colour'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          const ChatPreview(),
          const SizedBox(height: 18),
          SmallCaps('Colour of your sent messages'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 14,
            runSpacing: 16,
            children: [
              for (var i = 0; i < Appearance.bubbleColors.length; i++)
                _Swatch(
                  color: i == 0 && AppColors.dark ? AppColors.primary : Appearance.bubbleColors[i].$2,
                  label: Appearance.bubbleColors[i].$1,
                  selected: a.bubble == i,
                  onTap: () => a.setBubble(i),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({required this.color, required this.label, required this.selected, required this.onTap});
  final Color color;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: '$label colour',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 68,
          child: Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 56,
                height: 56,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: selected ? color : Colors.transparent, width: 2.5),
                ),
                child: Container(
                  decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                  child: selected ? const Icon(Icons.check_rounded, color: Colors.white) : null,
                ),
              ),
              const SizedBox(height: 4),
              Text(label, style: AppText.labelXs.copyWith(color: selected ? AppColors.ink : AppColors.ink2)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Settings → Chats → Wallpaper.
class WallpaperScreen extends StatelessWidget {
  const WallpaperScreen({super.key});

  Future<void> _fromGallery(BuildContext context) async {
    final a = context.read<Appearance>();
    try {
      final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 85);
      if (x == null) return;
      await a.setWallpaperImage(x.path);
      if (context.mounted) showToast(context, 'Wallpaper set', icon: Icons.wallpaper_rounded);
    } catch (_) {
      if (context.mounted) showToast(context, 'Could not open photos', icon: Icons.error_outline_rounded);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = context.watch<Appearance>();
    Widget tile({required String id, required String label, required Widget swatch, VoidCallback? onTap}) {
      final selected = a.wallpaper == id;
      return Semantics(
        button: true,
        selected: selected,
        label: '$label wallpaper',
        excludeSemantics: true,
        child: GestureDetector(
          onTap: onTap ?? () => a.setWallpaper(id),
          child: Column(
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: selected ? AppColors.primary : AppColors.border, width: selected ? 2.5 : 1),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      swatch,
                      if (selected)
                        Align(
                          alignment: Alignment.topRight,
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Icon(Icons.check_circle_rounded, color: AppColors.primary, size: 22),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(label, style: AppText.labelXs.copyWith(color: selected ? AppColors.ink : AppColors.ink2)),
            ],
          ),
        ),
      );
    }

    final hasPhoto = a.wallpaper == 'image' && a.wallpaperImage != null;
    return Scaffold(
      appBar: const TopBar(title: 'Wallpaper'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          const ChatPreview(minHeight: 170),
          const SizedBox(height: 18),
          SectionCard(
            child: NavRow(
              icon: Icons.photo_library_outlined,
              iconBg: AppColors.primaryTint,
              iconColor: AppColors.primary,
              title: hasPhoto ? 'Change photo' : 'Choose a photo',
              subtitle: 'Use a picture from your gallery',
              showDivider: false,
              onTap: () => _fromGallery(context),
            ),
          ),
          if (hasPhoto) ...[
            const SizedBox(height: 12),
            SectionCard(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Photo dimming', style: AppText.bodyMd.copyWith(fontWeight: FontWeight.w600)),
                  Slider(value: a.wallpaperDim, min: 0, max: 0.6, divisions: 6, onChanged: a.setWallpaperDim),
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),
          SmallCaps('Colours'),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 14,
            crossAxisSpacing: 12,
            childAspectRatio: 0.72,
            children: [
              tile(
                id: 'default',
                label: 'Default',
                swatch: ColoredBox(color: AppColors.chatCanvas),
              ),
              tile(
                id: 'none',
                label: 'No wallpaper',
                swatch: ColoredBox(color: AppColors.surface),
              ),
              for (var i = 0; i < Appearance.wallpaperColors.length; i++)
                tile(
                  id: 'color:$i',
                  label: Appearance.wallpaperColors[i].$1,
                  swatch: ColoredBox(color: AppColors.dark ? Appearance.wallpaperColors[i].$3 : Appearance.wallpaperColors[i].$2),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
