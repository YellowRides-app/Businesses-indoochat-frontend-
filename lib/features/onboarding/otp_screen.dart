import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_language.dart';
import '../../core/layout/adaptive.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../state/app_state.dart';
import 'language_select_screen.dart';
import 'setup_page.dart';

class OtpScreen extends StatefulWidget {
  const OtpScreen({super.key});

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final _ctrl = TextEditingController();
  final _focus = FocusNode();
  Timer? _timer;
  int _seconds = 28;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _startTimer();
    // The box to fill next is outlined while the keyboard is open.
    _focus.addListener(() => setState(() {}));
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
  }

  void _startTimer() {
    _timer?.cancel();
    _seconds = 28;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_seconds == 0) {
        t.cancel();
      } else {
        setState(() => _seconds--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final ok = await context.read<AppState>().verifyOtp(_ctrl.text);
    if (!mounted) return;
    setState(() => _loading = false);
    if (ok) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LanguageSelectScreen()));
    } else {
      setState(() => _error = 'Enter all 4 digits');
    }
  }

  /// The field can still have the focus after its keyboard was closed: then ask for the keyboard again.
  void _type() {
    _focus.requestFocus();
    SystemChannels.textInput.invokeMethod<void>('TextInput.show');
  }

  @override
  Widget build(BuildContext context) {
    // Flip cover screen, phone on its side: the heading moves into the bar, so the boxes stay visible.
    final short = Breakpoints.isShort(MediaQuery.sizeOf(context).height);
    final wide = SetupPage.isWide(context);
    final align = wide ? TextAlign.center : TextAlign.start;
    final phone = context.select<AppState, String>((s) => s.phone);
    final code = _ctrl.text;
    return SetupPage(
      bar: TopBar(title: short ? 'Verify your number' : 'IndooChat Business', center: !short),
      body: ListView(
        shrinkWrap: wide,
        padding: EdgeInsets.fromLTRB(16, short ? 12 : 28, 16, 16),
        children: [
          if (!short) ...[Text(tr('Verify your number'), style: AppText.headlineLg.copyWith(fontSize: 26), textAlign: align), const SizedBox(height: 8)],
          Text(
            tr('Enter the 4-digit code sent to {0}', [phone]),
            style: AppText.bodyMd.copyWith(color: AppColors.ink2),
            textAlign: align,
          ),
          SizedBox(height: short ? 14 : 28),
          GestureDetector(
            onTap: _type,
            child: Stack(
              children: [
                // hidden input drives the boxes
                Opacity(
                  opacity: 0,
                  child: SizedBox(
                    height: 64,
                    child: TextField(
                      controller: _ctrl,
                      focusNode: _focus,
                      keyboardType: TextInputType.number,
                      maxLength: 4,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      onChanged: (v) {
                        setState(() {});
                        if (v.length == 4) _verify();
                      },
                    ),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(4, (i) {
                    final filled = i < code.length;
                    final active = i == code.length && _focus.hasFocus;
                    return Flexible(
                      child: Container(
                        width: 64,
                        height: 64,
                        margin: const EdgeInsets.symmetric(horizontal: 7),
                        decoration: BoxDecoration(
                          color: AppColors.input,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: active ? AppColors.primary : AppColors.border, width: active ? 1.8 : 1),
                        ),
                        alignment: Alignment.center,
                        child: filled
                            ? Text(code[i], style: AppText.headlineLg.copyWith(fontSize: 26))
                            : active
                            ? Container(width: 2, height: 26, color: AppColors.primary)
                            : null,
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Center(
              child: Text(tr(_error!), style: AppText.labelMd.copyWith(color: AppColors.error)),
            ),
          ],
          SizedBox(height: short ? 8 : 28),
          Center(
            child: TextButton(
              onPressed: _seconds == 0
                  ? () {
                      context.read<AppState>().sendOtp(phone);
                      _startTimer();
                      showToast(context, tr('New code sent to {0}', [phone]));
                    }
                  : null,
              child: Text(
                _seconds == 0 ? tr('Resend code') : tr('Resend code in 00:{0}', [_seconds.toString().padLeft(2, '0')]),
                style: AppText.labelMd.copyWith(color: _seconds == 0 ? AppColors.primary : AppColors.ink3),
              ),
            ),
          ),
        ],
      ),
      button: PrimaryButton(label: 'Verify', loading: _loading, onPressed: code.length == 4 ? _verify : null),
    );
  }
}
