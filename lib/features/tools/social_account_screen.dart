import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/l10n/app_language.dart';
import '../../core/layout/adaptive.dart';
import '../../core/media/media.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';
import '../../state/app_state.dart';

/// Settings → Facebook and Instagram: both pages of the business.
class SocialAccountsScreen extends StatelessWidget {
  const SocialAccountsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final social = context.watch<AppState>().profile?.social ?? const <SocialNetwork, String>{};
    return Scaffold(
      appBar: const TopBar(title: 'Facebook and Instagram'),
      body: PageWidth(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SectionCard(
              child: Column(
                children: [
                  for (final n in SocialNetwork.values.reversed)
                    NavRow(
                      icon: n.icon,
                      iconBg: n.color.withValues(alpha: 0.12),
                      iconColor: n.color,
                      title: n.title,
                      subtitle: social[n] == null ? tr('Add your {0} account', [n.title]) : '@${social[n]}',
                      showDivider: n != SocialNetwork.values.first,
                      onTap: () => openPage(context, SocialAccountScreen(network: n)),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(tr('Customers see it on your business profile and can open it.'), textAlign: TextAlign.center, style: AppText.labelXs),
          ],
        ),
      ),
    );
  }
}

/// Tools or Settings → Instagram / Facebook. Only the public username is asked for, never a password.
class SocialAccountScreen extends StatefulWidget {
  const SocialAccountScreen({super.key, required this.network});
  final SocialNetwork network;
  @override
  State<SocialAccountScreen> createState() => _SocialAccountScreenState();
}

class _SocialAccountScreenState extends State<SocialAccountScreen> {
  late final _name = TextEditingController(text: context.read<AppState>().profile?.social[widget.network]);
  bool _wrong = false;
  bool _saving = false;

  SocialNetwork get _network => widget.network;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save(String? username) async {
    setState(() => _saving = true);
    await context.read<AppState>().setSocial(_network, username);
    if (!mounted) return;
    setState(() => _saving = false);
    _name.text = username ?? '';
    FocusScope.of(context).unfocus();
    showToast(context, tr('{0} updated', [_network.title]), icon: _network.icon);
  }

  void _check() {
    final username = _network.usernameFrom(_name.text);
    setState(() => _wrong = username == null);
    if (username != null) _save(username);
  }

  @override
  Widget build(BuildContext context) {
    final saved = context.watch<AppState>().profile?.social[_network];
    return Scaffold(
      appBar: TopBar(title: _network.title),
      body: PageWidth(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const SizedBox(height: 8),
            Center(
              child: Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(color: _network.color.withValues(alpha: 0.12), shape: BoxShape.circle),
                child: Icon(_network.icon, color: _network.color, size: 38),
              ),
            ),
            const SizedBox(height: 14),
            Text(tr('Customers see it on your business profile and can open it.'), textAlign: TextAlign.center, style: AppText.sub),
            const SizedBox(height: 18),
            FieldLabel(tr('{0} username or link', [_network.title])),
            ScrollSafeField(
              child: TextField(
                controller: _name,
                autocorrect: false,
                keyboardType: TextInputType.url,
                style: AppText.bodyLg.copyWith(fontSize: 15),
                decoration: InputDecoration(hintText: '@yourbusiness', errorText: _wrong ? tr('Check the username and try again.') : null, errorMaxLines: 3),
                onChanged: (_) {
                  if (_wrong) setState(() => _wrong = false);
                },
                onSubmitted: (_) => _check(),
              ),
            ),
            if (saved != null) ...[
              const SizedBox(height: 18),
              SectionCard(
                child: Column(
                  children: [
                    NavRow(
                      icon: Icons.open_in_new_rounded,
                      title: tr('Open {0}', [_network.title]),
                      subtitle: '@$saved',
                      onTap: () => openSocial(context, _network, saved),
                    ),
                    NavRow(
                      icon: Icons.link_off_rounded,
                      iconBg: AppColors.oosBg,
                      iconColor: AppColors.destructive,
                      title: 'Remove',
                      trailing: const SizedBox.shrink(),
                      showDivider: false,
                      onTap: () => _save(null),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: BottomCta(
        child: ValueListenableBuilder(
          valueListenable: _name,
          builder: (_, value, _) => PrimaryButton(label: 'Save', loading: _saving, onPressed: value.text.trim().isEmpty ? null : _check),
        ),
      ),
    );
  }
}

/// Opens the page in the network's app, or in the browser.
Future<void> openSocial(BuildContext context, SocialNetwork network, String username) async {
  final link = network.link(username);
  final opened = await launchUrl(link, mode: LaunchMode.externalApplication).catchError((_) => false);
  if (!opened && context.mounted) shareLink(context, '$link');
}
