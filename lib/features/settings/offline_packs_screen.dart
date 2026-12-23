import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/layout/adaptive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';
import '../../state/app_state.dart';

class OfflinePacksScreen extends StatefulWidget {
  const OfflinePacksScreen({super.key});
  @override
  State<OfflinePacksScreen> createState() => _OfflinePacksScreenState();
}

class _OfflinePacksScreenState extends State<OfflinePacksScreen> {
  final Set<String> _downloading = {};
  String _q = '';

  Future<void> _download(AppState s, LanguagePack p) async {
    setState(() => _downloading.add(p.code));
    await s.downloadPack(p);
    if (!mounted) return;
    setState(() => _downloading.remove(p.code));
    showToast(context, '${p.name} pack downloaded (${p.sizeMb} MB)', icon: Icons.download_done_rounded);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    bool match(LanguagePack p) => '${p.name} ${p.native}'.toLowerCase().contains(_q.toLowerCase());
    final onPhone = s.languagePacks.where((p) => p.downloaded && match(p)).toList();
    final available = s.languagePacks.where((p) => !p.downloaded && match(p)).toList();

    return Scaffold(
      appBar: const TopBar(title: 'Translation languages'),
      body: PageWidth(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SectionCard(
              color: AppColors.translationBg,
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Icon(Icons.translate_rounded, color: AppColors.translationText),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${s.languagePacks.where((p) => p.downloaded).length} languages on this phone',
                          style: AppText.labelLg.copyWith(color: AppColors.translationText),
                        ),
                        Text('Translate customer chats offline without internet.', style: AppText.sub),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SectionCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Expanded(child: Text('Download on Wi-Fi only', style: AppText.labelLg.copyWith(fontSize: 15))),
                  Toggle(value: s.wifiOnlyDownloads, onChanged: (v) => s.toggle(() => s.wifiOnlyDownloads = v)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SearchField(hint: 'Search 50+ languages...', onChanged: (v) => setState(() => _q = v)),
            const SizedBox(height: 16),
            const SmallCaps('On this phone'),
            const SizedBox(height: 8),
            SectionCard(
              child: Column(
                children: [
                  for (final p in onPhone)
                    ListTile(
                      title: Text(p.name, style: AppText.labelLg.copyWith(fontSize: 15)),
                      subtitle: Text(p.isDefault ? 'Default' : 'Downloaded', style: AppText.labelXs),
                      trailing: p.isDefault
                          ? Icon(Icons.check_circle_rounded, color: AppColors.paid)
                          : IconButton(
                              tooltip: 'Remove ${p.name} pack',
                              icon: Icon(Icons.delete_outline_rounded, color: AppColors.destructive),
                              onPressed: () => s.removePack(p),
                            ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const SmallCaps('Available to download'),
            const SizedBox(height: 8),
            SectionCard(
              child: Column(
                children: [
                  for (final p in available)
                    ListTile(
                      title: Text(p.name, style: AppText.labelLg.copyWith(fontSize: 15)),
                      subtitle: Text('${p.native} · ${p.sizeMb} MB', style: AppText.labelXs),
                      trailing: _downloading.contains(p.code)
                          ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.4))
                          : IconButton(
                              tooltip: 'Download ${p.name} pack',
                              icon: Icon(Icons.cloud_download_outlined, color: AppColors.primary),
                              onPressed: () => _download(s, p),
                            ),
                    ),
                  if (available.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Text('All packs downloaded', style: AppText.sub),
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
