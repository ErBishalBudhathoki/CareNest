import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/invoice/models/invoice_list_model.dart';
import 'package:carenest/app/features/invoice/services/invoice_share_service.dart';
import 'package:carenest/app/features/invoice/viewmodels/invoice_detail_viewmodel.dart'
    as invoice_providers;
import 'package:carenest/app/shared/utils/pdf/pdf_viewer.dart';
import 'package:carenest/config/environment.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import '../viewmodels/client_invoice_viewmodel.dart';
import '../models/client_portal_models.dart';
import '../repositories/client_portal_repository.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

InputDecoration _activeInputDecoration(BuildContext context, String hint) {
  final colorScheme = Theme.of(context).colorScheme;
  return InputDecoration(
    filled: true,
    fillColor: colorScheme.surfaceContainer,
    hintText: hint,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.zero,
      borderSide: BorderSide(color: colorScheme.outline, width: 2),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.zero,
      borderSide: BorderSide(color: colorScheme.outline, width: 2),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.zero,
      borderSide: BorderSide(color: colorScheme.primary, width: 2),
    ),
  );
}

class ClientInvoiceDetailView extends ConsumerStatefulWidget {
  final String invoiceId;

  const ClientInvoiceDetailView({super.key, required this.invoiceId});

  @override
  ConsumerState<ClientInvoiceDetailView> createState() =>
      _ClientInvoiceDetailViewState();
}

