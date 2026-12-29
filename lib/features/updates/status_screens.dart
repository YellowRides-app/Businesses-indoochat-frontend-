import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_language.dart';
import '../../core/layout/adaptive.dart';
import '../../core/media/local_photo.dart';
import '../../core/media/media.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';
import '../../state/app_state.dart';
import '../camera/camera_screen.dart';
import '../chats/chat_media.dart';

String audienceLabel(StatusAudience a) => switch (a.privacy) {
  StatusPrivacy.contacts => tr('My contacts'),
  StatusPrivacy.except => tr('My contacts except…'),
  StatusPrivacy.selected => tr('Only share with…'),
};

/// Bottom sheet: camera, gallery or a text status, and who will see it.
Future<void> showAddStatus(BuildContext context) async {
  final audience = context.read<AppState>().statusSettings.audience;
  Widget row(BuildContext ctx, IconData icon, String title, String action, {String? subtitle}) => ListTile(
    leading: Icon(icon, color: AppColors.primary),
    title: Text(tr(title)),
    subtitle: subtitle == null ? null : Text(subtitle, style: AppText.sub),
    onTap: () => Navigator.pop(ctx, action),
  );
  final action = await showAppSheet<String>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
            child: Text(tr('Add status'), style: AppText.titleLg),
          ),
          row(ctx, Icons.edit_outlined, 'Write text', 'text'),
          row(ctx, Icons.photo_camera_outlined, 'Open camera', 'camera'),
          row(ctx, Icons.photo_library_outlined, 'Choose from gallery', 'gallery'),
          const Divider(),
          row(ctx, Icons.lock_outline_rounded, 'Status privacy', 'privacy', subtitle: audienceLabel(audience)),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
  if (action == null || !context.mounted) return;
  switch (action) {
    case 'text':
      openFullScreen(context, const TextStatusScreen());
    case 'camera':
      openFullScreen(context, const CameraScreen());
    case 'privacy':
      openPage(context, const StatusPrivacyScreen());
    case 'gallery':
      final path = await takeOrPickPhoto(context, ImageSource.gallery);
      if (path != null && context.mounted) openFullScreen(context, CapturedScreen(path: path, isVideo: false, popTwice: false));
  }
}

/// Words on a coloured background, posted as a status.
class TextStatusScreen extends StatefulWidget {
  const TextStatusScreen({super.key});
  @override
  State<TextStatusScreen> createState() => _TextStatusScreenState();
}

class _TextStatusScreenState extends State<TextStatusScreen> {
  static const _colors = [Color(0xFF0F766E), Color(0xFF6D28D9), Color(0xFF1D4ED8), Color(0xFFBE185D), Color(0xFFB45309), Color(0xFF1F2937)];
  final _text = TextEditingController();
  int _color = 0;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _post() {
    context.read<AppState>().postStatus(caption: _text.text.trim(), background: _colors[_color]);
    Navigator.pop(context);
    showToast(context, 'Posted to your business status', icon: Icons.amp_stories_rounded);
  }

