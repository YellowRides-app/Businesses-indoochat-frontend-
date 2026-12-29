import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_language.dart';
import '../../core/layout/adaptive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/language_picker.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/languages.dart';
import '../../state/app_state.dart';
import 'profile_setup_screen.dart';

class LanguageSelectScreen extends StatefulWidget {
  const LanguageSelectScreen({super.key});

  @override
  State<LanguageSelectScreen> createState() => _LanguageSelectScreenState();
}

class _LanguageSelectScreenState extends State<LanguageSelectScreen> {
  String _selected = 'English';
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final list = languageRows(_query);
    // Flip cover screen, phone on its side: only the search stays above the list.
    final short = Breakpoints.isShort(MediaQuery.sizeOf(context).height);
    return Scaffold(
      appBar: const TopBar(title: 'Select Translation Language'),
      body: PageWidth(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(16, short ? 3 : 16, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!short) ...[
                    const _StepPill(text: 'Step 1/2'),
                    const SizedBox(height: 12),
                    Text(
                      tr('Customer messages in other languages can be translated to the language you choose.'),
                      style: AppText.bodyMd.copyWith(color: AppColors.ink2),
                    ),
                    const SizedBox(height: 14),
                  ],
                  SizedBox(
                    height: short ? 42 : null,
                    child: SearchField(compact: short, hint: tr('Search {0} languages...', [languages.length]), onChanged: (v) => setState(() => _query = v)),
                  ),
                  SizedBox(height: short ? 2 : 8),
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
                  if (l is! Language) return Padding(padding: const EdgeInsets.only(top: 8), child: SmallCaps('$l'));
                  final sel = l.name == _selected;
                  return Material(
                    color: sel ? AppColors.primaryWash : AppColors.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(color: sel ? AppColors.primary : AppColors.border, width: sel ? 1.6 : 1),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => setState(() => _selected = l.name),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(l.label, style: AppText.bodyLg.copyWith(fontWeight: sel ? FontWeight.w700 : FontWeight.w500)),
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
    child: Text(tr(text), style: AppText.labelSm.copyWith(color: AppColors.primaryDeep)),
  );
}

class StepPill extends _StepPill {
  const StepPill({required super.text});
}
