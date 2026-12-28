import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_language.dart';
import '../../core/layout/adaptive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../data/translation_subscription.dart';
import '../../state/app_state.dart';

const _ink = Color(0xFF111113);
const _gold = Color(0xFFC8A96A);

/// This page keeps its own quiet black, white and gold instead of the app's theme colours, as in IndooChat.
class _Shades {
  const _Shades._(this.surface, this.card, this.text, this.muted, this.line);
  final Color surface;
  final Color card;
  final Color text;
  final Color muted;
  final Color line;

  static _Shades get now => AppColors.dark
      ? const _Shades._(Color(0xFF0B0B0C), Color(0xFF17171A), Color(0xFFF2F1EE), Color(0xFF8E8D89), Color(0xFF26262A))
      : const _Shades._(Color(0xFFF6F5F2), Colors.white, _ink, Color(0xFF716F6A), Color(0xFFE8E6E1));
}

/// Settings → Language Intelligence → Translation plan: price, characters left and what is included.
class TranslationPlanScreen extends StatefulWidget {
  const TranslationPlanScreen({super.key});

  @override
  State<TranslationPlanScreen> createState() => _TranslationPlanScreenState();
}

class _TranslationPlanScreenState extends State<TranslationPlanScreen> {
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() => _failed = false);
    final ok = await context.read<AppState>().refreshSubscription();
    if (mounted && !ok) setState(() => _failed = true);
  }

  @override
  Widget build(BuildContext context) {
    final plan = context.watch<AppState>().subscription;
    final c = _Shades.now;
    if (plan == null) {
      return Scaffold(
        backgroundColor: c.surface,
        appBar: const TopBar(title: 'Translation plan'),
        body: Center(
          child: _failed
              ? TextButton(
                  onPressed: _load,
                  child: Text(tr('Could not load. Tap to retry'), style: AppText.bodyMd.copyWith(color: c.text)),
                )
              : const CircularProgressIndicator(color: _gold),
        ),
      );
    }
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: c.surface,
        // The strip behind the clock stays black, so scrolled text never runs into it.
        body: ColoredBox(
          color: _ink,
          child: SafeArea(
            left: false,
            right: false,
            bottom: false,
            child: ColoredBox(
              color: c.surface,
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: EdgeInsets.zero,
                      children: [
                        _Hero(plan),
                        _Width(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (plan.active) ...[_CharactersLeft(plan), const SizedBox(height: 28)],
                                _Caps('Included', color: c.muted),
                                const SizedBox(height: 12),
                                const _Included(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (plan.available) _BuyBar(plan),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Keeps lines readable on tablets, without taking all the height like [PageWidth].
class _Width extends StatelessWidget {
  const _Width({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    bottom: false,
    child: Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: Breakpoints.maxContent),
        child: child,
      ),
    ),
  );
}

class _Caps extends StatelessWidget {
  const _Caps(this.text, {required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Text(
    tr(text).toUpperCase(),
    style: AppText.labelSm.copyWith(fontSize: 11.5, letterSpacing: capsSpacing(tr(text), 2), fontWeight: FontWeight.w600, color: color),
  );
}

class _Hero extends StatelessWidget {
  const _Hero(this.plan);
  final TranslationSubscription plan;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.only(bottom: 36),
    decoration: const BoxDecoration(
      color: _ink,
      borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
    ),
    child: SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
        child: Column(
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: IconButton(
                tooltip: tr('Back'),
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
              ),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                border: Border.all(color: _gold.withValues(alpha: 0.6)),
                borderRadius: BorderRadius.circular(30),
              ),
              child: _Caps(plan.active ? 'Premium · Active' : 'IndooChat Premium', color: _gold),
            ),
            const SizedBox(height: 20),
            Text(
              tr('Talk to anyone,\nin any language.'),
              textAlign: TextAlign.center,
              style: AppText.titleXl.copyWith(fontSize: 28, height: 1.25, fontWeight: FontWeight.w600, letterSpacing: -0.5, color: Colors.white),
            ),
            const SizedBox(height: 24),
            Container(width: 32, height: 1, color: _gold.withValues(alpha: 0.5)),
            const SizedBox(height: 24),
            if (plan.available) ...[
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.end,
                spacing: 8,
                children: [
                  Text(
                    plan.money(),
                    style: AppText.bodyLg.copyWith(fontSize: 44, height: 1.1, fontWeight: FontWeight.w400, letterSpacing: -1, color: Colors.white),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 7),
                    child: Text(tr('per month'), style: AppText.bodyMd.copyWith(fontSize: 15, color: const Color(0xFF9A9893))),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(tr('Less than {0} a day', [plan.perDay]), style: AppText.sub.copyWith(fontSize: 13, color: const Color(0xFF8A8984))),
            ] else
              Text(
                tr('Coming soon in your country'),
                textAlign: TextAlign.center,
                style: AppText.bodyLg.copyWith(fontSize: 18, color: Colors.white),
              ),
          ],
        ),
      ),
    ),
  );
}

class _CharactersLeft extends StatelessWidget {
  const _CharactersLeft(this.plan);
  final TranslationSubscription plan;

  @override
  Widget build(BuildContext context) {
    final c = _Shades.now;
    final days = plan.daysLeft;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: _Caps('Characters left', color: c.muted)),
              const SizedBox(width: 8),
              if (days != null) Text(days == 1 ? tr('1 day left') : tr('{0} days left', [days]), style: AppText.sub.copyWith(fontSize: 13, color: c.muted)),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: 6,
            children: [
              Text(
                groupDigits(plan.remaining),
                style: AppText.bodyLg.copyWith(fontSize: 34, height: 1.1, fontWeight: FontWeight.w400, letterSpacing: -0.5, color: c.text),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text('/ ${groupDigits(plan.charLimit)}', style: AppText.bodyMd.copyWith(fontSize: 14, color: c.muted)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(
              value: plan.charLimit == 0 ? 0 : plan.remaining / plan.charLimit,
              minHeight: 3,
              backgroundColor: c.line,
              valueColor: const AlwaysStoppedAnimation(_gold),
            ),
          ),
        ],
      ),
    );
  }
}

