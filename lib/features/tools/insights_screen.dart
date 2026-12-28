import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_language.dart';
import '../../core/layout/adaptive.dart';
import '../../core/media/media.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';
import '../../state/app_state.dart';
import 'catalog_screen.dart';

/// Tools → View Insights. Shows only what the app knows locally (messages,
/// chats, products, quick replies, events). Per-day history, reply time and
/// catalog views come from the backend's analytics rollups in PostgreSQL.
class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key});
  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  int _days = 7;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final sent = s.messagesSentCount;
    final received = s.messagesReceivedCount;
    // Messages carry no date locally, so they all count for today until the backend sends daily rollups.
    final sent7 = [0, 0, 0, 0, 0, 0, sent];
    final shared = <String, int>{};
    for (final list in s.messages.values) {
      for (final m in list) {
        if (m.kind == MessageKind.product && m.productId != null) shared[m.productId!] = (shared[m.productId!] ?? 0) + 1;
      }
    }
    final top = [...s.products]..sort((a, b) => ((shared[b.id] ?? 0) * 100 + b.stock).compareTo((shared[a.id] ?? 0) * 100 + a.stock));
    final replies = s.quickReplies.fold<int>(0, (a, q) => a + q.useCount);

    final now = DateTime.now();
    final days = [for (var i = 6; i >= 0; i--) now.subtract(Duration(days: i))];
    final maxV = sent7.reduce((a, b) => a > b ? a : b).clamp(1, 1 << 30).toDouble();

    return Scaffold(
      appBar: const TopBar(title: 'Insights'),
      body: PageWidth(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final d in [7, 30]) FilterPill(label: tr('Last {0} days', [d]), selected: _days == d, onTap: () => setState(() => _days = d)),
              ],
            ),
            const SizedBox(height: 14),
            GridView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 230,
                mainAxisExtent: 96,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
              ),
              children: [
                _Tile(value: _fmt(sent), label: 'Messages sent', icon: Icons.send_rounded, color: AppColors.primary),
                _Tile(value: _fmt(received), label: 'Messages received', icon: Icons.inbox_rounded, color: AppColors.shipped),
                _Tile(
                  value: received == 0 ? '—' : '${(sent / received * 100).clamp(0, 100).round()}%',
                  label: 'Reply rate',
                  icon: Icons.reply_rounded,
                  color: AppColors.paid,
                ),
                _Tile(value: '—', label: 'Avg. first reply', icon: Icons.timer_outlined, color: AppColors.pending),
                _Tile(value: '${s.customerChats.length}', label: 'Active customer chats', icon: Icons.people_alt_outlined, color: AppColors.vip),
                _Tile(value: _fmt(replies), label: 'Quick replies used', icon: Icons.bolt_rounded, color: AppColors.primaryDeep),
              ],
            ),
            const SizedBox(height: 16),
            SectionCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr('Messages sent · last 7 days'), style: AppText.labelLg.copyWith(fontSize: 14.5)),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 150,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (var i = 0; i < 7; i++)
                          Expanded(
                            child: Tooltip(
                              message: tr('{0} sent', [sent7[i]]),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Text('${sent7[i]}', style: AppText.labelXs.copyWith(fontSize: 10)),
                                  const SizedBox(height: 4),
                                  Container(
                                    height: 110 * sent7[i] / maxV,
                                    margin: const EdgeInsets.symmetric(horizontal: 6),
                                    decoration: BoxDecoration(
                                      color: i == 6 ? AppColors.primary : AppColors.primaryTint,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(i == 6 ? tr('Today') : weekdayShort(days[i]), maxLines: 1, style: AppText.labelXs.copyWith(fontSize: 10.5)),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: SmallCaps('Top products')),
                TextButton(
                  onPressed: () => openPage(context, const CatalogScreen()),
                  child: Text(tr('Open catalog'), style: AppText.labelMd.copyWith(color: AppColors.primary)),
                ),
              ],
            ),
            SectionCard(
              child: Column(
                children: [
                  if (top.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(tr('No products yet. Add products to your catalog to see them here.'), style: AppText.sub),
                    ),
                  for (var i = 0; i < top.length && i < 4; i++)
                    ListTile(
                      leading: PhotoOrIcon(path: top[i].imagePath, icon: top[i].icon, bg: top[i].tint, size: 42, radius: 10),
                      title: Text(top[i].name, style: AppText.bodyMd.copyWith(fontWeight: FontWeight.w600)),
                      subtitle: Text(tr('{0} · {1} in stock', [formatInr(top[i].price), top[i].stock]), style: AppText.labelXs),
                      trailing: Text(tr('{0} shared', [shared[top[i].id] ?? 0]), style: AppText.labelMd.copyWith(color: AppColors.primary)),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SmallCaps('Upcoming'),
            const SizedBox(height: 8),
            SectionCard(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Icon(Icons.event_outlined, color: AppColors.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      s.upcomingEvents.isEmpty
                          ? tr('No upcoming events')
                          : tr('{0} upcoming events · {1} customer invites', [
                              s.upcomingEvents.length,
                              s.upcomingEvents.fold<int>(0, (a, e) => a + e.invitedCustomerIds.length),
                            ]),
                      style: AppText.bodyMd,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _fmt(int n) => n >= 1000 ? '${(n / 1000).toStringAsFixed(1)}k' : '$n';
}

class _Tile extends StatelessWidget {
  const _Tile({required this.value, required this.label, required this.icon, required this.color});
  final String value;
  final String label;
  final IconData icon;
  final Color color;
  @override
  Widget build(BuildContext context) => SectionCard(
    padding: const EdgeInsets.all(12),
    child: Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
          child: Icon(icon, color: color, size: 19),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  style: AppText.titleLg.copyWith(fontWeight: FontWeight.w800, color: color),
                ),
              ),
              Text(tr(label), maxLines: 2, overflow: TextOverflow.ellipsis, style: AppText.labelXs.copyWith(fontSize: 11.5)),
            ],
          ),
        ),
      ],
    ),
  );
}
