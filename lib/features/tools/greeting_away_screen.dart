import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_language.dart';
import '../../core/layout/adaptive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../state/app_state.dart';

/// The greeting message, or the away message; both are part of the same rules.
class GreetingAwayScreen extends StatefulWidget {
  const GreetingAwayScreen({super.key, required this.away});
  final bool away;
  @override
  State<GreetingAwayScreen> createState() => _GreetingAwayScreenState();
}

class _GreetingAwayScreenState extends State<GreetingAwayScreen> {
  late final TextEditingController _greet;
  late final TextEditingController _away;
  late bool _greetOn;
  late bool _awayOn;
  late int _cooldown;
  late String _schedule;
  bool _saving = false;

  static const _schedules = ['Outside Business Hours (After 8:30 PM & Sun)', 'Always send', 'Custom schedule (Fri 1–3 PM prayer break)'];

  @override
  void initState() {
    super.initState();
    final r = context.read<AppState>().rules!;
    _greet = TextEditingController(text: r.greetingText);
    _away = TextEditingController(text: r.awayText);
    _greetOn = r.greetingEnabled;
    _awayOn = r.awayEnabled;
    _cooldown = r.greetingCooldownDays;
    _schedule = r.awaySchedule;
  }

  @override
  void dispose() {
    _greet.dispose();
    _away.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final s = context.read<AppState>();
    setState(() => _saving = true);
    s.rules!
      ..greetingEnabled = _greetOn
      ..greetingText = _greet.text.trim()
      ..greetingCooldownDays = _cooldown
      ..awayEnabled = _awayOn
      ..awayText = _away.text.trim()
      ..awaySchedule = _schedule;
    await s.saveRules();
    if (!mounted) return;
    setState(() => _saving = false);
    showToast(context, 'Automation rules saved');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TopBar(
        title: widget.away ? 'Away Message' : 'Greeting Message',
        actions: [
          TextButton(
            onPressed: _save,
            child: Text(tr('Save'), style: AppText.labelLg.copyWith(color: AppColors.primary)),
          ),
        ],
      ),
      body: PageWidth(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (!widget.away)
              SectionCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Header(
                      icon: Icons.waving_hand_outlined,
                      title: 'Greeting Message',
                      sub: 'Auto-send on first customer message',
                      value: _greetOn,
                      onChanged: (v) => setState(() => _greetOn = v),
                    ),
                    AnimatedCrossFade(
                      duration: const Duration(milliseconds: 200),
                      crossFadeState: _greetOn ? CrossFadeState.showFirst : CrossFadeState.showSecond,
                      secondChild: const SizedBox(width: double.infinity),
                      firstChild: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 12),
                          const FieldLabel('Message Template'),
                          ScrollSafeField(
                            child: TextField(controller: _greet, maxLines: 4, minLines: 3, style: AppText.bodyMd.copyWith(fontSize: 15)),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(child: Text(tr('Recipients: New customers ({0} d cooldown)', [_cooldown]), style: AppText.sub)),
                              TextButton(
                                onPressed: () => showAppSheet<void>(
                                  context: context,
                                  builder: (ctx) => SafeArea(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(tr('Greeting cooldown'), style: AppText.titleLg),
                                        for (final d in [1, 3, 7, 14, 30])
                                          ListTile(
                                            title: Text(tr('{0} days', [d])),
                                            trailing: d == _cooldown ? Icon(Icons.check_rounded, color: AppColors.primary) : null,
                                            onTap: () {
                                              setState(() => _cooldown = d);
                                              Navigator.pop(ctx);
                                            },
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Text(tr('Edit'), style: AppText.labelMd.copyWith(color: AppColors.primary)),
                                    Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.primary),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            if (widget.away)
              SectionCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Header(
                      icon: Icons.bedtime_outlined,
                      title: 'Away Message',
                      sub: 'Reply automatically when closed',
                      value: _awayOn,
                      onChanged: (v) => setState(() => _awayOn = v),
                    ),
                    AnimatedCrossFade(
                      duration: const Duration(milliseconds: 200),
                      crossFadeState: _awayOn ? CrossFadeState.showFirst : CrossFadeState.showSecond,
                      secondChild: const SizedBox(width: double.infinity),
                      firstChild: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 12),
                          const FieldLabel('Schedule'),
                          Material(
                            color: AppColors.input,
                            borderRadius: BorderRadius.circular(14),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () => showAppSheet<void>(
                                context: context,
                                builder: (ctx) => SafeArea(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      for (final sc in _schedules)
                                        ListTile(
                                          title: Text(tr(sc)),
                                          trailing: sc == _schedule ? Icon(Icons.check_rounded, color: AppColors.primary) : null,
                                          onTap: () {
                                            setState(() => _schedule = sc);
                                            Navigator.pop(ctx);
                                          },
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Row(
                                  children: [
                                    Expanded(child: Text(tr(_schedule), style: AppText.bodyMd)),
                                    Icon(Icons.expand_more_rounded, color: AppColors.ink3),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          const FieldLabel('Away Template'),
                          ScrollSafeField(
                            child: TextField(controller: _away, maxLines: 3, minLines: 2, style: AppText.bodyMd.copyWith(fontSize: 15)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppColors.primaryWash, borderRadius: BorderRadius.circular(14)),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.bolt_rounded, color: AppColors.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      tr('Smart 24-hour cooldown prevents duplicate auto-replies when customers send multiple messages.'),
                      style: AppText.bodyMd.copyWith(color: AppColors.primaryDeep),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomCta(
        child: PrimaryButton(label: 'Save', loading: _saving, onPressed: _save),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.icon, required this.title, required this.sub, required this.value, required this.onChanged});
  final IconData icon;
  final String title;
  final String sub;
  final bool value;
  final ValueChanged<bool> onChanged;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(color: AppColors.primaryTint, shape: BoxShape.circle),
        child: Icon(icon, color: AppColors.primary, size: 21),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tr(title), style: AppText.labelLg),
            Text(tr(sub), style: AppText.sub),
          ],
        ),
      ),
      Toggle(value: value, onChanged: onChanged),
    ],
  );
}
