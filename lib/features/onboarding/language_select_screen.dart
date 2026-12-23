import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/layout/adaptive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../state/app_state.dart';
import 'profile_setup_screen.dart';

class LanguageSelectScreen extends StatefulWidget {
  const LanguageSelectScreen({super.key});

  @override
  State<LanguageSelectScreen> createState() => _LanguageSelectScreenState();
}

class _LanguageSelectScreenState extends State<LanguageSelectScreen> {
  static const _langs = [
    ('English', 'English'),
    ('हिन्दी (Hindi)', 'Hindi'),
    ('اردو (Urdu)', 'Urdu'),
    ('العربية (Arabic)', 'Arabic'),
    ('தமிழ் (Tamil)', 'Tamil'),
    ('ગુજરાતી (Gujarati)', 'Gujarati'),
    ('বাংলা (Bengali)', 'Bengali'),
    ('ਪੰਜਾਬੀ (Punjabi)', 'Punjabi'),
    ('मराठी (Marathi)', 'Marathi'),
    ('తెలుగు (Telugu)', 'Telugu'),
  ];

  String _selected = 'English';
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final list = _langs.where((l) => l.$1.toLowerCase().contains(_query.toLowerCase())).toList();
    return Scaffold(
      appBar: const TopBar(title: 'Select Translation Language'),
      body: PageWidth(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _StepPill(text: 'Step 1/2'),
                  const SizedBox(height: 12),
                  Text(
                    'Incoming customer messages in any language will auto-translate to your chosen language.',
                    style: AppText.bodyMd.copyWith(color: AppColors.ink2),
                  ),
                  const SizedBox(height: 14),
                  SearchField(hint: 'Search your language...', onChanged: (v) => setState(() => _query = v)),
                  const SizedBox(height: 8),
                ],
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final l = list[i];
                  final sel = l.$2 == _selected;
                  return Material(
                    color: sel ? AppColors.primaryWash : AppColors.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(color: sel ? AppColors.primary : AppColors.border, width: sel ? 1.6 : 1),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => setState(() => _selected = l.$2),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(l.$1, style: AppText.bodyLg.copyWith(fontWeight: sel ? FontWeight.w700 : FontWeight.w500)),
                            ),
                            if (sel) Icon(Icons.check_circle_rounded, color: AppColors.primary),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomCta(
        child: PrimaryButton(
          label: 'Complete Setup',
          onPressed: () {
            context.read<AppState>().setBusinessLanguage(_selected);
            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ProfileSetupScreen()));
          },
        ),
      ),
    );
  }
}

class _StepPill extends StatelessWidget {
  const _StepPill({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(color: AppColors.primaryTint, borderRadius: BorderRadius.circular(20)),
    child: Text(text, style: AppText.labelSm.copyWith(color: AppColors.primaryDeep)),
  );
}

class StepPill extends _StepPill {
  const StepPill({required super.text});
}
