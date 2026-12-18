import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// A [NetworkImage]-equivalent image provider that fetches through a caller
/// supplied [HttpClient] — used with [PinnedHttpClient]'s CA-pinned client so
/// backend-hosted images share the API's GTS-roots-only trust store.
///
/// Mirrors Flutter's `NetworkImage` IO implementation (same cache key,
/// chunk events, status handling and decode path).
@immutable
class PinnedNetworkImage extends ImageProvider<PinnedNetworkImage> {
  const PinnedNetworkImage(
    this.url, {
    required this.httpClient,
    this.scale = 1.0,
    this.headers,
  });

  final String url;
  final double scale;
  final Map<String, String>? headers;
  final HttpClient httpClient;

  @override
  Future<PinnedNetworkImage> obtainKey(ImageConfiguration configuration) {
    return SynchronousFuture<PinnedNetworkImage>(this);
  }

  @override
  ImageStreamCompleter loadImage(
    PinnedNetworkImage key,
    ImageDecoderCallback decode,
  ) {
    final chunkEvents = StreamController<ImageChunkEvent>();
    return MultiFrameImageStreamCompleter(
      codec: _loadAsync(key, chunkEvents, decode: decode),
      chunkEvents: chunkEvents.stream,
      scale: key.scale,
      debugLabel: key.url,
    );
  }

  @override
  ImageStreamCompleter loadBuffer(
    PinnedNetworkImage key,
    DecoderBufferCallback decode,
  ) {
    final chunkEvents = StreamController<ImageChunkEvent>();
    return MultiFrameImageStreamCompleter(
      codec: _loadAsync(key, chunkEvents, decode: decode),
      chunkEvents: chunkEvents.stream,
      scale: key.scale,
      debugLabel: key.url,
    );
  }

  Future<ui.Codec> _loadAsync(
    PinnedNetworkImage key,
    StreamController<ImageChunkEvent> chunkEvents, {
    required Future<ui.Codec> Function(ui.ImmutableBuffer buffer) decode,
  }) async {
    try {
      final Uri resolved = Uri.base.resolve(key.url);
      final HttpClientRequest request = await httpClient.getUrl(resolved);
      headers?.forEach(request.headers.add);
      final HttpClientResponse response = await request.close();
      if (response.statusCode != HttpStatus.ok) {
        await response.drain<List<int>>(<int>[]);
        throw NetworkImageLoadException(
          statusCode: response.statusCode,
          uri: resolved,
        );
      }
      final Uint8List bytes = await consolidateHttpClientResponseBytes(
        response,
        onBytesReceived: (int cumulative, int? total) {
          chunkEvents.add(
            ImageChunkEvent(
              cumulativeBytesLoaded: cumulative,
              expectedTotalBytes: total,
            ),
          );
        },
      );
      if (bytes.isEmpty) {
        throw Exception('PinnedNetworkImage is an empty file: $resolved');
      }
      return decode(await ui.ImmutableBuffer.fromUint8List(bytes));
    } catch (_) {
      scheduleMicrotask(() {
        PaintingBinding.instance.imageCache.evict(key);
      });
      rethrow;
    } finally {
      chunkEvents.close();
    }
  }

  @override
  bool operator ==(Object other) {
    if (other.runtimeType != runtimeType) return false;
    return other is PinnedNetworkImage &&
        other.url == url &&
        other.scale == scale &&
        mapEquals(other.headers, headers);
  }

  @override
  int get hashCode => Object.hash(url, scale, headers);

  @override
  String toString() => 'PinnedNetworkImage("$url", scale: $scale)';
}
