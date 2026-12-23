import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show PointMode;

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_language.dart';
import '../../core/layout/adaptive.dart';
import '../../core/media/local_photo.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../state/appearance.dart';

/// Settings → Chats (whole app) or ⋯ → Chat theme inside a chat ([conversationId] set).
///
/// Whole app: visual theme, theme collection, wallpaper, dimming, bubble style, font size.
/// One chat: its own wallpaper, dimming and bubble style, or back to the app default.
class ChatsSettingsScreen extends StatefulWidget {
  const ChatsSettingsScreen({super.key, this.conversationId, this.chatName});
  final String? conversationId;
  final String? chatName;

  @override
  State<ChatsSettingsScreen> createState() => _ChatsSettingsScreenState();
}

class _ChatsSettingsScreenState extends State<ChatsSettingsScreen> {
  /// Slider position while dragging; saved once on release.
  double? _dimDraft;

  String? get _id => widget.conversationId;

  Future<void> _pickPhoto(Appearance a, ChatLook look) async {
    try {
      final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1800, imageQuality: 88);
      if (x == null) return;
      final path = await Appearance.keepPhoto(x.path);
      a.setLook(_id, look.copyWith(wallpaper: 'image', image: path));
      if (mounted) showToast(context, 'Wallpaper set', icon: Icons.wallpaper_rounded);
    } catch (_) {
      if (mounted) showToast(context, 'Could not open photos', icon: Icons.error_outline_rounded);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = context.watch<Appearance>();
    final look = a.lookFor(_id);
    final shown = _dimDraft == null ? look : look.copyWith(dim: _dimDraft);
    const side = EdgeInsets.symmetric(horizontal: 16);
    Widget header(String t, {bool wholeApp = false}) => Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 26, 16, 10),
      child: Row(
        children: [
          Expanded(child: SmallCaps(t)),
          if (wholeApp && _id != null) Text(tr('Whole app'), style: AppText.labelXs.copyWith(color: AppColors.ink3)),
        ],
      ),
    );
    final selectedCollection = _id == null ? a.collection : (look.collection ?? a.collection);

    return Scaffold(
      appBar: TopBar(title: _id == null ? 'Chats' : 'Chat theme', subtitle: _id == null ? null : widget.chatName),
      body: PageWidth(
        child: ListView(
          padding: const EdgeInsets.only(top: 12, bottom: 40),
          children: [
            Padding(
              padding: side,
              child: ChatPreview(look: shown, conversationId: _id),
            ),
            if (_id != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Text(
                  a.hasOwnLook(_id!)
                      ? tr('This chat has its own look. Theme collection, wallpaper, dimming and bubble style apply only to this chat.')
                      : tr('This chat uses your app look. Theme collection, wallpaper, dimming and bubble style you pick here apply only to this chat.'),
                  style: AppText.labelXs,
                ),
              ),

            // ── Visual theme ──
            ...[
              header('Visual theme', wholeApp: true),
              Padding(
                padding: side,
                child: SectionCard(
                  child: Column(
                    children: [
                      for (final t in Appearance.themes)
                        _RadioRow(
                          title: Appearance.themeLabels[t]!,
                          subtitle: Appearance.themeHints[t]!,
                          icon: switch (t) {
                            'light' => Icons.light_mode_outlined,
                            'dark' => Icons.dark_mode_outlined,
                            'schedule' => Icons.schedule_rounded,
                            _ => Icons.brightness_auto_outlined,
                          },
                          selected: a.theme == t,
                          last: t == Appearance.themes.last,
                          onTap: () => a.setTheme(t),
                        ),
                    ],
                  ),
                ),
              ),

              // ── Theme collections ──
              header(tr('Theme collections · {0}', [Appearance.collections.length])),
              SizedBox(
                height: 150,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: side,
                  itemCount: Appearance.collections.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (_, i) => _CollectionCard(
                    collection: Appearance.collections[i],
                    selected: selectedCollection == i,
                    onTap: () => _id == null ? a.setCollection(i) : a.setLook(_id, look.copyWith(collection: i)),
                  ),
                ),
              ),
            ],

            // ── Wallpaper dimming ──
            if (look.wallpaper != 'none') ...[
              header('Wallpaper dimming'),
              Padding(
                padding: side,
                child: SectionCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  child: Row(
                    children: [
                      Icon(Icons.wb_sunny_outlined, size: 18, color: AppColors.ink3),
                      Expanded(
                        child: Slider(
                          value: (_dimDraft ?? look.dim).clamp(0.0, 0.8),
                          max: 0.8,
                          activeColor: AppColors.primary,
                          inactiveColor: AppColors.border,
                          onChanged: (v) => setState(() => _dimDraft = v),
                          onChangeEnd: (v) {
                            a.setLook(_id, look.copyWith(dim: v));
                            setState(() => _dimDraft = null);
                          },
                        ),
                      ),
                      Icon(Icons.wb_sunny_rounded, size: 18, color: AppColors.ink3),
                    ],
                  ),
                ),
              ),
            ],

            // ── Chat wallpaper ──
            header(tr('Chat wallpaper · {0}', [Appearance.wallpapers.length])),
            Padding(
              padding: side,
              child: GridView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 120,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.66,
                ),
                children: [
                  _WallpaperTile(
                    label: look.wallpaper == 'image' ? 'Change photo' : 'Gallery',
                    selected: look.wallpaper == 'image',
                    onTap: () => _pickPhoto(a, look),
                    preview: look.wallpaper == 'image'
                        ? WallpaperView(look: look.copyWith(dim: 0))
                        : ColoredBox(
                            color: AppColors.input,
                            child: Center(child: Icon(Icons.add_photo_alternate_outlined, color: AppColors.primary, size: 28)),
                          ),
                  ),
                  for (final w in Appearance.wallpapers)
                    _WallpaperTile(
                      label: w.name,
                      selected: look.wallpaper == w.id,
                      onTap: () => a.setLook(_id, look.copyWith(wallpaper: w.id, clearImage: true)),
                      preview: WallpaperView(look: ChatLook(wallpaper: w.id)),
                    ),
                ],
              ),
            ),

            // ── Bubble style ──
            header('Bubble style'),
            SizedBox(
              height: 82,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: side,
                children: [
                  _BubbleTile(
                    color: Appearance.bubbleOf(look.copyWith(clearBubble: true)),
                    label: 'Theme',
                    isTheme: true,
                    selected: look.bubble == null,
                    onTap: () => a.setLook(_id, look.copyWith(clearBubble: true)),
                  ),
                  for (final b in Appearance.bubbleColors)
                    _BubbleTile(
                      color: b.$2,
                      label: b.$1,
                      selected: look.bubble == b.$2,
                      onTap: () => a.setLook(_id, look.copyWith(bubble: b.$2)),
                    ),
                ],
              ),
            ),

            // ── Font size ──
            ...[
              header('Font size', wholeApp: true),
              Padding(
                padding: side,
                child: Row(
                  children: [
                    for (final f in Appearance.fontSizes) ...[
                      Expanded(
                        child: _Pill(
                          label: Appearance.fontLabels[f]!,
                          sample: 15.0 * (f == 'small' ? 0.9 : (f == 'large' ? 1.15 : 1.0)),
                          selected: a.fontSize == f,
                          onTap: () => a.setFontSize(f),
                        ),
                      ),
                      if (f != Appearance.fontSizes.last) const SizedBox(width: 10),
                    ],
                  ],
                ),
              ),
            ],

            const SizedBox(height: 26),
            Center(
              child: _id == null
                  ? TextButton.icon(
                      onPressed: () {
                        a.resetChatLook();
                        showToast(context, 'Wallpaper, bubble style and font size reset', icon: Icons.restart_alt_rounded);
                      },
                      icon: Icon(Icons.restart_alt_rounded, color: AppColors.ink2),
                      label: Text(tr('Reset chat look'), style: AppText.labelMd.copyWith(color: AppColors.ink2)),
                    )
                  : OutlinedButton.icon(
                      onPressed: a.hasOwnLook(_id!)
                          ? () {
                              a.useAppDefault(_id!);
                              showToast(context, 'This chat now uses your app look', icon: Icons.restart_alt_rounded);
                            }
                          : null,
                      icon: const Icon(Icons.restart_alt_rounded),
                      label: Text(tr('Use app default for this chat')),
                    ),
            ),
            const SizedBox(height: 6),
            Text(tr('Saved on this phone only.'), textAlign: TextAlign.center, style: AppText.labelXs),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────────── preview + wallpaper ─────────────────────────────

