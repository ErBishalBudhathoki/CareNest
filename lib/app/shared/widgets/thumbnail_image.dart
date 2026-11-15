import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

typedef _ThumbnailKey = (ImageProvider, Object, int, int);

/// Decodes just enough source pixels to cover a thumbnail without stretching
/// its aspect ratio. The original provider/cache entry remains available to
/// full-screen viewers. Small source images are never upscaled during decoding.
class ThumbnailImageProvider extends ImageProvider<_ThumbnailKey> {
  const ThumbnailImageProvider(this.source, this.pixelWidth, this.pixelHeight);

  final ImageProvider source;
  final int pixelWidth;
  final int pixelHeight;

  @override
  Future<_ThumbnailKey> obtainKey(ImageConfiguration configuration) async =>
      (source, await source.obtainKey(configuration), pixelWidth, pixelHeight);

  @override
  ImageStreamCompleter loadImage(
    _ThumbnailKey key,
    ImageDecoderCallback decode,
  ) {
    final completer = key.$1.loadImage(key.$2, (
      ui.ImmutableBuffer buffer, {
      ui.TargetImageSizeCallback? getTargetSize,
    }) {
      assert(getTargetSize == null, 'Thumbnail sources must be unresized.');
      return decode(
        buffer,
        getTargetSize: (width, height) {
          final scale = math.min(
            1.0,
            math.max(key.$3 / width, key.$4 / height),
          );
          return ui.TargetImageSize(
            width: math.max(1, (width * scale).ceil()),
            height: math.max(1, (height * scale).ceil()),
          );
        },
      );
    });
    completer.addEphemeralErrorListener((error, stackTrace) {
      // As with ResizeImage, let ImageCache register the pending entry first.
      Future.microtask(() => PaintingBinding.instance.imageCache.evict(key));
    });
    return completer;
  }
}

/// A bounded, cover-cropped image whose decode size follows layout and DPR.
class ThumbnailImage extends StatelessWidget {
  const ThumbnailImage({
    super.key,
    required this.image,
    this.width,
    this.height,
    this.loadingBuilder,
    this.frameBuilder,
    this.errorBuilder,
  });

  final ImageProvider image;
  final double? width;
  final double? height;
  final ImageLoadingBuilder? loadingBuilder;
  final ImageFrameBuilder? frameBuilder;
  final ImageErrorWidgetBuilder? errorBuilder;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    height: height,
    child: LayoutBuilder(
      builder: (context, constraints) {
        final dpr = MediaQuery.devicePixelRatioOf(context);
        final bounded =
            constraints.hasBoundedWidth &&
            constraints.hasBoundedHeight &&
            constraints.maxWidth > 0 &&
            constraints.maxHeight > 0;
        return Image(
          image: bounded
              ? ThumbnailImageProvider(
                  image,
                  (constraints.maxWidth * dpr).ceil(),
                  (constraints.maxHeight * dpr).ceil(),
                )
              : image,
          width: width,
          height: height,
          fit: BoxFit.cover,
          loadingBuilder: loadingBuilder,
          frameBuilder: frameBuilder,
          errorBuilder: errorBuilder,
        );
      },
    ),
  );
}
