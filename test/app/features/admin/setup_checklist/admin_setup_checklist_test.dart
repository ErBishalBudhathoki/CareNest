import 'package:carenest/app/features/admin/command_desk/command_desk_registry.dart';
import 'package:carenest/app/features/admin/models/invoicing_email_setup_state.dart';
import 'package:carenest/app/features/admin/setup_checklist/admin_setup_checklist.dart';
import 'package:carenest/app/features/organization/models/organization_model.dart';
import 'package:flutter_test/flutter_test.dart';

Organization _org({
  String? abn,
  String? contactEmail,
  String? bsb,
  String? accountNumber,
  bool? ndisRegistered,
}) => Organization(
  id: 'org-1',
  name: 'Care Co',
  code: 'CARE',
  abn: abn,
  contactDetails: contactEmail == null
      ? null
      : ContactDetails(email: contactEmail),
  bankDetails: (bsb == null && accountNumber == null)
      ? null
      : BankDetails(bsb: bsb, accountNumber: accountNumber),
  ndisRegistration: ndisRegistered == null
      ? null
      : NdisRegistration(isRegistered: ndisRegistered),
);

void main() {
  test('five steps in a stable order', () {
    final checklist = buildAdminSetupChecklist(
      org: null,
      emailState: InvoicingEmailSetupState.unknown,
      totalClients: 0,
    );
    expect(checklist.steps.map((s) => s.id).toList(), [
      'org-profile',
      'ndis-status',
      'bank-details',
      'invoicing-email',
      'first-client',
    ]);
  });

  test('unknown org yields unknown org-dependent steps, none done', () {
    final checklist = buildAdminSetupChecklist(
      org: null,
      emailState: InvoicingEmailSetupState.unknown,
      totalClients: 0,
    );
    final byId = {for (final s in checklist.steps) s.id: s.status};
    expect(byId['org-profile'], AdminSetupStepStatus.unknown);
    expect(byId['ndis-status'], AdminSetupStepStatus.unknown);
    expect(byId['bank-details'], AdminSetupStepStatus.unknown);
    expect(byId['invoicing-email'], AdminSetupStepStatus.unknown);
    // Client count does not depend on the org record.
    expect(byId['first-client'], AdminSetupStepStatus.todo);
    expect(checklist.completedCount, 0);
    expect(checklist.isComplete, isFalse);
  });

  test('fully configured org completes the checklist', () {
    final checklist = buildAdminSetupChecklist(
      org: _org(
        abn: '12345678901',
        contactEmail: 'hello@care.co',
        bsb: '063-000',
        accountNumber: '12345678',
        ndisRegistered: false,
      ),
      emailState: InvoicingEmailSetupState.configured,
      totalClients: 3,
    );
    expect(
      checklist.steps.every((s) => s.status == AdminSetupStepStatus.done),
      isTrue,
    );
    expect(checklist.completedCount, 5);
    expect(checklist.isComplete, isTrue);
  });

  test('each step flips independently to todo when data is missing', () {
    final checklist = buildAdminSetupChecklist(
      org: _org(ndisRegistered: false),
      emailState: InvoicingEmailSetupState.unconfigured,
      totalClients: 0,
    );
    final byId = {for (final s in checklist.steps) s.id: s.status};
    expect(byId['org-profile'], AdminSetupStepStatus.todo);
    expect(byId['ndis-status'], AdminSetupStepStatus.done);
    expect(byId['bank-details'], AdminSetupStepStatus.todo);
    expect(byId['invoicing-email'], AdminSetupStepStatus.todo);
    expect(byId['first-client'], AdminSetupStepStatus.todo);
    expect(checklist.completedCount, 1);
  });

  test('unverified email state is unknown, not todo (fails open)', () {
    final checklist = buildAdminSetupChecklist(
      org: _org(abn: '1' * 11, contactEmail: 'x@y.z', ndisRegistered: true),
      emailState: InvoicingEmailSetupState.unverified,
      totalClients: 1,
    );
    final byId = {for (final s in checklist.steps) s.id: s.status};
    expect(byId['invoicing-email'], AdminSetupStepStatus.unknown);
    expect(byId['org-profile'], AdminSetupStepStatus.done);
    expect(checklist.isComplete, isFalse);
  });

  test('every step links to a registry item that exists', () {
    final checklist = buildAdminSetupChecklist(
      org: null,
      emailState: InvoicingEmailSetupState.unknown,
      totalClients: 0,
    );
    final registryIds = buildCommandDeskItems().map((i) => i.id).toSet();
    for (final step in checklist.steps) {
      expect(registryIds, contains(step.itemId), reason: step.id);
    }
  });
}
