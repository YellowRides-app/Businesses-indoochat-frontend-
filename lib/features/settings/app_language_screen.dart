import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_language.dart';
import '../../core/layout/adaptive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';

/// Settings → App Language: the language of the app's own menus and buttons.
class AppLanguageScreen extends StatefulWidget {
  const AppLanguageScreen({super.key});

  @override
  State<AppLanguageScreen> createState() => _AppLanguageScreenState();
}

class _AppLanguageScreenState extends State<AppLanguageScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final rows = appLanguages.where((l) => l.matches(_q)).toList();
    return Scaffold(
      appBar: const TopBar(title: 'App Language'),
      body: PageWidth(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: SearchField(hint: 'Search languages...', onChanged: (v) => setState(() => _q = v)),
            ),
            Expanded(
              child: rows.isEmpty
                  ? Center(child: Text(tr('No language matches "{0}"', [_q]), style: AppText.sub))
                  : ListView.separated(
                      padding: EdgeInsets.only(top: 4, bottom: 16 + MediaQuery.paddingOf(context).bottom),
                      itemCount: rows.length,
                      separatorBuilder: (_, _) => Divider(height: 1, indent: 72, color: AppColors.border.withValues(alpha: 0.6)),
                      itemBuilder: (_, i) => _LanguageTile(rows[i]),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LanguageTile extends StatelessWidget {
  const _LanguageTile(this.language);
  final AppLanguage language;

  @override
  Widget build(BuildContext context) {
    final selected = AppLocale.instance.language == language;
    final accent = AppColors.primary;
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: Material(
        color: selected ? accent.withValues(alpha: 0.05) : Colors.transparent,
        child: InkWell(
          onTap: () => AppLocale.instance.choose(language),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: selected ? accent.withValues(alpha: 0.1) : AppColors.input, shape: BoxShape.circle),
                  child: ExcludeSemantics(child: Text(language.flag, style: const TextStyle(fontSize: 22))),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        language.native,
                        style: AppText.bodyLg.copyWith(
                          fontSize: 15,
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                          color: selected ? accent : AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        language.name.toUpperCase(),
                        style: AppText.sub.copyWith(fontSize: 12, fontWeight: FontWeight.w500, letterSpacing: 0.5, color: AppColors.ink3),
                      ),
                    ],
                  ),
                ),
                if (selected)
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
                    child: const Icon(Icons.check_rounded, size: 14, color: Colors.white),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
