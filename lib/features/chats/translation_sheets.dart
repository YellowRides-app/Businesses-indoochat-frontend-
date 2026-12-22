import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/accent_scope.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';
import '../../state/app_state.dart';
import '../settings/offline_packs_screen.dart';
import '../settings/settings_pages.dart' show pickOne;
import '../settings/translation_modes_screen.dart';

/// Per-message translation sheet (from / to, original + translated text).
Future<void> showTranslationSheet(BuildContext context, String conversationId, Message m) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => _TranslationSheet(conversationId: conversationId, message: m),
  );
}

class _TranslationSheet extends StatelessWidget {
  const _TranslationSheet({required this.conversationId, required this.message});
  final String conversationId;
  final Message message;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final target = s.targetLanguageFor(conversationId);
    final from = message.originalLanguage ?? 'Auto';
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text('Translation', style: AppText.titleXl)),
                CircleIconBtn(icon: Icons.close_rounded, size: 36, onTap: () => Navigator.pop(context)),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Text('Mode: ${s.translationModeLabel} · ', style: AppText.sub),
                GestureDetector(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TranslationModesScreen())),
                  child: Text('Change', style: AppText.labelMd.copyWith(color: AccentScope.of(context).primary)),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _LangBox(
                    text: 'Translate from $from${message.originalLanguage == null ? ' (Detected)' : ''}',
                    onTap: () async {
                      final v = await pickOne(context, title: 'Customer is writing in', options: [for (final l in s.languagePacks) l.name], current: from);
                      if (v == null) return;
                      s.updateSettings(() => message.originalLanguage = v);
                    },
                  ),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Icon(Icons.swap_horiz_rounded, color: AppColors.ink3),
                ),
                Expanded(
                  child: _LangBox(text: 'To $target', onTap: () => showTargetLanguagePicker(context, conversationId)),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _TextCard(title: 'Original · $from', text: message.originalText ?? message.text, bg: AppColors.input, fg: AppColors.ink),
            const SizedBox(height: 10),
            _TextCard(title: 'Translated · $target', text: message.text, bg: AppColors.translationBg, fg: AppColors.translationText),
            const SizedBox(height: 16),
            PrimaryButton(
              label: 'Apply to Chat',
              onPressed: () {
                Navigator.pop(context);
                showToast(context, 'Translation language updated');
              },
            ),
            const SizedBox(height: 10),
            OutlineBtn(
              label: 'Download $from for Offline',
              icon: Icons.cloud_download_outlined,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const OfflinePacksScreen())),
            ),
          ],
        ),
      ),
    );
  }
}

class _LangBox extends StatelessWidget {
  const _LangBox({required this.text, required this.onTap});
  final String text;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.input,
    borderRadius: BorderRadius.circular(14),
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        height: 54,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.centerLeft,
        child: Text(text, maxLines: 2, style: AppText.labelMd),
      ),
    ),
  );
}

class _TextCard extends StatelessWidget {
  const _TextCard({required this.title, required this.text, required this.bg, required this.fg});
  final String title;
  final String text;
  final Color bg;
  final Color fg;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SmallCaps(title, color: fg.withValues(alpha: 0.75)),
        const SizedBox(height: 6),
        Text(text, style: AppText.bodyLg.copyWith(color: fg, height: 1.4)),
      ],
    ),
  );
}

/// "Translate Customer Chat To" picker (per conversation).
Future<void> showTargetLanguagePicker(BuildContext context, String conversationId) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => _TargetPicker(conversationId: conversationId),
  );
}

class _TargetPicker extends StatefulWidget {
  const _TargetPicker({required this.conversationId});
  final String conversationId;
  @override
  State<_TargetPicker> createState() => _TargetPickerState();
}

class _TargetPickerState extends State<_TargetPicker> {
  static const langs = [
    ('English', 'English'),
    ('اردو — Urdu', 'Urdu'),
    ('हिन्दी — Hindi', 'Hindi'),
    ('العربية — Arabic', 'Arabic'),
    ('தமிழ் — Tamil', 'Tamil'),
    ('বাংলা — Bengali', 'Bengali'),
    ('ગુજરાતી — Gujarati', 'Gujarati'),
  ];
  late String _sel = context.read<AppState>().targetLanguageFor(widget.conversationId);
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final list = langs.where((l) => l.$1.toLowerCase().contains(_q.toLowerCase())).toList();
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Translate Customer Chat To', style: AppText.titleXl.copyWith(fontSize: 20)),
            const SizedBox(height: 12),
            SearchField(hint: 'Search language...', onChanged: (v) => setState(() => _q = v)),
            const SizedBox(height: 8),
            for (final l in list)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                title: Text(l.$1, style: AppText.bodyLg.copyWith(fontWeight: l.$2 == _sel ? FontWeight.w700 : FontWeight.w500)),
                trailing: l.$2 == _sel ? Icon(Icons.check_rounded, color: AccentScope.of(context).primary) : null,
                onTap: () => setState(() => _sel = l.$2),
              ),
            const SizedBox(height: 8),
            PrimaryButton(
              label: 'Save Language',
              onPressed: () {
                context.read<AppState>().setChatTargetLanguage(widget.conversationId, _sel);
                Navigator.pop(context);
                showToast(context, 'Chat will translate to $_sel');
              },
            ),
          ],
        ),
      ),
    );
  }
}
