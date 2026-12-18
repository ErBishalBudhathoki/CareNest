import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/app/core/providers/app_providers.dart';
import 'package:carenest/app/features/admin/models/invoicing_email_setup_state.dart';

/// Shared invoicing-email gate state for every admin surface
/// (Command Desk launcher, setup checklist, invoice list FAB).
///
/// Fails open exactly like the dashboard's old private check: only a positive
/// "no key" from the server blocks invoicing workflows.
class InvoicingEmailSetupNotifier extends Notifier<InvoicingEmailSetupState> {
  @override
  InvoicingEmailSetupState build() => InvoicingEmailSetupState.unknown;

  Future<void> check(String email) async {
    try {
      final response = await ref
          .read(apiMethodProvider)
          .checkInvoicingEmailKey(email);
      state = InvoicingEmailSetupStateX.resolve(response);
    } catch (_) {
      state = InvoicingEmailSetupState.unverified;
    }
  }
}

final invoicingEmailSetupProvider =
    NotifierProvider<InvoicingEmailSetupNotifier, InvoicingEmailSetupState>(
      InvoicingEmailSetupNotifier.new,
    );
