import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_language.dart';
import '../../core/layout/adaptive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/language_picker.dart';
import '../../core/widgets/widgets.dart';
import '../../state/app_state.dart';
import 'link_device_screen.dart';
import 'language_intelligence_screen.dart';

class LinkedDevicesScreen extends StatelessWidget {
  const LinkedDevicesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: const TopBar(title: 'Linked Devices & AI Translation'),
      body: PageWidth(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SectionCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.devices_rounded, color: AppColors.primary),
                      const SizedBox(width: 10),
                      Expanded(child: Text(tr('Linked Devices ({0}/4 Active)', [s.linkedDevices.length]), style: AppText.labelLg)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(tr('Use IndooChat Business on desktop browsers with E2EE sync.'), style: AppText.sub),
                  const SizedBox(height: 14),
                  PrimaryButton(
                    label: 'Link a Device (Scan QR)',
                    icon: Icons.qr_code_scanner_rounded,
                    onPressed: s.linkedDevices.length >= 4 ? null : () => openFullScreen(context, const LinkDeviceScreen()),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SectionCard(
              child: Column(
                children: [
                  if (s.linkedDevices.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(tr('No devices linked yet. Tap "Link a Device" and scan the QR on web.indoochat.biz.'), style: AppText.sub),
                    ),
                  for (final d in s.linkedDevices)
                    ListTile(
                      leading: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(color: AppColors.input, shape: BoxShape.circle),
                        child: Icon(d.icon, color: AppColors.ink2),
                      ),
                      title: Text(d.name, style: AppText.labelLg.copyWith(fontSize: 15)),
                      subtitle: Text(
                        tr(d.status),
                        style: AppText.labelXs.copyWith(color: d.status.startsWith('Active') ? AppColors.onlineText : AppColors.ink3),
                      ),
                      trailing: IconButton(
                        tooltip: tr('Log out device'),
                        icon: Icon(Icons.logout_rounded, color: AppColors.ink3),
                        onPressed: () async {
                          final ok = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              backgroundColor: AppColors.surface,
                              title: Text(tr('Log out device?')),
                              content: Text(tr('{0} will stop receiving business chats.', [d.name])),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('Cancel'))),
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, true),
                                  child: Text(tr('Log out'), style: TextStyle(color: AppColors.destructive)),
                                ),
                              ],
                            ),
                          );
                          if (ok == true && context.mounted) {
                            s.toggle(() => s.linkedDevices.remove(d));
                            showToast(context, tr('Logged out {0}', [d.name]), icon: Icons.logout_rounded);
                          }
                        },
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SectionCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    onTap: () async {
                      final v = await pickLanguage(context, title: 'Default business language', current: s.businessLanguage);
                      if (v != null) s.setBusinessLanguage(v);
                    },
                    child: Row(
                      children: [
                        Expanded(child: Text(tr('Default Business Language'), style: AppText.labelLg.copyWith(fontSize: 15))),
                        Text(tr(s.businessLanguage), style: AppText.labelMd.copyWith(color: AppColors.primary)),
                        Icon(Icons.chevron_right_rounded, color: AppColors.ink3, size: 20),
                      ],
                    ),
                  ),
                  const Divider(height: 24),
                  InkWell(
                    onTap: () => openPage(context, const LanguageIntelligenceScreen()),
                    child: Row(
                      children: [
                        Expanded(child: Text(tr('Language Intelligence'), style: AppText.labelLg.copyWith(fontSize: 15))),
                        Text(tr(s.translationModeLabel), style: AppText.labelMd.copyWith(color: AppColors.primary)),
                        Icon(Icons.chevron_right_rounded, color: AppColors.ink3, size: 20),
                      ],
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
}