class _Included extends StatelessWidget {
  const _Included();

  static const _items = [
    (Icons.translate_rounded, '45,000 characters every month', 'About 1,500 everyday messages'),
    (Icons.language_rounded, '400+ languages', "Every Indian language and the world's major ones"),
    (Icons.auto_awesome_outlined, 'Automatic translation', 'Incoming messages, in your language'),
    (Icons.event_outlined, 'No auto-debit', '30 days per payment. Renew anytime'),
  ];

  @override
  Widget build(BuildContext context) {
    final c = _Shades.now;
    return Container(
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.line),
      ),
      child: Column(
        children: [
          for (final (i, (icon, title, sub)) in _items.indexed) ...[
            if (i > 0) Divider(height: 1, color: c.line),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              child: Row(
                children: [
                  Icon(icon, size: 20, color: c.text),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr(title),
                          style: AppText.bodyLg.copyWith(fontSize: 15, fontWeight: FontWeight.w500, color: c.text),
                        ),
                        const SizedBox(height: 2),
                        Text(tr(sub), style: AppText.sub.copyWith(fontSize: 13, color: c.muted)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BuyBar extends StatelessWidget {
  const _BuyBar(this.plan);
  final TranslationSubscription plan;

  @override
  Widget build(BuildContext context) {
    final c = _Shades.now;
    final dark = AppColors.dark;
    final end = plan.periodEnd;
    final label = switch (plan) {
      _ when plan.running && end != null => tr('Plan active till {0}', [MaterialLocalizations.of(context).formatShortDate(end)]),
      _ when plan.running => tr('Plan active'),
      _ when plan.active => tr('Renew · {0}', [plan.money()]),
      _ => tr('Continue · {0}', [plan.money()]),
    };
    return Container(
      decoration: BoxDecoration(
        color: c.card,
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: SafeArea(
        top: false,
        child: _Width(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    // Paying for a plan is not part of this app yet, so the button only says so.
                    onPressed: plan.running ? null : () => showToast(context, 'Payment is not available yet', icon: Icons.info_outline_rounded),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(54),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      backgroundColor: dark ? _gold : _ink,
                      foregroundColor: dark ? _ink : Colors.white,
                      disabledBackgroundColor: c.line,
                      disabledForegroundColor: c.muted,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: AppText.labelLg.copyWith(color: plan.running ? c.muted : null),
                    ),
                  ),
                ),
                if (plan.running) ...[
                  const SizedBox(height: 10),
                  Text(
                    tr('You can renew once your characters run out or the plan ends'),
                    textAlign: TextAlign.center,
                    style: AppText.sub.copyWith(fontSize: 12, color: c.muted),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
