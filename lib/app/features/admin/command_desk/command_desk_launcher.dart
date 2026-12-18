import 'package:carenest/app/features/admin/command_desk/command_desk_registry.dart';
import 'package:carenest/app/features/admin/models/invoicing_email_setup_state.dart';
import 'package:carenest/app/features/admin/providers/admin_organization_provider.dart';
import 'package:carenest/app/features/admin/providers/invoicing_email_setup_provider.dart';
import 'package:carenest/app/features/admin/utils/command_desk_prefs.dart';
import 'package:carenest/app/features/admin/utils/email_settings_navigation.dart';
import 'package:carenest/app/features/admin/utils/invoicing_email_gate.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Shared tap handling for a Command Desk item from any admin surface
/// (home quick actions, launcher tiles, setup checklist).
///
/// Enforces, in order: the NDIA-registration lock, the invoicing-email gate,
/// recency recording, then opens the destination and refreshes the gate
/// providers once the user returns.
Future<void> launchCommandDeskItem(
  BuildContext context,
  WidgetRef ref, {
  required CommandDeskItem item,
  required CommandDeskLaunchContext launchContext,
  required String organizationId,
}) async {
  HapticFeedback.lightImpact();

  if (_isNdiaLocked(ref, item, organizationId)) {
    await _showNdiaRequiredDialog(
      context,
      ref,
      item: item,
      launchContext: launchContext,
      organizationId: organizationId,
    );
    return;
  }

  final emailState = ref.read(invoicingEmailSetupProvider);
  if (item.requiresInvoicingEmail && emailState.requiresSetup) {
    await showInvoicingEmailSetupRequiredSheet(
      context,
      workflowName: item.title,
      onSetUpNow: () async {
        await openEmailSettingsFlow(
          context,
          email: launchContext.email,
          organizationName: launchContext.organizationName,
        );
        if (!context.mounted) return;
        await ref
            .read(invoicingEmailSetupProvider.notifier)
            .check(launchContext.email);
      },
    );
    return;
  }

  CommandDeskPrefs.recordActionUse(item.id).catchError((Object _) {});
  await openCommandDeskItem(context, item, launchContext);
  if (!context.mounted) return;
  ref.invalidate(adminOrganizationProvider(organizationId));
  await ref
      .read(invoicingEmailSetupProvider.notifier)
      .check(launchContext.email);
}

bool _isNdiaLocked(WidgetRef ref, CommandDeskItem item, String organizationId) {
  if (!item.requiresNdisRegistration) return false;
  final org = ref.read(adminOrganizationProvider(organizationId)).value;
  // Unknown org (fetch failed / not loaded yet) fails open.
  if (org == null) return false;
  return org.ndisRegistration?.isRegistered != true;
}

Future<void> _showNdiaRequiredDialog(
  BuildContext context,
  WidgetRef ref, {
  required CommandDeskItem item,
  required CommandDeskLaunchContext launchContext,
  required String organizationId,
}) async {
  final shouldOpenOrg = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => BauhausDialog(
      tone: BauhausDialogTone.primary,
      icon: Icons.lock_outline,
      title: const Text('NDIA registration required'),
      content: Text(
        '${item.title} is available to NDIA-registered providers. '
        'Add your NDIS registration details in Organisation Details to '
        'unlock it.',
      ),
      actions: [
        BauhausActionButton(
          text: 'NOT NOW',
          isOutlined: true,
          onPressed: () => Navigator.pop(dialogContext, false),
        ),
        BauhausActionButton(
          text: 'ORGANISATION DETAILS',
          onPressed: () => Navigator.pop(dialogContext, true),
        ),
      ],
    ),
  );
  if (shouldOpenOrg != true || !context.mounted) return;
  final orgDetails = buildCommandDeskItems()
      .where((i) => i.id == 'organisation-details')
      .first
      .destination
      .screen;
  await Navigator.of(
    context,
    rootNavigator: true,
  ).push(MaterialPageRoute(builder: (_) => orgDetails!(launchContext)));
  if (!context.mounted) return;
  ref.invalidate(adminOrganizationProvider(organizationId));
}
