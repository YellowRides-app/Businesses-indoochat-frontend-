import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../data/backend_trace.dart';
import '../../state/app_state.dart';
import '../chats/chat_screen.dart';

class ActiveCallScreen extends StatefulWidget {
  const ActiveCallScreen({super.key, required this.conversationId, this.video = false});
  final String conversationId;
  final bool video;

  @override
  State<ActiveCallScreen> createState() => _ActiveCallScreenState();
}

class _ActiveCallScreenState extends State<ActiveCallScreen> {
  late Timer _timer;
  int _secs = 0;
  bool _muted = false;
  bool _speaker = true;
  late bool _video = widget.video;

  @override
  void initState() {
    super.initState();
    BackendTrace.instance.log('POST /calls', BackendStore.redis, 'SET call_active:{userId} EX 120 · LiveKit room token');
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() => _secs++));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  String get _clock => '${(_secs ~/ 60).toString().padLeft(2, '0')}:${(_secs % 60).toString().padLeft(2, '0')}';

  void _end() {
    BackendTrace.instance.log('POST /calls/{id}/end', BackendStore.postgres, 'INSERT call_logs duration=$_clock · DEL call_active (Redis)');
    Navigator.pop(context);
    showToast(context, 'Call ended · $_clock', icon: Icons.call_end_rounded);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final c = s.conversationById(widget.conversationId)!;
    // Order card only for a customer with an open order, showing that order's product.
    final order = c.orderRef;
    final product = s.products.where((p) => p.id == c.orderProductId).firstOrNull;

    return Scaffold(
      backgroundColor: AppColors.callBg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
              child: Row(
                children: [
                  CircleIconBtn(
                    icon: Icons.keyboard_arrow_down_rounded,
                    bg: AppColors.callDock,
                    fg: Colors.white,
                    onTap: () => Navigator.pop(context),
                    tooltip: 'Minimize call',
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          c.customer.name,
                          style: AppText.titleLg.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
                        ),
                        Text(_clock, style: AppText.labelMd.copyWith(color: AppColors.callTimer)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 48), // balances the minimize button so the name stays centred
                ],
              ),
            ),
            const Spacer(),
            if (_video)
              Container(
                width: 240,
                height: 300,
                decoration: BoxDecoration(
                  color: AppColors.callDock,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.callBorder),
                ),
                alignment: Alignment.center,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.videocam_rounded, color: Colors.white38, size: 56),
                    const SizedBox(height: 8),
                    Text('Video preview', style: AppText.labelMd.copyWith(color: Colors.white54)),
                  ],
                ),
              )
            else
              Container(
                width: 160,
                height: 160,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.callDock,
                  border: Border.all(color: AppColors.callBorder, width: 1.5),
                ),
                alignment: Alignment.center,
                child: Container(
                  width: 126,
                  height: 126,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.online.withValues(alpha: 0.7), width: 3),
                  ),
                  alignment: Alignment.center,
                  child: Text(c.customer.initials, style: AppText.headlineLg.copyWith(color: Colors.white, fontSize: 38)),
                ),
              ),
            const SizedBox(height: 30),
            if (order != null)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 22),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.callDock,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.callBorder),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.25), borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.shopping_bag_outlined, color: Colors.white),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            product == null ? 'Order $order' : 'Order $order · ${formatInr(product.price)}',
                            style: AppText.labelLg.copyWith(color: Colors.white, fontSize: 14),
                          ),
                          if (product != null) Text(product.name, style: AppText.labelXs.copyWith(color: Colors.white60, fontSize: 12)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            const Spacer(),
            Container(
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.callDock,
                borderRadius: BorderRadius.circular(36),
                border: Border.all(color: AppColors.callBorder),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _DockBtn(icon: _muted ? Icons.mic_off_rounded : Icons.mic_none_rounded, active: _muted, onTap: () => setState(() => _muted = !_muted)),
                  _DockBtn(icon: Icons.volume_up_rounded, active: _speaker, onTap: () => setState(() => _speaker = !_speaker)),
                  _DockBtn(icon: _video ? Icons.videocam_rounded : Icons.videocam_outlined, active: _video, onTap: () => setState(() => _video = !_video)),
                  _DockBtn(
                    icon: Icons.chat_bubble_outline_rounded,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(conversationId: c.id))),
                  ),
                  _DockBtn(icon: Icons.call_end_rounded, bg: AppColors.destructive, onTap: _end),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DockBtn extends StatelessWidget {
  const _DockBtn({required this.icon, required this.onTap, this.active = false, this.bg});
  final IconData icon;
  final VoidCallback onTap;
  final bool active;
  final Color? bg;
  @override
  Widget build(BuildContext context) => Material(
    color: bg ?? (active ? Colors.white : const Color(0xFF223244)),
    shape: const CircleBorder(),
    child: InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: SizedBox(width: 54, height: 54, child: Icon(icon, color: bg != null ? Colors.white : (active ? AppColors.ink : Colors.white), size: 24)),
    ),
  );
}
