import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/layout/adaptive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../state/app_state.dart';
import 'offline_packs_screen.dart';

class TranslationModesScreen extends StatelessWidget {
  const TranslationModesScreen({super.key});

  void _pickLanguage(BuildContext context) {
    final s = context.read<AppState>();
    showAppSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Translate incoming messages to', style: AppText.titleLg),
            for (final l in ['English', 'Hindi', 'Urdu', 'Arabic', 'Tamil', 'Gujarati'])
              ListTile(
                title: Text(l),
                trailing: l == s.businessLanguage ? Icon(Icons.check_rounded, color: AppColors.primary) : null,
                onTap: () {
                  s.setBusinessLanguage(l);
                  Navigator.pop(ctx);
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final downloaded = s.languagePacks.where((p) => p.downloaded).length;
    return Scaffold(
      appBar: const TopBar(title: 'Translation'),
      body: PageWidth(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(color: AppColors.translationBg, shape: BoxShape.circle),
                  child: Icon(Icons.translate_rounded, color: AppColors.translationText),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Translation Intelligence', style: AppText.labelLg.copyWith(fontSize: 17)),
                      Text('Select how IndooChat Business translates customer messages', style: AppText.sub),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _ModeCard(
              icon: Icons.lock_outline_rounded,
              title: 'Private Mode',
              badge: 'Default',
              desc: 'Translates offline on your phone. Messages never leave your device.',
              selected: s.translationMode == 'private',
              onTap: () => s.setTranslationMode('private'),
            ),
            _ModeCard(
              icon: Icons.touch_app_outlined,
              title: 'On-Demand Mode',
              desc: 'Translate only when you tap a customer message.',
              selected: s.translationMode == 'on_demand',
              onTap: () => s.setTranslationMode('on_demand'),
            ),
            _ModeCard(
              icon: Icons.auto_awesome_outlined,
              title: 'Smart Mode',
              desc: 'Uses IndooChat Cloud AI for Indian & regional languages (Urdu, Hindi, Tamil, Arabic). Best accuracy for business chats.',
              selected: s.translationMode == 'smart',
              onTap: () => s.setTranslationMode('smart'),
            ),
            const SizedBox(height: 10),
            const SmallCaps('My language'),
            const SizedBox(height: 8),
            SectionCard(
              child: Column(
                children: [
                  ListTile(
                    title: Text('Translate incoming messages to', style: AppText.bodyMd.copyWith(fontWeight: FontWeight.w600)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(s.businessLanguage, style: AppText.labelMd.copyWith(color: AppColors.primary)),
                        Icon(Icons.chevron_right_rounded, color: AppColors.ink3),
                      ],
                    ),
                    onTap: () => _pickLanguage(context),
                  ),
                  const Divider(),
                  ListTile(
                    title: Text('Translation languages', style: AppText.bodyMd.copyWith(fontWeight: FontWeight.w600)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('On this phone ($downloaded)', style: AppText.labelMd.copyWith(color: AppColors.ink2)),
                        Icon(Icons.chevron_right_rounded, color: AppColors.ink3),
                      ],
                    ),
                    onTap: () => openPage(context, const OfflinePacksScreen()),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppColors.paidBg, borderRadius: BorderRadius.circular(14)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.verified_user_outlined, color: AppColors.paid),
                      const SizedBox(width: 8),
                      Text('End-to-End Encryption Note', style: AppText.labelLg.copyWith(color: AppColors.paid, fontSize: 14)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  for (final t in [
                    'Private & On-Demand modes run 100% locally on your phone.',
                    'Smart Mode sends only the selected text over TLS without storing logs.',
                    'Your E2EE keys and customer media never leave your device.',
                  ])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text('•  $t', style: AppText.labelXs.copyWith(color: AppColors.vivid(const Color(0xFF1B5E20)), fontSize: 12.5)),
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

class _ModeCard extends StatelessWidget {
  const _ModeCard({required this.icon, required this.title, required this.desc, required this.selected, required this.onTap, this.badge});
  final IconData icon;
  final String title;
  final String desc;
  final String? badge;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: selected ? AppColors.primaryWash : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: selected ? AppColors.primary : AppColors.border, width: selected ? 1.6 : 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: selected ? AppColors.primary : AppColors.ink2),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(title, style: AppText.labelLg.copyWith(fontSize: 15)),
                          if (badge != null) ...[const SizedBox(width: 6), LabelChip(text: badge!, fg: AppColors.primaryDeep, bg: AppColors.primaryTint)],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(desc, style: AppText.sub),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? AppColors.primary : Colors.transparent,
                    border: Border.all(color: selected ? AppColors.primary : AppColors.ink3, width: 2),
                  ),
                  child: selected ? const Icon(Icons.check_rounded, size: 15, color: Colors.white) : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
