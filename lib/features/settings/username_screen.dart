import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_language.dart';
import '../../core/layout/adaptive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';
import '../../state/app_state.dart';

/// Settings → Reserve username: a new name, or the one the business already has on Instagram or Facebook.
class UsernameScreen extends StatefulWidget {
  const UsernameScreen({super.key});
  @override
  State<UsernameScreen> createState() => _UsernameScreenState();
}

class _UsernameScreenState extends State<UsernameScreen> {
  late final _name = TextEditingController(text: context.read<AppState>().profile?.username);

  /// Where the name comes from; null for a new one.
  SocialNetwork? _from;
  String? _error;
  bool _checking = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _use(SocialNetwork? from) {
    if (from == _from) return;
    final p = context.read<AppState>().profile;
    setState(() {
      _from = from;
      _error = null;
      _name.text = (from == null ? p?.username : p?.social[from]) ?? '';
    });
  }

  Future<void> _next() async {
    final s = context.read<AppState>();
    final typed = _from == null ? _name.text : _from!.usernameFrom(_name.text);
    if (typed == null) return setState(() => _error = 'Check the username and try again.');
    final name = BusinessProfile.usernameFrom(typed);
    if (name == null) return setState(() => _error = BusinessProfile.usernameRules);
    setState(() => _checking = true);
    final free = await s.usernameAvailable(name);
    if (!mounted) return;
    setState(() {
      _checking = false;
      _error = free ? null : 'This username is taken. Try another one.';
    });
    if (!free) return;
    final done = await openPage<bool>(context, _ConfirmUsernameScreen(name: name));
    if (done != true || !mounted) return;
    showToast(context, tr('{0} is yours now', ['@$name']), icon: Icons.alternate_email_rounded);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final from = _from;
    return Scaffold(
      appBar: const TopBar(title: 'Reserve username'),
      body: PageWidth(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const SizedBox(height: 8),
            const Center(child: _AtBadge()),
            const SizedBox(height: 14),
            Text(tr('Customers can find you by this name instead of your phone number.'), textAlign: TextAlign.center, style: AppText.sub),
            const SizedBox(height: 18),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                FilterPill(label: 'New username', selected: from == null, onTap: () => _use(null)),
                for (final n in SocialNetwork.values) FilterPill(label: n.title, dotColor: n.color, selected: from == n, onTap: () => _use(n)),
              ],
            ),
            const SizedBox(height: 18),
            FieldLabel(from == null ? 'Username' : tr('{0} username or link', [from.title])),
            ScrollSafeField(
              child: TextField(
                controller: _name,
                autocorrect: false,
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.next,
                style: AppText.bodyLg.copyWith(fontSize: 15),
                decoration: InputDecoration(
                  hintText: 'yourbusiness',
                  prefixIcon: Icon(from?.icon ?? Icons.alternate_email_rounded, color: from?.color ?? AppColors.primary, size: 20),
                  errorText: _error == null ? null : tr(_error!),
                  errorMaxLines: 4,
                ),
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
                onSubmitted: (_) => _next(),
              ),
            ),
            if (_error == null)
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
                child: Text(tr(from == null ? BusinessProfile.usernameRules : 'The same name is used for your business here.'), style: AppText.labelXs),
              ),
          ],
        ),
      ),
      bottomNavigationBar: BottomCta(
        child: ValueListenableBuilder(
          valueListenable: _name,
          builder: (_, value, _) => PrimaryButton(label: 'Next', loading: _checking, onPressed: value.text.trim().isEmpty ? null : _next),
        ),
      ),
    );
  }
}

/// The name is free: look at it once more, then reserve it.
class _ConfirmUsernameScreen extends StatefulWidget {
  const _ConfirmUsernameScreen({required this.name});
  final String name;
  @override
  State<_ConfirmUsernameScreen> createState() => _ConfirmUsernameScreenState();
}

class _ConfirmUsernameScreenState extends State<_ConfirmUsernameScreen> {
  bool _saving = false;

  Future<void> _reserve() async {
    setState(() => _saving = true);
    await context.read<AppState>().reserveUsername(widget.name);
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const TopBar(title: 'Reserve username'),
    body: PageWidth(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SizedBox(height: 8),
          const Center(child: _AtBadge()),
          const SizedBox(height: 16),
          Text('@${widget.name}', textAlign: TextAlign.center, style: AppText.headlineLg.copyWith(fontSize: 26)),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.check_circle_rounded, size: 18, color: AppColors.onlineText),
              const SizedBox(width: 6),
              Flexible(
                child: Text(tr('This username is free'), style: AppText.labelMd.copyWith(color: AppColors.onlineText)),
              ),
            ],
          ),
          const SizedBox(height: 22),
          SectionCard(
            child: NavRow(
              icon: Icons.link_rounded,
              title: 'Your chat link',
              subtitle: BusinessProfile.handleFor(widget.name),
              trailing: const SizedBox.shrink(),
              showDivider: false,
            ),
          ),
        ],
      ),
    ),
    bottomNavigationBar: BottomCta(
      child: PrimaryButton(label: 'Reserve username', loading: _saving, onPressed: _reserve),
    ),
  );
}

class _AtBadge extends StatelessWidget {
  const _AtBadge();
  @override
  Widget build(BuildContext context) => Container(
    width: 76,
    height: 76,
    decoration: BoxDecoration(color: AppColors.primaryTint, shape: BoxShape.circle),
    child: Icon(Icons.alternate_email_rounded, color: AppColors.primary, size: 38),
  );
}
