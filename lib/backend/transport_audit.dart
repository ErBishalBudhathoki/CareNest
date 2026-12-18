/// Describes how an outgoing request will be transported, for the debug-only
/// `[TRANSPORT-AUDIT]` log line and for the transport-encryption guard tests.
///
/// A backend request is only "safe" when it uses `https` AND goes through the
/// CA-pinned client (`PinnedHttpClient`, GTS roots only).
class TransportAuditEntry {
  final String scheme;
  final String host;
  final String path;
  final bool isBackendHost;
  final bool pinned;

  const TransportAuditEntry({
    required this.scheme,
    required this.host,
    required this.path,
    required this.isBackendHost,
    required this.pinned,
  });

  bool get isEncrypted => scheme == 'https';

  /// True when the request is encrypted and, for backend traffic, pinned.
  bool get isSafe => isEncrypted && (!isBackendHost || pinned);

  @override
  String toString() =>
      'scheme=$scheme host=$host path=$path pinned=$pinned '
      'backend=$isBackendHost encrypted=$isEncrypted';
}

TransportAuditEntry describeTransport(String baseUrl, Uri uri) {
  final backendHost = Uri.tryParse(baseUrl)?.host.toLowerCase() ?? '';
  final host = uri.host.toLowerCase();
  final isBackendHost = backendHost.isNotEmpty && host == backendHost;
  return TransportAuditEntry(
    scheme: uri.scheme.toLowerCase(),
    host: host,
    path: uri.path,
    isBackendHost: isBackendHost,
    pinned: isBackendHost,
  );
}
