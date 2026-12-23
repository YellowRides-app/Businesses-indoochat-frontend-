import 'package:material_ui/material_ui.dart';

import '../l10n/app_language.dart';
import '../../data/models/languages.dart';
import '../layout/adaptive.dart';
import '../theme/accent_scope.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'widgets.dart';

/// Bottom sheet with every language and a search field. Returns the chosen language's name.
Future<String?> pickLanguage(BuildContext context, {required String title, required String current}) => showAppSheet<String>(
  context: context,
  scroll: false,
  builder: (_) => _LanguageSheet(title: title, current: current),
);

final _aToZ = [...languages]..sort((a, b) => a.name.compareTo(b.name));

/// What the first language list (setting up the app) shows for [query]: rows, with a heading above each group while not searching.
/// Entries are a [Language] or a heading ([String]).
List<Object> languageRows(String query) {
  if (query.trim().isNotEmpty) return languages.where((l) => l.matches(query)).toList();
  return ['IndooChat languages', ...languages.take(mainLanguageCount), 'More languages', ...languages.skip(mainLanguageCount)];
}

class _LanguageSheet extends StatefulWidget {
  const _LanguageSheet({required this.title, required this.current});
  final String title;
  final String current;

  @override
  State<_LanguageSheet> createState() => _LanguageSheetState();
}

class _LanguageSheetState extends State<_LanguageSheet> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final q = _q.trim().toLowerCase();
    bool starts(Language l) => l.name.toLowerCase().startsWith(q) || l.native.toLowerCase().startsWith(q);
    final found = _aToZ.where((l) => l.matches(_q));
    // "hindi": Hindi before Fiji Hindi.
    final rows = [...found.where(starts), ...found.where((l) => !starts(l))];
    final accent = AccentScope.of(context).primary;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.8,
        // The title scrolls away and the search stays, so it also works on a Flip's small cover screen.
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Column(
                  children: [
                    Text(tr(widget.title), style: AppText.titleLg, textAlign: TextAlign.center),
                    const SizedBox(height: 2),
                    Text(tr('{0} languages available', [languages.length]), style: AppText.sub),
                  ],
                ),
              ),
            ),
            PinnedHeaderSliver(
              child: ColoredBox(
                color: AppColors.surface,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: SearchField(hint: 'Search languages', onChanged: (v) => setState(() => _q = v)),
                ),
              ),
            ),
            if (rows.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(tr('No language matches "{0}"', [_q]), style: AppText.sub, textAlign: TextAlign.center),
                ),
              ),
            SliverList.builder(
              itemCount: rows.length,
              itemBuilder: (context, i) {
                final row = rows[i];
                final selected = row.name == widget.current;
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                  selected: selected,
                  selectedColor: AppColors.ink,
                  title: Text(row.native, style: AppText.bodyLg.copyWith(fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
                  subtitle: row.native == row.name ? null : Text(row.name, style: AppText.sub),
                  trailing: selected ? Icon(Icons.check_rounded, color: accent) : null,
                  onTap: () => Navigator.pop(context, row.name),
                );
              },
            ),
            SliverPadding(padding: EdgeInsets.only(bottom: 12 + MediaQuery.paddingOf(context).bottom)),
          ],
        ),
      ),
    );
  }
}
