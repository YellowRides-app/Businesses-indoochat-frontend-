import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// A photo file filling a [width] × [height] box.
///
/// It is read at the size it is shown, not at the camera's full size, so lists scroll
/// smoothly and many more photos fit in Flutter's image cache.
/// [fallback] shows when there is no photo or its file is gone.
class LocalPhoto extends StatelessWidget {
  const LocalPhoto({super.key, required this.path, required this.width, required this.height, required this.fallback});
  final String? path;

  /// double.infinity = as wide as the window.
  final double width;
  final double height;
  final Widget fallback;

  @override
  Widget build(BuildContext context) {
    final path = this.path;
    if (path == null) return fallback;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final w = width.isFinite ? width : MediaQuery.sizeOf(context).width;
    return Image(
      image: CoverFileImage(path, width: (w * dpr).ceil(), height: (height * dpr).ceil()),
      width: width,
      height: height,
      fit: BoxFit.cover,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}

/// [FileImage] shrunk while it is decoded, to just cover [width] × [height] pixels. Never enlarged.
@immutable
class CoverFileImage extends ImageProvider<CoverFileImage> {
  const CoverFileImage(this.path, {required this.width, required this.height});
  final String path;
  final int width;
  final int height;

  @override
  Future<CoverFileImage> obtainKey(ImageConfiguration configuration) => SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(CoverFileImage key, ImageDecoderCallback decode) =>
      MultiFrameImageStreamCompleter(codec: _load(decode), scale: 1, debugLabel: path);

  Future<ui.Codec> _load(ImageDecoderCallback decode) async {
    try {
      return await decode(
        await ui.ImmutableBuffer.fromFilePath(path),
        getTargetSize: (w, h) {
          final scale = math.min(1.0, math.max(width / w, height / h));
          return ui.TargetImageSize(width: math.max(1, (w * scale).ceil()), height: math.max(1, (h * scale).ceil()));
        },
      );
    } catch (_) {
      // Do not remember a failure: the file may be there next time.
      scheduleMicrotask(() => PaintingBinding.instance.imageCache.evict(this));
      rethrow;
    }
  }

  @override
  bool operator ==(Object other) => other is CoverFileImage && other.path == path && other.width == width && other.height == height;

  @override
  int get hashCode => Object.hash(path, width, height);
}
