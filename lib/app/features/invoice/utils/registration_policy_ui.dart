import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

/// Shared UI for the unregistered-provider registration policy.
///
/// Every invoice generation surface (employee, automatic, enhanced/client)
/// reports clamped quotes via [invoiceRegClampedNote] snackbars and asks
/// through [promptBlockedInclusion] whether blocked-category supports should
/// be included anyway. A non-null return value is the documented override
/// reason (min 10 chars, enforced here); null means the user excluded them.
Future<String?> promptBlockedInclusion(
  BuildContext context,
  List<Map<String, dynamic>> blocked,
) {
  final l10n = AppLocalizations.of(context)!;
  final controller = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(l10n.invoiceRegBlockedTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.invoiceRegBlockedBody),
          const SizedBox(height: 8),
          ...blocked.map(
            (n) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Text(
                '• ${n['description'] ?? n['ndisItemNumber'] ?? ''}'
                '${n['key'] != null ? ' (${n['key']})' : ''}',
                style: TerminalTheme.textTheme(dialogContext).bodySmall,
              ),
            ),
          ),
          const SizedBox(height: 12),
          BauhausTextField(
            controller: controller,
            maxLines: 2,
            label: l10n.invoiceRegReasonLabel,
            hintText: l10n.invoiceRegReasonHint,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(l10n.cancel),
        ),
        BauhausActionButton(
          text: l10n.invoiceRegInclude,
          variant: BauhausActionVariant.danger,
          isSmall: true,
          onPressed: () {
            final reason = controller.text.trim();
            if (reason.length < 10) return;
            Navigator.of(dialogContext).pop(reason);
          },
        ),
      ],
    ),
  );
}
