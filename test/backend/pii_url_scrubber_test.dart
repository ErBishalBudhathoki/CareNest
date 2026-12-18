import 'dart:convert';

import 'package:carenest/backend/pii_url_scrubber.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PiiUrlScrubber', () {
    test('moves email path segments into the header payload', () {
      final result = PiiUrlScrubber.scrub(
        Uri.parse('https://api.example.com/api/initData/alice%40example.com'),
      );

      expect(result.uri.toString(), 'https://api.example.com/api/initData/~0');
      expect(result.headerValue, isNotNull);

      final decoded =
          jsonDecode(utf8.decode(base64Url.decode(result.headerValue!)))
              as Map<String, dynamic>;
      expect(decoded['path'], ['alice@example.com']);
      expect(decoded['query'], isEmpty);
    });

    test('moves email query values into the header payload', () {
      final result = PiiUrlScrubber.scrub(
        Uri.parse(
          'https://api.example.com/api/bank-details/getBankDetails'
          '?userEmail=alice%40example.com&organizationId=abc123',
        ),
      );

      expect(
        result.uri.toString(),
        'https://api.example.com/api/bank-details/getBankDetails'
        '?userEmail=~&organizationId=abc123',
      );
      final decoded =
          jsonDecode(utf8.decode(base64Url.decode(result.headerValue!)))
              as Map<String, dynamic>;
      expect(decoded['query'], {'userEmail': 'alice@example.com'});
    });

    test('handles multiple path emails and comma lists', () {
      final result = PiiUrlScrubber.scrub(
        Uri.parse(
          'https://api.example.com/api/loadAppointmentDetails/'
          'alice%40example.com/client%40example.org',
        ),
      );
      expect(
        result.uri.toString(),
        'https://api.example.com/api/loadAppointmentDetails/~0/~1',
      );
      final decoded =
          jsonDecode(utf8.decode(base64Url.decode(result.headerValue!)))
              as Map<String, dynamic>;
      expect(decoded['path'], ['alice@example.com', 'client@example.org']);

      final list = PiiUrlScrubber.scrub(
        Uri.parse(
          'https://api.example.com/api/getMultipleClients/'
          'a%40example.com%2Cb%40example.com',
        ),
      );
      expect(
        list.uri.toString(),
        'https://api.example.com/api/getMultipleClients/~0',
      );
    });

    test('leaves URLs without emails untouched and header-free', () {
      final result = PiiUrlScrubber.scrub(
        Uri.parse('https://api.example.com/api/invoices/abc123?status=paid'),
      );
      expect(
        result.uri.toString(),
        'https://api.example.com/api/invoices/abc123?status=paid',
      );
      expect(result.headerValue, isNull);
    });
  });
}
