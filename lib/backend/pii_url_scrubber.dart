import 'dart:convert';

/// Moves email addresses out of request URLs.
///
/// Emails in URL paths and query strings end up in proxy/Cloud Run access
/// logs even though TLS encrypts the request itself. Before sending, this
/// scrubber replaces every email-like path segment and query value with a
/// short placeholder and puts the originals in the `X-Pii-Segments` header
/// (base64url JSON: `{ "path": [...], "query": { name: value } }`). Headers
/// travel inside the TLS tunnel and are not logged with the request line.
///
/// The backend restores the placeholders before route matching, so routes,
/// validators and controllers keep seeing the original values.
class PiiUrlScrubber {
  const PiiUrlScrubber._();

  static const String headerName = 'X-Pii-Segments';
  static const String queryPlaceholder = '~';

  static String _pathPlaceholder(int index) => '~$index';

  /// Returns the URI to send and the header value to attach (null when the
  /// URL contains no emails and needs no rewriting).
  static ({Uri uri, String? headerValue}) scrub(Uri uri) {
    final pathValues = <String>[];
    final newSegments = <String>[];
    var changed = false;
    for (final segment in uri.pathSegments) {
      if (segment.contains('@')) {
        newSegments.add(_pathPlaceholder(pathValues.length));
        pathValues.add(segment);
        changed = true;
      } else {
        newSegments.add(segment);
      }
    }

    final queryValues = <String, String>{};
    Map<String, String>? newQuery;
    if (uri.queryParameters.isNotEmpty) {
      newQuery = <String, String>{};
      uri.queryParameters.forEach((key, value) {
        if (value.contains('@')) {
          queryValues[key] = value;
          newQuery![key] = queryPlaceholder;
          changed = true;
        } else {
          newQuery![key] = value;
        }
      });
    }

    if (!changed) return (uri: uri, headerValue: null);

    final scrubbed = uri.replace(
      pathSegments: newSegments,
      queryParameters: newQuery,
    );
    final payload = jsonEncode({'path': pathValues, 'query': queryValues});
    return (
      uri: scrubbed,
      headerValue: base64Url.encode(utf8.encode(payload)),
    );
  }
}
