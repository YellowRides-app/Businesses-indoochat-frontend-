import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_language.dart';
import '../../core/layout/adaptive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';
import '../../state/app_state.dart';
import '../../core/media/media.dart';
import 'settings_pages.dart';
import '../onboarding/profile_setup_screen.dart';
import '../tools/social_account_screen.dart';
import 'linked_devices_screen.dart';
import 'settings_screen.dart';
import 'language_intelligence_screen.dart';

class BusinessProfileHubScreen extends StatelessWidget {
  const BusinessProfileHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final p = s.profile;
    void push(Widget w) => openPage(context, w);
    return Scaffold(
      appBar: TopBar(
        title: 'Business Profile',
        actions: [
          CircleIconBtn(icon: Icons.qr_code_2_rounded, tooltip: 'Show business QR code', onTap: () => showBusinessQr(context)),
          CircleIconBtn(icon: Icons.edit_outlined, tooltip: 'Edit business profile', onTap: () => push(const ProfileSetupScreen(editMode: true))),
        ],
      ),
      body: PageWidth(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Center(
              child: GestureDetector(
                onTap: () async {
                  final c = await choosePhoto(context, title: 'Business logo', canRemove: p?.logoPath != null);
                  if (c != null) s.setLogo(c.removed ? null : c.path);
                },
                child: Stack(
                  children: [
                    BusinessLogo(path: p?.logoPath, size: 96, shadow: true),
                    PositionedDirectional(
                      end: 0,
                      bottom: 0,
                      child: Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.surface, width: 2),
                        ),
                        child: const Icon(Icons.photo_camera_rounded, color: Colors.white, size: 15),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(p?.name ?? '', style: AppText.titleXl, textAlign: TextAlign.center),
                ),
                if (p?.verified ?? false) ...[const SizedBox(width: 6), Icon(Icons.verified_rounded, color: AppColors.primary)],
              ],
            ),
            const SizedBox(height: 4),
            Text(tr('{0} · Open Now', [p?.category.split(' ').take(3).join(' ') ?? '']), style: AppText.sub, textAlign: TextAlign.center),
            const SizedBox(height: 4),
            Text(
              p?.handle ?? '',
              style: AppText.labelMd.copyWith(color: AppColors.primary),
              textAlign: TextAlign.center,
            ),
            if ((p?.about ?? '').isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                p!.about,
                style: AppText.bodyMd.copyWith(color: AppColors.ink2),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 18),
            Row(
              children: [
                _Stat(value: '${s.customerChats.length}', label: 'Active Leads'),
                const SizedBox(width: 10),
                _Stat(value: '${s.products.length}', label: 'Catalog Items'),
                const SizedBox(width: 10),
                _Stat(value: s.translatedPercent == null ? '—' : '${s.translatedPercent}%', label: 'Translated'),
              ],
            ),
            const SizedBox(height: 16),
            SectionCard(
              child: Column(
                children: [
                  NavRow(
                    icon: Icons.schedule_rounded,
                    title: 'Operating Hours',
                    subtitle: tr(p?.hours ?? ''),
                    onTap: () => push(const ProfileSetupScreen(editMode: true)),
                  ),
                  NavRow(
                    icon: Icons.location_on_outlined,
                    title: 'Store Address',
                    subtitle: (p?.address ?? '').isEmpty ? 'Not added yet' : p!.address,
                    onTap: () => push(const ProfileSetupScreen(editMode: true)),
                  ),
                  for (final MapEntry(key: network, value: username) in (p?.social ?? const <SocialNetwork, String>{}).entries)
                    NavRow(icon: network.icon, title: network.title, subtitle: '@$username', onTap: () => openSocial(context, network, username)),
                  NavRow(
                    icon: Icons.devices_outlined,
                    title: 'Linked Devices (IndooWeb)',
                    subtitle: tr('{0} desktop sessions active', [s.linkedDevices.length]),
                    onTap: () => push(const LinkedDevicesScreen()),
                  ),
                  NavRow(
                    icon: Icons.translate_rounded,
                    title: 'Language Intelligence',
                    subtitle: tr('Translate to {0} · {1}', [tr(s.businessLanguage), tr(s.translationModeLabel)]),
                    onTap: () => push(const LanguageIntelligenceScreen()),
                  ),
                  NavRow(
                    icon: Icons.shield_outlined,
                    title: 'Security & 2-Step PIN',
                    subtitle: 'Signal E2EE + Face ID Lock',
                    showDivider: false,
                    onTap: () => push(const AccountScreen()),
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

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});
  final String value;
  final String label;
  @override
  Widget build(BuildContext context) => Expanded(
    child: SectionCard(
      color: AppColors.soft(const Color(0xFFF1F5F6)),
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        children: [
          Text(value, style: AppText.titleXl.copyWith(color: AppColors.primary, fontSize: 20)),
          const SizedBox(height: 2),
          Text(tr(label), style: AppText.labelXs.copyWith(fontSize: 11.5)),
        ],
      ),
    ),
  );
}
