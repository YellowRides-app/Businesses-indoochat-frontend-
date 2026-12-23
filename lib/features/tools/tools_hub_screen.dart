import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_language.dart';
import '../../core/layout/adaptive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../state/app_state.dart';
import '../settings/business_profile_hub_screen.dart';
import '../settings/settings_screen.dart';
import 'broadcast_screen.dart';
import 'catalog_screen.dart';
import 'insights_screen.dart';
import 'events_screen.dart';
import 'greeting_away_screen.dart';
import 'quick_replies_screen.dart';

/// Tab 4 — Business Tools Hub.
class ToolsHubScreen extends StatelessWidget {
  const ToolsHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    void push(Widget w) => openPage(context, w);
    final rules = s.rules;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          TabHeader(
            title: 'Tools',
            actions: [CircleIconBtn(icon: Icons.qr_code_2_rounded, tooltip: 'Share business QR code', onTap: () => showBusinessQr(context))],
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: SectionCard(
              color: AppColors.soft(const Color(0xFFF1F5F6)),
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(tr('Last 7 Days Performance'), style: AppText.labelLg.copyWith(fontSize: 14))),
                      GestureDetector(
                        onTap: () => push(const InsightsScreen()),
                        child: Row(
                          children: [
                            Text(tr('View Insights'), style: AppText.labelMd.copyWith(color: AppColors.primary)),
                            Icon(Icons.chevron_right_rounded, color: AppColors.primary, size: 18),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  IntrinsicHeight(
                    child: Row(
                      children: [
                        _Kpi(value: '${s.messagesSentCount}', label: 'Messages Sent', color: AppColors.primary),
                        VerticalDivider(color: AppColors.border),
                        // Catalog views need the backend's analytics; 0 until it is connected.
                        _Kpi(value: '0', label: 'Catalog Views', color: AppColors.ink),
                        VerticalDivider(color: AppColors.border),
                        _Kpi(value: '${s.ordersCreatedCount}', label: 'Orders Created', color: AppColors.paid),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _FeatureCard(
                      icon: Icons.storefront_outlined,
                      title: 'Catalog',
                      sub: 'Share products',
                      highlight: true,
                      onTap: () => push(const CatalogScreen()),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _FeatureCard(icon: Icons.campaign_outlined, title: 'Broadcast', sub: 'Send offers', onTap: () => push(const BroadcastScreen())),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: SectionCard(
              child: Column(
                children: [
                  NavRow(
                    icon: Icons.storefront_outlined,
                    title: 'Business Profile',
                    subtitle: tr('{0} · Open Now', [s.profile?.name ?? '']),
                    onTap: () => push(const BusinessProfileHubScreen()),
                  ),
                  NavRow(
                    icon: Icons.shopping_bag_outlined,
                    title: 'Product Catalog',
                    subtitle: tr('{0} items · {1} in stock', [s.products.length, s.inStockCount]),
                    onTap: () => push(const CatalogScreen()),
                  ),
                  NavRow(
                    icon: Icons.campaign_outlined,
                    title: 'Business Broadcast',
                    subtitle: 'Send offers to selected customers',
                    onTap: () => push(const BroadcastScreen()),
                  ),
                  NavRow(
                    icon: Icons.waving_hand_outlined,
                    title: 'Greeting Message',
                    subtitle: tr('{0} · New customers', [rules?.greetingEnabled ?? false ? tr('Active') : tr('Off')]),
                    onTap: () => push(const GreetingAwayScreen()),
                  ),
                  NavRow(
                    icon: Icons.bedtime_outlined,
                    title: 'Away Message',
                    subtitle: tr('{0} · Outside hours', [rules?.awayEnabled ?? false ? tr('Active') : tr('Off')]),
                    onTap: () => push(const GreetingAwayScreen()),
                  ),
                  NavRow(
                    icon: Icons.bolt_outlined,
                    title: 'Quick Replies (/shortcuts)',
                    subtitle: tr('{0} saved templates', [s.quickReplies.length]),
                    onTap: () => push(const QuickRepliesScreen()),
                  ),
                  NavRow(
                    icon: Icons.event_outlined,
                    title: 'Events',
                    subtitle: tr('{0} upcoming events', [s.upcomingEvents.length]),
                    showDivider: false,
                    onTap: () => push(const EventsScreen()),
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

class _Kpi extends StatelessWidget {
  const _Kpi({required this.value, required this.label, required this.color});
  final String value;
  final String label;
  final Color color;
  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        Text(value, style: AppText.titleXl.copyWith(color: color, fontSize: 21)),
        const SizedBox(height: 2),
        Text(
          tr(label),
          textAlign: TextAlign.center,
          style: AppText.labelXs.copyWith(fontSize: 11.5, color: AppColors.ink2),
        ),
      ],
    ),
  );
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({required this.icon, required this.title, required this.sub, required this.onTap, this.highlight = false});
  final IconData icon;
  final String title;
  final String sub;
  final bool highlight;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(color: highlight ? AppColors.primaryTint : AppColors.input, shape: BoxShape.circle),
                    child: Icon(icon, color: highlight ? AppColors.primary : AppColors.ink2, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(tr(title), style: AppText.labelLg.copyWith(fontSize: 16)),
              Text(tr(sub), style: AppText.labelXs.copyWith(fontSize: 12, color: AppColors.ink2)),
            ],
          ),
        ),
      ),
    );
  }
}