/// Small chat mock-up showing a look (wallpaper, dimming, bubble) with the current theme and font size.
class ChatPreview extends StatelessWidget {
  const ChatPreview({super.key, required this.look, this.conversationId});
  final ChatLook look;
  final String? conversationId;

  @override
  Widget build(BuildContext context) {
    final a = context.watch<Appearance>();
    final out = Appearance.bubbleOf(look);
    Widget bubble(String text, String time, bool mine) => Align(
      alignment: mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 10, 6),
        constraints: const BoxConstraints(maxWidth: 240),
        decoration: BoxDecoration(
          color: mine ? out : AppColors.bubbleIn,
          borderRadius: BorderRadiusDirectional.only(
            topStart: const Radius.circular(16),
            topEnd: const Radius.circular(16),
            bottomStart: Radius.circular(mine ? 16 : 5),
            bottomEnd: Radius.circular(mine ? 5 : 16),
          ),
          border: mine ? null : Border.all(color: AppColors.bubbleBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              tr(text),
              style: AppText.bodyLg.copyWith(color: mine ? Colors.white : AppColors.ink, fontSize: 15.5 * a.fontScale, height: 1.3),
            ),
            const SizedBox(height: 2),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(time, style: AppText.labelXs.copyWith(color: mine ? Colors.white70 : AppColors.ink3, fontSize: 10.5)),
                if (mine) ...[const SizedBox(width: 3), const Icon(Icons.done_all_rounded, size: 14, color: Color(0xFFFFD48A))],
              ],
            ),
          ],
        ),
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: WallpaperView(
        look: look,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 210),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 18, 14, 8),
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

