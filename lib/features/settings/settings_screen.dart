import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/l10n/app_language.dart';
import '../../core/layout/adaptive.dart';
import '../../core/media/media.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';
import '../../state/app_state.dart';
import '../chats/labels_screen.dart';
import '../tools/events_screen.dart';
import '../tools/social_account_screen.dart';
import 'accounts_sheet.dart';
import 'app_language_screen.dart';
import 'backend_trace_screen.dart';
import 'business_profile_hub_screen.dart';
import 'chats_settings_screen.dart';
import 'language_intelligence_screen.dart';
import 'linked_devices_screen.dart';
import 'settings_pages.dart';
import 'translation_languages_screen.dart';
import 'translation_plan_screen.dart';
import 'username_screen.dart';

/// Settings, opened from the "+" menu of Chats and Updates.
///
/// On top the business photo, its QR code, "+" for another account and the username; then one row per page.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    void push(Widget page) => openPage(context, page);
    final social = s.profile?.social.values.map((name) => '@$name').join(' · ') ?? '';

    final rows = <(IconData, String, String, VoidCallback)>[
      (Icons.devices_outlined, 'Linked Devices', tr('IndooWeb Desktop ({0} active)', [s.linkedDevices.length]), () => push(const LinkedDevicesScreen())),
      (Icons.key_outlined, 'Account', 'Security, Verification, Delete Account', () => push(const AccountScreen())),
      (Icons.lock_outline_rounded, 'Privacy', 'Blocked Contacts, App Lock (Face ID)', () => push(const PrivacyScreen())),
      (Icons.label_outline_rounded, 'Lists', 'Sort your chats with labels', () => push(const LabelsScreen())),
      (Icons.chat_outlined, 'Chats', 'Wallpaper and bubble style', () => push(const ChatsSettingsScreen())),
      (Icons.palette_outlined, 'Appearance', 'Light, dark and colours', () => push(const AppearanceScreen())),
      (Icons.event_outlined, 'Events', 'Create events and invite customers', () => push(const EventsScreen())),
      (Icons.notifications_none_rounded, 'Notifications', 'Customer alerts & custom ringtones', () => push(const NotificationsScreen())),
      (Icons.cloud_done_outlined, 'Storage and data', 'Media, downloads and backup', () => push(const StorageScreen())),
      (Icons.facebook_rounded, 'Facebook and Instagram', social.isEmpty ? 'Show your pages to customers' : social, () => push(const SocialAccountsScreen())),
      (Icons.public_rounded, 'App Language', 'Change the language of the application', () => push(const AppLanguageScreen())),
      (Icons.language_rounded, 'Language Intelligence', 'Universal translation engine and voice layers', () => push(const LanguageIntelligenceScreen())),
      (Icons.help_outline_rounded, 'Help and feedback', 'Questions, support and your ideas', () => push(const HelpScreen())),
      (Icons.person_add_alt_outlined, 'Invite a contact', 'Send your chat link', () => _invite(context, s.profile)),
    ];

    return Scaffold(
      appBar: TopBar(
        title: 'Settings',
        actions: [
          CircleIconBtn(icon: Icons.search_rounded, tooltip: 'Search settings', onTap: () => push(const SettingsSearchScreen())),
          // Also here: the row below is at the end of a long list.
          CircleIconBtn(icon: Icons.logout_rounded, bg: AppColors.oosBg, fg: AppColors.destructive, tooltip: 'Log out', onTap: () => askLogOut(context)),
        ],
      ),
      body: PageWidth(
        child: ListView(
          padding: EdgeInsets.fromLTRB(16, context.short ? 8 : 16, 16, 24),
          children: [
            const _ProfileHeader(),
            SizedBox(height: context.short ? 8 : 18),
            SectionCard(
              child: Column(
                children: [
                  for (final (icon, title, subtitle, open) in rows)
                    NavRow(icon: icon, title: title, subtitle: subtitle, showDivider: title != rows.last.$2, onTap: open),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SectionCard(
              child: NavRow(
                icon: Icons.logout_rounded,
                iconBg: AppColors.oosBg,
                iconColor: AppColors.destructive,
                title: 'Log out',
                showDivider: false,
                trailing: const SizedBox.shrink(),
                onTap: () => askLogOut(context),
              ),
            ),
            const SizedBox(height: 16),
            Center(child: Text(tr('IndooChat Business · v0.1.0'), style: AppText.labelXs)),
          ],
        ),
      ),
    );
  }
}

/// Photo on the left, QR code and "+" on the right, and "@ Reserve username" centred below.
class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader();

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppState>().profile;
    final username = p?.username;
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => openPage(context, const BusinessProfileHubScreen()),
                child: Row(
                  children: [
                    BusinessLogo(path: p?.logoPath, size: context.short ? 58 : 84),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p?.name ?? '', maxLines: 2, overflow: TextOverflow.ellipsis, style: AppText.labelLg.copyWith(fontSize: 16)),
                          const SizedBox(height: 2),
                          Text(p?.phone ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.sub),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            CircleIconBtn(icon: Icons.qr_code_2_rounded, fg: AppColors.primary, tooltip: 'Business QR code', onTap: () => showBusinessQr(context)),
            const SizedBox(width: 8),
            CircleIconBtn(icon: Icons.add_rounded, fg: AppColors.primary, tooltip: 'Add another account', onTap: () => showAccounts(context)),
          ],
        ),
        SizedBox(height: context.short ? 6 : 14),
        Material(
          color: AppColors.primaryTint,
          shape: const StadiumBorder(),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: () => openPage(context, const UsernameScreen()),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 18, vertical: context.short ? 7 : 11),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.alternate_email_rounded, size: 18, color: AppColors.primaryDeep),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      username ?? tr('Reserve username'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.labelMd.copyWith(color: AppColors.primaryDeep, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

void _invite(BuildContext context, BusinessProfile? p) {
  final handle = p?.handle ?? '';
  shareLink(context, 'Chat with ${p?.name ?? 'us'} on IndooChat: https://${handle.isEmpty ? 'indoo.biz' : handle}', subject: 'IndooChat');
}

/// QR code sheet for sharing the business chat link.
void showBusinessQr(BuildContext context) {
  final p = context.read<AppState>().profile;
  showAppSheet<void>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(p?.name ?? '', style: AppText.titleLg.copyWith(fontWeight: FontWeight.w700)),
            Text(p?.handle ?? '', style: AppText.sub),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
              ),
              child: _BusinessQr(data: 'https://${p?.handle ?? 'indoo.biz'}', size: 190),
            ),
            const SizedBox(height: 14),
            Text(tr('Customers scan to start a chat with your business'), style: AppText.sub, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            PrimaryButton(
              label: 'Share Link',
              icon: Icons.share_rounded,
              onPressed: () {
                shareLink(ctx, 'Chat with ${p?.name ?? 'us'} on IndooChat Business: https://${p?.handle ?? ''}', subject: p?.name);
              },
            ),
          ],
        ),
      ),
    ),
  );
}

