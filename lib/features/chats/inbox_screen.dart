import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_language.dart';
import '../../core/layout/adaptive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/languages.dart';
import '../../data/models/models.dart';
import '../../state/app_state.dart';
import '../camera/camera_screen.dart';
import '../tools/broadcast_screen.dart';
import '../tools/events_screen.dart';
import '../tools/new_group_screen.dart';
import '../settings/linked_devices_screen.dart';
import '../settings/settings_screen.dart';
import 'chat_screen.dart';
import 'labels_screen.dart';
import '../../core/media/media.dart';
import 'starred_screen.dart';

/// Tab 1 — CRM inbox with All / Unread / Favourites / Groups filters, a "+"
/// filter that opens Labels, camera and the "+" business quick-actions menu.
class InboxScreen extends StatefulWidget {
  const InboxScreen({super.key});

  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> {
  String _filter = 'all'; // all | unread
  String _query = '';
  final _search = TextEditingController(); // keeps the text when the layout changes

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  final _menuButton = GlobalKey();

  void _openMenu() {
    final items = <(IconData, String, Widget Function())>[
      (Icons.group_outlined, 'New Group', () => const NewGroupScreen()),
      (Icons.campaign_outlined, 'Business Broadcast', () => const BroadcastScreen()),
      (Icons.groups_outlined, 'Business Communities', () => const NewGroupScreen(community: true)),
      (Icons.devices_outlined, 'Linked Lists & Devices', () => const LinkedDevicesScreen()),
      (Icons.star_outline_rounded, 'Starred Messages', () => const StarredScreen()),
      (Icons.event_outlined, 'Events', () => const EventsScreen()),
      (Icons.settings_outlined, 'Settings', () => const SettingsScreen(standalone: true)),
    ];
    // Under the button, wherever the list pane is in the window.
    final button = _menuButton.currentContext!.findRenderObject()! as RenderBox;
    final overlay = Navigator.of(context).overlay!.context.findRenderObject()! as RenderBox;
    final position = RelativeRect.fromRect(
      Rect.fromPoints(
        button.localToGlobal(button.size.bottomLeft(const Offset(0, 6)), ancestor: overlay),
        button.localToGlobal(button.size.bottomRight(const Offset(0, 6)), ancestor: overlay),
      ),
      Offset.zero & overlay.size,
    );
    showMenu<int>(
      context: context,
      position: position,
      color: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 12,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: AppColors.border),
      ),
      items: [
        for (var i = 0; i < items.length; i++)
          PopupMenuItem<int>(
            value: i,
            height: 46,
            child: Row(
              children: [
                Icon(items[i].$1, color: AppColors.primary, size: 21),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(tr(items[i].$2), style: AppText.bodyMd.copyWith(fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
      ],
    ).then((i) {
      if (i == null || !mounted) return;
      openPage(context, items[i].$3());
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    var list = s.conversations.where((c) {
      if (_filter == 'unread' && c.unread == 0) return false;
      if (_filter == 'favourites' && !c.favourite) return false;
      if (_filter == 'groups' && !c.isGroup) return false;
      if (_query.isNotEmpty) {
        final q = _query.toLowerCase();
        return '${c.customer.name} ${c.preview} ${s.previewTranslation(c)?.text ?? ''} ${c.orderRef ?? ''}'.toLowerCase().contains(q);
      }
      return true;
    }).toList();
    list.sort((a, b) => (b.pinned ? 1 : 0) - (a.pinned ? 1 : 0));

    final short = Breakpoints.isShort(MediaQuery.sizeOf(context).height);
    final top = <Widget>[
      TabHeader(
        title: 'Inbox',
        actions: [
          CircleIconBtn(icon: Icons.photo_camera_outlined, tooltip: 'Open camera', onTap: () => openFullScreen(context, const CameraScreen())),
          CircleIconBtn(
            key: _menuButton,
            icon: Icons.add_rounded,
            tooltip: 'Business quick actions',
            bg: AppColors.primary,
            fg: Colors.white,
            onTap: _openMenu,
          ),
        ],
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
        child: SearchField(controller: _search, hint: 'Search customers, orders...', onChanged: (v) => setState(() => _query = v)),
      ),
      const Divider(),
      SizedBox(
        height: 54,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          children: [
            for (final f in [
              ('all', 'All'),
              ('unread', s.unreadThreads > 0 ? tr('Unread {0}', [s.unreadThreads]) : 'Unread'),
              ('favourites', 'Favourites'),
              ('groups', 'Groups'),
            ]) ...[FilterPill(label: f.$2, compact: true, selected: _filter == f.$1, onTap: () => setState(() => _filter = f.$1)), const SizedBox(width: 6)],
            _MoreFiltersButton(onTap: _openMoreFilters),
          ],
        ),
      ),
    ];
    final Widget? empty = !s.loaded
        ? const Center(child: CircularProgressIndicator())
        : list.isEmpty
        ? Center(
            child: Text(
              tr(switch (_filter) {
                'favourites' => 'No favourites yet.\nLong-press a chat to add it.',
                'unread' => 'No unread chats',
                'groups' => 'No groups yet',
                _ => s.conversations.isEmpty ? 'No chats yet.\nCustomer chats will show up here.' : 'No chats match your search',
              }),
              textAlign: TextAlign.center,
              style: AppText.sub,
            ),
          )
        : null;

    return SafeArea(
      bottom: false,
      child: Stack(
        children: [
          if (short)
            // Flip cover screen, phone on its side: the top scrolls away so the chats get the room.
            SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 76),
              child: Column(
                children: [
                  ...top,
                  if (empty != null) Padding(padding: const EdgeInsets.all(24), child: empty) else for (final c in list) _ConversationTile(c: c),
                ],
              ),
            )
          else
            Column(
              children: [
                ...top,
                Expanded(
                  child:
                      empty ??
                      ListView.builder(
                        padding: const EdgeInsets.only(bottom: 90),
                        itemCount: list.length,
                        itemBuilder: (_, i) => _ConversationTile(c: list[i]),
                      ),
                ),
              ],
            ),
          PositionedDirectional(
            end: 16,
            bottom: 16,
            child: Container(
              decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: AppColors.ctaShadow),
              child: FloatingActionButton(
                heroTag: 'new-chat',
                mini: short,
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: const CircleBorder(),
                elevation: 0,
                tooltip: tr('New message'),
                onPressed: () => _newChatSheet(context, s),
                child: const Icon(Icons.edit_square),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Inbox filter "+": opens the Labels page directly (the one place labels live).
  void _openMoreFilters() {
    openPage(context, const LabelsScreen());
  }

  void _newChatSheet(BuildContext context, AppState s) {
    showAppSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(tr('New Message'), style: AppText.titleLg, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            ListTile(
              leading: CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.primaryTint,
                child: Icon(Icons.group_add_rounded, color: AppColors.primary),
              ),
              title: Text(tr('New group'), style: AppText.bodyMd.copyWith(fontWeight: FontWeight.w600)),
              onTap: () {
                Navigator.pop(ctx);
                openPage(context, const NewGroupScreen());
              },
            ),
            if (s.customerChats.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
                child: Text(
                  tr('No customers yet.\nCustomers who message your business will show up here.'),
                  textAlign: TextAlign.center,
                  style: AppText.bodyMd.copyWith(color: AppColors.ink2),
                ),
              ),
            for (final c in s.customerChats)
              ListTile(
                leading: Avatar(initials: c.customer.initials, size: 40),
                title: Text(c.customer.name, style: AppText.bodyMd.copyWith(fontWeight: FontWeight.w600)),
                subtitle: Text(leftToRight(c.customer.phone), style: AppText.labelXs),
                onTap: () {
                  Navigator.pop(ctx);
                  openPage(context, ChatScreen(conversationId: c.id));
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _ConversationTile extends StatelessWidget {
  const _ConversationTile({required this.c});
  final Conversation c;

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    final hasUnread = c.unread > 0;
    final translated = s.previewTranslation(c);
    final page = TabPanes.openPageOf(context);
    final open = page is ChatScreen && page.conversationId == c.id;
    return Material(
      color: open
          ? Color.lerp(AppColors.primaryWash, AppColors.primaryTint, 0.55)
          : c.pinned
          ? AppColors.primaryWash
          : AppColors.surface,
      child: InkWell(
        onTap: () => openPage(context, ChatScreen(conversationId: c.id)),
        onLongPress: () {
          s.toggleFavourite(c.id);
          showToast(
            context,
            c.favourite ? tr('{0} added to Favourites', [c.customer.name]) : tr('{0} removed from Favourites', [c.customer.name]),
            icon: c.favourite ? Icons.star_rounded : Icons.star_outline_rounded,
          );
        },
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.border)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              c.isGroup
                  ? PhotoOrIcon(path: c.photoPath, icon: Icons.groups_rounded, size: 50, iconSize: 26)
                  : Avatar(initials: c.customer.initials, size: 50, online: c.pinned, highlighted: c.pinned),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Flexible(
                                child: Text(
                                  c.customer.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.bodyLg.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ),
                              if (c.favourite) ...[const SizedBox(width: 6), const Icon(Icons.star_rounded, size: 16, color: AppColors.saffronGold)],
                              if (c.pinned) ...[const SizedBox(width: 6), Icon(Icons.push_pin_outlined, size: 15, color: AppColors.ink3)],
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          leftToRight(tr(c.time)),
                          style: AppText.labelXs.copyWith(
                            color: hasUnread ? AppColors.primary : AppColors.ink3,
                            fontWeight: hasUnread ? FontWeight.w700 : FontWeight.w500,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text.rich(
                      TextSpan(
                        children: [
                          if (translated != null)
                            TextSpan(
                              text: '[${translated.language == null ? '' : languageTag(translated.language!)}→${languageTag(s.targetLanguageFor(c.id))}] ',
                              style: TextStyle(color: AppColors.translationText, fontWeight: FontWeight.w700),
                            ),
                          if (c.previewIsMine)
                            TextSpan(
                              text: tr('✓✓ You: '),
                              style: TextStyle(color: AppColors.primary),
                            ),
                          TextSpan(text: ownDirection(translated?.text ?? c.preview)),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.bodyMd.copyWith(
                        color: hasUnread ? AppColors.ink : AppColors.ink2,
                        fontWeight: hasUnread ? FontWeight.w600 : FontWeight.w500,
                        fontSize: 14.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [if (c.orderRef != null) LabelChip(text: leftToRight(c.orderRef!), fg: AppColors.primaryDeep, bg: AppColors.primaryTint)],
                          ),
                        ),
                        if (hasUnread)
                          Container(
                            constraints: const BoxConstraints(minWidth: 22),
                            height: 22,
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            decoration: BoxDecoration(color: AppColors.badge, borderRadius: BorderRadius.circular(11)),
                            child: Text('${c.unread}', style: AppText.labelSm.copyWith(color: AppColors.onBadge, fontSize: 11.5)),
                          ),
                      ],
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

/// The "+" pill at the end of the inbox filters.
class _MoreFiltersButton extends StatelessWidget {
  const _MoreFiltersButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.input,
      shape: CircleBorder(side: BorderSide(color: AppColors.border)),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 34,
          height: 34,
          child: Tooltip(
            message: tr('Labels'),
            child: Icon(Icons.add_rounded, size: 20, color: AppColors.ink2),
          ),
        ),
      ),
    );
  }
}
