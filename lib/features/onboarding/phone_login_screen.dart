import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_language.dart';
import '../../core/layout/adaptive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/brand_logo.dart';
import '../../core/widgets/widgets.dart';
import '../../state/accounts.dart';
import '../../state/app_state.dart';
import 'otp_screen.dart';
import 'setup_page.dart';

class PhoneLoginScreen extends StatefulWidget {
  const PhoneLoginScreen({super.key, this.onCancel});

  /// Set when one more account is added: goes back to the account that was open.
  final VoidCallback? onCancel;

  @override
  State<PhoneLoginScreen> createState() => _PhoneLoginScreenState();
}

class _PhoneLoginScreenState extends State<PhoneLoginScreen> {
  final _phone = TextEditingController();
  final _focus = FocusNode();
  String _code = '+91';
  String _flag = '🇮🇳';
  bool _loading = false;

  static const _countries = [('🇮🇳', '+91', 'India'), ('🇵🇰', '+92', 'Pakistan'), ('🇦🇪', '+971', 'UAE'), ('🇧🇩', '+880', 'Bangladesh')];

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _phone.dispose();
    _focus.dispose();
    super.dispose();
  }

  bool get _valid => _phone.text.replaceAll(' ', '').length >= 9;

  Future<void> _next() async {
    final full = '$_code ${_phone.text.trim()}';
    if (widget.onCancel != null && context.read<Accounts>().hasNumber(full)) {
      showToast(context, 'This number is already on this phone', icon: Icons.error_outline_rounded);
      return;
    }
    setState(() => _loading = true);
    await context.read<AppState>().sendOtp(full);
    if (!mounted) return;
    setState(() => _loading = false);
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const OtpScreen()));
  }

  void _pickCountry() {
    showAppSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final c in _countries)
              ListTile(
                leading: Text(c.$1, style: const TextStyle(fontSize: 24)),
                title: Text(c.$3, style: AppText.bodyMd),
                trailing: Text(c.$2, style: AppText.labelMd),
                onTap: () {
                  setState(() {
                    _flag = c.$1;
                    _code = c.$2;
                  });
                  Navigator.pop(ctx);
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final focused = _focus.hasFocus;
    final cancel = widget.onCancel;
    // Flip cover screen, phone on its side: smaller top, so the number box is visible at once.
    final short = Breakpoints.isShort(MediaQuery.sizeOf(context).height);
    final card = SetupPage.isCard(context);
    final align = card ? TextAlign.center : TextAlign.start;
    String line(String text) => short || card ? tr(text).replaceAll('\n', ' ') : tr(text);
    final page = SetupPage(
      bar: cancel == null
          ? const TopBar(title: 'IndooChat Business', center: true, showBack: false)
          : TopBar(
              title: 'Add another account',
              leading: CircleIconBtn(icon: Icons.arrow_back_rounded, tooltip: 'Back', onTap: cancel),
            ),
      body: ListView(
        shrinkWrap: card,
        padding: EdgeInsets.fromLTRB(16, short ? 12 : 28, 16, 16),
        children: [
          if (card) ...const [Center(child: BrandLogo(size: 76)), SizedBox(height: 20)],
          Text(
            line('Enter your business\nphone number'),
            style: AppText.headlineLg.copyWith(fontSize: short ? 19 : 26),
            textAlign: align,
          ),
          SizedBox(height: short ? 4 : 8),
          Text(
            line('We will send an SMS code to verify your\nbusiness account.'),
            style: AppText.bodyMd.copyWith(color: AppColors.ink2),
            textAlign: align,
          ),
          SizedBox(height: short ? 10 : 22),
          AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.input,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: focused ? AppColors.primary : AppColors.border, width: focused ? 1.6 : 1),
            ),
            child: Row(
              children: [
                InkWell(
                  onTap: _pickCountry,
                  borderRadius: const BorderRadius.horizontal(left: Radius.circular(14)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Row(
                      children: [
                        Text(_flag, style: const TextStyle(fontSize: 18)),
                        const SizedBox(width: 4),
                        Text(_code, style: AppText.bodyLg.copyWith(fontWeight: FontWeight.w600)),
                        const SizedBox(width: 4),
                        Icon(Icons.expand_more_rounded, color: AppColors.ink3, size: 20),
                      ],
                    ),
                  ),
                ),
                Container(width: 1, height: 56, color: AppColors.border),
                Expanded(
                  child: TextField(
                    controller: _phone,
                    focusNode: _focus,
                    autofocus: false,
                    keyboardType: TextInputType.phone,
                    onChanged: (_) => setState(() {}),
                    style: AppText.bodyLg.copyWith(fontWeight: FontWeight.w500, letterSpacing: 0.3),
                    decoration: InputDecoration(
                      filled: false,
                      hintText: tr('Phone number'),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Icon(Icons.lock_outline_rounded, size: 16, color: AppColors.ink3),
              const SizedBox(width: 6),
              Expanded(child: Text(tr('Dedicated IndooChat Business account · separate from personal IndooChat'), style: AppText.labelXs)),
            ],
          ),
        ],
      ),
      button: PrimaryButton(label: 'Next', loading: _loading, onPressed: _valid ? _next : null),
    );
    if (cancel == null) return page;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) cancel();
      },
      child: page,
    );
  }
}
