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

class BroadcastScreen extends StatefulWidget {
  const BroadcastScreen({super.key});
  @override
  State<BroadcastScreen> createState() => _BroadcastScreenState();
}

class _BroadcastScreenState extends State<BroadcastScreen> {
  Set<String>? _selected; // customer ids; null until the customer list is loaded
  final _text = TextEditingController();
  String? _productId;
  bool _sending = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final customers = [for (final c in s.customerChats) c.customer];
    final selected = _selected ??= {for (final c in customers) c.id};
    final allSelected = customers.isNotEmpty && selected.length == customers.length;
    final recipients = selected.length;
    final product = s.productById(_productId);
    return Scaffold(
      appBar: TopBar(
        title: 'Business Broadcast',
        actions: [
          TextButton(
            onPressed: () => setState(() => allSelected ? selected.clear() : selected.addAll(customers.map((c) => c.id))),
            child: Text(allSelected ? tr('Clear all') : tr('Select all'), style: AppText.labelMd.copyWith(color: AppColors.primary)),
          ),
        ],
      ),
      body: PageWidth(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SmallCaps(tr('Send to customers ({0}/{1})', [selected.length, customers.length])),
            const SizedBox(height: 8),
            SectionCard(
              child: Column(
                children: [
                  for (var i = 0; i < customers.length; i++)
                    CheckboxListTile(
                      value: selected.contains(customers[i].id),
                      activeColor: AppColors.primary,
                      controlAffinity: ListTileControlAffinity.trailing,
                      onChanged: (_) => setState(() => selected.contains(customers[i].id) ? selected.remove(customers[i].id) : selected.add(customers[i].id)),
                      secondary: Avatar(initials: customers[i].initials, size: 38),
                      title: Text(customers[i].name, style: AppText.bodyMd.copyWith(fontWeight: FontWeight.w600)),
                      subtitle: Text(leftToRight(customers[i].phone), style: AppText.labelXs),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const SmallCaps('Attached product'),
            const SizedBox(height: 8),
            SectionCard(
              child: InkWell(
                onTap: () => showAppSheet<void>(
                  context: context,
                  scroll: false,
                  builder: (ctx) => SafeArea(
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        ListTile(
                          title: Text(tr('No product')),
                          onTap: () {
                            setState(() => _productId = null);
                            Navigator.pop(ctx);
                          },
                        ),
                        for (final p in s.products)
                          ListTile(
                            leading: PhotoOrIcon(path: p.imagePath, icon: p.icon, bg: p.tint, size: 40, radius: 10),
                            title: Text(p.name),
                            subtitle: Text(formatInr(p.price)),
                            onTap: () {
                              setState(() => _productId = p.id);
                              Navigator.pop(ctx);
                            },
                          ),
                      ],
                    ),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      PhotoOrIcon(
                        path: product?.imagePath,
                        icon: product?.icon ?? Icons.shopping_bag_outlined,
                        bg: product?.tint ?? AppColors.input,
                        size: 44,
                        radius: 10,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          product == null ? tr('Attach a catalog product') : '${product.name} (${formatInr(product.price)})',
                          style: AppText.labelLg.copyWith(fontSize: 14),
                        ),
                      ),
                      Icon(Icons.swap_horiz_rounded, color: AppColors.ink3),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            const FieldLabel('Broadcast Message'),
            ScrollSafeField(
              child: TextField(
                controller: _text,
                maxLines: 5,
                minLines: 4,
                onChanged: (_) => setState(() {}),
                style: AppText.bodyMd.copyWith(fontSize: 15),
                decoration: InputDecoration(hintText: tr('Write your offer or update…')),
              ),
            ),
            const SizedBox(height: 10),
            Text(tr('Customers receive this as a 1:1 message. Only customers who saved your number or messaged you get broadcasts.'), style: AppText.labelXs),
          ],
        ),
      ),
      bottomNavigationBar: BottomCta(
        child: PrimaryButton(
          label: tr('Send Broadcast to {0} Customers', [recipients]),
          loading: _sending,
          onPressed: recipients == 0 || (_text.text.trim().isEmpty && _productId == null)
              ? null
              : () async {
                  setState(() => _sending = true);
                  final n = await s.sendBroadcast(Broadcast(customerIds: selected.toList(), text: _text.text, productId: _productId));
                  if (!context.mounted) return;
                  Navigator.pop(context);
                  showToast(context, tr('Broadcast sent to {0} customers', [n]));
                },
        ),
      ),
    );
  }
}