class _BusinessQr extends StatelessWidget {
  const _BusinessQr({required this.data, required this.size});
  final String data;
  final double size;
  @override
  Widget build(BuildContext context) => QrImageView(
    data: data,
    size: size,
    padding: EdgeInsets.zero,
    eyeStyle: QrEyeStyle(eyeShape: QrEyeShape.square, color: AppColors.ink),
    dataModuleStyle: QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: AppColors.ink),
  );
}

class SettingsSearchScreen extends StatefulWidget {
  const SettingsSearchScreen({super.key});
  @override
  State<SettingsSearchScreen> createState() => _SettingsSearchScreenState();
}

class _SettingsSearchScreenState extends State<SettingsSearchScreen> {
  String _q = '';

  static final _entries = <(IconData, String, String, Widget Function())>[
    (Icons.alternate_email_rounded, 'Username', 'reserve username name link instagram facebook', () => const UsernameScreen()),
    (Icons.storefront_rounded, 'Business profile', 'logo name address hours about category', () => const BusinessProfileHubScreen()),
    (Icons.key_outlined, 'Account', '2-step security pin number email verification delete account report log out logout sign out', () => const AccountScreen()),
    (Icons.lock_outline_rounded, 'Privacy', 'last seen online read receipts blocked block app lock face id timer encryption', () => const PrivacyScreen()),
    (Icons.chat_outlined, 'Chats', 'conversation experience wallpaper background dimming bubble style colour color', () => const ChatsSettingsScreen()),
    (Icons.palette_outlined, 'Appearance', 'theme dark mode light night schedule collection accent colour color', () => const AppearanceScreen()),
    (Icons.label_outline_rounded, 'Lists', 'labels filters sort chats', () => const LabelsScreen()),
    (Icons.event_outlined, 'Events', 'create event invite calendar', () => const EventsScreen()),
    (Icons.facebook_rounded, 'Facebook and Instagram', 'insta social page link', () => const SocialAccountsScreen()),
    (
      Icons.language_rounded,
      'Language Intelligence',
      'translation translate language mode private smart on-demand auto',
      () => const LanguageIntelligenceScreen(),
    ),
    (Icons.download_for_offline_outlined, 'Translation languages', 'download translate offline language packs', () => const TranslationLanguagesScreen()),
    (Icons.workspace_premium_outlined, 'Translation plan', 'premium characters price subscription translate', () => const TranslationPlanScreen()),
    (Icons.public_rounded, 'App Language', 'menus language hindi urdu english change', () => const AppLanguageScreen()),
    (Icons.devices_outlined, 'Linked Devices', 'desktop web indooweb devices', () => const LinkedDevicesScreen()),
    (Icons.notifications_none_rounded, 'Notifications', 'tone ringtone sound vibrate preview alerts orders', () => const NotificationsScreen()),
    (Icons.cloud_done_outlined, 'Storage and data', 'media storage backup download clear data', () => const StorageScreen()),
    (Icons.help_outline_rounded, 'Help and feedback', 'help center faq idea contact support terms privacy policy', () => const HelpScreen()),
    (Icons.storage_rounded, 'Backend Trace (Dev)', 'postgres scylla redis logs', () => const BackendTraceScreen()),
  ];

  @override
  Widget build(BuildContext context) {
    final q = _q.trim().toLowerCase();
    final hits = q.isEmpty ? _entries : _entries.where((e) => '${e.$2} ${tr(e.$2)} ${e.$3}'.toLowerCase().contains(q)).toList();
    return Scaffold(
      appBar: const TopBar(title: 'Search settings'),
      body: PageWidth(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: SearchField(hint: 'Search e.g. PIN, backup, ringtone', autofocus: true, onChanged: (v) => setState(() => _q = v)),
            ),
            Expanded(
              child: hits.isEmpty
                  ? Center(child: Text(tr('No settings match "{0}"', [_q]), style: AppText.sub))
                  : ListView(
                      children: [
                        for (final e in hits)
                          ListTile(
                            leading: Icon(e.$1, color: AppColors.primary),
                            title: Text(tr(e.$2), style: AppText.bodyMd.copyWith(fontWeight: FontWeight.w600)),
                            trailing: Icon(Icons.chevron_right_rounded, color: AppColors.ink3),
                            onTap: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => e.$4())),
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
