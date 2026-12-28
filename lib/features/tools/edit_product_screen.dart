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
import '../chats/chat_media.dart';
import '../onboarding/profile_setup_screen.dart';

class EditProductScreen extends StatefulWidget {
  const EditProductScreen({super.key, this.product});
  final Product? product; // null = add new

  @override
  State<EditProductScreen> createState() => _EditProductScreenState();
}

class _EditProductScreenState extends State<EditProductScreen> {
  late final Product _p;
  late final TextEditingController _name;
  late final TextEditingController _price;
  late final TextEditingController _sku;
  late final TextEditingController _desc;
  late final TextEditingController _stock;
  late List<String> _photos;
  bool _saving = false;

  bool get _isNew => widget.product == null;

  Future<String?> _askCollectionName() => showDialog<String>(context: context, builder: (_) => const _NewCollectionDialog());

  @override
  void initState() {
    super.initState();
    final s = context.read<AppState>();
    _p =
        widget.product?.copy() ??
        Product(id: s.newId('p'), name: '', price: 0, sku: 'SKU-${DateTime.now().millisecondsSinceEpoch % 100000}', collection: 'General', stock: 10);
    _name = TextEditingController(text: _p.name);
    _price = TextEditingController(text: _p.price == 0 ? '' : _p.price.toStringAsFixed(2));
    _sku = TextEditingController(text: _p.sku);
    _desc = TextEditingController(text: _p.description);
    _stock = TextEditingController(text: '${_p.stock}');
    _photos = List.of(_p.photos);
  }