/// Chat background for a conversation: its own look, or the app-wide one.
class ChatWallpaper extends StatelessWidget {
  const ChatWallpaper({super.key, this.conversationId, required this.child});
  final String? conversationId;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final a = context.watch<Appearance>();
    return WallpaperView(look: a.lookFor(conversationId), child: child);
  }
}

/// Draws a [ChatLook]'s wallpaper and dimming behind [child] (the child sets the size).
class WallpaperView extends StatelessWidget {
  const WallpaperView({super.key, required this.look, this.child});
  final ChatLook look;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Kept as its own layer: scrolling the chat does not draw the wallpaper again.
        Positioned.fill(child: RepaintBoundary(child: _background(context))),
        if (look.dim > 0)
          Positioned.fill(
            child: ColoredBox(color: Colors.black.withValues(alpha: look.dim)),
          ),
        child ?? const SizedBox.expand(),
      ],
    );
  }

  Widget _background(BuildContext context) {
    final canvas = Appearance.canvasOf(look);
    final glow = look.collection == null ? AppColors.accentGlow : Appearance.collections[look.collection!].glow;
    final id = look.wallpaper;
    if (id == 'none') return ColoredBox(color: canvas);
    if (id == 'image') {
      // Sized for the window, not for this box: the box shrinks when the keyboard opens.
      final window = MediaQuery.sizeOf(context);
      return SizedBox.expand(
        child: FittedBox(
          fit: BoxFit.cover,
          clipBehavior: Clip.hardEdge,
          child: LocalPhoto(
            path: look.image,
            width: window.width,
            height: window.height,
            fallback: ColoredBox(
              color: canvas,
              child: SizedBox.fromSize(size: window),
            ),
          ),
        ),
      );
    }
    if (id.startsWith('solid:')) {
      return ColoredBox(color: Color(int.tryParse(id.substring(6), radix: 16) ?? 0xFFEFF3F8));
    }
    if (id.startsWith('gradient:')) {
      final colors = (Appearance.gradients[id.substring(9)] ?? const [0xFFEFF3F8, 0xFFEFF3F8]).map(Color.new).toList();
      return DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors),
        ),
      );
    }
    if (id.startsWith('pattern:')) {
      final parts = id.split(':');
      final kind = parts.length > 1 ? parts[1] : 'dots';
      final night = parts.length > 2 && parts[2] == 'dark';
      final waves = kind == 'waves';
      return ColoredBox(
        color: night ? const Color(0xFF10191D) : const Color(0xFFEEF3F4),
        child: CustomPaint(
          painter: _PatternPainter(
            kind: kind,
            color: (night ? const Color(0xFF8ED8D1) : const Color(0xFF134E4A)).withValues(alpha: night ? .14 : .10),
            spacing: waves ? 28 : 22,
            size: waves ? 5 : 2,
          ),
        ),
      );
    }
    // default: the theme's chat canvas with soft dots
    return ColoredBox(
      color: canvas,
      child: CustomPaint(
        painter: _PatternPainter(
          kind: 'dots',
          color: (AppColors.dark ? glow : const Color(0xFF0B6E69)).withValues(alpha: AppColors.dark ? .06 : .10),
          spacing: 18,
          size: 1.6,
        ),
      ),
    );
  }
}

