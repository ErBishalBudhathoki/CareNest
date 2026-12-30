import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:carenest/app/core/providers/organization_provider.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/invoice/services/recurring_payment_service.dart';
import 'package:carenest/app/shared/utils/user_messages.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import '../../models/invoice_model.dart';
import '../../models/payment_info.dart';
import '../../viewmodels/payment_viewmodel.dart';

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
    final t = TerminalTheme.forContext(context);
    final payment = invoice.payment;
    final paymentStatus = payment?.status.toLowerCase() ?? 'pending';
    final balanceDue = _resolveBalanceDue(payment);
    final paidAmount = (payment?.paidAmount ?? 0.0).clamp(
      0.0,
      invoice.totalAmount,
    );
    final isPaid = paymentStatus == 'paid' || balanceDue <= 0;
    final statusAccent = _statusAccent(payment?.status ?? 'pending', t);
    final showPayNow = !isPaid && invoiceType.toLowerCase() == 'employee';
    final showRecord = !isPaid;
    final showRecurring = !isPaid && invoice.recurrence?.isRecurring == true;
    final actionCount =
        (showPayNow ? 1 : 0) + (showRecord ? 1 : 0) + (showRecurring ? 1 : 0) + 1;
    final displayParticipant = _safePersonName(invoice.clientName);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Top summary + 3-column TOTAL / PAID / BALANCE DUE strip
        TerminalPanel(
          color: t.panel,
          borderColor: t.line,
          borderWidth: 1.5,
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        invoice.invoiceNumber.trim().isNotEmpty
                            ? invoice.invoiceNumber.toUpperCase()
                            : l10n.paymentStatus.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.mono(
                          size: 11.5,
                          weight: FontWeight.w800,
                          color: t.lime,
                          letterSpacing: 0.9,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TerminalStatusChip(
                      label: _statusLabel(l10n, payment?.status ?? 'pending'),
                      color: statusAccent,
                      fontSize: 9.5,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                    ),
                  ],
                ),
              ),
              if (displayParticipant != null ||
                  invoice.clientBusinessName.trim().isNotEmpty) ...[
                Divider(color: t.line, height: 1, thickness: 1),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  child: Column(
                    children: [
                      if (displayParticipant != null)
                        Row(
                          children: [
                            Text(
                              invoiceType.toLowerCase() == 'employee'
                                  ? 'EMPLOYEE'
                                  : 'PARTICIPANT',
                              style: t.mono(
                                size: 9.5,
                                weight: FontWeight.w700,
                                color: t.muted,
                                letterSpacing: 0.7,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                displayParticipant,
                                textAlign: TextAlign.right,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.display(
                                  size: 13.5,
                                  weight: FontWeight.w700,
                                  color: t.text,
                                ),
                              ),
                            ),
                          ],
                        ),
                      if (invoice.clientBusinessName.trim().isNotEmpty) ...[
                        if (displayParticipant != null)
                          const SizedBox(height: 5),
                        Row(
                          children: [
                            Text(
                              'BUSINESS',
                              style: t.mono(
                                size: 9.5,
                                weight: FontWeight.w700,
                                color: t.muted,
                                letterSpacing: 0.7,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                invoice.clientBusinessName.trim(),
                                textAlign: TextAlign.right,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.mono(
                                  size: 11,
                                  weight: FontWeight.w600,
                                  color: t.muted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              Divider(color: t.line, height: 1, thickness: 1),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _balanceCell(
                      t,
                      label: 'TOTAL',
                      value: l10n.priceDisplay(
                        l10n.currencySymbol,
                        invoice.totalAmount.toStringAsFixed(2),
                      ),
                      valueColor: t.text,
                      bgColor: t.panel,
                    ),
                    VerticalDivider(color: t.line, width: 1, thickness: 1),
                    _balanceCell(
                      t,
                      label: 'PAID',
                      value: l10n.priceDisplay(
                        l10n.currencySymbol,
                        paidAmount.toStringAsFixed(2),
                      ),
                      valueColor: t.muted,
                      bgColor: t.panel,
                    ),
                    VerticalDivider(color: t.line, width: 1, thickness: 1),
                    _balanceCell(
                      t,
                      label: l10n.balanceDue.toUpperCase(),
                      value: l10n.priceDisplay(
                        l10n.currencySymbol,
                        balanceDue.toStringAsFixed(2),
                      ),
                      labelColor: t.onPrimaryContainer,
                      valueColor: t.onPrimaryContainer,
                      bgColor: t.primaryContainer,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Settlement action list header
        Row(
          children: [
            Expanded(
              child: Text(
                'SETTLEMENT & DISPATCH',
                style: t.mono(
                  size: 10,
                  weight: FontWeight.w800,
                  color: t.muted,
                  letterSpacing: 1.0,
                ),
              ),
            ),
            Text(
              '$actionCount ${actionCount == 1 ? 'ACTION' : 'ACTIONS'}',
              style: t.mono(
                size: 10,
                weight: FontWeight.w700,
                color: t.muted,
                letterSpacing: 0.7,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        if (showPayNow) ...[
          _PaymentActionRow(
            title: l10n.payNow.toUpperCase(),
            subtitle: 'SETTLE EMPLOYEE INVOICE VIA STRIPE',
            icon: Icons.check_circle_outline,
            accent: t.lime,
            onTap: () => _handlePayNow(context, ref),
          ),
          const SizedBox(height: 8),
        ],
        if (showRecord) ...[
          _PaymentActionRow(
            title: l10n.recordButton.toUpperCase(),
            subtitle: 'LOG PARTIAL OR FULL SETTLEMENT AMOUNT',
            icon: Icons.payments_outlined,
            accent: t.orange,
            onTap: () => _showRecordPaymentDialog(context, ref),
          ),
          const SizedBox(height: 8),
        ],
        if (showRecurring) ...[
          _PaymentActionRow(
            title: l10n.setupRecurringPayment.toUpperCase(),
            subtitle: 'CONFIGURE AUTOMATED BILLING CONSENT',
            icon: Icons.repeat_rounded,
            accent: t.cobalt,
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
          const SizedBox(height: 8),
        ],
        _PaymentActionRow(
          title: l10n.issueCreditNote.toUpperCase(),
          subtitle: 'ADJUST INVOICE BALANCE WITH CREDIT NOTE',
          icon: Icons.description_outlined,
          accent: t.cobalt,
          onTap: () => _showCreditNoteDialog(context, ref),
        ),

        if (payment?.transactions.isNotEmpty ?? false) ...[
          const SizedBox(height: 14),
          TerminalPanel(
            color: t.panel,
            borderColor: t.line,
            borderWidth: 1,
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
                  child: Text(
                    l10n.historyTitle.toUpperCase(),
                    style: t.mono(
                      size: 10,
                      weight: FontWeight.w800,
                      color: t.lime,
                      letterSpacing: 0.9,
                    ),
                  ),
                ),
                for (final tx in payment!.transactions) ...[
                  Divider(color: t.line, height: 1, thickness: 1),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                DateFormat.yMMMd(
                                  l10n.localeName,
                                ).format(tx.date).toUpperCase(),
                                style: t.mono(
                                  size: 11,
                                  weight: FontWeight.w700,
                                  color: t.text,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                tx.method.toUpperCase(),
                                style: t.mono(
                                  size: 9.5,
                                  weight: FontWeight.w600,
                                  color: t.muted,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          l10n.priceDisplay(
                            l10n.currencySymbol,
                            tx.amount.toStringAsFixed(2),
                          ),
                          style: t
                              .mono(
                                size: 12.5,
                                weight: FontWeight.w800,
                                color: t.lime,
                              )
                              .copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _balanceCell(
    TerminalThemeContext t, {
    required String label,
    required String value,
    required Color valueColor,
    required Color bgColor,
    Color? labelColor,
  }) {
    return Expanded(
      child: Container(
        color: bgColor,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.mono(
                size: 8.5,
                weight: FontWeight.w800,
                color: labelColor ?? t.muted,
                letterSpacing: 0.7,
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                maxLines: 1,
                style: t
                    .mono(size: 13.5, weight: FontWeight.w800, color: valueColor)
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String? _safePersonName(String? raw) {
    final trimmed = (raw ?? '').trim();
    if (trimmed.isEmpty || trimmed.contains('@')) return null;
    return trimmed;
  }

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

  Color _statusAccent(String status, TerminalThemeContext t) {
    switch (status.toLowerCase()) {
      case 'paid':
        return t.lime;
      case 'partial':
        return t.cobalt;
      case 'overdue':
        return t.error;
      default:
        return t.orange;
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

  Future<void> _handlePayNow(BuildContext context, WidgetRef ref) async {
    final t = TerminalTheme.forContext(context);
    final organization = ref.read(organizationProvider).currentOrganization;
    if (organization == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: t.error,
          content: Text(
            AppLocalizations.of(context)!.organizationDataUnavailable,
            style: t.mono(
              size: 11.5,
              weight: FontWeight.w700,
              color: terminalInkOn(t.error),
            ),
          ),
        ),
      );
      return;
    }

    try {
      await ref
          .read(paymentViewModelProvider.notifier)
          .payInvoice(invoiceId: invoiceId, organizationId: organization.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: t.lime,
            content: Text(
              AppLocalizations.of(context)!.paymentSubmittedSuccessfully,
              style: t.mono(
                size: 11.5,
                weight: FontWeight.w700,
                color: terminalInkOn(t.lime),
              ),
            ),
          ),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: t.error,
            content: Text(
              friendlyErrorMessage(error),
              style: t.mono(
                size: 11.5,
                weight: FontWeight.w700,
                color: terminalInkOn(t.error),
              ),
            ),
          ),
        );
      }
    }
  }

  void _showRecordPaymentDialog(BuildContext context, WidgetRef ref) {
    final amountController = TextEditingController();
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;

    showDialog(
      context: context,
      builder: (dialogContext) => BauhausDialog(
        tone: BauhausDialogTone.primary,
        icon: Icons.payments_outlined,
        title: Text(l10n.recordPayment),
        content: BauhausTextField(
          controller: amountController,
          label: l10n.amount,
          hintText: '0.00',
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        actions: [
          TerminalActionButton(
            label: l10n.cancelButton,
            outlined: true,
            expand: false,
            height: 40,
            borderColor: t.line,
            foreground: t.text,
            onPressed: () => Navigator.pop(dialogContext),
          ),
          TerminalActionButton(
            label: l10n.save,
            expand: false,
            height: 40,
            background: t.lime,
            foreground: terminalInkOn(t.lime),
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
                Navigator.pop(dialogContext);
              }
            },
          ),
        ],
      ),
    ).whenComplete(amountController.dispose);
  }

  void _showCreditNoteDialog(BuildContext context, WidgetRef ref) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final organizationId = ref
        .read(organizationProvider)
        .currentOrganization
        ?.id;
    if (organizationId == null || organizationId.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: t.error,
          content: Text(
            l10n.organizationDataUnavailable,
            style: t.mono(
              size: 11.5,
              weight: FontWeight.w700,
              color: terminalInkOn(t.error),
            ),
          ),
        ),
      );
      return;
    }

    final amountController = TextEditingController();
    final reasonController = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogContext) => BauhausDialog(
        tone: BauhausDialogTone.info,
        icon: Icons.description_outlined,
        title: Text(l10n.issueCreditNote),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            BauhausTextField(
              controller: amountController,
              label: l10n.amount,
              hintText: '0.00',
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
            ),
            const SizedBox(height: 12),
            BauhausTextField(
              controller: reasonController,
              label: l10n.reason,
              hintText: l10n.reason,
            ),
          ],
        ),
        actions: [
          TerminalActionButton(
            label: l10n.cancelButton,
            outlined: true,
            expand: false,
            height: 40,
            borderColor: t.line,
            foreground: t.text,
            onPressed: () => Navigator.pop(dialogContext),
          ),
          TerminalActionButton(
            label: l10n.issueButton,
            expand: false,
            height: 40,
            background: t.cobalt,
            foreground: terminalInkOn(t.cobalt),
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
                Navigator.pop(dialogContext);
              }
            },
          ),
        ],
      ),
    ).whenComplete(() {
      amountController.dispose();
      reasonController.dispose();
    });
  }
}

class _PaymentActionRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;

  const _PaymentActionRow({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return Material(
      color: t.card,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(color: t.line, width: 1),
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 4, color: accent),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Icon(icon, size: 22, color: accent),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.display(
                                  size: 13.5,
                                  weight: FontWeight.w800,
                                  color: t.text,
                                  letterSpacing: 0.4,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.mono(
                                  size: 9.5,
                                  weight: FontWeight.w600,
                                  color: t.muted,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(Icons.chevron_right, size: 18, color: t.muted),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
