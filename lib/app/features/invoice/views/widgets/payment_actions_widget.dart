import 'package:flutter/material.dart';
import 'package:carenest/app/shared/utils/user_messages.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:carenest/app/features/analytics/theme/bauhaus_theme.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import '../../models/invoice_model.dart';
import '../../models/payment_info.dart';
import '../../viewmodels/payment_viewmodel.dart';
import 'package:carenest/app/core/providers/organization_provider.dart';
import 'package:carenest/app/features/invoice/services/recurring_payment_service.dart';

class PaymentActionsWidget extends ConsumerWidget {
  final InvoiceModel invoice;
  final String invoiceId;
  final String invoiceType;

  const PaymentActionsWidget({
    super.key,
    required this.invoice,
    required this.invoiceId,
    this.invoiceType = 'client',
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final payment = invoice.payment;
    final paymentStatus = payment?.status.toLowerCase() ?? 'pending';
    final balanceDue = _resolveBalanceDue(payment);
    final isPaid = paymentStatus == 'paid' || balanceDue <= 0;

    return Container(
      decoration: BauhausTheme.blockDecorationFor(context),
      padding: BauhausTheme.blockPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                l10n.paymentStatus.toUpperCase(),
                style: BauhausTheme.labelStyle,
              ),
              _buildStatusBadge(payment?.status ?? 'pending', context),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(l10n.balanceDue, style: BauhausTheme.bodyStyle),
              Text(
                l10n.priceDisplay(
                  l10n.currencySymbol,
                  balanceDue.toStringAsFixed(2),
                ),
                style: BauhausTheme.headerStyle.copyWith(
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          // "PAY NOW" (native Stripe sheet) is only meaningful for employee
          // invoices. Client invoices are paid by the client via the payment
          // link / client portal, so we don't offer it to the org admin here.
          if (!isPaid)
            Row(
              children: [
                if (invoiceType.toLowerCase() == 'employee') ...[
                  Expanded(
                    child: _BauhausButton(
                      label: l10n.payNow.toUpperCase(),
                      color: Theme.of(context).colorScheme.secondary,
                      onTap: () async {
                        final organization = ref
                            .read(organizationProvider)
                            .currentOrganization;
                        if (organization == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                AppLocalizations.of(
                                  context,
                                )!.organizationDataUnavailable,
                              ),
                            ),
                          );
                          return;
                        }

                        try {
                          await ref
                              .read(paymentViewModelProvider.notifier)
                              .payInvoice(
                                invoiceId: invoiceId,
                                organizationId: organization.id,
                              );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  AppLocalizations.of(
                                    context,
                                  )!.paymentSubmittedSuccessfully,
                                ),
                              ),
                            );
                          }
                        } catch (error) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(friendlyErrorMessage(error)),
                              ),
                            );
                          }
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: _BauhausButton(
                    label: l10n.recordButton.toUpperCase(),
                    color: Theme.of(context).colorScheme.surface,
                    textColor: Theme.of(context).colorScheme.onSurface,
                    onTap: () {
                      _showRecordPaymentDialog(context, ref);
                    },
                  ),
                ),
              ],
            ),
          const SizedBox(height: 12),
          if (!isPaid && invoice.recurrence?.isRecurring == true)
            SizedBox(
              width: double.infinity,
              child: _BauhausButton(
                label: l10n.setupRecurringPayment.toUpperCase(),
                color: Theme.of(context).colorScheme.secondary,
                onTap: () {
                  final organization = ref
                      .read(organizationProvider)
                      .currentOrganization;
                  if (organization == null) return;
                  showDialog(
                    context: context,
                    builder: (context) => RecurringConsentDialog(
                      invoice: invoice,
                      invoiceId: invoiceId,
                      organizationId: organization.id,
                    ),
                  );
                },
              ),
            ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => _showCreditNoteDialog(context, ref),
              child: Text(
                l10n.issueCreditNote,
                style: BauhausTheme.labelStyle.copyWith(
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ),
          if (payment?.transactions.isNotEmpty ?? false) ...[
            const SizedBox(height: 24),
            Text(
              AppLocalizations.of(context)!.historyTitle,
              style: BauhausTheme.labelStyle,
            ),
            const SizedBox(height: 8),
            ...payment!.transactions.map(
              (t) => Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      DateFormat.yMMMd(
                        AppLocalizations.of(context)!.localeName,
                      ).format(t.date),
                      style: BauhausTheme.bodyStyle,
                    ),
                    Text(
                      '${AppLocalizations.of(context)!.priceDisplay(AppLocalizations.of(context)!.currencySymbol, t.amount.toStringAsFixed(2))} (${t.method})',
                      style: BauhausTheme.bodyStyle,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Status values come from the backend as lowercase enums. Showing them
  /// raw leaks identifiers into the UI, so map the known ones.
  String _statusLabel(AppLocalizations l10n, String status) {
    switch (status.toLowerCase()) {
      case 'paid':
        return l10n.paid;
      case 'partial':
        return l10n.partialPayment;
      case 'overdue':
        return l10n.overdue;
      case 'pending':
        return l10n.pending;
      default:
        return status;
    }
  }

  double _resolveBalanceDue(PaymentInfo? payment) {
    if (payment == null) {
      return invoice.totalAmount;
    }

    final status = payment.status.toLowerCase();
    final derivedBalance = (invoice.totalAmount - payment.paidAmount).clamp(
      0.0,
      invoice.totalAmount,
    );

    if (status == 'paid') {
      return 0.0;
    }

    if (payment.balanceDue > 0) {
      return payment.balanceDue.clamp(0.0, invoice.totalAmount);
    }

    if (derivedBalance > 0) {
      return derivedBalance;
    }

    if (status == 'pending' || status == 'overdue') {
      return invoice.totalAmount;
    }

    return 0.0;
  }

  Widget _buildStatusBadge(String status, BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    late final Color color;
    late final Color textColor;
    switch (status.toLowerCase()) {
      case 'paid':
        color = colorScheme.secondary;
        textColor = colorScheme.onSecondary;
        break;
      case 'partial':
        color = colorScheme.primary;
        textColor = colorScheme.onPrimary;
        break;
      case 'overdue':
        color = colorScheme.error;
        textColor = colorScheme.onError;
        break;
      default:
        color = colorScheme.surfaceContainerHighest;
        textColor = colorScheme.onSurface;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color,
        border: Border.all(color: colorScheme.outline, width: 2),
      ),
      child: Text(
        _statusLabel(AppLocalizations.of(context)!, status).toUpperCase(),
        style: BauhausTheme.labelStyle.copyWith(color: textColor),
      ),
    );
  }

  void _showRecordPaymentDialog(BuildContext context, WidgetRef ref) {
    final amountController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          AppLocalizations.of(context)!.recordPayment,
          style: BauhausTheme.headerStyle,
        ),
        content: TextField(
          controller: amountController,
          decoration: InputDecoration(
            labelText: AppLocalizations.of(context)!.amount,
          ),
          keyboardType: TextInputType.number,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              AppLocalizations.of(context)!.cancelButton.toUpperCase(),
              style: BauhausTheme.bodyStyle,
            ),
          ),
          TextButton(
            onPressed: () {
              final amount = double.tryParse(amountController.text);
              if (amount != null) {
                ref
                    .read(paymentViewModelProvider.notifier)
                    .recordPayment(
                      invoiceId: invoiceId,
                      amount: amount,
                      method: 'manual',
                      notes: 'Recorded manually via app',
                    );
                Navigator.pop(context);
              }
            },
            child: Text(
              AppLocalizations.of(context)!.save.toUpperCase(),
              style: BauhausTheme.bodyStyle,
            ),
          ),
        ],
      ),
    );
  }

  void _showCreditNoteDialog(BuildContext context, WidgetRef ref) {
    final organizationId = ref
        .read(organizationProvider)
        .currentOrganization
        ?.id;
    if (organizationId == null || organizationId.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)!.organizationDataUnavailable,
          ),
        ),
      );
      return;
    }

    final amountController = TextEditingController();
    final reasonController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          AppLocalizations.of(context)!.issueCreditNote,
          style: BauhausTheme.headerStyle,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: amountController,
              decoration: InputDecoration(
                labelText: AppLocalizations.of(context)!.amount,
              ),
              keyboardType: TextInputType.number,
            ),
            TextField(
              controller: reasonController,
              decoration: InputDecoration(
                labelText: AppLocalizations.of(context)!.reason,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              AppLocalizations.of(context)!.cancelButton.toUpperCase(),
              style: BauhausTheme.bodyStyle,
            ),
          ),
          TextButton(
            onPressed: () {
              final amount = double.tryParse(amountController.text);
              if (amount != null) {
                ref.read(paymentViewModelProvider.notifier).issueCreditNote({
                  'originalInvoiceId': invoiceId,
                  'amount': amount,
                  'reason': reasonController.text,
                  'creditNoteNumber':
                      'CN-${DateTime.now().millisecondsSinceEpoch}',
                  'organizationId': organizationId,
                });
                Navigator.pop(context);
              }
            },
            child: Text(
              AppLocalizations.of(context)!.issueButton.toUpperCase(),
              style: BauhausTheme.bodyStyle,
            ),
          ),
        ],
      ),
    );
  }
}

class _BauhausButton extends StatelessWidget {
  final String label;
  final Color color;
  final Color? textColor;
  final VoidCallback onTap;

  const _BauhausButton({
    required this.label,
    required this.color,
    this.textColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color,
          border: Border.all(
            color: Theme.of(context).colorScheme.onSurface,
            width: 2,
          ),
        ),
        child: Text(
          label,
          style: BauhausTheme.bodyStyle.copyWith(
            color: textColor ?? Theme.of(context).colorScheme.onInverseSurface,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}
