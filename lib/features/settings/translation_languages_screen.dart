import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_language.dart';
import '../../core/layout/adaptive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';
import '../../state/app_state.dart';

/// The language packs for translating on the phone, without internet.
class TranslationLanguagesScreen extends StatefulWidget {
  const TranslationLanguagesScreen({super.key});
  @override
  State<TranslationLanguagesScreen> createState() => _TranslationLanguagesScreenState();
}

class _TranslationLanguagesScreenState extends State<TranslationLanguagesScreen> {
  final Set<String> _downloading = {};
  String _q = '';

  Future<void> _download(LanguagePack p) async {
    final s = context.read<AppState>();
    setState(() => _downloading.add(p.code));
    final ok = await s.downloadPack(p);
    if (!mounted) return;
    setState(() => _downloading.remove(p.code));
    if (ok) return;
    showToast(
      context,
      s.wifiOnlyDownloads ? tr('Connect to Wi-Fi to download {0}.', [p.name]) : tr("Couldn't download {0}. Try again.", [p.name]),
      icon: Icons.error_outline_rounded,
    );
  }

  Future<void> _remove(LanguagePack p) async {
    final s = context.read<AppState>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(tr('Remove {0}?', [p.name])),
        content: Text(tr("Messages in this language won't be translated on your phone until you download it again.")),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('Cancel'))),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('Remove'), style: TextStyle(color: AppColors.destructive)),
          ),
        ],
      ),
    );
    if (ok == true) s.removePack(p);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final packs = [...s.languagePacks]..sort((a, b) => a.name.compareTo(b.name));
    final have = packs.where((p) => p.downloaded).toList();
    final q = _q.trim().toLowerCase();
    bool match(LanguagePack p) => '${p.name} ${p.native}'.toLowerCase().contains(q);
    final mine = have.where(match).toList();
    final rest = packs.where((p) => !p.downloaded && match(p)).toList();
    // The language messages are translated to comes first.
    final suggested = rest.where((p) => p.name == s.businessLanguage).toList();
    rest.removeWhere(suggested.contains);

    Widget row(LanguagePack p) => _PackRow(pack: p, downloading: _downloading.contains(p.code), onGet: () => _download(p), onRemove: () => _remove(p));

    return Scaffold(
      backgroundColor: AppColors.input,
      appBar: TopBar(title: 'Translation languages', center: true, color: AppColors.input),
      body: PageWidth(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              sliver: SliverList.list(
                children: [
                  _PhoneCard(count: have.length, sizeMb: have.fold(0, (sum, p) => sum + p.sizeMb)),
                  const SizedBox(height: 16),
                  _Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Row(
                        children: [
                          _Tile(
                            color: AppColors.primary,
                            child: Icon(Icons.wifi_rounded, size: 22, color: AppColors.primary),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(tr('Download on Wi-Fi only'), style: AppText.bodyLg.copyWith(fontWeight: FontWeight.w600)),
                                Text(tr('Save mobile data'), style: AppText.sub),
                              ],
                            ),
                          ),
                          Toggle(value: s.wifiOnlyDownloads, onChanged: s.setWifiOnlyDownloads),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    onChanged: (v) => setState(() => _q = v),
                    style: AppText.bodyMd.copyWith(fontSize: 15),
                    decoration: InputDecoration(
                      hintText: tr('Search languages'),
                      prefixIcon: Icon(Icons.search_rounded, color: AppColors.ink2),
                      filled: true,
                      fillColor: AppColors.surface,
                      contentPadding: const EdgeInsets.symmetric(vertical: 14),
                      border: _noLine,
                      enabledBorder: _noLine,
                      focusedBorder: _noLine,
                    ),
                  ),
                  if (suggested.isNotEmpty) ...[const _Heading('Suggested for you'), _Card(child: row(suggested.first))],
                  if (mine.isNotEmpty) ...[
                    _Heading(tr('On this phone · {0}', [mine.length])),
                    _Card(
                      child: Column(
                        children: [
                          for (final (i, p) in mine.indexed) ...[if (i > 0) const _RowLine(), row(p)],
                        ],
                      ),
                    ),
                  ],
                  if (rest.isNotEmpty) const _Heading('Available to download'),
                  if (mine.isEmpty && rest.isEmpty && suggested.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(tr('No language matches "{0}"', [_q]), textAlign: TextAlign.center, style: AppText.sub),
                    ),
                ],
              ),
            ),
            // Row by row, so the long list only builds what is on screen.
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: DecoratedSliver(
                decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(20)),
                sliver: SliverList.separated(itemCount: rest.length, separatorBuilder: (_, _) => const _RowLine(), itemBuilder: (_, i) => row(rest[i])),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(24, 20, 24, 24 + MediaQuery.paddingOf(context).bottom),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline_rounded, size: 16, color: AppColors.ink3),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        tr('Other languages, and Hindi or other languages typed in Roman letters, can only be translated online, and only when you allow it.'),
                        style: AppText.sub.copyWith(color: AppColors.ink3, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final _noLine = OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none);

