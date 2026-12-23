import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_language.dart';
import '../../core/layout/adaptive.dart';
import '../../core/theme/accent_scope.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/language_picker.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';
import '../../data/translation_plan.dart';
import '../../state/app_state.dart';
import '../settings/language_intelligence_screen.dart';
import '../settings/translation_languages_screen.dart';

/// "Translation" sheet for one customer message. Translates on the phone when it can, offers the
/// missing language as a download, and asks before sending the message online.
Future<void> showTranslationSheet(BuildContext context, Message m) {
  return showAppSheet<void>(
    context: context,
    builder: (ctx) => _TranslationSheet(message: m),
  );
}

class _TranslationSheet extends StatefulWidget {
  const _TranslationSheet({required this.message});
  final Message message;

  @override
  State<_TranslationSheet> createState() => _TranslationSheetState();
}

class _TranslationSheetState extends State<_TranslationSheet> {
  bool _downloading = false;
  bool _wholeOriginal = false;
  String? _downloadError;

  Message get _m => widget.message;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  /// Translates at once when that needs nothing from the user.
  void _start() {
    if (!mounted) return;
    final s = context.read<AppState>();
    if (s.translationOf(_m) == null) s.translateMessage(_m);
  }

  Future<void> _download(List<String> names) async {
    final s = context.read<AppState>();
    setState(() {
      _downloading = true;
      _downloadError = null;
    });
    var ok = true;
    for (final p in s.languagePacks.where((p) => names.contains(p.name))) {
      ok = ok && await s.downloadPack(p);
    }
    if (!mounted) return;
    setState(() {
      _downloading = false;
      _downloadError = ok
          ? null
          : s.wifiOnlyDownloads
          ? 'Download needs Wi-Fi. Connect to Wi-Fi or turn off "Download on Wi-Fi only".'
          : 'Download failed. Check your connection and try again.';
    });
    if (ok) _start();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final target = s.targetLanguageFor(_m.conversationId);
    final plan = s.translationPlan(_m);
    final done = s.translationOf(_m);
    final accent = AccentScope.of(context).primary;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const SizedBox(width: 36),
                Expanded(
                  child: Text(
                    tr('Translation'),
                    textAlign: TextAlign.center,
                    style: AppText.titleLg.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                CircleIconBtn(icon: Icons.close_rounded, size: 36, tooltip: 'Close', onTap: () => Navigator.pop(context)),
              ],
            ),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 4,
              children: [
                Icon(s.translationModeIcon, size: 16, color: AppColors.ink2),
                Text(tr('Mode: {0}', [tr(s.translationModeLabel)]), style: AppText.sub),
                TextButton(
                  onPressed: () async {
                    await showTranslationModeSheet(context);
                    _start();
                  },
                  child: Text(tr('Change'), style: AppText.labelMd.copyWith(color: accent)),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: _LanguagePill(
                    label: 'Translate from',
                    value: plan.fromLabel,
                    onTap: () async {
                      final v = await pickLanguage(context, title: 'Customer is writing in', current: plan.from ?? '');
                      if (v == null) return;
                      s.setMessageLanguage(_m, v);
                      _start();
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 24, 8, 0),
                  child: Icon(Icons.arrow_forward_rounded, size: 20, color: AppColors.ink3),
                ),
                Expanded(
                  child: _LanguagePill(
                    label: 'Translate to',
                    value: target,
                    onTap: () async {
                      await showTargetLanguagePicker(context, _m.conversationId);
                      _start();
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(color: AppColors.input, borderRadius: BorderRadius.circular(20)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(tr('Original message'), style: AppText.sub),
                  const SizedBox(height: 6),
                  GestureDetector(
                    onTap: () => setState(() => _wholeOriginal = !_wholeOriginal),
                    child: Text(
                      _m.text,
                      textDirection: directionOf(_m.text),
                      maxLines: _wholeOriginal ? null : 3,
                      overflow: _wholeOriginal ? null : TextOverflow.ellipsis,
                      style: AppText.bodyLg,
                    ),
                  ),
                  Divider(height: 28, color: AppColors.border),
                  ..._body(s, plan, done, target),
                ],
              ),
            ),
            if (done != null) ...[
              const SizedBox(height: 14),
              Text(
                done.by == TranslatedBy.server
                    ? tr("This message was sent to IndooChat's translation service to translate it. Translations may not always be accurate.")
                    : tr(
                        'Translated on your phone. Your messages stay end-to-end encrypted: no one outside this chat, not even IndooChat, can read them. Translations may not always be accurate.',
                      ),
                style: AppText.sub.copyWith(height: 1.4),
              ),
            ],
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: () => openPage(context, const TranslationLanguagesScreen()),
                child: Text(tr('Manage downloaded languages'), style: AppText.labelMd.copyWith(color: accent)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _body(AppState s, TranslationPlan plan, Translation? done, String target) {
    if (_downloading) {
      return [Text(tr('Downloading language to your phone…'), style: AppText.bodyMd), const SizedBox(height: 10), const LinearProgressIndicator()];
    }
    if (done != null) {
      return [
        Text(tr('Translated message'), style: AppText.sub),
        const SizedBox(height: 6),
        SelectableText(done.text, textDirection: directionOf(done.text), style: AppText.bodyLg.copyWith(fontSize: 17, height: 1.4)),
      ];
    }
    final status = s.translationStatusOf(_m);
    if (status == TranslationStatus.working) {
      return [
        Row(
          children: [
            const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
            const SizedBox(width: 10),
            Expanded(child: Text(tr('Translating…'), style: AppText.bodyMd)),
          ],
        ),
      ];
    }
    if (status == TranslationStatus.unsupported) {
      return [
        Text(tr("{0} to {1} can't be translated yet.", [tr(plan.fromLabel), tr(target)]), style: AppText.bodyMd),
      ];
    }
    if (status == TranslationStatus.failed) {
      return [
        Text(tr("Couldn't translate this message. Check your connection and try again."), style: AppText.bodyMd.copyWith(color: AppColors.error)),
        const SizedBox(height: 10),
        OutlineBtn(
          label: 'Try again',
          icon: Icons.refresh_rounded,
          onTap: () {
            s.forgetFailedTranslation(_m); // back to the first step, which may need the user's yes again
            _start();
          },
        ),
      ];
    }
    final names = plan.missing.map(tr).join(tr(' and '));
    return switch (plan.route) {
      TranslationRoute.none => [
        Text(tr('This message is already in {0}.', [tr(target)]), style: AppText.sub),
      ],
      TranslationRoute.onPhone => [Text(tr('Translating…'), style: AppText.bodyMd)],
      TranslationRoute.needsDownload => [
        Text(tr('Download {0} to translate on this phone', [names]), style: AppText.labelLg.copyWith(fontSize: 16)),
        const SizedBox(height: 6),
        Text(tr('About {0} MB. Messages are translated on your phone and never leave it.', [plan.missing.length * 30]), style: AppText.sub),
        if (_downloadError != null) ...[const SizedBox(height: 8), Text(tr(_downloadError!), style: AppText.sub.copyWith(color: AppColors.error))],
        const SizedBox(height: 14),
        PrimaryButton(label: tr('Download {0}', [names]), onPressed: () => _download(plan.missing)),
      ],
      TranslationRoute.onlineOnly => [
        Text(tr('Translate this message online?'), style: AppText.labelLg.copyWith(fontSize: 16)),
        const SizedBox(height: 6),
        Text(tr(plan.reason), style: AppText.bodyMd),
        const SizedBox(height: 8),
        Text(
          tr(
            "Your phone can't translate this message. If you continue, only this one message is processed by IndooChat's servers and may be sent to Google Translate. Your other messages are not sent.",
          ),
          style: AppText.sub.copyWith(height: 1.4),
        ),
        const SizedBox(height: 14),
        PrimaryButton(label: 'Translate this message online', icon: Icons.cloud_outlined, onPressed: () => s.translateMessage(_m, askedOnline: true)),
        const SizedBox(height: 4),
        TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancel'))),
      ],
    };
  }
}

class _LanguagePill extends StatelessWidget {
  const _LanguagePill({required this.label, required this.value, required this.onTap});
  final String label;
  final String value;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(tr(label), style: AppText.sub),
      const SizedBox(height: 8),
      Material(
        color: AppColors.input,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            child: Text(
              tr(value),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.bodyMd.copyWith(fontWeight: FontWeight.w600, fontSize: 15),
            ),
          ),
        ),
      ),
    ],
  );
}

/// "Translate Customer Chat To" picker (per conversation).
Future<void> showTargetLanguagePicker(BuildContext context, String conversationId) async {
  final s = context.read<AppState>();
  final l = await pickLanguage(context, title: 'Translate Customer Chat To', current: s.targetLanguageFor(conversationId));
  if (l == null) return;
  s.setChatTargetLanguage(conversationId, l);
  if (context.mounted) showToast(context, tr('Chat will translate to {0}', [l]));
}
