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

String followersLabel(int n) {
  if (n == 1) return tr('1 follower');
  final digits = '$n'.replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',');
  return tr('{0} followers', [digits]);
}

class ChannelPhoto extends StatelessWidget {
  const ChannelPhoto({super.key, required this.channel, required this.size});
  final Channel channel;
  final double size;

  @override
  Widget build(BuildContext context) => PhotoOrIcon(path: channel.photoPath, icon: Icons.campaign_rounded, size: size);
}

/// Create a channel, or change [channel].
class EditChannelScreen extends StatefulWidget {
  const EditChannelScreen({super.key, this.channel});
  final Channel? channel;
  @override
  State<EditChannelScreen> createState() => _EditChannelScreenState();
}

class _EditChannelScreenState extends State<EditChannelScreen> {
  late final _name = TextEditingController(text: widget.channel?.name);
  late final _description = TextEditingController(text: widget.channel?.description);
  late String? _photo = widget.channel?.photoPath;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final name = _name.text.trim();
    final id = await context.read<AppState>().saveChannel(existing: widget.channel, name: name, description: _description.text.trim(), photoPath: _photo);
    if (!mounted) return;
    if (widget.channel == null) {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => ChannelScreen(channelId: id)));
      showToast(context, tr('"{0}" created', [name]), icon: Icons.campaign_rounded);
    } else {
      Navigator.pop(context);
      showToast(context, tr('{0} updated', [name]), icon: Icons.campaign_rounded);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: TopBar(title: widget.channel == null ? 'Create channel' : 'Edit channel'),
    body: PageWidth(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: Tooltip(
              message: tr('Channel photo'),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () async {
                  final c = await choosePhoto(context, title: 'Channel photo', canRemove: _photo != null);
                  if (c != null && mounted) setState(() => _photo = c.path);
                },
                child: PhotoOrIcon(path: _photo, icon: Icons.add_a_photo_outlined, size: 92, iconSize: 32),
              ),
            ),
          ),
          const SizedBox(height: 18),
          const FieldLabel('Channel name'),
          ScrollSafeField(
            child: TextField(
              controller: _name,
              maxLength: 60,
              style: AppText.bodyLg.copyWith(fontSize: 15),
              decoration: const InputDecoration(counterText: ''),
            ),
          ),
          const SizedBox(height: 14),
          const FieldLabel('Description'),
          ScrollSafeField(
            child: TextField(
              controller: _description,
              minLines: 3,
              maxLines: 6,
              style: AppText.bodyLg.copyWith(fontSize: 15),
              decoration: InputDecoration(hintText: tr('Share news and offers with your followers')),
            ),
          ),
        ],
      ),
    ),
    bottomNavigationBar: BottomCta(
      child: ValueListenableBuilder(
        valueListenable: _name,
        builder: (_, value, _) => PrimaryButton(
          label: widget.channel == null ? 'Create channel' : 'Save Changes',
          loading: _saving,
          onPressed: value.text.trim().isEmpty ? null : _save,
        ),
      ),
    ),
  );
}

/// One channel: its updates, newest at the bottom, and the box to write the next one.
class ChannelScreen extends StatefulWidget {
  const ChannelScreen({super.key, required this.channelId});
  final String channelId;
  @override
  State<ChannelScreen> createState() => _ChannelScreenState();
}

class _ChannelScreenState extends State<ChannelScreen> {
  final _text = TextEditingController();
  String? _photo;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _send(Channel c) {
    final text = _text.text.trim();
    if (text.isEmpty && _photo == null) return;
    context.read<AppState>().postToChannel(c, text: text, imagePath: _photo);
    _text.clear();
    setState(() => _photo = null);
  }

  Future<void> _attach() async {
    final p = await choosePhoto(context, title: 'Photo', canRemove: _photo != null);
    if (p != null && mounted) setState(() => _photo = p.path);
  }

