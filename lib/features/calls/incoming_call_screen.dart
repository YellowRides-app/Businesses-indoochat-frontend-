import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_language.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../state/app_state.dart';
import '../chats/chat_screen.dart';
import 'active_call_screen.dart';

class IncomingCallScreen extends StatelessWidget {
  const IncomingCallScreen({super.key, required this.conversationId});
  final String conversationId;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final c = s.conversationById(conversationId)!;
    return DarkScreen(
      child: Scaffold(
        backgroundColor: AppColors.callBg,
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [AppColors.callBg, AppColors.callBgDeep], begin: Alignment.topCenter, end: Alignment.bottomCenter),
          ),
          child: SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.callDock,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.callBorder),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.lock_rounded, size: 14, color: Colors.white70),
                      const SizedBox(width: 6),
                      Text(tr('End-to-End Encrypted Business Call'), style: AppText.labelXs.copyWith(color: Colors.white70, fontSize: 12)),
                    ],
                  ),
                ),
                // Caller on the left and buttons on the right when the window is short.
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final caller = Center(
                        child: SingleChildScrollView(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _PulseAvatar(initials: c.customer.initials),
                              const SizedBox(height: 26),
                              Text(c.customer.name, style: AppText.headlineLg.copyWith(color: Colors.white, fontSize: 28)),
                              const SizedBox(height: 8),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 30),
                                child: Text(
                                  tr('IndooChat Business Voice Call{0}', [c.orderRef != null ? ' · ${c.orderRef}' : '']),
                                  textAlign: TextAlign.center,
                                  style: AppText.bodyMd.copyWith(color: Colors.white70),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                      final actions = ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TextButton.icon(
                              onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => ChatScreen(conversationId: c.id))),
                              icon: const Icon(Icons.chat_bubble_outline_rounded, color: Colors.white),
                              label: Text(tr('Message'), style: AppText.labelLg.copyWith(color: Colors.white)),
                              style: TextButton.styleFrom(
                                backgroundColor: AppColors.callDock,
                                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                                shape: const StadiumBorder(side: BorderSide(color: AppColors.callBorder)),
                              ),
                            ),
                            const SizedBox(height: 36),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                _RoundAction(
                                  icon: Icons.call_end_rounded,
                                  label: 'Decline',
                                  color: AppColors.destructive,
                                  onTap: () {
                                    Navigator.pop(context);
                                    showToast(context, 'Call declined · auto-reply sent', icon: Icons.call_end_rounded);
                                  },
                                ),
                                _RoundAction(
                                  icon: Icons.call_rounded,
                                  label: 'Accept',
                                  color: AppColors.callAccept,
                                  onTap: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => ActiveCallScreen(conversationId: c.id))),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                      if (box.maxHeight < 520 && box.maxWidth > box.maxHeight) {
                        return Row(
                          children: [
                            Expanded(child: caller),
                            Expanded(
                              child: Center(child: SingleChildScrollView(child: actions)),
                            ),
                          ],
                        );
                      }
                      return Column(
                        children: [
                          Expanded(child: caller),
                          actions,
                          const SizedBox(height: 40),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RoundAction extends StatelessWidget {
  const _RoundAction({required this.icon, required this.label, required this.color, required this.onTap});
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Material(
        color: color,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(width: 72, height: 72, child: Icon(icon, color: Colors.white, size: 32)),
        ),
      ),
      const SizedBox(height: 8),
      Text(tr(label), style: AppText.labelMd.copyWith(color: Colors.white)),
    ],
  );
}

class _PulseAvatar extends StatefulWidget {
  const _PulseAvatar({required this.initials});
  final String initials;
  @override
  State<_PulseAvatar> createState() => _PulseAvatarState();
}

class _PulseAvatarState extends State<_PulseAvatar> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 200,
      height: 200,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, _) => Stack(
          alignment: Alignment.center,
          children: [
            for (final offset in [0.0, 0.5])
              Builder(
                builder: (_) {
                  final t = (_c.value + offset) % 1;
                  return Container(
                    width: 130 + 70 * t,
                    height: 130 + 70 * t,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.callTimer.withValues(alpha: (1 - t) * 0.5), width: 2),
                    ),
                  );
                },
              ),
            Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.callTimer.withValues(alpha: 0.6), width: 3),
              ),
              alignment: Alignment.center,
              child: Text(widget.initials, style: AppText.headlineLg.copyWith(color: Colors.white, fontSize: 40)),
            ),
          ],
        ),
      ),
    );
  }
}

class PulseAvatar extends _PulseAvatar {
  const PulseAvatar({required super.initials});
}
