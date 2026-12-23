import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_language.dart';
import '../../core/layout/adaptive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../state/app_state.dart';
import '../../core/media/media.dart';
import '../home/home_shell.dart';
import 'language_select_screen.dart';

/// Step 2/2 of onboarding. Also reused as "Edit Business Profile".
class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key, this.editMode = false});
  final bool editMode;

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  static const categories = [
    'Apparel & Fashion Retail',
    'Jewelry & Accessories',
    'Home & Handloom Decor',
    'Footwear & Leather',
    'Grocery & Kirana',
    'Electronics & Mobile',
  ];

  late final TextEditingController _name;
  late final TextEditingController _about;
  late final TextEditingController _address;
  late String _category;
  late String _hours;
  String? _logo;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final p = context.read<AppState>().profile;
    _name = TextEditingController(text: p?.name ?? '')..addListener(() => setState(() {}));
    _about = TextEditingController(text: p?.about ?? '');
    _address = TextEditingController(text: p?.address ?? '');
    _category = (p == null || p.category.isEmpty) ? categories.first : p.category;
    _hours = (p == null || p.hours.isEmpty) ? 'Mon–Sat · 10:00 AM – 8:30 PM' : p.hours;
    _logo = p?.logoPath;
  }

  @override
  void dispose() {
    _name.dispose();
    _about.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final state = context.read<AppState>();
    final p = state.profile;
    if (p == null) return;
    setState(() => _saving = true);
    p
      ..name = _name.text.trim()
      ..category = _category
      ..about = _about.text.trim()
      ..hours = _hours
      ..address = _address.text.trim()
      ..logoPath = _logo;
    if (p.phone.isEmpty) p.phone = state.phone;
    if (p.handle.isEmpty) p.handle = 'indoo.biz/@${p.name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '')}';
    await state.saveProfile(p);
    if (!mounted) return;
    setState(() => _saving = false);
    if (widget.editMode) {
      showToast(context, 'Business profile saved');
      Navigator.pop(context);
    } else {
      Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const HomeShell(showWelcome: true)), (_) => false);
    }
  }

  void _pickCategory() {
    showAppSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final c in categories)
              ListTile(
                title: Text(tr(c), style: AppText.bodyMd),
                trailing: c == _category ? Icon(Icons.check_rounded, color: AppColors.primary) : null,
                onTap: () {
                  setState(() => _category = c);
                  Navigator.pop(ctx);
                },
              ),
          ],
        ),
      ),
    );
  }

  void _editHours() {
    const options = ['Mon–Sat · 10:00 AM – 8:30 PM', 'Mon–Sun · 9:00 AM – 9:00 PM', 'Mon–Fri · 10:00 AM – 7:00 PM', 'Always open · 24 hours'];
    showAppSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(tr('Business Hours'), style: AppText.titleLg),
            ),
            for (final h in options)
              ListTile(
                leading: const Icon(Icons.schedule_rounded),
                title: Text(tr(h), style: AppText.bodyMd),
                trailing: h == _hours ? Icon(Icons.check_rounded, color: AppColors.primary) : null,
                onTap: () {
                  setState(() => _hours = h);
                  Navigator.pop(ctx);
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TopBar(title: widget.editMode ? 'Edit Business Profile' : 'Business Profile Setup'),
      body: PageWidth(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            if (!widget.editMode)
              const Align(
                alignment: AlignmentDirectional.centerStart,
                child: StepPill(text: 'Step 2/2'),
              ),
            const SizedBox(height: 16),
            Center(
              child: GestureDetector(
                onTap: () async {
                  final c = await choosePhoto(context, title: 'Business logo', canRemove: _logo != null);
                  if (c != null) setState(() => _logo = c.removed ? null : c.path);
                },
                child: Column(
                  children: [
                    Stack(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.primary.withValues(alpha: 0.35), width: 1.5),
                          ),
                          child: PhotoOrIcon(path: _logo, icon: Icons.storefront_rounded, size: 84, iconSize: 36),
                        ),
                        PositionedDirectional(
                          end: 0,
                          bottom: 0,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.surface, width: 2),
                            ),
                            child: const Icon(Icons.photo_camera_rounded, color: Colors.white, size: 14),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(_logo != null ? tr('Change Logo') : tr('Upload Business Logo'), style: AppText.labelMd.copyWith(color: AppColors.primary)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            const FieldLabel('Business Name *'),
            ScrollSafeField(
              child: TextField(
                controller: _name,
                style: AppText.bodyLg,
                decoration: InputDecoration(hintText: tr('Your business name')),
              ),
            ),
            const SizedBox(height: 10),
            const FieldLabel('Category *'),
            _SelectBox(text: _category, icon: Icons.expand_more_rounded, onTap: _pickCategory),
            const SizedBox(height: 10),
            const FieldLabel('About / Tagline'),
            ScrollSafeField(
              child: TextField(
                controller: _about,
                maxLines: 3,
                minLines: 2,
                style: AppText.bodyMd.copyWith(fontSize: 15),
                decoration: InputDecoration(hintText: tr('What does your business sell?')),
              ),
            ),
            const SizedBox(height: 10),
            const FieldLabel('Business Hours'),
            Container(
              padding: const EdgeInsetsDirectional.fromSTEB(14, 6, 6, 6),
              decoration: BoxDecoration(color: AppColors.input, borderRadius: BorderRadius.circular(14)),
              child: Row(
                children: [
                  Expanded(child: Text(tr(_hours), style: AppText.bodyLg.copyWith(fontSize: 15))),
                  TextButton(
                    onPressed: _editHours,
                    child: Text(tr('Edit'), style: AppText.labelMd.copyWith(color: AppColors.primary)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            const FieldLabel('Store Address & Map Pin'),
            ScrollSafeField(
              child: TextField(
                controller: _address,
                style: AppText.bodyLg.copyWith(fontSize: 15),
                decoration: InputDecoration(
                  hintText: tr('Shop address'),
                  suffixIcon: Icon(Icons.location_on_rounded, color: AppColors.primary),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomCta(
        child: PrimaryButton(
          label: widget.editMode ? 'Save Changes' : 'Create Business Account',
          loading: _saving,
          onPressed: _name.text.trim().isEmpty ? null : _save,
        ),
      ),
    );
  }
}

class _SelectBox extends StatelessWidget {
  const _SelectBox({required this.text, required this.icon, required this.onTap});
  final String text;
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.input,
    borderRadius: BorderRadius.circular(14),
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
        child: Row(
          children: [
            Expanded(child: Text(tr(text), style: AppText.bodyLg.copyWith(fontSize: 15))),
            Icon(icon, color: AppColors.ink3),
          ],
        ),
      ),
    ),
  );
}

class SelectBox extends _SelectBox {
  const SelectBox({required super.text, required super.icon, required super.onTap});
}