class _ClientInvoiceDetailViewState
    extends ConsumerState<ClientInvoiceDetailView>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The payment link opens an external browser; refresh when the client
    // returns so a completed payment is reflected.
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(clientInvoiceDetailProvider(widget.invoiceId));
      ref.invalidate(clientInvoicesProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final invoiceState = ref.watch(
      clientInvoiceDetailProvider(widget.invoiceId),
    );
    final actionState = ref.watch(invoiceActionsViewModelProvider);

    ref.listen<AsyncValue<void>>(invoiceActionsViewModelProvider, (
      previous,
      next,
    ) {
      final prevLoading = previous?.isLoading ?? false;
      if (next.hasValue && !next.hasError && prevLoading) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.actionSuccessful),
            backgroundColor: TerminalTheme.primaryFor(context),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(BauhausDesign.radiusSm),
            ),
          ),
        );
        ref.invalidate(clientInvoiceDetailProvider(widget.invoiceId));
        ref.invalidate(clientInvoicesProvider);
      }
      if (next.hasError) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.error.toString()),
            backgroundColor: TerminalTheme.errorFor(context),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(BauhausDesign.radiusSm),
            ),
          ),
        );
      }
    });

    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        backgroundColor: TerminalTheme.primaryFor(context),
        centerTitle: true,
        shape: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.onSurface,
            width: 2,
          ),
        ),
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: Theme.of(context).colorScheme.onPrimary,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'INVOICE DETAIL',
          style: TerminalTheme.textTheme(context).titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: Theme.of(context).colorScheme.onPrimary,
            letterSpacing: 1,
          ),
        ),
      ),
      body: invoiceState.when(
        data: (invoice) =>
            _buildContent(context, ref, invoice, actionState.isLoading),
        loading: () => const Center(child: BauhausLoadingState()),
        error: (e, _) => Center(
          child: BauhausErrorState(
            title: 'Error Loading Invoice',
            message: e.toString(),
            onRetry: () =>
                ref.invalidate(clientInvoiceDetailProvider(widget.invoiceId)),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    ClientInvoice invoice,
    bool isLoading,
  ) {
    final status = invoice.workflow['status'] as String? ?? 'unknown';
    final isPending = status == 'pending_approval' || status == 'generated';
    final actionPanelReserve = isPending ? 220.0 : 0.0;

    return Stack(
      children: [
        SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            BauhausDesign.space4,
            BauhausDesign.space4,
            BauhausDesign.space4,
            BauhausDesign.space4 + actionPanelReserve,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildBillingPeriodPanel(invoice),
              const SizedBox(height: BauhausDesign.space4),
              if ((invoice.lineItems ?? []).isNotEmpty) ...[
                _buildLineItemsBreakdown(invoice),
                const SizedBox(height: BauhausDesign.space4),
              ],
              _buildTotalPanel(invoice),
              const SizedBox(height: BauhausDesign.space4),
              _buildAuditTrailPanel(invoice),
              const SizedBox(height: BauhausDesign.space4),
              if (_shouldShowPayButton(invoice)) ...[
                _buildPayCard(context, ref, invoice),
                const SizedBox(height: BauhausDesign.space4),
              ],
              _buildPdfActionsCard(context, ref, invoice),
              const SizedBox(height: BauhausDesign.space4),
              _buildReceiptsSection(context, ref, invoice),
            ],
          ),
        ),
        if (isPending)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _buildActionButtons(context, ref, invoice, isLoading),
          ),
      ],
    );
  }

  /// Design header strip: INVOICE // number with the status chip.
  /// Design BILLING PERIOD panel: issue → due window.
  Widget _buildBillingPeriodPanel(ClientInvoice invoice) {
    final t = TerminalTheme.forContext(context);
    final created = _formatDate(invoice.workflow['createdAt']);
    final due = _formatDate(invoice.financialSummary['dueDate']);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: t.card,
        border: Border.all(color: t.line, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'BILLING PERIOD',
            style: t.mono(
              size: 10,
              weight: FontWeight.w700,
              letterSpacing: 1.0,
              color: t.muted,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '$created → $due',
            style: t.display(size: 16, weight: FontWeight.w800),
          ),
        ],
      ),
    );
  }

  /// Design LINE ITEMS BREAKDOWN: name + hours @ rate + amount rows.
  Widget _buildLineItemsBreakdown(ClientInvoice invoice) {
    final t = TerminalTheme.forContext(context);
    final items = (invoice.lineItems ?? const <dynamic>[])
        .cast<Map<String, dynamic>>();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: t.card,
        border: Border.all(color: t.line, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'LINE ITEMS BREAKDOWN',
                  style: t.display(size: 12, weight: FontWeight.w800),
                ),
              ),
              Text(
                '${items.length} ${items.length == 1 ? 'ITEM' : 'ITEMS'}',
                style: t.mono(size: 10, color: t.lime, letterSpacing: 0.8),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          (item['description'] ??
                                  item['supportItemName'] ??
                                  item['itemName'] ??
                                  'Support Item')
                              .toString(),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: t.mono(
                            size: 12,
                            weight: FontWeight.w700,
                            color: t.text,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _lineItemRateLabel(item),
                          style: t.mono(size: 10, color: t.muted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '\$${_toDouble(_lineItemTotal(item)).toStringAsFixed(2)}',
                    style: t.display(
                      size: 13,
                      weight: FontWeight.w800,
                      color: t.lime,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  String _lineItemRateLabel(Map<String, dynamic> item) {
    final quantity = _toDouble(item['quantity']);
    final hours = _toDouble(item['hoursWorked'] ?? item['hours']);
    final effective = hours > 0 ? hours : quantity;
    final unitPrice = _toDouble(
      item['unitPrice'] ?? item['price'] ?? item['rate'],
    );
    final unit = (item['unit'] ?? 'hr').toString().trim();
    if (effective <= 0) return '\$${unitPrice.toStringAsFixed(2)} each';
    final qtyLabel = effective % 1 == 0
        ? effective.toStringAsFixed(0)
        : effective.toStringAsFixed(2);
    return '$qtyLabel $unit @ \$${unitPrice.toStringAsFixed(2)}/$unit';
  }

  double _lineItemTotal(Map<String, dynamic> item) {
    final quantity = _toDouble(item['quantity']);
    final hours = _toDouble(item['hoursWorked'] ?? item['hours']);
    final effective = hours > 0 ? hours : quantity;
    final unitPrice = _toDouble(
      item['unitPrice'] ?? item['price'] ?? item['rate'],
    );
    return _toDouble(
      item['total'] ??
          item['totalPrice'] ??
          item['amount'] ??
          (effective > 0 ? effective * unitPrice : 0),
    );
  }

  /// Design TOTAL AMOUNT panel with subtotal/GST breakdown.
  Widget _buildTotalPanel(ClientInvoice invoice) {
    final t = TerminalTheme.forContext(context);
    final total = _toDouble(invoice.financialSummary['totalAmount']);
    final subtotal = _toDouble(invoice.financialSummary['subtotal']);
    final gst = _toDouble(invoice.financialSummary['gst']);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: t.primaryContainer,
        border: Border.all(color: t.lime, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'TOTAL AMOUNT',
            style: t.mono(
              size: 10,
              weight: FontWeight.w700,
              letterSpacing: 1.0,
              color: t.text,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '\$${total.toStringAsFixed(2)}',
            style: t.display(
              size: 30,
              weight: FontWeight.w800,
              color: t.lime,
              letterSpacing: -0.5,
            ),
          ),
          if (subtotal > 0 || gst > 0) ...[
            const SizedBox(height: 8),
            Text(
              'SUBTOTAL \$${subtotal.toStringAsFixed(2)} • GST '
              '\$${gst.toStringAsFixed(2)}',
              style: t.mono(size: 10, color: t.muted),
            ),
          ],
        ],
      ),
    );
  }

  /// Design AUDIT TRAIL METADATA panel — real record fields only.
  Widget _buildAuditTrailPanel(ClientInvoice invoice) {
    final t = TerminalTheme.forContext(context);
    final rows = <List<String>>[
      ['NODE ID', invoice.id],
      ['CREATED', _formatDate(invoice.workflow['createdAt'])],
      [
        'PAYMENT STATUS',
        (invoice.payment?['status'] ??
                invoice.workflow['paymentStatus'] ??
                'unpaid')
            .toString()
            .toUpperCase(),
      ],
    ];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: t.card,
        border: Border.all(color: t.line, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'AUDIT TRAIL METADATA',
            style: t.mono(
              size: 10,
              weight: FontWeight.w700,
              letterSpacing: 1.0,
              color: t.muted,
            ),
          ),
          const SizedBox(height: 10),
          for (final row in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 130,
                    child: Text(
                      '${row[0]}:',
                      style: t.mono(size: 10, color: t.muted),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      row[1],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.mono(
                        size: 10,
                        weight: FontWeight.w700,
                        color: t.text,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPdfActionsCard(
    BuildContext context,
    WidgetRef ref,
    ClientInvoice invoice,
  ) {
    return BauhausCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'INVOICE PDF',
            style: TerminalTheme.textTheme(context).labelLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: BauhausDesign.space3),
          Row(
            children: [
              Expanded(
                child: BauhausActionButton(
                  text: 'VIEW PDF',
                  icon: Icons.picture_as_pdf_outlined,
                  isFullWidth: true,
                  variant: BauhausActionVariant.primary,
                  onPressed: () => _viewInvoicePdf(context, ref, invoice),
                ),
              ),
              const SizedBox(width: BauhausDesign.space2),
              Expanded(
                child: BauhausActionButton(
                  text: 'DOWNLOAD',
                  icon: Icons.download_outlined,
                  isFullWidth: true,
                  variant: BauhausActionVariant.neutral,
                  onPressed: () => _downloadInvoicePdf(context, ref, invoice),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReceiptsSection(
    BuildContext context,
    WidgetRef ref,
    ClientInvoice invoice,
  ) {
    final receiptUrlsAsync = ref.watch(
      clientInvoiceReceiptUrlsProvider(invoice.id),
    );

    // Full width like the other panels — the parent Column is
    // crossAxisAlignment.start, so the card would otherwise shrink to its
    // content.
    return SizedBox(
      width: double.infinity,
      child: BauhausCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'RECEIPTS',
              style: TerminalTheme.textTheme(context).labelLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: BauhausDesign.space3),
            receiptUrlsAsync.when(
              data: (urls) {
                if (urls.isEmpty) {
                  return Text(
                    'No receipts attached to this invoice.',
                    style: TerminalTheme.textTheme(context).bodyMedium
                        ?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  );
                }

                return Column(
                  children: urls.asMap().entries.map((entry) {
                    final index = entry.key;
                    final url = entry.value;
                    final isLast = index == urls.length - 1;

                    return Padding(
                      padding: EdgeInsets.only(
                        bottom: isLast ? 0 : BauhausDesign.space2,
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(BauhausDesign.space3),
                        decoration: BoxDecoration(
                          color: Theme.of(
                            context,
                          ).colorScheme.surfaceContainerLowest,
                          borderRadius: BorderRadius.circular(
                            BauhausDesign.radiusSm,
                          ),
                          border: Border.all(
                            color: Theme.of(context).colorScheme.outline,
                            width: 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(
                                BauhausDesign.space2,
                              ),
                              decoration: BoxDecoration(
                                color: TerminalTheme.primaryFor(
                                  context,
                                ).withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(
                                  BauhausDesign.radiusSm,
                                ),
                              ),
                              child: Icon(
                                Icons.receipt_long,
                                color: TerminalTheme.primaryFor(context),
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: BauhausDesign.space3),
                            Expanded(
                              child: Text(
                                'Receipt ${index + 1}',
                                style: TerminalTheme.textTheme(context)
                                    .bodyMedium
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                            ),
                            BauhausActionButton(
                              text: 'VIEW',
                              icon: Icons.open_in_new,
                              variant: BauhausActionVariant.neutral,
                              onPressed: () => _openReceiptInApp(context, url),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
              loading: () => Row(
                children: [
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: BauhausDesign.space2),
                  Text(
                    'Loading receipts...',
                    style: TerminalTheme.textTheme(context).bodyMedium
                        ?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
              error: (_, _) => Text(
                'Unable to load receipts right now.',
                style: TerminalTheme.textTheme(
                  context,
                ).bodyMedium?.copyWith(color: TerminalTheme.errorFor(context)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons(
    BuildContext context,
    WidgetRef ref,
    ClientInvoice invoice,
    bool isLoading,
  ) {
    return Container(
      padding: const EdgeInsets.all(BauhausDesign.space4),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          top: BorderSide(
            color: Theme.of(context).colorScheme.outline,
            width: 2,
          ),
        ),
        boxShadow: const [],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isLoading)
              const Center(child: BauhausLoadingState())
            else ...[
              BauhausActionButton(
                text: 'APPROVE INVOICE',
                icon: Icons.check_circle_outline,
                isFullWidth: true,
                variant: BauhausActionVariant.success,
                onPressed: () {
                  ref
                      .read(invoiceActionsViewModelProvider.notifier)
                      .approve(invoice.id);
                },
              ),
              const SizedBox(height: BauhausDesign.space3),
              BauhausActionButton(
                text: 'DISPUTE INVOICE',
                icon: Icons.report_problem_outlined,
                isFullWidth: true,
                variant: BauhausActionVariant.error,
                onPressed: () => _showDisputeDialog(context, ref, invoice.id),
              ),
            ],
          ],
        ),
      ),
    );
  }

  double _outstandingBalance(ClientInvoice invoice) {
    final total = _toDouble(invoice.financialSummary['totalAmount']);
    final paid = _toDouble(invoice.payment?['paidAmount']);
    final balance = total - paid;
    return balance > 0 ? balance : 0;
  }

  String _clientPaymentStatus(ClientInvoice invoice) {
    final fromPayment = invoice.payment?['status']?.toString().trim();
    final fromWorkflow = invoice.workflow['paymentStatus']?.toString().trim();
    return (fromPayment ?? fromWorkflow ?? '').toLowerCase();
  }

  bool _shouldShowPayButton(ClientInvoice invoice) {
    final workflowStatus = (invoice.workflow['status'] ?? '')
        .toString()
        .toLowerCase();
    final paymentStatus = _clientPaymentStatus(invoice);

    final explicitlyPaid = paymentStatus == 'paid' || workflowStatus == 'paid';
    final notPayable =
        workflowStatus == 'cancelled' ||
        workflowStatus == 'disputed' ||
        workflowStatus == 'deleted' ||
        paymentStatus == 'refunded' ||
        paymentStatus == 'credited' ||
        paymentStatus == 'cancelled';

    // Show whenever the invoice is not explicitly settled. This is
    // status-driven so a missing/zero total can't accidentally hide a
    // genuinely payable invoice.
    final show = !explicitlyPaid && !notPayable;

    debugPrint(
      'PayButton check ${invoice.invoiceNumber}: workflow=$workflowStatus '
      'paymentStatus=$paymentStatus hasPayment=${invoice.payment != null} '
      'total=${invoice.financialSummary['totalAmount']} '
      'paidAmount=${invoice.payment?['paidAmount']} show=$show',
    );

    return show;
  }

  Widget _buildPayCard(
    BuildContext context,
    WidgetRef ref,
    ClientInvoice invoice,
  ) {
    final balance = _outstandingBalance(invoice);
    return BauhausCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(BauhausDesign.space2),
                decoration: BoxDecoration(
                  color: TerminalTheme.primaryFor(
                    context,
                  ).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(BauhausDesign.radiusSm),
                  border: Border.all(
                    color: Theme.of(context).colorScheme.outline,
                  ),
                ),
                child: Icon(
                  Icons.lock_outline,
                  color: TerminalTheme.primaryFor(context),
                  size: 20,
                ),
              ),
              const SizedBox(width: BauhausDesign.space3),
              Expanded(
                child: Text(
                  'PAY ONLINE',
                  style: TerminalTheme.textTheme(context).labelLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.0,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: BauhausDesign.space3),
          Text(
            'Amount due: \$${balance.toStringAsFixed(2)}',
            style: TerminalTheme.textTheme(
              context,
            ).bodyMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: BauhausDesign.space1),
          Text(
            'Secure card payment. You will be redirected to Stripe to complete payment.',
            style: TerminalTheme.textTheme(context).bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: BauhausDesign.space4),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _startInvoicePayment(context, ref, invoice),
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.secondary,
                foregroundColor: Theme.of(context).colorScheme.onSecondary,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
                ),
              ),
              icon: const Icon(Icons.payment),
              label: Text(AppLocalizations.of(context)!.payNowCaps),
            ),
          ),
        ],
      ),
    );
  }

  String _paymentUnavailableMessage(String? reason) {
    switch (reason) {
      case 'organization_not_connected':
        return 'Your provider has not connected Stripe for online payments yet.';
      case 'charges_not_enabled':
        return 'Online payments are not enabled for your provider yet. Please try again later.';
      case 'stripe_not_configured':
        return 'Online payments are temporarily unavailable. Please try again later.';
      case 'no_balance_due':
        return 'This invoice has no outstanding balance.';
      default:
        return 'A payment link is not available for this invoice.';
    }
  }

  Future<void> _startInvoicePayment(
    BuildContext context,
    WidgetRef ref,
    ClientInvoice invoice,
  ) async {
    try {
      final repository = ref.read(clientPortalRepositoryProvider);
      final result = await repository.getInvoicePaymentLink(invoice.id);
      debugPrint(
        'Client payment link request for invoice ${invoice.id}: $result',
      );
      final data = result['data'];
      final url = data is Map ? (data['paymentLinkUrl']?.toString() ?? '') : '';
      if (url.isEmpty) {
        final reason = data is Map ? data['reason']?.toString() : null;
        final detail = data is Map ? data['detail']?.toString() : null;
        debugPrint(
          'Client payment link unavailable: reason=$reason detail=$detail',
        );
        throw StateError(_paymentUnavailableMessage(reason));
      }
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        throw StateError('Could not open the payment page.');
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: TerminalTheme.errorFor(context),
          ),
        );
      }
    }
  }

  void _showDisputeDialog(
    BuildContext context,
    WidgetRef ref,
    String invoiceId,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final controller = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
          side: BorderSide(
            color: Theme.of(context).colorScheme.outline,
            width: 2,
          ),
        ),
        title: Text(
          'Dispute Invoice',
          style: TerminalTheme.display(
            weight: FontWeight.w800,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Please provide a reason for the dispute:',
              style: TerminalTheme.textTheme(context).bodyMedium,
            ),
            const SizedBox(height: BauhausDesign.space4),
            TextField(
              controller: controller,
              decoration: _activeInputDecoration(context, 'Reason for dispute'),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'CANCEL',
              style: TextStyle(color: Theme.of(context).colorScheme.outline),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: colorScheme.error,
              foregroundColor: colorScheme.onError,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(BauhausDesign.radiusSm),
              ),
            ),
            onPressed: () {
              if (controller.text.isNotEmpty) {
                ref
                    .read(invoiceActionsViewModelProvider.notifier)
                    .dispute(invoiceId, controller.text);
                Navigator.pop(context);
              }
            },
            child: Text(AppLocalizations.of(context)!.submitDisputeCaps),
          ),
        ],
      ),
    );
  }

  Future<void> _viewInvoicePdf(
    BuildContext context,
    WidgetRef ref,
    ClientInvoice invoice,
  ) async {
    final pdfResult = await _prepareInvoicePdf(context, ref, invoice);
    if (pdfResult == null || pdfResult['pdfPath'] == null || !context.mounted) {
      return;
    }

    final receiptUrls = await ref.read(
      clientInvoiceReceiptUrlsProvider(invoice.id).future,
    );

    if (!context.mounted) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PdfViewPage(
          pdfPath: pdfResult['pdfPath'],
          receiptUrls: receiptUrls,
        ),
      ),
    );
  }

  Future<void> _downloadInvoicePdf(
    BuildContext context,
    WidgetRef ref,
    ClientInvoice invoice,
  ) async {
    final pdfResult = await _prepareInvoicePdf(context, ref, invoice);
    if (pdfResult == null || pdfResult['pdfPath'] == null || !context.mounted) {
      return;
    }

    try {
      final file = File(pdfResult['pdfPath'].toString());
      if (!await file.exists()) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Invoice PDF file was not found on this device.'),
            backgroundColor: TerminalTheme.errorFor(context),
          ),
        );
        return;
      }
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Invoice PDF file is empty.'),
            backgroundColor: TerminalTheme.errorFor(context),
          ),
        );
        return;
      }
      final savedPath = await FilePicker.saveFile(
        dialogTitle: 'Save invoice PDF',
        fileName: 'invoice_${invoice.invoiceNumber}.pdf',
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
        bytes: bytes,
      );

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            savedPath == null
                ? 'Save cancelled'
                : AppLocalizations.of(context)!.pdfSavedSuccessfully,
          ),
          backgroundColor: savedPath == null
              ? Theme.of(context).colorScheme.inverseSurface
              : TerminalTheme.primaryFor(context),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      final isCancel =
          e is PlatformException &&
          (e.code.toLowerCase().contains('cancel') ||
              (e.message ?? '').toLowerCase().contains('cancel'));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isCancel ? 'Save cancelled' : 'Error downloading PDF: $e',
          ),
          backgroundColor: isCancel
              ? Theme.of(context).colorScheme.inverseSurface
              : TerminalTheme.errorFor(context),
        ),
      );
    }
  }

  Future<Map<String, dynamic>?> _prepareInvoicePdf(
    BuildContext context,
    WidgetRef ref,
    ClientInvoice invoice,
  ) async {
    final organizationId = _resolveOrganizationId(ref);
    if (organizationId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Organization is missing. Please refresh or sign in again.',
          ),
          backgroundColor: TerminalTheme.errorFor(context),
        ),
      );
      return null;
    }

    final invoiceService = ref.read(
      invoice_providers.invoiceManagementServiceProvider,
    );
    final shareService = InvoiceShareService(
      invoiceService,
      apiMethod: ref.read(app_providers.apiMethodProvider),
    );

    final normalizedInvoice = _toInvoiceListModel(invoice, organizationId);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Preparing PDF for ${invoice.invoiceNumber}...'),
        backgroundColor: TerminalTheme.primaryFor(context),
        duration: const Duration(seconds: 2),
      ),
    );

    try {
      final result = await shareService.generatePdfForViewing(
        normalizedInvoice,
        organizationId,
      );

      if (!context.mounted) return null;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();

      if (result['success'] != true || result['pdfPath'] == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] ?? 'Unable to load invoice PDF'),
            backgroundColor: TerminalTheme.errorFor(context),
          ),
        );
        return null;
      }

      return result;
    } catch (e) {
      if (!context.mounted) return null;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error preparing invoice PDF: $e'),
          backgroundColor: TerminalTheme.errorFor(context),
        ),
      );
      return null;
    }
  }

  String _resolveOrganizationId(WidgetRef ref) {
    final fromProvider = ref.read(app_providers.organizationIdProvider);
    if (fromProvider != null && fromProvider.trim().isNotEmpty) {
      return fromProvider.trim();
    }

    final prefs = ref.read(app_providers.sharedPreferencesProvider);
    final fromPrefs = prefs.getOrganizationId();
    if (fromPrefs != null && fromPrefs.trim().isNotEmpty) {
      return fromPrefs.trim();
    }

    return '';
  }

  InvoiceListModel _toInvoiceListModel(
    ClientInvoice invoice,
    String organizationId,
  ) {
    final createdAt = _parseDateTime(
      invoice.workflow['createdAt'] ?? invoice.workflow['updatedAt'],
    );
    final dueDate = _parseDateTime(invoice.financialSummary['dueDate']);

    return InvoiceListModel(
      id: invoice.id,
      invoiceNumber: invoice.invoiceNumber,
      organizationId: organizationId,
      clientName: 'Client',
      clientEmail: '',
      issueDate: createdAt,
      dueDate: dueDate,
      totalAmount: _toDouble(invoice.financialSummary['totalAmount']),
      taxAmount: _toDouble(
        invoice.financialSummary['taxAmount'] ??
            invoice.financialSummary['tax'],
      ),
      subtotalAmount: _toDouble(invoice.financialSummary['subtotal']),
      status: (invoice.workflow['status'] ?? 'generated').toString(),
      paymentStatus: (invoice.workflow['paymentStatus'] ?? 'pending')
          .toString(),
      deliveryStatus: (invoice.workflow['deliveryStatus'] ?? 'pending')
          .toString(),
      invoiceType: (invoice.workflow['invoiceType'] ?? 'standard').toString(),
      createdAt: createdAt,
      updatedAt: _parseDateTime(
        invoice.workflow['updatedAt'] ?? invoice.workflow['createdAt'],
      ),
    );
  }

  DateTime _parseDateTime(dynamic value) {
    if (value is DateTime) return value;
    if (value == null) return DateTime.now();
    return DateTime.tryParse(value.toString()) ?? DateTime.now();
  }

  Future<void> _openReceiptInApp(BuildContext context, String url) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => _SecureReceiptViewerPage(receiptUrl: url),
      ),
    );
  }

  Color _getStatusColor(BuildContext context, String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return TerminalTheme.primaryFor(context);
      case 'paid':
        return TerminalTheme.primaryFor(context);
      case 'overdue':
        return TerminalTheme.errorFor(context);
      case 'disputed':
        return TerminalTheme.tertiaryFor(context);
      case 'pending_approval':
      case 'generated':
        return TerminalTheme.secondaryFor(context);
      default:
        return Theme.of(context).colorScheme.inverseSurface;
    }
  }

  /// Status fill colours for chips/headers, per status.
  List<Color> _getStatusColors(BuildContext context, String status) {
    switch (status.toLowerCase()) {
      case 'approved':
      case 'paid':
        return [
          TerminalTheme.primaryFor(context),
          TerminalTheme.primaryFor(context),
        ];
      case 'overdue':
        return [
          TerminalTheme.errorFor(context),
          TerminalTheme.errorFor(context),
        ];
      case 'disputed':
      case 'partial':
        return [
          TerminalTheme.tertiaryFor(context),
          TerminalTheme.tertiaryFor(context),
        ];
      case 'pending_approval':
      case 'pending':
      case 'generated':
        return [
          TerminalTheme.secondaryFor(context),
          TerminalTheme.secondaryFor(context),
        ];
      default:
        return [
          Theme.of(context).colorScheme.outline,
          Theme.of(context).colorScheme.outline,
        ];
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return Icons.check_circle_outline;
      case 'paid':
        return Icons.paid_outlined;
      case 'overdue':
        return Icons.warning_amber_outlined;
      case 'disputed':
        return Icons.report_problem_outlined;
      case 'pending_approval':
      case 'generated':
        return Icons.pending_outlined;
      default:
        return Icons.receipt_outlined;
    }
  }

  String _formatDate(dynamic date) {
    if (date == null) return 'N/A';
    try {
      final DateTime parsedDate = DateTime.parse(date.toString());
      return DateFormat('dd/MM/yyyy').format(parsedDate);
    } catch (_) {
      return date.toString();
    }
  }

  double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) {
      return double.tryParse(value.replaceAll(',', '').trim()) ?? 0.0;
    }
    return 0.0;
  }
}

