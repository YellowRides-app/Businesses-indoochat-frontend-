import 'dart:io';

import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:material_ui/material_ui.dart';

import '../layout/adaptive.dart';

import '../theme/accent_scope.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

final _picker = ImagePicker();

/// Opens the phone's camera (or gallery). If the device has no camera
/// (e.g. the iOS Simulator) it says so and falls back to the gallery.
/// Returns the picked file's path, or null if cancelled.
Future<String?> takeOrPickPhoto(BuildContext context, ImageSource source, {bool front = false}) async {
  try {
    final f = await _picker.pickImage(source: source, maxWidth: 1600, imageQuality: 85, preferredCameraDevice: front ? CameraDevice.front : CameraDevice.rear);
    return f?.path;
  } catch (_) {
    if (source == ImageSource.camera && context.mounted) {
      showToast(context, 'No camera on this device · opening gallery', icon: Icons.photo_library_outlined);
      final f = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 85);
      return f?.path;
    }
    return null;
  }
}

/// Records / picks a video. Returns its path or null.
Future<String?> takeOrPickVideo(BuildContext context, ImageSource source, {bool front = false}) async {
  try {
    final f = await _picker.pickVideo(
      source: source,
      maxDuration: const Duration(minutes: 2),
      preferredCameraDevice: front ? CameraDevice.front : CameraDevice.rear,
    );
    return f?.path;
  } catch (_) {
    if (source == ImageSource.camera && context.mounted) {
      showToast(context, 'No camera on this device · opening gallery', icon: Icons.video_library_outlined);
      final f = await _picker.pickVideo(source: ImageSource.gallery);
      return f?.path;
    }
    return null;
  }
}

/// Result of [choosePhoto]: a new path, or a request to remove the photo.
class PhotoChoice {
  const PhotoChoice.picked(String this.path) : removed = false;
  const PhotoChoice.removed() : path = null, removed = true;
  final String? path;
  final bool removed;
}

/// Bottom sheet: Take photo · Choose from gallery · (Remove photo).
Future<PhotoChoice?> choosePhoto(BuildContext context, {required String title, bool canRemove = false}) async {
  final action = await showAppSheet<String>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
            child: Text(title, style: AppText.titleLg),
          ),
          ListTile(
            leading: Icon(Icons.photo_camera_outlined, color: AppColors.primary),
            title: const Text('Take photo'),
            onTap: () => Navigator.pop(ctx, 'camera'),
          ),
          ListTile(
            leading: Icon(Icons.photo_library_outlined, color: AppColors.primary),
            title: const Text('Choose from gallery'),
            onTap: () => Navigator.pop(ctx, 'gallery'),
          ),
          if (canRemove)
            ListTile(
              leading: Icon(Icons.delete_outline_rounded, color: AppColors.destructive),
              title: Text('Remove photo', style: TextStyle(color: AppColors.destructive)),
              onTap: () => Navigator.pop(ctx, 'remove'),
            ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
  if (action == null || !context.mounted) return null;
  if (action == 'remove') return const PhotoChoice.removed();
  final path = await takeOrPickPhoto(context, action == 'camera' ? ImageSource.camera : ImageSource.gallery);
  return path == null ? null : PhotoChoice.picked(path);
}

/// Shows a local photo if there is one, otherwise the fallback icon.
class PhotoOrIcon extends StatelessWidget {
  const PhotoOrIcon({super.key, required this.path, required this.icon, this.size = 48, this.bg, this.fg, this.radius, this.iconSize});

  final String? path;
  final IconData icon;
  final double size;
  final Color? bg;
  final Color? fg;

  /// null = circle.
  final double? radius;
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    final bg = AppColors.soft(this.bg ?? AccentScope.of(context).tint);
    final fg = this.fg ?? AccentScope.of(context).primary;
    final shape = radius == null ? BoxShape.circle : BoxShape.rectangle;
    final br = radius == null ? null : BorderRadius.circular(radius!);
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: bg, shape: shape, borderRadius: br),
      child: path != null && File(path!).existsSync()
          ? Image.file(File(path!), fit: BoxFit.cover, width: size, height: size)
          : Icon(icon, color: fg, size: iconSize ?? size * 0.46),
    );
  }
}

/// The business logo: the uploaded photo, or the blue storefront mark.
class BusinessLogo extends StatelessWidget {
  const BusinessLogo({super.key, required this.path, this.size = 60, this.shadow = false});
  final String? path;
  final double size;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    if (path != null && File(path!).existsSync()) {
      return Container(
        decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: shadow ? AppColors.ctaShadow : null),
        child: PhotoOrIcon(path: path, icon: Icons.storefront_rounded, size: size),
      );
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(gradient: AppColors.ctaGradient, shape: BoxShape.circle, boxShadow: shadow ? AppColors.ctaShadow : null),
      child: Icon(Icons.storefront_rounded, color: Colors.white, size: size * 0.46),
    );
  }
}

/// Opens the phone's share sheet for [text]; also copies it so it can be pasted.
Future<void> shareLink(BuildContext context, String text, {String? subject}) async {
  final box = context.findRenderObject() as RenderBox?;
  await Clipboard.setData(ClipboardData(text: text));
  try {
    await SharePlus.instance.share(
      ShareParams(text: text, subject: subject, sharePositionOrigin: box == null ? null : box.localToGlobal(Offset.zero) & box.size),
    );
  } catch (_) {
    if (context.mounted) showToast(context, 'Link copied: $text', icon: Icons.link_rounded);
  }
}
