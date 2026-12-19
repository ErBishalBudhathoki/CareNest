import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/app/core/providers/app_providers.dart';
import 'package:carenest/app/features/admin/models/invoicing_email_setup_state.dart';
import 'package:carenest/app/features/admin/providers/invoicing_email_setup_provider.dart';
import 'package:carenest/app/features/invoice/views/add_update_invoice_email_view.dart';
import 'package:carenest/app/features/invoice/views/invoice_email_view.dart';

/// Opens the invoicing email settings screen, choosing the add/update variant
/// from the server's current state. Returns when the user leaves the screen.
Future<void> openEmailSettingsFlow(
  BuildContext context, {
  required String email,
  String? organizationName,
}) async {
  final apiMethod = ProviderScope.containerOf(
    context,
    listen: false,
  ).read(apiMethodProvider);
  InvoicingEmailSetupState state;
  try {
    final response = await apiMethod.checkInvoicingEmailKey(email);
    state = InvoicingEmailSetupStateX.resolve(response);
  } catch (_) {
    state = InvoicingEmailSetupState.unverified;
  }
  if (!context.mounted) return;
  final legacyKey = state.legacyKey;
  final needsAdd =
      state.requiresSetup || state == InvoicingEmailSetupState.unverified;
  await Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute(
      builder: (_) => needsAdd
          ? AddUpdateInvoicingEmailView(
              email,
              legacyKey,
              organizationName ?? 'Organization',
            )
          : InvoicingEmailView(email, legacyKey, organizationName),
    ),
  );
  // Refresh the shared gate state so Command Desk / dashboard chips reflect a
  // mailbox that was just added or updated.
  try {
    final container = ProviderScope.containerOf(context, listen: false);
    await container.read(invoicingEmailSetupProvider.notifier).check(email);
  } catch (_) {
    // Provider scope unavailable (e.g. disposed route); next check refreshes.
  }
}
