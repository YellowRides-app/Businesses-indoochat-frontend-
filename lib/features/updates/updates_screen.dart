import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_language.dart';
import '../../core/layout/adaptive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../core/media/local_photo.dart';
import '../../core/media/media.dart';
import '../../data/models/models.dart';
import '../../state/app_state.dart';
import '../camera/camera_screen.dart';
import '../chats/chat_screen.dart';
import '../tools/broadcast_screen.dart';
import '../tools/catalog_screen.dart';
import '../tools/new_group_screen.dart';

/// Tab 2 — Business status, catalog highlights, channels & communities.
class UpdatesScreen extends StatelessWidget {
  const UpdatesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    void push(Widget w) => openPage(context, w);
    final s = context.watch<AppState>();
    final mine = s.myStatuses;
    final collections = s.collections;
    final groups = s.conversations.where((c) => c.isGroup).toList();
    final businessName = (s.profile?.name ?? '').isEmpty ? 'Your Business' : s.profile!.name;
    final tints = [
      (AppColors.primaryTint, AppColors.primary),
      (Color(0xFFFFE5D9), AppColors.vivid(const Color(0xFFB83E00))),
      (Color(0xFFE0F7FA), AppColors.shipped),
      (Color(0xFFE8F5E9), AppColors.paid),
    ];
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          TabHeader(
            title: 'Updates',
            actions: [
              CircleIconBtn(icon: Icons.photo_camera_outlined, tooltip: 'Open business camera', onTap: () => push(const CameraScreen())),
              CircleIconBtn(icon: Icons.search_rounded, tooltip: 'Search updates', onTap: () => push(const UpdatesSearchScreen())),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: SectionCard(
              child: InkWell(
                onTap: () => push(mine.isEmpty ? const CameraScreen() : const MyStatusScreen()),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: 54,
                            height: 54,
                            decoration: BoxDecoration(
                              color: AppColors.primaryTint,
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.primary, width: 2),
                            ),
                            child: Icon(Icons.storefront_rounded, color: AppColors.primary),
                          ),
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
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(tr('My Business Status'), style: AppText.labelLg),
                            const SizedBox(height: 2),
                            Text(
                              mine.isEmpty
                                  ? tr('Tap to post new arrival or offer')
                                  : tr('{0} · {1} · tap to view', [
                                      mine.length == 1 ? tr('1 update') : tr('{0} updates', [mine.length]),
                                      mine.first.time,
                                    ]),
                              style: AppText.sub,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 22, 8, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(tr('Catalog Highlights'), style: AppText.titleLg.copyWith(fontWeight: FontWeight.w700)),
                ),
                TextButton(
                  onPressed: () => push(const CatalogScreen()),
                  child: Text(tr('View All'), style: AppText.labelMd.copyWith(color: AppColors.primary)),
                ),
              ],
            ),
          ),
          if (collections.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SectionCard(
                child: NavRow(
                  icon: Icons.add_business_outlined,
                  title: 'Add your first product',
                  subtitle: 'Your catalog collections show up here to share',
                  showDivider: false,
                  onTap: () => push(const CatalogScreen()),
                ),
              ),
            )
          else
            SizedBox(
              height: 196,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (var i = 0; i < collections.length; i++)
                    _HighlightCard(
                      icon: Icons.auto_awesome_rounded,
                      title: collections[i],
                      sub: _itemCount(s.products.where((p) => p.collection == collections[i]).length),
                      bg: tints[i % tints.length].$1,
                      fg: tints[i % tints.length].$2,
                    ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 22, 16, 10),
            child: Text(tr('Business Channels & Communities'), style: AppText.titleLg.copyWith(fontWeight: FontWeight.w700)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SectionCard(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(gradient: AppColors.ctaGradient, shape: BoxShape.circle),
                          child: const Icon(Icons.campaign_rounded, color: Colors.white),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(tr('{0} Announcements', [businessName]), style: AppText.labelLg, overflow: TextOverflow.ellipsis),
                                  ),
                                  if (s.profile?.verified ?? false) ...[
                                    const SizedBox(width: 4),
                                    Icon(Icons.verified_rounded, color: AppColors.primary, size: 17),
                                  ],
                                ],
                              ),
                              Text(tr('Offers & updates for your customers'), style: AppText.sub, overflow: TextOverflow.ellipsis),
                            ],
                          ),
                        ),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 140),
                          child: FilledButton(
                            style: FilledButton.styleFrom(backgroundColor: AppColors.primary, padding: const EdgeInsets.symmetric(horizontal: 14)),
                            onPressed: () => push(const BroadcastScreen()),
                            child: Text(
                              tr('Post Update'),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: AppText.labelMd.copyWith(color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(),
                  for (var i = 0; i < groups.length; i++)
                    NavRow(
                      icon: Icons.groups_rounded,
                      iconBg: AppColors.paidBg,
                      iconColor: AppColors.paid,
                      title: groups[i].customer.name,
                      subtitle: tr('{0} members', [groups[i].memberCount]),
                      showDivider: i < groups.length - 1,
                      onTap: () => push(ChatScreen(conversationId: groups[i].id)),
                    ),
                  if (groups.isEmpty)
                    NavRow(
                      icon: Icons.group_add_outlined,
                      iconBg: AppColors.paidBg,
                      iconColor: AppColors.paid,
                      title: 'Create a group or community',
                      subtitle: 'Bring your customers together',
                      showDivider: false,
                      onTap: () => push(const NewGroupScreen()),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _itemCount(int n) => n == 1 ? '1 item' : '$n items';

class _HighlightCard extends StatelessWidget {
  const _HighlightCard({required this.icon, required this.title, required this.sub, required this.bg, required this.fg});
  final IconData icon;
  final String title;
  final String sub;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 150,
      margin: const EdgeInsetsDirectional.only(end: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 92,
            color: AppColors.soft(bg),
            alignment: Alignment.center,
            child: Icon(icon, size: 42, color: AppColors.vivid(fg)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr(title), maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.labelLg.copyWith(fontSize: 14)),
                Text(tr(sub), maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.labelXs),
              ],
            ),
          ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
            child: TextButton.icon(
              onPressed: () {
                context.read<AppState>().postStatus(caption: '$title · $sub', icon: icon);
                showToast(context, tr('"{0}" posted to your status', [title]), icon: Icons.amp_stories_rounded);
              },
              icon: const Icon(Icons.share_outlined, size: 16),
              label: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(tr('Share'), style: AppText.labelMd.copyWith(color: AppColors.primary)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Your posted business statuses: view and delete.
class MyStatusScreen extends StatelessWidget {
  const MyStatusScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final list = s.myStatuses;
    return Scaffold(
      appBar: TopBar(
        title: 'My Business Status',
        actions: [CircleIconBtn(icon: Icons.add_a_photo_outlined, tooltip: 'Post new status', onTap: () => openFullScreen(context, const CameraScreen()))],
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

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.post});
  final StatusPost post;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            child: LocalPhoto(
              path: post.imagePath,
              width: double.infinity,
              height: 220,
              fallback: Container(
                height: 140,
                width: double.infinity,
                decoration: BoxDecoration(gradient: AppColors.ctaGradient),
                child: Icon(post.icon ?? Icons.storefront_rounded, color: Colors.white, size: 54),
              ),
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
                      Text(post.caption.isEmpty ? tr('Status update') : post.caption, style: AppText.labelLg.copyWith(fontSize: 15)),
                      const SizedBox(height: 2),
                      Text(tr('{0} · {1} views', [post.time, post.views]), style: AppText.sub),
                    ],
                  ),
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

/// Search products, statuses, channels and groups from the Updates tab.
class UpdatesSearchScreen extends StatefulWidget {
  const UpdatesSearchScreen({super.key});
  @override
  State<UpdatesSearchScreen> createState() => _UpdatesSearchScreenState();
}

class _UpdatesSearchScreenState extends State<UpdatesSearchScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final q = _q.trim().toLowerCase();
    bool hit(String t) => q.isNotEmpty && t.toLowerCase().contains(q);
    final products = s.products.where((p) => hit('${p.name} ${p.collection} ${p.sku}')).toList();
    final statuses = s.myStatuses.where((x) => hit(x.caption)).toList();
    final groups = s.conversations.where((c) => c.isGroup && hit(c.customer.name)).toList();
    final channelName = '${(s.profile?.name ?? '').isEmpty ? 'Your Business' : s.profile!.name} Announcements';
    final channel = hit('$channelName channel');
    final none = products.isEmpty && statuses.isEmpty && groups.isEmpty && !channel;
    return Scaffold(
      appBar: const TopBar(title: 'Search updates'),
      body: PageWidth(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: SearchField(hint: 'Products, status, groups…', autofocus: true, onChanged: (v) => setState(() => _q = v)),
            ),
            Expanded(
              child: q.isEmpty
                  ? Center(child: Text(tr('Type to search'), style: AppText.sub))
                  : none
                  ? Center(child: Text(tr('Nothing matches "{0}"', [_q]), style: AppText.sub))
                  : ListView(
                      children: [
                        for (final p in products)
                          ListTile(
                            leading: PhotoOrIcon(path: p.imagePath, icon: p.icon, bg: p.tint, size: 40, radius: 10),
                            title: Text(p.name),
                            subtitle: Text(tr('Catalog · {0}', [formatInr(p.price)])),
                            onTap: () => openPage(context, const CatalogScreen()),
                          ),
                        for (final x in statuses)
                          ListTile(
                            leading: Icon(Icons.amp_stories_outlined, color: AppColors.primary),
                            title: Text(x.caption),
                            subtitle: Text(tr('Your status · {0}', [x.time])),
                            onTap: () => openPage(context, const MyStatusScreen()),
                          ),
                        if (channel)
                          ListTile(
                            leading: Icon(Icons.campaign_rounded, color: AppColors.primary),
                            title: Text(channelName),
                            subtitle: Text(tr('Channel')),
                            onTap: () => openPage(context, const BroadcastScreen()),
                          ),
                        for (final g in groups)
                          ListTile(
                            leading: PhotoOrIcon(path: g.photoPath, icon: Icons.groups_rounded, size: 40),
                            title: Text(g.customer.name),
                            subtitle: Text(tr('Group · {0} members', [g.memberCount])),
                            onTap: () => openPage(context, ChatScreen(conversationId: g.id)),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
