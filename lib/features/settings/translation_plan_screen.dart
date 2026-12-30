import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_language.dart';
import '../../core/layout/adaptive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../data/translation_subscription.dart';
import '../../state/app_state.dart';

/// Settings → Language Intelligence → Translation plan: price, what is included and, once bought, the characters left.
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
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: TopBar(title: 'Translation Plan', center: true, color: AppColors.surface),
      body: plan == null
          ? Center(
              child: _failed
                  ? TextButton(onPressed: _load, child: Text(tr('Could not load. Tap to retry')))
                  : CircularProgressIndicator(color: AppColors.primary),
            )
          : Column(
              children: [
                Expanded(
                  child: PageWidth(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      children: [
                        _Hero(plan),
                        const SizedBox(height: 28),
                        const Padding(padding: EdgeInsetsDirectional.only(start: 8, bottom: 10), child: SmallCaps('Included')),
                        const _Included(),
                      ],
                    ),
                  ),
                ),
                if (plan.available) _BuyBar(plan),
              ],
            ),
    );
  }
}

/// What the plan costs, or how much of it is left once bought.
class _Hero extends StatelessWidget {
  const _Hero(this.plan);
  final TranslationSubscription plan;

  static final _soft = Colors.white.withValues(alpha: 0.75);
  static TextStyle get _number => AppText.titleXl.copyWith(fontSize: 40, height: 1.1, fontWeight: FontWeight.w800, letterSpacing: -1, color: Colors.white);
  static TextStyle get _small => AppText.sub.copyWith(fontSize: 14, color: _soft);

  /// The theme's own colour, deep enough for white text in every theme.
  static List<Color> get _colors {
    final base = HSLColor.fromColor(AppColors.primary);
    final deep = base.withSaturation(base.saturation.clamp(0.0, 0.5));
    return [deep.withLightness(0.26).toColor(), deep.withLightness(0.16).toColor()];
  }

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: _colors),
      borderRadius: BorderRadius.circular(24),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const CustomPaint(size: Size.square(20), painter: _CrownPainter(AppColors.saffronGold)),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                tr(plan.active ? 'Premium · Active' : 'IndooChat Premium'),
                style: AppText.labelLg.copyWith(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.saffronGold),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (plan.active)
          ..._usage()
        else ...[
          Text(
            tr('Talk to anyone, in any language.'),
            style: AppText.titleXl.copyWith(fontSize: 20, height: 1.3, fontWeight: FontWeight.w800, color: Colors.white),
          ),
          const SizedBox(height: 20),
          if (plan.available) ...[
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: 8,
              children: [
                Text(plan.money(), style: _number),
                Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Text(tr('per month'), style: AppText.bodyMd.copyWith(fontSize: 16, color: _soft)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(tr('About {0} a day', [plan.perDay]), style: _small),
          ] else
            Text(tr('Coming soon in your country'), style: AppText.bodyMd.copyWith(fontSize: 16, color: _soft)),
        ],
      ],
    ),
  );

  List<Widget> _usage() {
    final days = plan.daysLeft;
    return [
      Text(tr('Characters left'), style: _small),
      const SizedBox(height: 4),
      Wrap(
        crossAxisAlignment: WrapCrossAlignment.end,
        spacing: 8,
        children: [
          Text(groupDigits(plan.remaining), style: _number),
          Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: Text('/ ${groupDigits(plan.charLimit)}', style: AppText.bodyMd.copyWith(fontSize: 16, color: _soft)),
          ),
        ],
      ),
      const SizedBox(height: 16),
      ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: LinearProgressIndicator(
          value: plan.charLimit == 0 ? 0 : plan.remaining / plan.charLimit,
          minHeight: 8,
          backgroundColor: Colors.white.withValues(alpha: 0.18),
          valueColor: const AlwaysStoppedAnimation(AppColors.saffronGold),
        ),
      ),
      if (days != null) ...[
        const SizedBox(height: 12),
        Text(days == 1 ? tr('1 day left') : tr('{0} days left', [days]), style: _small),
      ],
    ];
  }
}

/// A small crown, as Material has none.
class _CrownPainter extends CustomPainter {
  const _CrownPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24); // drawn on a 24 x 24 grid
    final crown = Path()
      ..moveTo(3, 7)
      ..lineTo(7.6, 10)
      ..lineTo(12, 3.6)
      ..lineTo(16.4, 10)
      ..lineTo(21, 7)
      ..lineTo(18.8, 16.6)
      ..lineTo(5.2, 16.6)
      ..close();
    final edge = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas
      ..drawPath(crown, Paint()..color = color)
      ..drawPath(crown, edge)
      ..drawLine(const Offset(6, 21), const Offset(18, 21), edge);
  }

  @override
  bool shouldRepaint(_CrownPainter old) => old.color != color;
}

class _Included extends StatelessWidget {
  const _Included();

  static const _items = [
    (Icons.translate_rounded, '45,000 characters every month', 'About 1,500 everyday messages'),
    (Icons.language_rounded, '400+ Languages', "Every Indian language and the world's major ones"),
    (Icons.auto_awesome_outlined, 'Automatic Translation', 'Incoming messages, in your language'),
    (Icons.calendar_month_outlined, 'Cancel Anytime', 'Renews every month until you stop it'),
  ];

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(color: AppColors.input, borderRadius: BorderRadius.circular(24)),
    child: Column(
      children: [
        for (final (i, (icon, title, sub)) in _items.indexed) ...[
          if (i > 0) Divider(height: 1, color: AppColors.border),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.12), shape: BoxShape.circle),
                  child: Icon(icon, size: 19, color: AppColors.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tr(title), style: AppText.labelLg.copyWith(fontSize: 15, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      Text(tr(sub), style: AppText.sub.copyWith(fontSize: 12)),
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

class _BuyBar extends StatelessWidget {
  const _BuyBar(this.plan);
  final TranslationSubscription plan;

  @override
  Widget build(BuildContext context) {
    final end = plan.periodEnd;
    final label = switch (plan) {
      _ when plan.running && end != null => tr('Plan active till {0}', [MaterialLocalizations.of(context).formatShortDate(end)]),
      _ when plan.running => tr('Plan active'),
      _ when plan.active => tr('Renew · {0}', [plan.money()]),
      _ => tr('Subscribe · {0}/month', [plan.money()]),
    };
    return BottomCta(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              // Paying for a plan is not part of this app yet, so the button only says so.
              onPressed: plan.running ? null : () => showToast(context, 'Payment is not available yet', icon: Icons.info_outline_rounded),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppColors.input,
                disabledForegroundColor: AppColors.ink2,
                shape: const StadiumBorder(),
              ),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: AppText.labelLg.copyWith(fontSize: 16, fontWeight: FontWeight.w700, color: plan.running ? AppColors.ink2 : Colors.white),
              ),
            ),
          ),
          if (plan.running) ...[
            const SizedBox(height: 8),
            Text(tr('You can renew once your characters run out or the plan ends'), textAlign: TextAlign.center, style: AppText.sub.copyWith(fontSize: 12)),
          ],
        ],
      ),
    );
  }
}
