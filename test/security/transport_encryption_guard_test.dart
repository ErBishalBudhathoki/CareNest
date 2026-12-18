import 'dart:io';

import 'package:carenest/backend/transport_audit.dart';
import 'package:flutter_test/flutter_test.dart';

/// Guard tests for the rule: every byte between the app and the backend is
/// encrypted in transit (TLS) and backend traffic is CA-pinned.
///
/// These fail if new code introduces cleartext HTTP, a raw HTTP client that
/// bypasses [PinnedHttpClient], or weakens the platform transport settings.
void main() {
  test('Android blocks cleartext traffic in every manifest', () {
    final manifests = Directory('android/app/src')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('AndroidManifest.xml'))
        .toList();
    expect(manifests, isNotEmpty);
    final mainManifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    expect(mainManifest, contains('android:usesCleartextTraffic="false"'));
    for (final manifest in manifests) {
      final source = manifest.readAsStringSync();
      expect(
        source,
        isNot(contains('usesCleartextTraffic="true"')),
        reason: '${manifest.path} must not enable cleartext',
      );
    }
  });

  test('iOS ATS forbids arbitrary loads', () {
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    expect(plist, contains('NSAppTransportSecurity'));
    expect(
      RegExp(r'NSAllowsArbitraryLoads</key>\s*<false/>').hasMatch(plist),
      isTrue,
      reason: 'NSAllowsArbitraryLoads must be false',
    );
  });

  test('no non-local plaintext http:// URLs in lib/', () {
    final offenders = <String>[];
    final urlPattern = RegExp(r'''['"]http://[^'"\s]+''');
    for (final file in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))) {
      if (file.path.contains('/generated/')) continue;
      for (final match in urlPattern.allMatches(file.readAsStringSync())) {
        final url = match.group(0)!;
        if (url.contains('localhost') ||
            url.contains('127.0.0.1') ||
            url.contains('10.0.2.2') ||
            url.contains('schemas') ||
            url.contains('w3.org')) {
          continue;
        }
        offenders.add('${file.path}: $url');
      }
    }
    expect(offenders, isEmpty, reason: offenders.join('\n'));
  });

  test('ApiMethod routes every verb through the pinned client', () {
    final source = File('lib/backend/api_method.dart').readAsStringSync();

    // The single routing point must delegate to PinnedHttpClient.
    expect(
      source,
      contains('PinnedHttpClient.clientForBackendUrl(_baseUrl, uri)'),
    );

    // Every helper must go through _clientFor(r.uri) — no raw package:http
    // top-level calls in the API layer.
    for (final verb in ['get', 'head', 'post', 'put', 'patch', 'delete']) {
      expect(
        RegExp('_clientFor\\(r\\.uri\\)\\.$verb\\(').hasMatch(source),
        isTrue,
        reason: 'ApiMethod _$verb must use _clientFor(r.uri)',
      );
    }
    expect(
      RegExp(r'(?<!_)\bhttp\.(get|post|put|delete|patch|head)\(')
          .hasMatch(source),
      isFalse,
      reason: 'ApiMethod must not call package:http top-level functions',
    );
    expect(source, contains('_clientFor(request.url).send(request)'));
  });

  test('direct package:http / image clients stay on the allowlist', () {
    const allowed = {
      'lib/backend/api_method.dart',
      'lib/backend/pinned_http_client.dart',
      'lib/backend/pinned_network_image.dart',
      'lib/app/shared/widgets/authed_network_image.dart',
      // CachedNetworkImage wired to AuthedCacheManager (pinned file service).
      'lib/app/features/expenses/presentation/widgets/enhanced_file_viewer_widget.dart',
      'lib/app/shared/widgets/pinned_network_image.dart',
      'lib/app/shared/utils/pdf/pdf_viewer_io.dart',
      'lib/app/features/holiday/services/holiday_service.dart',
      'lib/app/features/training_compliance/repositories/training_compliance_repository.dart',
      'lib/app/features/security/views/api_usage_dashboard_view.dart',
    };
    final offenders = <String>[];
    final clientPattern = RegExp(
      r'''package:http/http\.dart|Image\.network\(|CachedNetworkImage\(|Dio\(|HttpClient\(''',
    );
    for (final file in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))) {
      if (!clientPattern.hasMatch(file.readAsStringSync())) continue;
      if (allowed.contains(file.path)) continue;
      offenders.add(file.path);
    }
    expect(offenders, isEmpty, reason: offenders.join('\n'));
  });

  group('describeTransport', () {
    const base = 'https://backend-dev.example.run.app/api/';

    test('backend https request is encrypted and pinned', () {
      final e = describeTransport(
        base,
        Uri.parse('https://backend-dev.example.run.app/api/invoices'),
      );
      expect(e.isEncrypted, isTrue);
      expect(e.isBackendHost, isTrue);
      expect(e.pinned, isTrue);
      expect(e.isSafe, isTrue);
    });

    test('backend http request is not safe', () {
      final e = describeTransport(
        base,
        Uri.parse('http://backend-dev.example.run.app/api/invoices'),
      );
      expect(e.isEncrypted, isFalse);
      expect(e.isSafe, isFalse);
    });

    test('third-party https is encrypted but not backend-pinned', () {
      final e = describeTransport(
        base,
        Uri.parse('https://date.nager.at/api/v3/publicholidays/2026/AU'),
      );
      expect(e.isEncrypted, isTrue);
      expect(e.isBackendHost, isFalse);
      expect(e.isSafe, isTrue);
    });

    test('third-party http is not safe', () {
      final e = describeTransport(base, Uri.parse('http://example.com/x'));
      expect(e.isSafe, isFalse);
    });
  });
}
