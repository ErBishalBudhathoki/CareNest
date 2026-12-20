import 'package:carenest/app/features/client/providers/client_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Human-readable, unique identifier for a client (email preferred) shown in
/// realtime-portal headers instead of the internal MongoDB id.
String resolveClientIdentifier(
  WidgetRef ref, {
  String? clientId,
  String? clientEmail,
  String? fallbackName,
}) {
  final explicitEmail = (clientEmail ?? '').trim();
  if (explicitEmail.isNotEmpty) return explicitEmail;

  final id = (clientId ?? '').trim();
  if (id.isNotEmpty) {
    final clients = ref.watch(clientProvider).clients;
    for (final client in clients) {
      if (client.id == id) {
        final email = client.clientEmail.trim();
        if (email.isNotEmpty) return email;
        final name = client.displayName.trim();
        if (name.isNotEmpty) return name;
      }
    }
  }

  final name = (fallbackName ?? '').trim();
  return name.isNotEmpty ? name : 'Client';
}
