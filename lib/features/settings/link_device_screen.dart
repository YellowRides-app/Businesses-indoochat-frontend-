import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_language.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';
import '../../state/app_state.dart';

/// QR that IndooWeb (the desktop browser client) shows on its login page:
///   `indoo-web://link?d=DEVICE_NAME&s=SESSION_ID`
/// Anything else is rejected so a random QR can't link a device.
class IndooWebQr {
  IndooWebQr(this.device, this.session);
  final String device;
  final String session;

  static IndooWebQr? parse(String? raw) {
    if (raw == null) return null;
    final uri = Uri.tryParse(raw.trim());
    if (uri == null || uri.scheme != 'indoo-web' || uri.host != 'link') return null;
    final s = uri.queryParameters['s'];
    if (s == null || s.isEmpty) return null;
    return IndooWebQr(uri.queryParameters['d']?.trim().isNotEmpty == true ? uri.queryParameters['d']!.trim() : 'IndooWeb · Browser', s);
  }
}

/// Full-screen scanner opened from "Link a Device (Scan QR)".
class LinkDeviceScreen extends StatefulWidget {
  const LinkDeviceScreen({super.key});

  @override
  State<LinkDeviceScreen> createState() => _LinkDeviceScreenState();
}

class _LinkDeviceScreenState extends State<LinkDeviceScreen> with SingleTickerProviderStateMixin {
  final _controller = MobileScannerController(detectionSpeed: DetectionSpeed.noDuplicates, formats: const [BarcodeFormat.qrCode]);
  late final AnimationController _line = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat(reverse: true);
  bool _busy = false;
  bool _noCamera = false;
  String? _lastBad;
  String? _linkingTo;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      final none = _controller.value.error != null;
      if (none != _noCamera && mounted) setState(() => _noCamera = none);
    });
  }

  @override
  void dispose() {
    _line.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handle(String? raw) async {
    if (_busy) return;
    final qr = IndooWebQr.parse(raw);
    if (qr == null) {
      if (raw != _lastBad) {
        _lastBad = raw;
        HapticFeedback.heavyImpact();
        showToast(context, 'Not an IndooWeb QR · open web.indoochat.biz on your computer', icon: Icons.error_outline_rounded);
      }
      return;
    }
    HapticFeedback.mediumImpact();
    await _link(qr.device);
  }

  /// Scan → log in straight away (no extra steps), like WhatsApp Web.
  Future<void> _link(String device) async {
    setState(() {
      _busy = true;
      _linkingTo = device;
    });
    await _controller.stop();
    // backend: POST /business/devices/link {session_id} → Redis session + E2EE key exchange
    await Future<void>.delayed(const Duration(milliseconds: 1400));
    if (!mounted) return;
    final s = context.read<AppState>();
    s.toggle(() => s.linkedDevices.insert(0, LinkedDevice(name: device, status: 'Active now', icon: _iconFor(device))));
    showToast(context, tr('Logged in on {0}', [device]), icon: Icons.devices_rounded);
    Navigator.pop(context);
  }

  static IconData _iconFor(String d) {
    final l = d.toLowerCase();
    if (l.contains('ipad') || l.contains('tablet')) return Icons.tablet_mac_rounded;
    if (l.contains('windows') || l.contains('linux')) return Icons.desktop_windows_rounded;
    return Icons.laptop_mac_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final count = context.watch<AppState>().linkedDevices.length;
    return DarkScreen(
      child: Scaffold(
        backgroundColor: Colors.black,
        body: LayoutBuilder(
          builder: (context, box) {
            final side = (box.maxWidth * 0.68).clamp(200.0, 320.0);
            final window = Rect.fromCenter(center: Offset(box.maxWidth / 2, box.maxHeight * 0.40), width: side, height: side);
            return Stack(
              children: [
                Positioned.fill(
                  child: MobileScanner(
                    controller: _controller,
                    scanWindow: window,
                    onDetect: (c) => _handle(c.barcodes.isEmpty ? null : c.barcodes.first.rawValue),
                    errorBuilder: (context, e) => _CameraError(error: e),
                  ),
                ),
                if (!_noCamera) ...[
                  Positioned.fill(
                    child: IgnorePointer(child: CustomPaint(painter: _ScanFramePainter(window))),
                  ),
                  Positioned.fromRect(
                    rect: window.deflate(14),
                    child: IgnorePointer(
                      child: AnimatedBuilder(
                        animation: _line,
                        builder: (_, _) => Align(
                          alignment: Alignment(0, _line.value * 2 - 1),
                          child: Container(
                            height: 2.5,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(2),
                              boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.7), blurRadius: 12)],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
                // top bar
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: Row(
                      children: [
                        _RoundBtn(icon: Icons.close_rounded, label: 'Close scanner', onTap: () => Navigator.pop(context)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(tr('Link a Device'), style: AppText.labelLg.copyWith(color: Colors.white, fontSize: 18)),
                        ),
                        if (!_noCamera)
                          ValueListenableBuilder<MobileScannerState>(
                            valueListenable: _controller,
                            builder: (_, st, _) => _RoundBtn(
                              icon: st.torchState == TorchState.on ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                              label: 'Torch',
                              active: st.torchState == TorchState.on,
                              onTap: st.torchState == TorchState.unavailable
                                  ? () => showToast(context, 'No torch on this camera', icon: Icons.flash_off_rounded)
                                  : () => _controller.toggleTorch(),
                            ),
                          ),
                        if (!_noCamera) ...[
                          const SizedBox(width: 8),
                          _RoundBtn(icon: Icons.cameraswitch_rounded, label: 'Switch camera', onTap: () => _controller.switchCamera()),
                        ],
                      ],
                    ),
                  ),
                ),
                // hint under the frame
                if (!_noCamera)
                  Positioned(
                    left: 24,
                    right: 24,
                    top: window.bottom + 18,
                    child: Text(
                      _busy ? tr('QR found ✓') : tr('Point your phone at the QR code on your computer screen'),
                      textAlign: TextAlign.center,
                      style: AppText.labelMd.copyWith(color: Colors.white),
                    ),
                  ),
                // bottom card
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.fromLTRB(20, 18, 20, 18 + MediaQuery.paddingOf(context).bottom),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tr('How to link'), style: AppText.labelLg),
                        const SizedBox(height: 8),
                        const _Step(n: 1, text: 'On your computer open web.indoochat.biz'),
                        const _Step(n: 2, text: 'Choose "Log in with IndooChat Business"'),
                        const _Step(n: 3, text: 'Scan the QR code shown there'),
                        const SizedBox(height: 6),
                        Text(
                          tr('{0} of 4 devices linked · your phone doesn\'t need to stay online', [count]),
                          style: AppText.labelXs.copyWith(color: AppColors.ink3),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_linkingTo != null)
                  Positioned.fill(
                    child: Container(
                      color: Colors.black.withValues(alpha: 0.75),
                      alignment: Alignment.center,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CircularProgressIndicator(color: Colors.white),
                          const SizedBox(height: 18),
                          Text(tr('Logging in…'), style: AppText.labelLg.copyWith(color: Colors.white, fontSize: 18)),
                          const SizedBox(height: 4),
                          Text(_linkingTo!, style: AppText.labelMd.copyWith(color: Colors.white70)),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.n, required this.text});
  final int n;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      children: [
        Container(
          width: 22,
          height: 22,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: AppColors.primaryTint, shape: BoxShape.circle),
          child: Text(
            '$n',
            style: AppText.labelXs.copyWith(color: AppColors.primary, fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(tr(text), style: AppText.bodyMd)),
      ],
    ),
  );
}

class _RoundBtn extends StatelessWidget {
  const _RoundBtn({required this.icon, required this.label, required this.onTap, this.active = false});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: tr(label),
    child: Material(
      color: active ? Colors.white : Colors.white.withValues(alpha: 0.18),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(width: 44, height: 44, child: Icon(icon, color: active ? Colors.black : Colors.white, size: 22)),
      ),
    ),
  );
}

/// Dims everything except the scan window and draws rounded corner brackets.
class _ScanFramePainter extends CustomPainter {
  _ScanFramePainter(this.window);
  final Rect window;

  @override
  void paint(Canvas canvas, Size size) {
    final rr = RRect.fromRectAndRadius(window, const Radius.circular(22));
    final dim = Path()
      ..addRect(Offset.zero & size)
      ..addRRect(rr)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(dim, Paint()..color = Colors.black.withValues(alpha: 0.55));

    final p = Paint()
      ..color = Colors.white
      ..strokeWidth = 5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const len = 34.0, r = 22.0;
    final l = window.left, t = window.top, rt = window.right, b = window.bottom;
    for (final path in [
      Path()
        ..moveTo(l, t + len)
        ..lineTo(l, t + r)
        ..arcToPoint(Offset(l + r, t), radius: const Radius.circular(r))
        ..lineTo(l + len, t),
      Path()
        ..moveTo(rt - len, t)
        ..lineTo(rt - r, t)
        ..arcToPoint(Offset(rt, t + r), radius: const Radius.circular(r))
        ..lineTo(rt, t + len),
      Path()
        ..moveTo(rt, b - len)
        ..lineTo(rt, b - r)
        ..arcToPoint(Offset(rt - r, b), radius: const Radius.circular(r))
        ..lineTo(rt - len, b),
      Path()
        ..moveTo(l + len, b)
        ..lineTo(l + r, b)
        ..arcToPoint(Offset(l, b - r), radius: const Radius.circular(r))
        ..lineTo(l, b - len),
    ]) {
      canvas.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(_ScanFramePainter old) => old.window != window;
}

class _CameraError extends StatelessWidget {
  const _CameraError({required this.error});
  final MobileScannerException error;

  @override
  Widget build(BuildContext context) {
    final denied = error.errorCode == MobileScannerErrorCode.permissionDenied;
    return Container(
      color: const Color(0xFF0E161A),
      alignment: const Alignment(0, -0.35),
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(denied ? Icons.no_photography_outlined : Icons.videocam_off_outlined, color: Colors.white70, size: 48),
          const SizedBox(height: 14),
          Text(denied ? tr('Camera access is off') : tr('Camera not available'), style: AppText.labelLg.copyWith(color: Colors.white, fontSize: 18)),
          const SizedBox(height: 6),
          Text(
            denied
                ? tr('Allow camera for IndooChat Business in your phone Settings to scan the QR.')
                : tr('This device has no camera. Open Link a Device on a phone with a camera to scan the QR.'),
            textAlign: TextAlign.center,
            style: AppText.sub.copyWith(color: Colors.white70),
          ),
        ],
      ),
    );
  }
}