  @override
  Widget build(BuildContext context) {
    final audience = context.watch<AppState>().statusSettings.audience;
    final tight = context.keyboardFillsWindow;
    return DarkScreen(
      child: Scaffold(
        backgroundColor: _colors[_color],
        body: SafeArea(
          child: Column(
            children: [
              if (!tight)
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      CircleIconBtn(icon: Icons.close_rounded, bg: Colors.black26, fg: Colors.white, tooltip: 'Close', onTap: () => Navigator.pop(context)),
                      CircleIconBtn(
                        icon: Icons.palette_outlined,
                        bg: Colors.black26,
                        fg: Colors.white,
                        tooltip: 'Change colour',
                        onTap: () => setState(() => _color = (_color + 1) % _colors.length),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: TextField(
                      controller: _text,
                      autofocus: true,
                      maxLines: null,
                      maxLength: 700,
                      textAlign: TextAlign.center,
                      cursorColor: Colors.white,
                      style: AppText.headlineLg.copyWith(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: tr('Type a status'),
                        hintStyle: AppText.headlineLg.copyWith(color: Colors.white60),
                        counterText: '',
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: tight ? const EdgeInsets.fromLTRB(20, 0, 14, 4) : const EdgeInsets.fromLTRB(20, 10, 14, 14),
                child: Row(
                  children: [
                    const Icon(Icons.lock_outline_rounded, color: Colors.white70, size: 17),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(audienceLabel(audience), style: AppText.labelMd.copyWith(color: Colors.white70)),
                    ),
                    ValueListenableBuilder(
                      valueListenable: _text,
                      builder: (_, value, _) {
                        final empty = value.text.trim().isEmpty;
                        return CircleIconBtn(
                          icon: Icons.send_rounded,
                          size: tight ? 40 : 52,
                          bg: empty ? Colors.black26 : Colors.white,
                          fg: empty ? Colors.white54 : _colors[_color],
                          tooltip: 'Post status',
                          onTap: empty ? null : _post,
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Your posted business statuses: view and delete.
class MyStatusScreen extends StatelessWidget {
  const MyStatusScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final list = context.watch<AppState>().myStatuses;
    return Scaffold(
      appBar: TopBar(
        title: 'My Business Status',
        actions: [CircleIconBtn(icon: Icons.add_rounded, tooltip: 'Add status', onTap: () => showAddStatus(context))],
      ),
      body: PageWidth(
        child: list.isEmpty
            ? Center(child: Text(tr('No status posted'), style: AppText.sub))
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (_, i) => _StatusCard(post: list[i]),
              ),
      ),
    );
  }
}

/// The photo, the video or the words of a status.
class StatusPicture extends StatelessWidget {
  const StatusPicture({super.key, required this.post, required this.width, required this.height, this.small = false});
  final StatusPost post;
  final double width;
  final double height;

  /// In a list row: no words, they would be too small to read.
  final bool small;

  @override
  Widget build(BuildContext context) => LocalPhoto(
    path: post.imagePath,
    width: width,
    height: height,
    fallback: Container(
      width: width,
      height: height,
      padding: EdgeInsets.all(small ? 0 : 20),
      alignment: Alignment.center,
      decoration: BoxDecoration(color: post.background, gradient: post.background == null ? AppColors.ctaGradient : null),
      child: post.background != null && !small
          ? Text(
              post.caption,
              maxLines: 5,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppText.titleLg.copyWith(color: Colors.white),
            )
          : Icon(
              post.videoPath != null && !small ? Icons.play_circle_fill_rounded : post.icon ?? Icons.text_fields_rounded,
              color: Colors.white,
              size: small ? 20 : 54,
            ),
    ),
  );
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({super.key, required this.post, this.archived = false});
  final StatusPost post;
  final bool archived;

  void _postAgain(BuildContext context) {
    context.read<AppState>().postStatus(
      caption: post.caption,
      imagePath: post.imagePath,
      videoPath: post.videoPath,
      background: post.background,
      icon: post.icon,
    );
    showToast(context, 'Posted to your business status', icon: Icons.amp_stories_rounded);
  }

  @override
  Widget build(BuildContext context) {
    final video = post.videoPath;
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: video == null ? null : () => openFullScreen(context, VideoPlayerScreen(path: video)),
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              child: StatusPicture(post: post, width: double.infinity, height: post.imagePath == null ? 150 : 220),
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 4, 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (post.background == null) ...[
                        Text(post.caption.isEmpty ? tr('Status update') : post.caption, style: AppText.labelLg.copyWith(fontSize: 15)),
                        const SizedBox(height: 2),
                      ],
                      Text(tr('{0} · {1} views', [post.time, post.views]), style: AppText.sub),
                    ],
                  ),
                ),
                if (archived)
                  IconButton(
                    tooltip: tr('Post again'),
                    icon: Icon(Icons.replay_rounded, color: AppColors.primary),
                    onPressed: () => _postAgain(context),
                  ),
                IconButton(
                  tooltip: tr('Delete status'),
                  icon: Icon(Icons.delete_outline_rounded, color: AppColors.ink3),
                  onPressed: () {
                    context.read<AppState>().deleteStatus(post.id);
                    showToast(context, 'Status deleted', icon: Icons.delete_outline_rounded);
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Updates → + → Status privacy.
class StatusPrivacyScreen extends StatelessWidget {
  const StatusPrivacyScreen({super.key});

  Future<void> _choose(BuildContext context, StatusPrivacy privacy) async {
    final s = context.read<AppState>();
    final now = s.statusSettings.audience;
    var ids = const <String>{};
    if (privacy != StatusPrivacy.contacts) {
      final picked = await _pickCustomers(context, privacy, now.privacy == privacy ? now.customerIds : const {});
      if (picked == null) return;
      ids = picked;
    }
    s.setStatusAudience(StatusAudience(privacy: privacy, customerIds: ids));
    if (context.mounted) showToast(context, tr('{0} updated', [tr('Status privacy')]), icon: Icons.lock_outline_rounded);
  }

  @override
  Widget build(BuildContext context) {
    final audience = context.watch<AppState>().statusSettings.audience;
    final n = audience.customerIds.length;
    return Scaffold(
      appBar: const TopBar(title: 'Status privacy'),
      body: PageWidth(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const SmallCaps('Who can see my status'),
            const SizedBox(height: 8),
            SectionCard(
              child: Column(
                children: [
                  for (final p in StatusPrivacy.values) ...[
                    if (p != StatusPrivacy.contacts) const Divider(),
                    ListTile(
                      title: Text(audienceLabel(StatusAudience(privacy: p)), style: AppText.labelLg.copyWith(fontSize: 15)),
                      subtitle: p == StatusPrivacy.contacts || p != audience.privacy
                          ? null
                          : Text(p == StatusPrivacy.except ? tr('{0} excluded', [n]) : tr('{0} selected', [n]), style: AppText.sub),
                      trailing: Icon(
                        p == audience.privacy ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                        color: p == audience.privacy ? AppColors.primary : AppColors.ink3,
                      ),
                      onTap: () => _choose(context, p),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(tr('A change only applies to new statuses.'), style: AppText.sub),
          ],
        ),
      ),
    );
  }
}

/// Tick customers; null when closed without saving. Saving needs at least one.
Future<Set<String>?> _pickCustomers(BuildContext context, StatusPrivacy privacy, Set<String> current) {
  final customers = context.read<AppState>().customerChats.map((c) => c.customer).toList();
  final picked = {...current};
  return showAppSheet<Set<String>>(
    context: context,
    scroll: false,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheet) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.75),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
                child: Text(audienceLabel(StatusAudience(privacy: privacy)), style: AppText.titleLg),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Text(
                  customers.isEmpty ? tr('No customers yet.\nCustomers who message your business will show up here.') : tr('{0} selected', [picked.length]),
                  style: AppText.sub,
                ),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final c in customers)
                      CheckboxListTile(
                        value: picked.contains(c.id),
                        activeColor: AppColors.primary,
                        onChanged: (on) => setSheet(() => on! ? picked.add(c.id) : picked.remove(c.id)),
                        secondary: Avatar(initials: c.initials, size: 40),
                        title: Text(c.name, style: AppText.bodyMd.copyWith(fontWeight: FontWeight.w600)),
                        subtitle: Text(c.phone, style: AppText.labelXs),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: PrimaryButton(label: 'Save', onPressed: picked.isEmpty ? null : () => Navigator.pop(ctx, picked)),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Updates → + → Status archive settings: the switch, and the statuses kept so far.
class StatusArchiveScreen extends StatelessWidget {
  const StatusArchiveScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final on = s.statusSettings.archive;
    return Scaffold(
      appBar: const TopBar(title: 'Status archive settings'),
      body: PageWidth(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SectionCard(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Icon(Icons.archive_outlined, color: AppColors.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tr('Save to archive'), style: AppText.labelLg.copyWith(fontSize: 15)),
                        const SizedBox(height: 2),
                        Text(tr('After 24 hours your status is kept here. Only you can see it.'), style: AppText.sub),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Toggle(value: on, onChanged: s.setStatusArchive),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const SmallCaps('Archived statuses'),
            const SizedBox(height: 8),
            if (s.archivedStatuses.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 28),
                child: Text(tr('No archived statuses yet'), textAlign: TextAlign.center, style: AppText.sub),
              ),
            for (final post in s.archivedStatuses)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _StatusCard(key: ValueKey(post.id), post: post, archived: true),
              ),
          ],
        ),
      ),
    );
  }
}
