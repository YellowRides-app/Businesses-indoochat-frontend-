import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_language.dart';
import '../../core/layout/adaptive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';
import '../../state/app_state.dart';
import '../../core/media/media.dart';
import 'edit_product_screen.dart';

/// Product Catalog Manager. When opened from a chat, "Send to Chat"
/// shares the product card into that conversation.
class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key, this.sendToConversationId});
  final String? sendToConversationId;

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  String _filter = 'All';
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final all = s.products;
    final collections = s.collections;
    var list = all.where((p) {
      if (_filter == 'Out of Stock' && p.inStock) return false;
      if (_filter == 'Services') return p.isService && '${p.name} ${p.sku}'.toLowerCase().contains(_q.toLowerCase());
      if (_filter != 'All' && _filter != 'Out of Stock' && p.collection != _filter) return false;
      if (_q.isNotEmpty) return '${p.name} ${p.sku}'.toLowerCase().contains(_q.toLowerCase());
      return true;
    }).toList();

    void edit([Product? p]) => openPage(context, EditProductScreen(product: p));

    return Scaffold(
      appBar: TopBar(
        title: 'Catalog',
        actions: [
          CircleIconBtn(
            icon: Icons.share_outlined,
            tooltip: 'Share storefront',
            onTap: () => shareLink(context, 'Browse our catalog: https://${s.profile?.handle}/catalog', subject: s.profile?.name),
          ),
          CircleIconBtn(icon: Icons.add_rounded, bg: AppColors.primary, fg: Colors.white, tooltip: 'Add to catalog', onTap: edit),
        ],
      ),
      body: PageWidth(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: SearchField(hint: tr('Search {0} products or SKU...', [all.length]), onChanged: (v) => setState(() => _q = v)),
            ),
            if (!context.keyboardFillsWindow)
              SizedBox(
                height: 54,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                  children: [
                    for (final f in ['All', ...collections, if (all.any((p) => p.isService)) 'Services', 'Out of Stock']) ...[
                      FilterPill(
                        label: switch (f) {
                          'All' => tr('All ({0})', [all.length]),
                          'Services' => tr('Services ({0})', [all.where((p) => p.isService).length]),
                          'Out of Stock' => tr('Out of Stock ({0})', [all.where((p) => !p.inStock).length]),
                          _ => '${tr(f)} (${all.where((p) => p.collection == f).length})',
                        },
                        selected: _filter == f,
                        onTap: () => setState(() => _filter = f),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),
            Expanded(
              child: list.isEmpty
                  ? Center(
                      child: Text(
                        all.isEmpty ? tr('No products yet.\nTap + to add your first product.') : tr('No products'),
                        textAlign: TextAlign.center,
                        style: AppText.sub,
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, i) => _ProductRow(
                        p: list[i],
                        onTap: () => edit(list[i]),
                        onSend: list[i].inStock && widget.sendToConversationId != null
                            ? () {
                                final convId = widget.sendToConversationId!;
                                s.sendProduct(convId, list[i]);
                                showToast(
                                  context,
                                  tr('Sent "{0}" to {1}', [list[i].name, s.conversationById(convId)?.customer.name]),
                                  icon: Icons.send_rounded,
                                );
                                Navigator.pop(context);
                              }
                            : null,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductRow extends StatelessWidget {
  const _ProductRow({required this.p, required this.onTap, this.onSend});
  final Product p;
  final VoidCallback onTap;
  final VoidCallback? onSend;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: p.inStock ? 1 : 0.7,
      child: SectionCard(
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                PhotoOrIcon(path: p.imagePath, icon: p.icon, bg: p.tint, size: 72, radius: 14, iconSize: 34),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.name, style: AppText.labelLg.copyWith(fontSize: 15), maxLines: 1, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 2),
                      Text(p.isService ? formatInr(p.price) : '${formatInr(p.price)} · ${p.sku}', style: AppText.sub),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                LabelChip(
                                  text: p.availability,
                                  fg: p.inStock ? AppColors.paid : AppColors.oos,
                                  bg: p.inStock ? AppColors.paidBg : AppColors.oosBg,
                                ),
                                if (!p.visible) LabelChip(text: 'Hidden', fg: AppColors.ink2, bg: AppColors.input),
                              ],
                            ),
                            if (onSend != null)
                              GestureDetector(
                                onTap: onSend,
                                child: Text(
                                  tr('Send to Chat ↗'),
                                  style: AppText.labelMd.copyWith(color: AppColors.primary, fontWeight: FontWeight.w700),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
