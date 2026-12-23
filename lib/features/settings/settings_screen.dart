import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/l10n/app_language.dart';
import '../../core/layout/adaptive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../state/app_state.dart';
import '../../core/media/media.dart';
import '../home/home_shell.dart';
import '../onboarding/phone_login_screen.dart';
import 'app_language_screen.dart';
import 'backend_trace_screen.dart';
import 'business_profile_hub_screen.dart';
import 'chats_settings_screen.dart';
import 'linked_devices_screen.dart';
import 'language_intelligence_screen.dart';
import 'settings_pages.dart';
import 'translation_languages_screen.dart';
import 'translation_plan_screen.dart';

/// Tab 5 — Settings. `standalone` = pushed from the "+" menu (shows back).
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, this.standalone = false});
  final bool standalone;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final p = s.profile;
    void push(Widget w) => openPage(context, w);

    final body = ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        if (!standalone)
          TabHeader(
            title: 'Settings',
            actions: [CircleIconBtn(icon: Icons.search_rounded, tooltip: 'Search settings', onTap: () => push(const SettingsSearchScreen()))],
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: SectionCard(
            child: InkWell(
              onTap: () => push(const BusinessProfileHubScreen()),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    BusinessLogo(path: p?.logoPath, size: 60),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(p?.name ?? '', style: AppText.labelLg.copyWith(fontSize: 16.5), overflow: TextOverflow.ellipsis),
                              ),
                              if (p?.verified ?? false) ...[const SizedBox(width: 4), Icon(Icons.verified_rounded, color: AppColors.primary, size: 18)],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(tr('{0} · Open Now', [p?.phone ?? s.phone]), style: AppText.sub),
                        ],
                      ),
                    ),
                    CircleIconBtn(icon: Icons.qr_code_2_rounded, fg: AppColors.primary, tooltip: 'Business QR code', onTap: () => showBusinessQr(context)),
                  ],
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          child: SectionCard(
            child: Column(
              children: [
                NavRow(
                  icon: Icons.business_center_outlined,
                  iconBg: AppColors.primaryTint,
                  iconColor: AppColors.primary,
                  title: 'Business Tools',
                  subtitle: 'Catalog, Greeting/Away, Quick Replies',
                  onTap: () {
                    if (standalone) Navigator.pop(context);
                    HomeShell.switchTab(context, 3);
                  },
                ),
                NavRow(
                  icon: Icons.key_outlined,
                  title: 'Account & 2-Step PIN',
                  subtitle: 'Security, Verification, Delete Account',
                  onTap: () => push(const AccountScreen()),
                ),
                NavRow(
                  icon: Icons.lock_outline_rounded,
                  title: 'Privacy & E2EE',
                  subtitle: 'Blocked Contacts, App Lock (Face ID)',
                  onTap: () => push(const PrivacyScreen()),
                ),
                NavRow(
                  icon: Icons.chat_outlined,
                  title: 'Conversation Experience',
                  subtitle: 'Theme, wallpaper, bubble style',
                  onTap: () => push(const ChatsSettingsScreen()),
                ),
                NavRow(
                  icon: Icons.language_rounded,
                  iconBg: AppColors.translationBg,
                  iconColor: AppColors.translationText,
                  title: 'Language Intelligence',
                  subtitle: 'Universal translation engine and voice layers',
                  onTap: () => push(const LanguageIntelligenceScreen()),
                ),
                NavRow(
                  icon: Icons.workspace_premium_outlined,
                  title: 'Translation plan',
                  subtitle: '45,000 characters / month',
                  onTap: () => push(const TranslationPlanScreen()),
                ),
                NavRow(
                  icon: Icons.public_rounded,
                  title: 'App Language',
                  subtitle: 'Change the language of the application',
                  onTap: () => push(const AppLanguageScreen()),
                ),
                NavRow(
                  icon: Icons.devices_outlined,
                  title: 'Linked Devices & Lists',
                  subtitle: tr('IndooWeb Desktop ({0} active)', [s.linkedDevices.length]),
                  onTap: () => push(const LinkedDevicesScreen()),
                ),
                NavRow(
                  icon: Icons.notifications_none_rounded,
                  title: 'Notifications',
                  subtitle: 'Customer alerts & custom ringtones',
                  onTap: () => push(const NotificationsScreen()),
                ),
                NavRow(
                  icon: Icons.cloud_done_outlined,
                  title: 'Storage & Cloud Backup',
                  subtitle: 'R2 Media & Encrypted Backup',
                  onTap: () => push(const StorageScreen()),
                ),
                NavRow(
                  icon: Icons.help_outline_rounded,
                  title: 'Help & Support',
                  subtitle: 'Business Verification FAQ',
                  showDivider: false,
                  onTap: () => push(const HelpScreen()),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          child: SectionCard(
            child: Column(
              children: [
                NavRow(
                  icon: Icons.storage_rounded,
                  iconBg: AppColors.soft(const Color(0xFFFFF3E0)),
                  iconColor: AppColors.pending,
                  title: 'Backend Trace (Dev)',
                  subtitle: 'See PostgreSQL / ScyllaDB / Redis calls',
                  onTap: () => push(const BackendTraceScreen()),
                ),
                NavRow(
                  icon: Icons.logout_rounded,
                  iconBg: AppColors.oosBg,
                  iconColor: AppColors.destructive,
                  title: 'Log out',
                  showDivider: false,
                  trailing: const SizedBox.shrink(),
                  onTap: () {
                    s.logout();
                    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const PhoneLoginScreen()), (_) => false);
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Center(child: Text(tr('IndooChat Business · v0.1.0'), style: AppText.labelXs)),
      ],
    );

    if (standalone) {
      return Scaffold(
        appBar: const TopBar(title: 'Settings'),
        body: PageWidth(child: body),
      );
    }
    return SafeArea(bottom: false, child: body);
  }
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
    (Icons.storefront_rounded, 'Business profile', 'logo name address hours about category', () => const BusinessProfileHubScreen()),
    (Icons.key_outlined, 'Account & 2-Step PIN', 'security pin number email verification delete account report', () => const AccountScreen()),
    (
      Icons.lock_outline_rounded,
      'Privacy & E2EE',
      'last seen online read receipts blocked block app lock face id timer encryption',
      () => const PrivacyScreen(),
    ),
    (
      Icons.chat_outlined,
      'Conversation Experience',
      'chats theme dark mode light night schedule collection accent colour color wallpaper background dimming bubble style',
      () => const ChatsSettingsScreen(),
    ),
    (
      Icons.language_rounded,
      'Language Intelligence',
      'translation translate language mode private smart on-demand auto',
      () => const LanguageIntelligenceScreen(),
    ),
    (Icons.download_for_offline_outlined, 'Translation languages', 'download translate offline language packs', () => const TranslationLanguagesScreen()),
    (Icons.workspace_premium_outlined, 'Translation plan', 'premium characters price subscription translate', () => const TranslationPlanScreen()),
    (Icons.public_rounded, 'App Language', 'menus language hindi urdu english change', () => const AppLanguageScreen()),
    (Icons.devices_outlined, 'Linked Devices', 'desktop web indooweb devices lists', () => const LinkedDevicesScreen()),
    (Icons.notifications_none_rounded, 'Notifications', 'tone ringtone sound vibrate preview alerts orders', () => const NotificationsScreen()),
    (Icons.cloud_done_outlined, 'Storage & Cloud Backup', 'media storage backup download clear data', () => const StorageScreen()),
    (Icons.help_outline_rounded, 'Help & Support', 'faq contact support terms privacy policy', () => const HelpScreen()),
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