/// Dots, grid or waves drawn in code (no image to load).
class _PatternPainter extends CustomPainter {
  const _PatternPainter({required this.kind, required this.color, required this.spacing, required this.size});
  final String kind;
  final Color color;
  final double spacing;
  final double size;

  @override
  void paint(Canvas canvas, Size area) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 0.6;
    final step = math.max(12.0, spacing);
    switch (kind) {
      case 'grid':
        for (double x = 0; x < area.width; x += step) {
          canvas.drawLine(Offset(x, 0), Offset(x, area.height), paint);
        }
        for (double y = 0; y < area.height; y += step) {
          canvas.drawLine(Offset(0, y), Offset(area.width, y), paint);
        }
      case 'waves':
        paint.style = PaintingStyle.stroke;
        for (double y = -step; y < area.height + step; y += step) {
          final path = Path()..moveTo(0, y);
          for (double x = 0; x <= area.width; x += 4) {
            path.lineTo(x, y + math.sin(x / step) * size);
          }
          canvas.drawPath(path, paint);
        }
      default:
        // All dots in one call: a chat background has about a thousand.
        final dots = <double>[
          for (double y = step / 2; y < area.height; y += step)
            for (double x = step / 2; x < area.width; x += step) ...[x, y],
        ];
        paint
          ..strokeWidth = size
          ..strokeCap = StrokeCap.round;
        canvas.drawRawPoints(PointMode.points, Float32List.fromList(dots), paint);
    }
  }

  @override
  bool shouldRepaint(_PatternPainter old) => old.kind != kind || old.color != color || old.spacing != spacing || old.size != size;
}

// ───────────────────────────── pieces ─────────────────────────────