  @override
  void dispose() {
    for (final c in [_name, _price, _sku, _desc, _stock]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _addPhoto() async {
    final c = await choosePhoto(context, title: 'Add product photo');
    if (c?.path != null) setState(() => _photos.add(c!.path!));
  }

  Future<void> _photoOptions(int i) async {
    final v = await showAppSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (i != 0)
              ListTile(
                leading: Icon(Icons.star_outline_rounded, color: AppColors.primary),
                title: Text(tr('Make primary photo')),
                onTap: () => Navigator.pop(ctx, 'primary'),
              ),
            ListTile(
              leading: Icon(Icons.zoom_in_rounded, color: AppColors.primary),
              title: Text(tr('View photo')),
              onTap: () => Navigator.pop(ctx, 'view'),
            ),
            ListTile(
              leading: Icon(Icons.delete_outline_rounded, color: AppColors.destructive),
              title: Text(tr('Remove photo'), style: TextStyle(color: AppColors.destructive)),
              onTap: () => Navigator.pop(ctx, 'remove'),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    switch (v) {
      case 'primary':
        setState(() => _photos.insert(0, _photos.removeAt(i)));
      case 'remove':
        setState(() => _photos.removeAt(i));
      case 'view':
        openFullScreen(context, FullScreenImage(path: _photos[i]));
    }
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty || double.tryParse(_price.text.replaceAll(',', '')) == null) {
      showToast(context, 'Name and price are required', icon: Icons.error_outline_rounded);
      return;
    }
    setState(() => _saving = true);
    _p
      ..name = _name.text.trim()
      ..price = double.parse(_price.text.replaceAll(',', ''))
      ..sku = _sku.text.trim()
      ..description = _desc.text.trim()
      ..stock = int.tryParse(_stock.text) ?? 0
      ..photos = List.of(_photos);
    if (!_p.inStock) _p.stock = 0;
    await context.read<AppState>().saveProduct(_p);
    if (!mounted) return;
    Navigator.pop(context);
    showToast(context, _p.isService ? 'Service saved to Catalog' : 'Product saved to Catalog');
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Delete "{0}"?', [_p.name])),
        content: Text(tr('"{0}" will be removed from your catalog.', [_p.name])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('Cancel'))),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('Delete'), style: TextStyle(color: AppColors.destructive)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await context.read<AppState>().deleteProduct(_p.id);
    if (!mounted) return;
    Navigator.pop(context);
    showToast(context, _p.isService ? 'Service deleted' : 'Product deleted', icon: Icons.delete_outline_rounded);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    return Scaffold(
      appBar: TopBar(
        title: switch ((_isNew, _p.isService)) {
          (true, false) => 'Add Product',
          (true, true) => 'Add Service',
          (false, false) => 'Edit Product',
          (false, true) => 'Edit Service',
        },
        leading: const BackBtn(icon: Icons.close_rounded),
        actions: [if (!_isNew) CircleIconBtn(icon: Icons.delete_outline_rounded, fg: AppColors.destructive, onTap: _delete, tooltip: 'Delete')],
      ),
      body: PageWidth(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            SizedBox(
              height: 96,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  if (_photos.isEmpty)
                    Container(
                      width: 96,
                      margin: const EdgeInsetsDirectional.only(end: 10),
                      decoration: BoxDecoration(
                        color: AppColors.soft(_p.tint),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Center(child: Icon(_p.icon, size: 42, color: AppColors.primary)),
                    ),
                  for (var i = 0; i < _photos.length; i++)
                    GestureDetector(
                      onTap: () => _photoOptions(i),
                      child: Container(
                        width: 96,
                        margin: const EdgeInsetsDirectional.only(end: 10),
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: i == 0 ? AppColors.primary : AppColors.border, width: i == 0 ? 2 : 1),
                        ),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            PhotoOrIcon(path: _photos[i], icon: _p.icon, bg: _p.tint, size: 96, radius: 14),
                            if (i == 0)
                              PositionedDirectional(
                                start: 6,
                                bottom: 6,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(6)),
                                  child: Text(tr('Primary'), style: AppText.labelSm.copyWith(color: Colors.white, fontSize: 10)),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  GestureDetector(
                    onTap: _addPhoto,
                    child: Container(
                      width: 96,
                      decoration: BoxDecoration(
                        color: AppColors.primaryTint.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_a_photo_outlined, color: AppColors.primary),
                          const SizedBox(height: 4),
                          Text(tr('+ Photo'), style: AppText.labelMd.copyWith(color: AppColors.primary)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final service in [false, true])
                  FilterPill(label: service ? 'Service' : 'Product', selected: _p.isService == service, onTap: () => setState(() => _p.isService = service)),
              ],
            ),
            const SizedBox(height: 14),
            FieldLabel(_p.isService ? 'Service Name *' : 'Product Name *'),
            ScrollSafeField(
              child: TextField(controller: _name, style: AppText.bodyLg.copyWith(fontSize: 15)),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const FieldLabel('Price (INR ₹) *'),
                      ScrollSafeField(
                        child: TextField(
                          controller: _price,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          style: AppText.bodyLg.copyWith(fontSize: 15),
                        ),
                      ),
                    ],
                  ),
                ),
                if (!_p.isService) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const FieldLabel('SKU / Code'),
                        ScrollSafeField(
                          child: TextField(controller: _sku, style: AppText.bodyLg.copyWith(fontSize: 15)),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            const FieldLabel('Collection'),
            SelectBox(
              text: _p.collection,
              icon: Icons.expand_more_rounded,
              onTap: () => showAppSheet<void>(
                context: context,
                builder: (ctx) => SafeArea(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final c in {...s.collections, _p.collection})
                        ListTile(
                          title: Text(tr(c)),
                          trailing: c == _p.collection ? Icon(Icons.check_rounded, color: AppColors.primary) : null,
                          onTap: () {
                            setState(() => _p.collection = c);
                            Navigator.pop(ctx);
                          },
                        ),
                      ListTile(
                        leading: Icon(Icons.add_rounded, color: AppColors.primary),
                        title: Text(
                          tr('New collection'),
                          style: AppText.bodyMd.copyWith(color: AppColors.primary, fontWeight: FontWeight.w600),
                        ),
                        onTap: () async {
                          Navigator.pop(ctx);
                          final name = await _askCollectionName();
                          if (name != null && name.isNotEmpty) setState(() => _p.collection = name);
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            const FieldLabel('Description'),
            ScrollSafeField(
              child: TextField(controller: _desc, maxLines: 4, minLines: 3, style: AppText.bodyMd.copyWith(fontSize: 15)),
            ),
            if (!_p.isService) ...[
              const SizedBox(height: 10),
              const FieldLabel('Stock Quantity'),
              ScrollSafeField(
                child: TextField(controller: _stock, keyboardType: TextInputType.number, style: AppText.bodyLg.copyWith(fontSize: 15)),
              ),
            ],
            const SizedBox(height: 14),
            SectionCard(
              child: Column(
                children: [
                  if (!_p.isService) ...[
                    _SwitchRow(
                      title: 'In Stock',
                      sub: "Show 'Create Order' CTA in chats",
                      value: (int.tryParse(_stock.text) ?? 0) > 0,
                      onChanged: (v) => setState(() => _stock.text = v ? (_p.stock > 0 ? '${_p.stock}' : '10') : '0'),
                    ),
                    const Divider(),
                  ],
                  _SwitchRow(
                    title: 'Visible in Storefront',
                    sub: 'Customers can browse via store link',
                    value: _p.visible,
                    onChanged: (v) => setState(() => _p.visible = v),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomCta(
        child: PrimaryButton(label: _p.isService ? 'Save Service' : 'Save Product', loading: _saving, onPressed: _save),
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({required this.title, required this.sub, required this.value, required this.onChanged});
  final String title;
  final String sub;
  final bool value;
  final ValueChanged<bool> onChanged;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(14),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr(title), style: AppText.labelLg.copyWith(fontSize: 15)),
              Text(tr(sub), style: AppText.sub),
            ],
          ),
        ),
        Toggle(value: value, onChanged: onChanged),
      ],
    ),
  );
}

class SwitchRow extends _SwitchRow {
  const SwitchRow({required super.title, required super.sub, required super.value, required super.onChanged});
}

/// Asks for a new collection name. Owns its controller so it is disposed only
/// after the dialog's text field is gone.
class _NewCollectionDialog extends StatefulWidget {
  const _NewCollectionDialog();
  @override
  State<_NewCollectionDialog> createState() => _NewCollectionDialogState();
}

class _NewCollectionDialogState extends State<_NewCollectionDialog> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr('New collection')),
    content: TextField(
      controller: _ctrl,
      autofocus: true,
      textCapitalization: TextCapitalization.words,
      decoration: InputDecoration(hintText: tr('e.g. Summer Collection')),
      onSubmitted: (v) => Navigator.pop(context, v.trim()),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancel'))),
      TextButton(onPressed: () => Navigator.pop(context, _ctrl.text.trim()), child: Text(tr('Add'))),
    ],
  );
}
