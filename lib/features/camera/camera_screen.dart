import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_language.dart';
import '../../core/layout/adaptive.dart';
import '../../core/media/media.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';
import '../../state/app_state.dart';
import '../chats/chat_media.dart';

/// Business camera: pick photo/video mode, front/back camera and a catalog
/// product to tag, then the shutter opens the phone's real camera (the
/// gallery tile opens the photo library). The result can be sent to a chat,
/// posted as a status or added to the tagged product's photos.
class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});
  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  bool _front = false;
  bool _video = false;
  int _productIndex = 0;
  bool _tag = true;

  Future<void> _capture(ImageSource source) async {
    final path = _video ? await takeOrPickVideo(context, source, front: _front) : await takeOrPickPhoto(context, source, front: _front);
    if (path == null || !mounted) return;
    final s = context.read<AppState>();
    final p = _tag && s.products.isNotEmpty ? s.products[_productIndex % s.products.length] : null;
    openPage(context, CapturedScreen(path: path, isVideo: _video, product: p));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final products = s.products;
    final p = products.isEmpty || !_tag ? null : products[_productIndex % products.length];
    return DarkScreen(
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            Positioned.fill(
              child: Container(
                decoration: const BoxDecoration(gradient: RadialGradient(colors: [Color(0xFF134E4A), Color(0xFF0E161A)], radius: 0.9)),
                child: Breakpoints.isShort(MediaQuery.sizeOf(context).height)
                    ? null
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(_video ? Icons.videocam_rounded : Icons.photo_camera_rounded, size: 96, color: const Color(0xFFF4A62A)),
                          const SizedBox(height: 14),
                          Text(
                            _video ? tr('Tap the red button to record a video') : tr('Tap the shutter to take a photo'),
                            style: AppText.bodyMd.copyWith(color: Colors.white70),
                          ),
                          const SizedBox(height: 4),
                          Text(tr('{0} camera', [_front ? tr('Front') : tr('Back')]), style: AppText.labelXs.copyWith(color: Colors.white54)),
                        ],
                      ),
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        CircleIconBtn(
                          icon: Icons.close_rounded,
                          bg: Colors.black45,
                          fg: Colors.white,
                          onTap: () => Navigator.pop(context),
                          tooltip: 'Close camera',
                        ),
                        const Spacer(),
                        CircleIconBtn(
                          icon: _front ? Icons.camera_front_outlined : Icons.camera_rear_outlined,
                          bg: Colors.black45,
                          fg: Colors.white,
                          tooltip: 'Flip camera',
                          onTap: () {
                            setState(() => _front = !_front);
                            showToast(context, _front ? 'Front camera' : 'Back camera', icon: Icons.flip_camera_ios_outlined);
                          },
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  if (products.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 20),
                      padding: const EdgeInsetsDirectional.fromSTEB(14, 4, 4, 4),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(_tag ? Icons.sell_rounded : Icons.sell_outlined, color: _tag ? AppColors.primary : AppColors.ink3, size: 19),
                          const SizedBox(width: 8),
                          Flexible(
                            child: GestureDetector(
                              onTap: () => setState(() {
                                if (_tag) _productIndex++;
                                _tag = true;
                              }),
                              child: Text(
                                p == null ? tr('Tag a catalog product') : tr('Tag: {0} ({1})', [p.name, formatInr(p.price)]),
                                overflow: TextOverflow.ellipsis,
                                style: AppText.labelMd.copyWith(color: AppColors.ink),
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: p == null ? tr('Tag a product') : tr('Remove tag'),
                            visualDensity: VisualDensity.compact,
                            onPressed: () => setState(() => _tag = !_tag),
                            icon: Icon(p == null ? Icons.add_rounded : Icons.close_rounded, color: AppColors.ink3, size: 18),
                          ),
                        ],
                      ),
                    ),
                  if (p != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(tr('Tap the tag to switch product'), style: AppText.labelXs.copyWith(color: Colors.white54)),
                    ),
                  const SizedBox(height: 22),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        Tooltip(
                          message: tr('Open gallery'),
                          child: GestureDetector(
                            onTap: () => _capture(ImageSource.gallery),
                            child: Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                color: Colors.white24,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.white, width: 2),
                              ),
                              child: Icon(_video ? Icons.video_library_outlined : Icons.photo_library_outlined, color: Colors.white),
                            ),
                          ),
                        ),
                        Semantics(
                          button: true,
                          label: _video ? tr('Record video') : tr('Take photo'),
                          child: GestureDetector(
                            onTap: () => _capture(ImageSource.camera),
                            child: Container(
                              width: 80,
                              height: 80,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 4),
                              ),
                              padding: const EdgeInsets.all(5),
                              child: Container(
                                decoration: BoxDecoration(color: _video ? AppColors.destructive : Colors.white, shape: BoxShape.circle),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 50),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      TextButton(
                        onPressed: () => setState(() => _video = false),
                        child: Text(tr('Photo'), style: AppText.labelLg.copyWith(color: _video ? Colors.white54 : Colors.white)),
                      ),
                      const Text('|', style: TextStyle(color: Colors.white38)),
                      TextButton(
                        onPressed: () => setState(() => _video = true),
                        child: Text(tr('Video'), style: AppText.labelLg.copyWith(color: _video ? Colors.white : Colors.white54)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Preview of what was captured, with what to do with it.
class CapturedScreen extends StatefulWidget {
  const CapturedScreen({super.key, required this.path, required this.isVideo, this.product, this.popTwice = true});
  final String path;
  final bool isVideo;
  final Product? product;

  /// Also close the camera screen underneath when done.
  final bool popTwice;
  @override
  State<CapturedScreen> createState() => _CapturedScreenState();
}

class _CapturedScreenState extends State<CapturedScreen> {
  late final _caption = TextEditingController(text: widget.product == null ? '' : '${widget.product!.name} · ${formatInr(widget.product!.price)}');

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  void _done(String msg, IconData icon) {
    final nav = Navigator.of(context)..pop();
    if (widget.popTwice) nav.pop();
    showToast(context, msg, icon: icon);
  }

  Future<void> _sendToChat() async {
    final s = context.read<AppState>();
    final convId = await showAppSheet<String>(
      context: context,
      scroll: false,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.7),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
                child: Text(tr('Send to'), style: AppText.titleLg),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final c in s.conversations)
                      ListTile(
                        leading: c.isGroup
                            ? PhotoOrIcon(path: c.photoPath, icon: Icons.groups_rounded, size: 40)
                            : Avatar(initials: c.customer.initials, size: 40),
                        title: Text(c.customer.name),
                        trailing: Icon(Icons.send_rounded, color: AppColors.primary),
                        onTap: () => Navigator.pop(ctx, c.id),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (convId == null || !mounted) return;
    s.sendMedia(convId, widget.isVideo ? MessageKind.video : MessageKind.image, widget.path, caption: _caption.text.trim());
    _done(tr('Sent to {0}', [s.conversationById(convId)?.customer.name]), Icons.send_rounded);
  }

  void _postStatus() {
    context.read<AppState>().postStatus(
      caption: _caption.text.trim(),
      imagePath: widget.isVideo ? null : widget.path,
      videoPath: widget.isVideo ? widget.path : null,
      icon: widget.isVideo ? Icons.videocam_rounded : null,
    );
    _done('Posted to your business status', Icons.amp_stories_rounded);
  }

  Future<void> _addToProduct() async {
    final s = context.read<AppState>();
    final p = widget.product!;
    p.photos.add(widget.path);
    await s.saveProduct(p);
    if (!mounted) return;
    _done(tr('Photo added to {0}', [p.name]), Icons.add_photo_alternate_rounded);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final tight = context.keyboardFillsWindow;
    return DarkScreen(
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: tight
            ? null
            : AppBar(
                backgroundColor: Colors.black,
                foregroundColor: Colors.white,
                titleTextStyle: AppText.titleLg.copyWith(color: Colors.white),
                title: Text(widget.isVideo ? tr('Video') : tr('Photo')),
              ),
        body: Column(
          children: [
            Expanded(
              child: Center(
                child: widget.isVideo
                    ? GestureDetector(
                        onTap: () => openFullScreen(context, VideoPlayerScreen(path: widget.path)),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 84),
                              SizedBox(height: 8),
                              Text(tr('Tap to preview video'), style: TextStyle(color: Colors.white70)),
                            ],
                          ),
                        ),
                      )
                    : Image.file(File(widget.path), fit: BoxFit.contain),
              ),
            ),
            Container(
              color: const Color(0xFF0E161A),
              padding: EdgeInsets.fromLTRB(16, tight ? 6 : 12, 16, tight ? 6 : 12),
              child: SafeArea(
                top: false,
                child: Align(
                  heightFactor: 1,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ScrollSafeField(
                          child: TextField(
                            controller: _caption,
                            style: const TextStyle(color: Colors.white),
                            decoration: InputDecoration(
                              hintText: tr('Add a caption…'),
                              hintStyle: const TextStyle(color: Colors.white54),
                              filled: true,
                              fillColor: Colors.white12,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            ),
                          ),
                        ),
                        if (!tight) ...[
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _Action(icon: Icons.send_rounded, label: 'Send to chat', onTap: _sendToChat),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _Action(icon: Icons.amp_stories_outlined, label: 'Post status', onTap: _postStatus),
                              ),
                              if (p != null && !widget.isVideo) ...[
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _Action(icon: Icons.add_photo_alternate_outlined, label: 'Add to product', onTap: _addToProduct),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.primary,
    borderRadius: BorderRadius.circular(14),
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          children: [
            Icon(icon, color: Colors.white),
            const SizedBox(height: 4),
            Text(
              tr(label),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.labelSm.copyWith(color: Colors.white),
            ),
          ],
        ),
      ),
    ),
  );
}