class _RadioRow extends StatelessWidget {
  const _RadioRow({required this.title, required this.subtitle, required this.icon, required this.selected, required this.last, required this.onTap});
  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final bool last;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          decoration: BoxDecoration(
            border: last ? null : Border(bottom: BorderSide(color: AppColors.border)),
          ),
          child: Row(
            children: [
              Icon(icon, color: selected ? AppColors.primary : AppColors.ink2, size: 22),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr(title),
                      style: AppText.bodyLg.copyWith(
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        color: selected ? AppColors.primary : AppColors.ink,
                      ),
                    ),
                    Text(tr(subtitle), style: AppText.labelXs),
                  ],
                ),
              ),
              Icon(
                selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                color: selected ? AppColors.primary : AppColors.border,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CollectionCard extends StatelessWidget {
  const _CollectionCard({required this.collection, required this.selected, required this.onTap});
  final ThemeCollection collection;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = AppColors.dark;
    final accent = collection.accentFor(dark);
    return Semantics(
      button: true,
      selected: selected,
      label: tr('{0} theme', [collection.name]),
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: 124,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: collection.canvasFor(dark),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: selected ? accent : AppColors.border, width: selected ? 2.5 : 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(selected ? Icons.check_circle_rounded : Icons.palette_outlined, color: accent, size: 22),
              const Spacer(),
              Container(
                width: 58,
                height: 15,
                decoration: BoxDecoration(color: dark ? const Color(0xFF1A262B) : Colors.white, borderRadius: BorderRadius.circular(8)),
              ),
              const SizedBox(height: 6),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Container(
                  width: 62,
                  height: 15,
                  decoration: BoxDecoration(color: collection.bubbleFor(dark), borderRadius: BorderRadius.circular(8)),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                tr(collection.name),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.labelMd.copyWith(color: dark ? const Color(0xFFE8EEF0) : const Color(0xFF0E161A), fontWeight: FontWeight.w700, fontSize: 12.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WallpaperTile extends StatelessWidget {
  const _WallpaperTile({required this.label, required this.selected, required this.onTap, required this.preview});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget preview;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: tr('{0} wallpaper', [label]),
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: selected ? AppColors.primary : AppColors.border, width: selected ? 2.5 : 1),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    preview,
                    if (selected)
                      Align(
                        alignment: AlignmentDirectional.topEnd,
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                            child: const Icon(Icons.check_rounded, color: Colors.white, size: 13),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              tr(label),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.labelXs.copyWith(color: selected ? AppColors.primary : AppColors.ink2, fontWeight: selected ? FontWeight.w800 : FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }
}

class _BubbleTile extends StatelessWidget {
  const _BubbleTile({required this.color, required this.label, required this.selected, required this.onTap, this.isTheme = false});
  final Color color;
  final String label;
  final bool selected;
  final bool isTheme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: tr('{0} bubble colour', [label]),
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 64,
          child: Column(
            children: [
              Container(
                width: 54,
                height: 54,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: selected ? color.withValues(alpha: 0.5) : Colors.transparent, width: 2.5),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    boxShadow: [if (selected) BoxShadow(color: color.withValues(alpha: 0.4), blurRadius: 10, spreadRadius: 1)],
                  ),
                  child: selected
                      ? const Icon(Icons.check_rounded, color: Colors.white, size: 22)
                      : (isTheme ? const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 16) : null),
                ),
              ),
              const SizedBox(height: 4),
              Text(tr(label), style: AppText.labelXs.copyWith(fontSize: 11, color: selected ? AppColors.ink : AppColors.ink3)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.sample, required this.selected, required this.onTap});
  final String label;
  final double sample;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: tr('{0} font size', [label]),
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? AppColors.primaryTint : AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: selected ? AppColors.primary : AppColors.border, width: selected ? 2 : 1),
          ),
          child: Column(
            children: [
              Text(
                tr('Aa'),
                style: AppText.titleLg.copyWith(fontSize: sample + 3, color: selected ? AppColors.primary : AppColors.ink),
              ),
              Text(tr(label), style: AppText.labelXs.copyWith(color: selected ? AppColors.primary : AppColors.ink2)),
            ],
          ),
        ),
      ),
    );
  }
}
