import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:carenest/app/shared/widgets/authed_network_image.dart';
import 'package:carenest/app/shared/widgets/profile_image_widget.dart';
import 'package:carenest/app/shared/widgets/thumbnail_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<Uint8List> photo(int width, int height) async {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawRect(
    Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    Paint()..color = Colors.orange,
  );
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();
  return bytes!.buffer.asUint8List();
}

Future<Size> decodedSize(ImageProvider provider) async {
  final stream = provider.resolve(ImageConfiguration.empty);
  final result = Completer<Size>();
  late ImageStreamListener listener;
  listener = ImageStreamListener(
    (info, _) {
      result.complete(
        Size(info.image.width.toDouble(), info.image.height.toDouble()),
      );
      info.dispose();
      stream.removeListener(listener);
    },
    onError: (Object error, StackTrace? stack) {
      result.completeError(error, stack);
      stream.removeListener(listener);
    },
  );
  stream.addListener(listener);
  return result.future;
}

Widget host(Widget child, {double dpr = 2}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(devicePixelRatio: dpr),
    child: Center(child: child),
  ),
);

void main() {
  tearDown(() {
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
  });

  for (final dimensions in [(4000, 3000), (3000, 4000)]) {
    testWidgets(
      'cover decode preserves ${dimensions.$1}x${dimensions.$2} aspect and original cache',
      (tester) async {
        await tester.runAsync(() async {
          final source = MemoryImage(await photo(dimensions.$1, dimensions.$2));
          final original = await decodedSize(source);
          final thumbnail = await decodedSize(
            ThumbnailImageProvider(source, 150, 150),
          );
          expect(
            original,
            Size(dimensions.$1.toDouble(), dimensions.$2.toDouble()),
          );
          expect(
            thumbnail,
            dimensions.$1 > dimensions.$2
                ? const Size(200, 150)
                : const Size(150, 200),
          );
          expect(thumbnail.width * thumbnail.height * 4, 120000);
          expect(original.width * original.height * 4, 48000000);
          expect(await decodedSize(source), original);
          expect(
            await decodedSize(ThumbnailImageProvider(source, 300, 300)),
            dimensions.$1 > dimensions.$2
                ? const Size(400, 300)
                : const Size(300, 400),
          );
        });
      },
    );
  }

  testWidgets('small images are not upscaled during decoding', (tester) async {
    await tester.runAsync(() async {
      expect(
        await decodedSize(
          ThumbnailImageProvider(MemoryImage(await photo(40, 30)), 300, 200),
        ),
        const Size(40, 30),
      );
    });
  });

  testWidgets('layout and DPR changes update physical decode bounds', (
    tester,
  ) async {
    final bytes = await tester.runAsync(() => photo(1200, 800));
    for (final dpr in [1.0, 2.0, 3.0]) {
      await tester.pumpWidget(
        host(
          ThumbnailImage(image: MemoryImage(bytes!), width: 120, height: 80),
          dpr: dpr,
        ),
      );
      final image = tester.widget<Image>(find.byType(Image));
      final size = await tester.runAsync(() => decodedSize(image.image));
      expect(size, Size(120 * dpr, 80 * dpr));
      expect(tester.getSize(find.byType(ThumbnailImage)), const Size(120, 80));
    }
  });

  testWidgets('file source retains aspect ratio for a rectangular crop', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final dir = await Directory.systemTemp.createTemp('carenest-thumbnail-');
      try {
        final file = await File(
          '${dir.path}/photo.png',
        ).writeAsBytes(await photo(1200, 800));
        expect(
          await decodedSize(ThumbnailImageProvider(FileImage(file), 240, 200)),
          const Size(300, 200),
        );
      } finally {
        await dir.delete(recursive: true);
      }
    });
  });

  testWidgets('profile bytes and base64 use the same bounded decode path', (
    tester,
  ) async {
    final bytes = (await tester.runAsync(() => photo(1200, 800)))!;
    for (final avatar in [
      ProfileImageWidget(photoData: bytes, size: 50),
      ProfileImageWidget(imageData: base64Encode(bytes), size: 50),
    ]) {
      await tester.pumpWidget(host(avatar, dpr: 3));
      final image = tester.widget<Image>(find.byType(Image));
      expect(image.image, isA<ThumbnailImageProvider>());
      final size = (await tester.runAsync(() => decodedSize(image.image)))!;
      // The border takes 4 logical pixels out of the avatar's content box.
      expect(size, const Size(207, 138));
    }
  });

  testWidgets(
    'asset fallback and network avatars opt into thumbnail decoding',
    (tester) async {
      await tester.pumpWidget(host(const ProfileImageWidget()));
      final asset =
          tester.widget<Image>(find.byType(Image)).image
              as ThumbnailImageProvider;
      expect(asset.source, isA<AssetImage>());
      await tester.pumpWidget(
        host(
          ProfileImageWidget(
            imageUrl: 'https://example.test/avatar.png',
            errorBuilder: (_, _) => const SizedBox(),
          ),
        ),
      );
      expect(
        tester
            .widget<AuthedNetworkImage>(find.byType(AuthedNetworkImage))
            .thumbnail,
        isTrue,
      );
      final network =
          tester.widget<Image>(find.byType(Image)).image
              as ThumbnailImageProvider;
      expect((network.source as NetworkImage).headers, isNull);
      await tester.runAsync(() async {
        await Future<void>.delayed(Duration.zero);
      });
      await tester.pump();
    },
  );

  testWidgets('corrupt image still uses the caller error widget', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        ProfileImageWidget(
          photoData: Uint8List.fromList([1, 2, 3]),
          errorBuilder: (_, _) => const Text('Image unavailable'),
        ),
      ),
    );
    await tester.runAsync(() async {
      final provider = tester.widget<Image>(find.byType(Image)).image;
      await expectLater(decodedSize(provider), throwsA(anything));
    });
    await tester.pump();
    expect(find.text('Image unavailable'), findsOneWidget);
  });

  testWidgets('authenticated image widget defaults to original resolution', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        AuthedNetworkImage(
          url: 'https://example.test/full.png',
          errorBuilder: (_, _, _) => const SizedBox(),
        ),
      ),
    );
    expect(tester.widget<Image>(find.byType(Image)).image, isA<NetworkImage>());
    await tester.runAsync(() async {
      await Future<void>.delayed(Duration.zero);
    });
    await tester.pump();
  });
}
