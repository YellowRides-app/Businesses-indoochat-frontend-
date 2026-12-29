import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_language.dart';
import '../../core/layout/adaptive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/plus_menu.dart';
import '../../core/widgets/translate_icon.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/languages.dart';
import '../../data/models/models.dart';
import '../../state/app_state.dart';
import '../camera/camera_screen.dart';
import '../tools/broadcast_screen.dart';
import '../tools/events_screen.dart';
import '../tools/new_group_screen.dart';
import '../settings/language_intelligence_screen.dart';
import '../settings/linked_devices_screen.dart';
import '../settings/settings_screen.dart';
import 'chat_screen.dart';
import 'labels_screen.dart';
import '../../core/media/media.dart';
import 'starred_screen.dart';

/// Tab 1 — CRM inbox with All / Unread / Favourites / Groups filters, a "+"
/// filter that opens Labels, camera, translation and the "+" business quick-actions menu.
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
    final search = SearchField(controller: _search, compact: short, hint: 'Search customers, orders...', onChanged: (v) => setState(() => _query = v));
    final top = <Widget>[
      TabHeader(
        title: 'Inbox',
        search: short ? search : null,
        actions: [
          CircleIconBtn(icon: Icons.photo_camera_outlined, tooltip: 'Open camera', onTap: () => openFullScreen(context, const CameraScreen())),
          CircleIconBtn(drawing: const TranslateIcon(), tooltip: 'Language Intelligence', onTap: () => openPage(context, const LanguageIntelligenceScreen())),
          PlusMenuButton(
            items: [
              (const Icon(Icons.group_outlined), 'New Group', () => const NewGroupScreen()),
              (const Icon(Icons.campaign_outlined), 'Business Broadcast', () => const BroadcastScreen()),
              (const Icon(Icons.groups_outlined), 'Business Communities', () => const NewGroupScreen(community: true)),
              (const Icon(Icons.devices_outlined), 'Linked Devices', () => const LinkedDevicesScreen()),
              (const Icon(Icons.star_outline_rounded), 'Starred Messages', () => const StarredScreen()),
              (const Icon(Icons.event_outlined), 'Events', () => const EventsScreen()),
              (const TranslateIcon(), 'Language Intelligence', () => const LanguageIntelligenceScreen()),
              (const Icon(Icons.settings_outlined), 'Settings', () => const SettingsScreen()),
            ],
          ),
        ],
      ),
      if (!short) ...[Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 10), child: search), const Divider()],
      SizedBox(
        height: short ? 44 : 54,
        child: Row(
          children: [
            Expanded(
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: short ? 5 : 10),
                children: [
                  for (final f in [
                    ('all', 'All'),
                    ('unread', s.unreadThreads > 0 ? tr('Unread {0}', [s.unreadThreads]) : 'Unread'),
                    ('favourites', 'Favourites'),
                    ('groups', 'Groups'),
                  ]) ...[
                    FilterPill(label: f.$2, compact: true, selected: _filter == f.$1, onTap: () => setState(() => _filter = f.$1)),
                    const SizedBox(width: 6),
                  ],
                  _MoreFiltersButton(onTap: _openMoreFilters),
                ],
              ),
            ),
            if (short) ...[
              const SizedBox(width: 8),
              CircleIconBtn(icon: Icons.edit_square, bg: AppColors.primary, fg: Colors.white, tooltip: 'New message', onTap: () => _newChatSheet(context, s)),
              const SizedBox(width: 16),
            ],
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
      child: LayoutBuilder(
        builder: (context, box) => Stack(
          children: [
            if (short)
              // Flip cover screen, phone on its side: the top scrolls away so the chats get the room.
              SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 16),
                child: Column(
                  children: [
                    // While typing on a Flip's cover screen the first result shows right under the search.
                    if (box.maxHeight < 140) top.first else ...top,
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
            // On a short window the button sits next to the filters, so it never covers a chat.
            if (!short)
              PositionedDirectional(
                end: 16,
                bottom: 16,
                child: Container(
                  decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: AppColors.ctaShadow),
                  child: FloatingActionButton(
                    heroTag: 'new-chat',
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
                subtitle: Text(c.customer.phone, style: AppText.labelXs),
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
    final short = Breakpoints.isShort(MediaQuery.sizeOf(context).height);
    // Short window, no order number: the count goes on the message's own line and saves a line.
    final oneLine = short && c.orderRef == null;
    final unread = !hasUnread
        ? null
        : Container(
            constraints: const BoxConstraints(minWidth: 22),
            height: 22,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(color: AppColors.badge, borderRadius: BorderRadius.circular(11)),
            child: Text('${c.unread}', style: AppText.labelSm.copyWith(color: AppColors.onBadge, fontSize: 11.5)),
          );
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
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: short ? 9 : 14),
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
                          tr(c.time),
                          style: AppText.labelXs.copyWith(
                            color: hasUnread ? AppColors.primary : AppColors.ink3,
                            fontWeight: hasUnread ? FontWeight.w700 : FontWeight.w500,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Expanded(
                          child: Text.rich(
                            TextSpan(
                              children: [
                                if (translated != null)
                                  TextSpan(
                                    text:
                                        '[${translated.language == null ? '' : languageTag(translated.language!)}→${languageTag(s.targetLanguageFor(c.id))}] ',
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
                        ),
                        if (unread != null && oneLine) ...[const SizedBox(width: 8), unread],
                      ],
                    ),
                    if (!oneLine) ...[
                      SizedBox(height: short ? 3 : 6),
                      Row(
                        children: [
                          Expanded(
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [if (c.orderRef != null) LabelChip(text: c.orderRef!, fg: AppColors.primaryDeep, bg: AppColors.primaryTint)],
                            ),
                          ),
                          ?unread,
                        ],
                      ),
                    ],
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
