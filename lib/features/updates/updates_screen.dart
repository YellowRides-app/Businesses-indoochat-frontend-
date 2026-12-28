import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_language.dart';
import '../../core/layout/adaptive.dart';
import '../../core/media/media.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/plus_menu.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';
import '../../state/app_state.dart';
import '../camera/camera_screen.dart';
import '../chats/starred_screen.dart';
import '../settings/settings_screen.dart';
import '../tools/events_screen.dart';
import 'channel_screens.dart';
import 'status_screens.dart';

/// Tab 2 — "Add status" with the business's own status, its channels below, and a "+" menu for the rest.
class UpdatesScreen extends StatelessWidget {
  const UpdatesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          TabHeader(
            title: 'Updates',
            actions: [
              CircleIconBtn(icon: Icons.photo_camera_outlined, tooltip: 'Open camera', onTap: () => openFullScreen(context, const CameraScreen())),
              PlusMenuButton(
                items: [
                  (Icons.campaign_outlined, 'Create channel', () => const EditChannelScreen()),
                  (Icons.lock_outline_rounded, 'Status privacy', () => const StatusPrivacyScreen()),
                  (Icons.star_outline_rounded, 'Starred', () => const StarredScreen()),
                  (Icons.archive_outlined, 'Status archive settings', () => const StatusArchiveScreen()),
                  (Icons.event_outlined, 'Events', () => const EventsScreen()),
                  (Icons.settings_outlined, 'Settings', () => const SettingsScreen(standalone: true)),
                ],
              ),
            ],
          ),
          const _Heading('Status'),
          _Card(
            children: [
              _AddStatusRow(logo: s.profile?.logoPath),
              if (s.myStatuses.isNotEmpty) ...[const Divider(), _MyStatusRow(statuses: s.myStatuses)],
            ],
          ),
          const _Heading('Channels'),
          _Card(
            children: [
              for (final c in s.channels) ...[_ChannelRow(channel: c), const Divider()],
              _Row(
                onTap: () => openPage(context, const EditChannelScreen()),
                leading: const PhotoOrIcon(path: null, icon: Icons.add_rounded, size: 52),
                title: Text(tr('Create channel'), style: AppText.labelLg),
                subtitle: tr('Share news and offers with your followers'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
    child: Text(tr(text), style: AppText.titleLg.copyWith(fontWeight: FontWeight.w700)),
  );
}

class _Card extends StatelessWidget {
  const _Card({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: SectionCard(child: Column(children: children)),
  );
}

class _AddStatusRow extends StatelessWidget {
  const _AddStatusRow({required this.logo});
  final String? logo;

  @override
  Widget build(BuildContext context) => _Row(
    onTap: () => showAddStatus(context),
    leading: Stack(
      clipBehavior: Clip.none,
      children: [
        BusinessLogo(path: logo, size: 52),
        PositionedDirectional(
          end: -2,
          bottom: -2,
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.surface, width: 2),
            ),
            child: const Icon(Icons.add_rounded, color: Colors.white, size: 16),
          ),
        ),
      ],
    ),
    title: Text(tr('Add status'), style: AppText.labelLg),
    subtitle: tr('Disappears after 24 hours'),
  );
}

class _MyStatusRow extends StatelessWidget {
  const _MyStatusRow({required this.statuses});
  final List<StatusPost> statuses;

  @override
  Widget build(BuildContext context) => _Row(
    onTap: () => openPage(context, const MyStatusScreen()),
    leading: Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.primary, width: 2),
      ),
      child: ClipOval(child: StatusPicture(post: statuses.first, width: 44, height: 44, small: true)),
    ),
    title: Text(tr('My Business Status'), style: AppText.labelLg),
    subtitle: tr('{0} · {1} · tap to view', [
      statuses.length == 1 ? tr('1 update') : tr('{0} updates', [statuses.length]),
      statuses.first.time,
    ]),
  );
}

class _ChannelRow extends StatelessWidget {
  const _ChannelRow({required this.channel});
  final Channel channel;

  @override
  Widget build(BuildContext context) {
    final last = channel.posts.firstOrNull;
    return _Row(
      onTap: () => openPage(context, ChannelScreen(channelId: channel.id)),
      leading: ChannelPhoto(channel: channel, size: 52),
      title: Text(channel.name, style: AppText.labelLg, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: last == null
          ? followersLabel(channel.followers)
          : last.text.isEmpty
          ? '📷 ${tr('Photo')}'
          : last.text,
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.leading, required this.title, required this.subtitle, required this.onTap});
  final Widget leading;
  final Widget title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          SizedBox(width: 52, height: 52, child: leading),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                title,
                const SizedBox(height: 2),
                Text(subtitle, style: AppText.sub, maxLines: 2, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Icon(Icons.chevron_right_rounded, color: AppColors.ink3),
        ],
      ),
    ),
  );
}
