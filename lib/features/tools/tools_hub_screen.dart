import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_language.dart';
import '../../core/layout/adaptive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';
import '../../state/app_state.dart';
import '../chats/labels_screen.dart';
import '../onboarding/profile_setup_screen.dart';
import '../settings/business_profile_hub_screen.dart';
import '../settings/settings_pages.dart';
import '../settings/settings_screen.dart';
import 'broadcast_screen.dart';
import 'catalog_screen.dart';
import 'insights_screen.dart';
import 'greeting_away_screen.dart';
import 'quick_replies_screen.dart';
import 'social_account_screen.dart';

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
            padding: EdgeInsets.fromLTRB(16, context.short ? 8 : 14, 16, 0),
            child: SectionCard(
              color: AppColors.soft(const Color(0xFFF1F5F6)),
              padding: context.short ? const EdgeInsets.fromLTRB(14, 8, 14, 8) : const EdgeInsets.all(14),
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
                  SizedBox(height: context.short ? 4 : 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Kpi(value: '${s.conversations.length}', label: 'Conversations', color: AppColors.primary),
                      SizedBox(height: 40, child: VerticalDivider(color: AppColors.border)),
                      // Catalog views need the backend's analytics; 0 until it is connected.
                      _Kpi(value: '0', label: 'Catalog Views', color: AppColors.ink),
                      SizedBox(height: 40, child: VerticalDivider(color: AppColors.border)),
                      _Kpi(value: '${s.ordersCreatedCount}', label: 'Orders Created', color: AppColors.paid),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SectionHeading('Grow your business'),
          _Options([
            NavRow(
              icon: Icons.storefront_outlined,
              title: 'Business Profile',
              subtitle: tr('{0} · Open Now', [s.profile?.name ?? '']),
              onTap: () => push(const BusinessProfileHubScreen()),
            ),
            NavRow(icon: Icons.shopping_bag_outlined, title: 'Catalog', subtitle: 'Show your products and services', onTap: () => push(const CatalogScreen())),
            NavRow(
              icon: Icons.campaign_outlined,
              title: 'Business Broadcast',
              subtitle: 'Send offers to selected customers',
              showDivider: false,
              onTap: () => push(const BroadcastScreen()),
            ),
          ]),
          const SectionHeading('Organise your chats'),
          _Options([
            NavRow(icon: Icons.label_outline_rounded, title: 'Lists', subtitle: 'Sort your chats with labels', onTap: () => push(const LabelsScreen())),
            NavRow(
              icon: Icons.waving_hand_outlined,
              title: 'Greeting Message',
              subtitle: tr('{0} · New customers', [rules?.greetingEnabled ?? false ? tr('Active') : tr('Off')]),
              onTap: () => push(const GreetingAwayScreen(away: false)),
            ),
            NavRow(
              icon: Icons.bedtime_outlined,
              title: 'Away Message',
              subtitle: tr('{0} · Outside hours', [rules?.awayEnabled ?? false ? tr('Active') : tr('Off')]),
              onTap: () => push(const GreetingAwayScreen(away: true)),
            ),
            NavRow(
              icon: Icons.bolt_outlined,
              title: 'Quick Replies',
              subtitle: tr('{0} saved templates', [s.quickReplies.length]),
              showDivider: false,
              onTap: () => push(const QuickRepliesScreen()),
            ),
          ]),
          const SectionHeading('Manage your account'),
          _Options([
            NavRow(
              icon: Icons.account_circle_outlined,
              title: 'Profile',
              subtitle: 'Name, logo, hours and address',
              onTap: () => push(const ProfileSetupScreen(editMode: true)),
            ),
            for (final n in SocialNetwork.values)
              NavRow(
                icon: n.icon,
                iconBg: n.color.withValues(alpha: 0.12),
                iconColor: n.color,
                title: n.title,
                subtitle: s.profile?.social[n] == null ? tr('Add your {0} account', [n.title]) : '@${s.profile!.social[n]}',
                showDivider: n != SocialNetwork.values.last,
                onTap: () => push(SocialAccountScreen(network: n)),
              ),
          ]),
          const SectionHeading('Help center'),
          _Options([
            NavRow(
              icon: Icons.help_outline_rounded,
              title: 'Help center',
              subtitle: 'Frequently asked questions',
              showDivider: false,
              onTap: () => push(const HelpScreen()),
            ),
          ]),
        ],
      ),
    );
  }
}

class _Options extends StatelessWidget {
  const _Options(this.rows);
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: SectionCard(child: Column(children: rows)),
  );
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
        // A long word gets a little smaller instead of breaking in the middle.
        FittedBox(
          fit: BoxFit.scaleDown,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 104),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                tr(label),
                textAlign: TextAlign.center,
                style: AppText.labelXs.copyWith(fontSize: 11.5, color: AppColors.ink2),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
