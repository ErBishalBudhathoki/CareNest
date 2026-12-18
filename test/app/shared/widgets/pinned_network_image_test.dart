import 'dart:io';

import 'package:carenest/app/shared/widgets/pinned_network_image.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('equality follows url, scale and headers', () {
    final client = HttpClient();
    addTearDown(client.close);

    final a = PinnedNetworkImage(
      'https://api.example.com/a.png',
      httpClient: client,
      headers: const {'Authorization': 'Bearer t'},
    );
    final b = PinnedNetworkImage(
      'https://api.example.com/a.png',
      httpClient: client,
      headers: const {'Authorization': 'Bearer t'},
    );
    final differentUrl = PinnedNetworkImage(
      'https://api.example.com/b.png',
      httpClient: client,
      headers: const {'Authorization': 'Bearer t'},
    );
    final differentHeaders = PinnedNetworkImage(
      'https://api.example.com/a.png',
      httpClient: client,
      headers: const {'Authorization': 'Bearer other'},
    );

    expect(a, equals(b));
    expect(a.hashCode, b.hashCode);
    expect(a, isNot(equals(differentUrl)));
    expect(a, isNot(equals(differentHeaders)));
  });
}
