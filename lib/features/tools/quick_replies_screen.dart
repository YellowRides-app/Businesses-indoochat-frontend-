import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_language.dart';
import '../../core/layout/adaptive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';
import '../../state/app_state.dart';

class QuickRepliesScreen extends StatefulWidget {
  const QuickRepliesScreen({super.key});
  @override
  State<QuickRepliesScreen> createState() => _QuickRepliesScreenState();
}

class _QuickRepliesScreenState extends State<QuickRepliesScreen> {
  String _q = '';

  void _edit([QuickReply? r]) {
    final s = context.read<AppState>();
    final shortcut = TextEditingController(text: r?.shortcut ?? '');
    final text = TextEditingController(text: r?.text ?? '');
    showAppSheet<void>(
      context: context,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.viewInsetsOf(ctx).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(r == null ? tr('New Quick Reply') : tr('Edit Quick Reply'), style: AppText.titleXl.copyWith(fontSize: 20)),
            const SizedBox(height: 14),
            const FieldLabel('Shortcut'),
            ScrollSafeField(
              child: TextField(
                controller: shortcut,
                decoration: InputDecoration(prefixText: '/', prefixStyle: AppText.mono, hintText: tr('thanks')),
              ),
            ),
            const SizedBox(height: 10),
            const FieldLabel('Reply text  ·  use {{customer_name}}'),
            ScrollSafeField(child: TextField(controller: text, maxLines: 4, minLines: 3)),
            const SizedBox(height: 16),
            Row(
              children: [
                if (r != null) ...[
                  Expanded(
                    child: OutlineBtn(
                      label: 'Delete',
                      color: AppColors.destructive,
                      onTap: () {
                        s.deleteQuickReply(r.id);
                        Navigator.pop(ctx);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  flex: 2,
                  child: PrimaryButton(
                    label: 'Save',
                    onPressed: () {
                      final sc = shortcut.text.trim().replaceAll('/', '').replaceAll(' ', '_');
                      if (sc.isEmpty || text.text.trim().isEmpty) return;
                      s.saveQuickReply(
                        QuickReply(
                          id: r?.id ?? s.newId('qr'),
                          shortcut: sc,
                          text: text.text.trim(),
                          useCount: r?.useCount ?? 0,
                          hasAttachment: r?.hasAttachment ?? false,
                        ),
                      );
                      Navigator.pop(ctx);
                      showToast(context, tr('Saved /{0}', [sc]));
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final all = context.watch<AppState>().quickReplies;
    final list = all.where((r) => '/${r.shortcut} ${r.text}'.toLowerCase().contains(_q.toLowerCase())).toList()
      ..sort((a, b) => b.useCount.compareTo(a.useCount));
    return Scaffold(
      appBar: TopBar(
        title: 'Quick Replies',
        actions: [CircleIconBtn(icon: Icons.add_rounded, tooltip: 'Add quick reply', onTap: _edit)],
      ),
      body: PageWidth(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SearchField(hint: 'Search /shortcuts or reply text...', onChanged: (v) => setState(() => _q = v)),
            const SizedBox(height: 14),
            for (final r in list) ...[
              SectionCard(
                child: InkWell(
                  onTap: () => _edit(r),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(color: AppColors.primaryTint, borderRadius: BorderRadius.circular(8)),
                              child: Text('/${r.shortcut}', style: AppText.mono),
                            ),
                            const Spacer(),
                            if (r.hasAttachment)
                              LabelChip(text: '+ Product Attachment', fg: AppColors.shipped, bg: AppColors.shippedBg)
                            else
                              Text(tr('Used {0}×', [r.useCount]), style: AppText.labelXs),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(r.text, style: AppText.bodyMd.copyWith(color: AppColors.ink2, height: 1.4)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 6),
            Center(child: Text(tr('Tip: type / in any customer chat to insert a reply'), style: AppText.labelXs)),
          ],
        ),
      ),
    );
  }
}