class _SecureReceiptViewerPage extends ConsumerStatefulWidget {
  final String receiptUrl;

  const _SecureReceiptViewerPage({required this.receiptUrl});

  @override
  ConsumerState<_SecureReceiptViewerPage> createState() =>
      _SecureReceiptViewerPageState();
}

class _SecureReceiptViewerPageState
    extends ConsumerState<_SecureReceiptViewerPage> {
  Uint8List? _fileBytes;
  bool _isLoading = true;
  String? _error;
  String _contentType = '';
  String _resolvedUrl = '';

  @override
  void initState() {
    super.initState();
    _loadReceipt();
  }

  Future<void> _loadReceipt() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final api = ref.read(app_providers.apiMethodProvider);
      _resolvedUrl = _normalizeReceiptUrl(widget.receiptUrl);
      final response = await api.getRawUrl(
        _resolvedUrl,
        timeout: const Duration(seconds: 20),
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to load receipt (HTTP ${response.statusCode})');
      }

      if (!mounted) return;
      setState(() {
        _fileBytes = response.bodyBytes;
        _contentType = response.headers['content-type'] ?? '';
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  String _normalizeReceiptUrl(String rawUrl) {
    final clean = rawUrl.trim().replaceAll('`', '');
    if (clean.isEmpty) return clean;

    final uri = Uri.tryParse(clean);
    if (uri == null) return clean;

    final isPrivateR2ApiHost = AppConfig.isPrivateR2StorageHost(uri.host);
    final isFilesDownloadProxy = uri.path.contains('/files/download');

    if (isFilesDownloadProxy) return clean;
    if (isPrivateR2ApiHost || AppConfig.isPrivateR2StorageUrl(clean)) {
      return AppConfig.buildFilesProxyUrl(clean);
    }

    return clean;
  }

  bool get _isImage {
    if (_contentType.toLowerCase().startsWith('image/')) return true;
    final lower = _resolvedUrl.toLowerCase();
    return lower.endsWith('.png') ||
        lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.gif') ||
        lower.endsWith('.webp') ||
        lower.endsWith('.bmp');
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        backgroundColor: TerminalTheme.primaryFor(context),
        centerTitle: true,
        shape: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.onSurface,
            width: 2,
          ),
        ),
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: Theme.of(context).colorScheme.onPrimary,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'RECEIPT',
          style: TerminalTheme.textTheme(context).titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: Theme.of(context).colorScheme.onPrimary,
            letterSpacing: 1,
          ),
        ),
      ),
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_isLoading) {
      return const Center(child: BauhausLoadingState());
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(BauhausDesign.space4),
          child: BauhausErrorState(
            title: 'Unable To Load Receipt',
            message: _error!,
            onRetry: _loadReceipt,
          ),
        ),
      );
    }

    if (_fileBytes == null || _fileBytes!.isEmpty) {
      return const Center(
        child: BauhausEmptyState(
          title: 'Receipt Not Available',
          message: 'No receipt data was returned for this file.',
          icon: Icons.receipt_long_outlined,
        ),
      );
    }

    if (!_isImage) {
      return const Center(
        child: BauhausEmptyState(
          title: 'Preview Not Supported',
          message:
              'This receipt format cannot be previewed inline yet. Upload receipts as images for in-app preview.',
          icon: Icons.insert_drive_file_outlined,
        ),
      );
    }

    return InteractiveViewer(
      minScale: 0.5,
      maxScale: 5.0,
      child: Container(
        width: double.infinity,
        height: double.infinity,
        color: Theme.of(context).colorScheme.surface,
        child: Image.memory(
          _fileBytes!,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => const Center(
            child: BauhausEmptyState(
              title: 'Preview Failed',
              message: 'Could not render this receipt image.',
              icon: Icons.broken_image_outlined,
            ),
          ),
        ),
      ),
    );
  }
}
