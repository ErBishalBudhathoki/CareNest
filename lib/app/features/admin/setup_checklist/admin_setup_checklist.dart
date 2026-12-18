import 'package:carenest/app/features/admin/models/invoicing_email_setup_state.dart';
import 'package:carenest/app/features/organization/models/organization_model.dart';

enum AdminSetupStepStatus { done, todo, unknown }

class AdminSetupStep {
  final String id;
  final String title;
  final String subtitle;
  final AdminSetupStepStatus status;

  /// The Command Desk registry item id that opens the screen for this step.
  final String itemId;

  const AdminSetupStep({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.status,
    required this.itemId,
  });
}

class AdminSetupChecklist {
  final List<AdminSetupStep> steps;

  const AdminSetupChecklist(this.steps);

  Iterable<AdminSetupStep> get pending =>
      steps.where((s) => s.status != AdminSetupStepStatus.done);

  int get completedCount =>
      steps.where((s) => s.status == AdminSetupStepStatus.done).length;

  int get total => steps.length;

  bool get isComplete => completedCount == total;
}

/// Derives the admin setup checklist from the data the dashboard already
/// holds: the organization record, the invoicing-email gate state and the
/// client count.
///
/// "unknown" never blocks: a failed fetch or unverifiable check must not
/// tell an admin that completed setup is missing.
AdminSetupChecklist buildAdminSetupChecklist({
  required Organization? org,
  required InvoicingEmailSetupState emailState,
  required int totalClients,
}) {
  final orgKnown = org != null;
  final profileDone =
      orgKnown &&
      (org.abn ?? '').trim().isNotEmpty &&
      (org.contactDetails?.email ?? '').trim().isNotEmpty;
  final ndisStatusChosen =
      orgKnown && org.ndisRegistration?.isRegistered != null;
  final bankDone =
      orgKnown &&
      (org.bankDetails?.bsb ?? '').trim().isNotEmpty &&
      (org.bankDetails?.accountNumber ?? '').trim().isNotEmpty;
  final emailDone = emailState == InvoicingEmailSetupState.configured;
  final clientDone = totalClients > 0;

  AdminSetupStepStatus done(bool v) =>
      v ? AdminSetupStepStatus.done : AdminSetupStepStatus.todo;

  return AdminSetupChecklist([
    AdminSetupStep(
      id: 'org-profile',
      title: 'Organisation profile',
      subtitle: 'ABN and contact email',
      status: orgKnown ? done(profileDone) : AdminSetupStepStatus.unknown,
      itemId: 'organisation-details',
    ),
    AdminSetupStep(
      id: 'ndis-status',
      title: 'NDIS registration status',
      subtitle: 'Registered, applying or unregistered',
      status: orgKnown ? done(ndisStatusChosen) : AdminSetupStepStatus.unknown,
      itemId: 'organisation-details',
    ),
    AdminSetupStep(
      id: 'bank-details',
      title: 'Bank details',
      subtitle: 'Payout account for invoices',
      status: orgKnown ? done(bankDone) : AdminSetupStepStatus.unknown,
      itemId: 'bank-details',
    ),
    AdminSetupStep(
      id: 'invoicing-email',
      title: 'Invoicing email',
      subtitle: 'Mailbox that sends invoices and updates',
      status: switch (emailState) {
        InvoicingEmailSetupState.configured => AdminSetupStepStatus.done,
        InvoicingEmailSetupState.unconfigured => AdminSetupStepStatus.todo,
        _ => AdminSetupStepStatus.unknown,
      },
      itemId: 'email-settings',
    ),
    AdminSetupStep(
      id: 'first-client',
      title: 'Add your first client',
      subtitle: 'Register a participant to start rostering',
      status: done(clientDone),
      itemId: 'add-client',
    ),
  ]);
}
