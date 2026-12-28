import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_language.dart';
import '../../core/layout/adaptive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/language_picker.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/languages.dart';
import '../../state/app_state.dart';
import 'translation_languages_screen.dart';
import 'translation_plan_screen.dart';

/// Settings → Language Intelligence: how customer messages are translated, and to which language.
class LanguageIntelligenceScreen extends StatelessWidget {
  const LanguageIntelligenceScreen({super.key});

  Future<void> _pickLanguage(BuildContext context) async {
    final s = context.read<AppState>();
    final l = await pickLanguage(context, title: 'Target Language', current: s.businessLanguage);
    if (l != null) s.setBusinessLanguage(l);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: const TopBar(title: 'Language Intelligence', center: true),
      body: PageWidth(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
          children: [
            Center(
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), shape: BoxShape.circle),
                child: Icon(Icons.translate_rounded, size: 48, color: AppColors.primary),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              tr('Translation Intelligence'),
              textAlign: TextAlign.center,
              style: AppText.titleXl.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              tr('Select how IndooChat handles your conversations. Every message, every voice, in your native tongue.'),
              textAlign: TextAlign.center,
              style: AppText.bodyMd.copyWith(color: AppColors.ink3, height: 1.45),
            ),
            const SizedBox(height: 36),
            const TranslationModePicker(),
            const SizedBox(height: 28),
            const Padding(padding: EdgeInsetsDirectional.only(start: 8, bottom: 10), child: SmallCaps('My language')),
            Material(
              color: AppColors.input.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(24),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  _LanguageRow(
                    icon: Icons.translate_rounded,
                    title: 'Translate to',
                    value: languageNamed(s.businessLanguage)?.native ?? s.businessLanguage,
                    onTap: () => _pickLanguage(context),
                  ),
                  Divider(indent: 54, height: 1, color: AppColors.border),
                  _LanguageRow(
                    icon: Icons.sim_card_download_outlined,
                    title: 'Translation languages',
                    value: 'On this phone',
                    onTap: () => openPage(context, const TranslationLanguagesScreen()),
                  ),
                  Divider(indent: 54, height: 1, color: AppColors.border),
                  _LanguageRow(
                    icon: Icons.workspace_premium_outlined,
                    title: 'Translation plan',
                    value: '45,000 characters / month',
                    onTap: () => openPage(context, const TranslationPlanScreen()),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 36),
            const _EncryptionNote(),
          ],
        ),
      ),
    );
  }
}

/// "How should messages be translated?": Private, On-demand or Smart. Also shown as a sheet in chats.
class TranslationModePicker extends StatelessWidget {
  const TranslationModePicker({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    Widget option(String id, IconData icon, String title, String description, {String? badge, String? note}) => _ModeCard(
      icon: icon,
      title: title,
      badge: badge,
      description: description,
      note: note,
      selected: s.translationMode == id,
      onTap: () => s.setTranslationMode(id),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(tr('How should messages be translated?'), style: AppText.labelLg.copyWith(fontSize: 16)),
        const SizedBox(height: 12),
        option(
          'private',
          Icons.lock_outline_rounded,
          'Private Mode',
          'Messages stay on your phone. Nothing is translated automatically. Tap a message when you want to translate it.',
          badge: 'Default',
        ),
        const SizedBox(height: 10),
        option(
          'on_demand',
          Icons.touch_app_outlined,
          'On-demand',
          "Nothing is translated automatically. When your phone can't translate a message you tapped, we ask before sending that one message online.",
        ),
        const SizedBox(height: 10),
        option(
          'smart',
          Icons.auto_awesome_outlined,
          'Smart Mode',
          'New messages are translated automatically as they arrive. This may use secure cloud processing.',
          note: "In Smart Mode, messages are processed by IndooChat's servers and may be sent to Google Translate. They stay encrypted in transit.",
        ),
      ],
    );
  }
}

/// The same choice from inside a chat.
Future<void> showTranslationModeSheet(BuildContext context) => showAppSheet<void>(
  context: context,
  builder: (_) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(tr('Translation mode'), style: AppText.titleLg),
          const SizedBox(height: 16),
          const TranslationModePicker(),
        ],
      ),
    ),
  ),
);

class _ModeCard extends StatelessWidget {
  const _ModeCard({required this.icon, required this.title, required this.description, required this.selected, required this.onTap, this.badge, this.note});
  final IconData icon;
  final String title;
  final String description;
  final String? badge;
  final String? note;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.primary;
    return Semantics(
      button: true,
      inMutuallyExclusiveGroup: true,
      selected: selected,
      child: Material(
        color: AppColors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: selected ? accent : AppColors.border, width: selected ? 2 : 1),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: selected ? accent : AppColors.ink2),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(tr(title), style: AppText.labelLg),
                          if (badge != null)
                            Text(
                              tr(badge!),
                              style: AppText.labelSm.copyWith(color: accent, fontWeight: FontWeight.w600),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(tr(description), style: AppText.sub.copyWith(fontSize: 13, height: 1.45)),
                      if (note != null) ...[
                        const SizedBox(height: 6),
                        Text(tr(note!), style: AppText.sub.copyWith(fontSize: 12, height: 1.45, fontStyle: FontStyle.italic)),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(width: 20, child: selected ? Icon(Icons.check_circle_rounded, color: accent, size: 20) : null),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LanguageRow extends StatelessWidget {
  const _LanguageRow({required this.icon, required this.title, required this.value, required this.onTap});
  final IconData icon;
  final String title;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Row(
        children: [
          Icon(icon, size: 22, color: AppColors.ink2),
          const SizedBox(width: 16),
          Expanded(
            child: Text(tr(title), style: AppText.bodyLg.copyWith(fontWeight: FontWeight.w600, fontSize: 15.5)),
          ),
          const SizedBox(width: 10),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 150),
            child: Text(
              tr(value),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.bodyMd.copyWith(color: AppColors.primary, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 6),
          Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.ink3),
        ],
      ),
    ),
  );
}

class _EncryptionNote extends StatelessWidget {
  const _EncryptionNote();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      color: AppColors.input.withValues(alpha: 0.35),
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.shield_outlined, size: 20, color: AppColors.primary),
            const SizedBox(width: 12),
            Expanded(child: Text(tr('End-to-End Encryption Note'), style: AppText.labelLg.copyWith(fontSize: 14))),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          tr('IndooChat ensures maximum security for your conversations. However, please note:'),
          style: AppText.sub.copyWith(fontSize: 12, fontWeight: FontWeight.w700, height: 1.5),
        ),
        const SizedBox(height: 12),
        for (final (icon, text) in const [
          (Icons.visibility_off_outlined, 'In Private Mode, messages are fully encrypted until you manually tap to translate.'),
          (
            Icons.error_outline_rounded,
            'Translating any message requires temporary processing. End-to-end encryption is bypassed only for that specific message to perform the translation.',
          ),
          (Icons.memory_rounded, 'Smart Mode provides continuous translation by securely processing messages as they arrive.'),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(icon, size: 14, color: AppColors.ink3),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(tr(text), style: AppText.sub.copyWith(fontSize: 12, color: AppColors.ink3, height: 1.5)),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}