/// Green card on top: how many languages are here and what they take.
class _PhoneCard extends StatelessWidget {
  const _PhoneCard({required this.count, required this.sizeMb});
  final int count;
  final int sizeMb;

  @override
  Widget build(BuildContext context) {
    final base = AppColors.accentInk;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [base, Color.lerp(base, Colors.white, .22)!]),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: base.withValues(alpha: 0.25), blurRadius: 24, offset: const Offset(0, 10))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(14)),
                child: const Icon(Icons.lock_outline_rounded, size: 22, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(20)),
                    child: Text(tr('{0} on phone · ~{1} MB', [count, sizeMb]), style: AppText.labelMd.copyWith(color: Colors.white)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(tr('Translate on your phone'), style: AppText.titleXl.copyWith(color: Colors.white, fontSize: 20)),
          const SizedBox(height: 6),
          Text(
            tr('Messages never leave your phone and stay end-to-end encrypted. Each language is about 30 MB.'),
            style: AppText.bodyMd.copyWith(color: Colors.white, fontSize: 13.5, height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _PackRow extends StatelessWidget {
  const _PackRow({required this.pack, required this.downloading, required this.onGet, required this.onRemove});
  final LanguagePack pack;
  final bool downloading;
  final VoidCallback onGet;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final here = pack.downloaded;
    final tint = here ? AppColors.onlineText : AppColors.primary;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 12, 10),
      child: Row(
        children: [
          _Tile(
            color: tint,
            child: Text(
              pack.code.split('-').first.toUpperCase(),
              style: AppText.labelMd.copyWith(color: tint, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(pack.name, style: AppText.bodyLg.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Row(
                  children: [
                    if (here) ...[Icon(Icons.check_circle_rounded, size: 14, color: AppColors.online), const SizedBox(width: 4)],
                    Flexible(
                      child: Text(
                        downloading
                            ? tr('Downloading…')
                            : here
                            ? tr('Ready offline')
                            : tr('{0} MB', [pack.sizeMb]),
                        style: AppText.sub.copyWith(fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (downloading)
            const Padding(
              padding: EdgeInsets.all(12),
              child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4)),
            )
          else if (here)
            IconButton(
              tooltip: tr('Remove {0}', [pack.name]),
              icon: Icon(Icons.delete_outline_rounded, color: AppColors.destructive),
              onPressed: onRemove,
            )
          else
            Semantics(
              label: tr('Get {0}', [pack.name]),
              button: true,
              excludeSemantics: true,
              onTap: onGet,
              child: Material(
                color: AppColors.primary.withValues(alpha: 0.1),
                shape: const StadiumBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onGet,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.file_download_outlined, size: 18, color: AppColors.primary),
                        const SizedBox(width: 6),
                        Text(
                          tr('Get'),
                          style: AppText.bodyMd.copyWith(color: AppColors.primary, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Small tinted square at the start of a row.
class _Tile extends StatelessWidget {
  const _Tile({required this.color, required this.child});
  final Color color;
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    width: 40,
    height: 40,
    alignment: Alignment.center,
    decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
    child: child,
  );
}

class _Card extends StatelessWidget {
  const _Card({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Material(color: AppColors.surface, borderRadius: BorderRadius.circular(20), clipBehavior: Clip.antiAlias, child: child);
}

class _RowLine extends StatelessWidget {
  const _RowLine();
  @override
  Widget build(BuildContext context) => Divider(indent: 72, height: 1, color: AppColors.border);
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(8, 24, 8, 10),
    child: SmallCaps(text, color: AppColors.ink2),
  );
}