  Future<void> _delete(Channel c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Delete "{0}"?', [c.name])),
        content: Text(tr('Your followers will no longer see this channel and its updates.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('Cancel'))),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('Delete'), style: TextStyle(color: AppColors.destructive)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final nav = Navigator.of(context);
    await context.read<AppState>().deleteChannel(c.id);
    nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final c = s.channelById(widget.channelId);
    if (c == null) return const Scaffold(body: SizedBox.shrink());
    final tight = context.keyboardFillsWindow;
    return Scaffold(
      appBar: TopBar(
        title: c.name,
        subtitle: followersLabel(c.followers),
        actions: [
          CircleIconBtn(
            icon: Icons.share_outlined,
            tooltip: 'Share channel',
            onTap: () => shareLink(context, '${c.name}: ${s.channelLink(c)}', subject: c.name),
          ),
          PopupMenuButton<String>(
            tooltip: tr('Channel options'),
            icon: Icon(Icons.more_vert_rounded, color: AppColors.ink2),
            onSelected: (v) => v == 'edit' ? openPage(context, EditChannelScreen(channel: c)) : _delete(c),
            itemBuilder: (_) => [
              PopupMenuItem(value: 'edit', child: Text(tr('Edit channel'))),
              PopupMenuItem(value: 'delete', child: Text(tr('Delete channel'))),
            ],
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: PageWidth(
          child: Column(
            children: [
              Expanded(
                child: c.posts.isEmpty
                    ? _Empty(channel: c)
                    : ListView.separated(
                        reverse: true,
                        padding: const EdgeInsets.all(16),
                        itemCount: c.posts.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (_, i) => _PostCard(key: ValueKey(c.posts[i].id), channel: c, post: c.posts[i]),
                      ),
              ),
              const Divider(),
              if (_photo != null && !tight)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: PhotoOrIcon(path: _photo, icon: Icons.image_outlined, size: 72, radius: 12),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 12, 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    IconButton(
                      tooltip: tr('Photo'),
                      icon: Icon(Icons.add_photo_alternate_outlined, color: AppColors.primary),
                      onPressed: _attach,
                    ),
                    Expanded(
                      child: TextField(
                        controller: _text,
                        minLines: 1,
                        maxLines: tight ? 2 : 5,
                        textCapitalization: TextCapitalization.sentences,
                        style: AppText.bodyMd,
                        decoration: InputDecoration(hintText: tr('Write an update…'), isDense: true),
                      ),
                    ),
                    const SizedBox(width: 8),
                    CircleIconBtn(icon: Icons.send_rounded, size: 46, bg: AppColors.primary, fg: Colors.white, tooltip: 'Post Update', onTap: () => _send(c)),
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

class _Empty extends StatelessWidget {
  const _Empty({required this.channel});
  final Channel channel;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        children: [
          ChannelPhoto(channel: channel, size: 84),
          const SizedBox(height: 14),
          Text(channel.name, textAlign: TextAlign.center, style: AppText.titleLg),
          if (channel.description.isNotEmpty) ...[const SizedBox(height: 4), Text(channel.description, textAlign: TextAlign.center, style: AppText.sub)],
          const SizedBox(height: 14),
          Text(tr('No updates yet. Write the first one below.'), textAlign: TextAlign.center, style: AppText.sub),
        ],
      ),
    ),
  );
}

class _PostCard extends StatelessWidget {
  const _PostCard({super.key, required this.channel, required this.post});
  final Channel channel;
  final ChannelPost post;

  void _choose(BuildContext context, String action) {
    final s = context.read<AppState>();
    if (action == 'status') {
      s.postStatus(caption: post.text, imagePath: post.imagePath, background: post.imagePath == null ? const Color(0xFF0F766E) : null);
      showToast(context, 'Posted to your business status', icon: Icons.amp_stories_rounded);
    } else {
      s.deleteChannelPost(channel, post.id);
    }
  }

  @override
  Widget build(BuildContext context) => SectionCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (post.imagePath != null)
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            child: LocalPhoto(
              path: post.imagePath,
              width: double.infinity,
              height: 200,
              fallback: Container(
                height: 120,
                color: AppColors.primaryTint,
                child: Icon(Icons.image_outlined, color: AppColors.primary),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(14, 6, 2, 6),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (post.text.isNotEmpty) ...[const SizedBox(height: 4), Text(post.text, style: AppText.bodyMd)],
                    const SizedBox(height: 4),
                    Text(post.time, style: AppText.labelXs),
                    const SizedBox(height: 4),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: tr('More options'),
                icon: Icon(Icons.more_vert_rounded, color: AppColors.ink3),
                onSelected: (v) => _choose(context, v),
                itemBuilder: (_) => [PopupMenuItem(value: 'status', child: Text(tr('Post status'))), PopupMenuItem(value: 'delete', child: Text(tr('Delete')))],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
