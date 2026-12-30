import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/documents/helpers/invoice_send_helper.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/invoice/models/invoice_list_model.dart';
import 'package:carenest/app/features/invoice/models/invoice_model.dart';
import 'package:carenest/app/features/invoice/services/invoice_share_service.dart';
import 'package:carenest/app/features/invoice/viewmodels/invoice_detail_viewmodel.dart';
import 'package:carenest/app/features/invoice/views/widgets/payment_actions_widget.dart';
import 'package:carenest/app/shared/utils/pdf/pdf_viewer.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';

class InvoiceDetailView extends ConsumerStatefulWidget {
  final String invoiceId;
  final String organizationId;
  final Map<String, dynamic>? initialInvoiceData;

  const InvoiceDetailView({
    super.key,
    required this.invoiceId,
    required this.organizationId,
    this.initialInvoiceData,
  });

  @override
  ConsumerState<InvoiceDetailView> createState() => _InvoiceDetailViewState();
}

class _InvoiceDetailViewState extends ConsumerState<InvoiceDetailView>
    with SingleTickerProviderStateMixin {
  late AnimationController _enterController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _enterController = AnimationController(
      duration: TerminalTheme.hudEnter,
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _enterController,
      curve: TerminalTheme.hudCurve,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.04),
      end: Offset.zero,
    ).animate(_fadeAnimation);
    _enterController.forward();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final notifier = ref.read(invoiceDetailViewModelProvider.notifier);
      if (widget.initialInvoiceData != null) {
        try {
          final fallback = InvoiceListModel.fromJson(
            widget.initialInvoiceData!,
          );
          notifier.setInitialInvoice(fallback);
        } catch (_) {
          // Ignore malformed fallback snapshot and continue with backend fetch.
        }
      }
      notifier.loadInvoiceDetails(widget.invoiceId, widget.organizationId);
    });
  }

  @override
  void dispose() {
    _enterController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    final state = ref.watch(invoiceDetailViewModelProvider);
    final invoice = state.invoice;

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: l10n.invoiceDetailsTitle,
        centerTitle: false,
        actions: [
          if (invoice != null) ...[
            IconButton(
              icon: Icon(Icons.share_outlined, color: t.onPrimary, size: 22),
              tooltip: l10n.share,
              onPressed: () => _shareInvoice(invoice),
            ),
            IconButton(
              icon: Icon(
                Icons.picture_as_pdf_outlined,
                color: t.onPrimary,
                size: 22,
              ),
              tooltip: l10n.viewInvoiceButton,
              onPressed: () => _viewInvoice(invoice),
            ),
            const SizedBox(width: 4),
          ],
        ],
      ),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: SlideTransition(
          position: _slideAnimation,
          child: _buildBody(state, t, l10n),
        ),
      ),
      bottomNavigationBar: invoice == null
          ? null
          : TerminalBottomActionBar(
              child: Row(
                children: [
                  Expanded(
                    child: TerminalActionButton(
                      label: 'SEND EMAIL',
                      icon: Icons.mail_outline,
                      outlined: true,
                      borderColor: t.line,
                      foreground: t.text,
                      onPressed: () => sendInvoiceDocument(
                        context,
                        ref,
                        invoice: invoice,
                        organizationId: widget.organizationId,
                        onSent: _reload,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TerminalActionButton(
                      label: 'VIEW PDF',
                      icon: Icons.picture_as_pdf_outlined,
                      background: t.lime,
                      foreground: terminalInkOn(t.lime),
                      onPressed: () => _viewInvoice(invoice),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  void _reload() {
    if (!mounted) return;
    ref
        .read(invoiceDetailViewModelProvider.notifier)
        .loadInvoiceDetails(widget.invoiceId, widget.organizationId);
  }

  Widget _buildBody(
    InvoiceDetailState state,
    TerminalThemeContext t,
    AppLocalizations l10n,
  ) {
    if (state.isLoading && state.invoice == null) {
      return Center(
        child: BauhausLoadingState(message: l10n.loadingInvoiceDetails),
      );
    }

    if (state.error != null && state.invoice == null) {
      return BauhausErrorState(
        title: l10n.errorLoadingInvoice,
        description: state.error!,
        onRetry: _reload,
      );
    }

    final invoice = state.invoice;
    if (invoice == null) {
      return BauhausEmptyState(
        title: l10n.invoiceNotFound,
        message: l10n.requestedInvoiceNotFound,
        icon: Icons.receipt_long_outlined,
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref
          .read(invoiceDetailViewModelProvider.notifier)
          .loadInvoiceDetails(widget.invoiceId, widget.organizationId),
      color: t.lime,
      backgroundColor: t.panel,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (state.warning != null && state.warning!.trim().isNotEmpty) ...[
              TerminalPanel(
                color: t.orange.withValues(alpha: t.isLight ? 0.1 : 0.14),
                borderColor: t.orange,
                borderWidth: 1.5,
                stripeColor: t.orange,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TerminalStatusChip(
                      label: 'WARN',
                      color: t.orange,
                      filled: true,
                      fontSize: 9,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        state.warning!,
                        style: t.mono(
                          size: 11,
                          weight: FontWeight.w600,
                          color: t.text,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            _buildHeroAmountBanner(invoice, t, l10n),
            const SizedBox(height: 12),
            _buildParticipantAndDetailsPanel(invoice, t, l10n),
            const SizedBox(height: 12),
            _buildLedgerAndStatusPanel(invoice, t, l10n),
            const SizedBox(height: 12),
            _buildPaymentActionsSection(invoice),
            const SizedBox(height: 12),
            _buildSecondaryActions(invoice, t, l10n),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroAmountBanner(
    InvoiceListModel invoice,
    TerminalThemeContext t,
    AppLocalizations l10n,
  ) {
    final statusStyle = _resolveStatusStyle(invoice.status, t, l10n);
    final dueFormatted = DateFormat(
      'dd MMM yyyy',
      l10n.localeName,
    ).format(invoice.dueDate).toUpperCase();
    final daysUntilDue = invoice.dueDate
        .difference(invoice.issueDate)
        .inDays
        .abs();

    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      borderWidth: 1.5,
      stripeColor: statusStyle.color,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  invoice.invoiceNumber.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 12,
                    weight: FontWeight.w800,
                    color: t.text,
                    letterSpacing: 0.9,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TerminalStatusChip(
                label: statusStyle.label,
                color: statusStyle.color,
                filled: true,
                fontSize: 10,
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              l10n.priceDisplay(
                l10n.currencySymbol,
                invoice.totalAmount.toStringAsFixed(2),
              ),
              style: t
                  .mono(
                    size: 32,
                    weight: FontWeight.w800,
                    color: t.lime,
                    letterSpacing: -0.5,
                  )
                  .copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                    height: 1.05,
                  ),
            ),
          ),
          const SizedBox(height: 12),
          Divider(color: t.line, height: 1, thickness: 1),
          const SizedBox(height: 8),
          Text(
            'DUE $dueFormatted // NET $daysUntilDue DAYS',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.mono(
              size: 10.5,
              weight: FontWeight.w600,
              color: t.muted,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildParticipantAndDetailsPanel(
    InvoiceListModel invoice,
    TerminalThemeContext t,
    AppLocalizations l10n,
  ) {
    final isEmployee = invoice.invoiceType.toLowerCase() == 'employee';
    final displayName = _safePersonName(
      invoice.clientName,
      isEmployee ? 'Employee' : 'Participant',
    );
    final issueFormatted = DateFormat(
      'dd MMM yyyy',
      l10n.localeName,
    ).format(invoice.issueDate).toUpperCase();
    final dueFormatted = DateFormat(
      'dd MMM yyyy',
      l10n.localeName,
    ).format(invoice.dueDate).toUpperCase();
    final createdFormatted = DateFormat.yMMMd(
      l10n.localeName,
    ).add_jm().format(invoice.createdAt);
    final updatedFormatted = DateFormat.yMMMd(
      l10n.localeName,
    ).add_jm().format(invoice.updatedAt);

    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      borderWidth: 1,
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
                    '01 // ${isEmployee ? 'EMPLOYEE' : 'PARTICIPANT'} & DETAILS',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.mono(
                      size: 11,
                      weight: FontWeight.w800,
                      color: t.lime,
                      letterSpacing: 0.9,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  invoice.invoiceType.toUpperCase(),
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w700,
                    color: t.muted,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          ),
          Divider(color: t.line, height: 1, thickness: 1),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TerminalMonogramTile(
                  name: displayName,
                  accent: t.lime,
                  size: 40,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (isEmployee ? 'EMPLOYEE' : 'PARTICIPANT'),
                        style: t.mono(
                          size: 9.5,
                          weight: FontWeight.w700,
                          color: t.muted,
                          letterSpacing: 0.9,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        displayName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: t.display(
                          size: 17,
                          weight: FontWeight.w800,
                          color: t.text,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'ISSUED $issueFormatted  •  DUE $dueFormatted',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: t.mono(
                          size: 10,
                          weight: FontWeight.w600,
                          color: t.muted,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (invoice.clientEmail.trim().isNotEmpty) ...[
            Divider(color: t.line, height: 1, thickness: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: _kvRow('BILLING EMAIL', invoice.clientEmail.trim(), t),
            ),
          ],
          Divider(color: t.line, height: 1, thickness: 1),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                _kvRow(
                  l10n.invoiceNumberLabel.toUpperCase(),
                  invoice.invoiceNumber,
                  t,
                ),
                const SizedBox(height: 8),
                _kvRow(
                  l10n.invoiceTypeLabel.toUpperCase(),
                  invoice.invoiceType.toUpperCase(),
                  t,
                ),
                const SizedBox(height: 8),
                _kvRow(
                  l10n.createdLabel.toUpperCase(),
                  createdFormatted,
                  t,
                ),
                const SizedBox(height: 8),
                _kvRow(
                  l10n.lastUpdatedLabel.toUpperCase(),
                  updatedFormatted,
                  t,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLedgerAndStatusPanel(
    InvoiceListModel invoice,
    TerminalThemeContext t,
    AppLocalizations l10n,
  ) {
    final wfStyle = _resolveStatusStyle(invoice.status, t, l10n);
    final payStyle = _resolveStatusStyle(invoice.paymentStatus, t, l10n);
    final delivStyle = _resolveStatusStyle(invoice.deliveryStatus, t, l10n);

    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      borderWidth: 1,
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
                    '02 // ${l10n.financialSummaryTitle.toUpperCase()}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.mono(
                      size: 11,
                      weight: FontWeight.w800,
                      color: t.lime,
                      letterSpacing: 0.9,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: t.card,
                    border: Border.all(color: t.line, width: 1),
                  ),
                  child: Text(
                    invoice.taxAmount > 0 ? 'GST APPLIED' : 'NDIS EXEMPT',
                    style: t.mono(
                      size: 9.5,
                      weight: FontWeight.w700,
                      color: t.text,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(color: t.line, height: 1, thickness: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: Column(
              children: [
                _ledgerRow(
                  l10n.subtotalLabel.toUpperCase(),
                  invoice.subtotalAmount,
                  t,
                  l10n,
                ),
                const SizedBox(height: 6),
                _ledgerRow(
                  l10n.taxAmountLabel.toUpperCase(),
                  invoice.taxAmount,
                  t,
                  l10n,
                ),
                const SizedBox(height: 10),
                Divider(color: t.line, height: 1, thickness: 1.5),
                const SizedBox(height: 10),
                _ledgerRow(
                  l10n.totalAmountLabel.toUpperCase(),
                  invoice.totalAmount,
                  t,
                  l10n,
                  isTotal: true,
                ),
              ],
            ),
          ),
          Divider(color: t.line, height: 1, thickness: 1),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.statusInformationTitle.toUpperCase(),
                  style: t.mono(
                    size: 9.5,
                    weight: FontWeight.w700,
                    color: t.muted,
                    letterSpacing: 0.9,
                  ),
                ),
                const SizedBox(height: 10),
                _statusRow(l10n.invoiceStatusLabel, wfStyle, t),
                const SizedBox(height: 8),
                _statusRow(l10n.paymentStatusLabel, payStyle, t),
                const SizedBox(height: 8),
                _statusRow(l10n.deliveryStatusLabel, delivStyle, t),
                if (invoice.shareableLink != null) ...[
                  const SizedBox(height: 8),
                  _kvRow(
                    l10n.shareableLinkLabel.toUpperCase(),
                    l10n.availableLabel.toUpperCase(),
                    t,
                    valueColor: t.lime,
                  ),
                ],
                if (invoice.pdfPath != null) ...[
                  const SizedBox(height: 8),
                  _kvRow(
                    l10n.pdfDocumentLabel.toUpperCase(),
                    l10n.availableLabel.toUpperCase(),
                    t,
                    valueColor: t.lime,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentActionsSection(InvoiceListModel invoice) {
    final invoiceModel = InvoiceModel.empty().copyWith(
      clientName: invoice.clientName,
      invoiceNumber: invoice.invoiceNumber,
      totalAmount: invoice.totalAmount,
      payment: invoice.payment,
      recurrence: invoice.recurrence,
    );

    return PaymentActionsWidget(
      invoice: invoiceModel,
      invoiceId: invoice.id,
      invoiceType: invoice.invoiceType,
    );
  }

  Widget _buildSecondaryActions(
    InvoiceListModel invoice,
    TerminalThemeContext t,
    AppLocalizations l10n,
  ) {
    return Row(
      children: [
        Expanded(
          child: TerminalActionButton(
            label: l10n.share,
            icon: Icons.share_outlined,
            outlined: true,
            borderColor: t.line,
            foreground: t.text,
            onPressed: () => _shareInvoice(invoice),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: TerminalActionButton(
            label: l10n.delete,
            icon: Icons.delete_outline,
            outlined: true,
            borderColor: t.error,
            foreground: t.error,
            onPressed: () => _deleteInvoice(invoice),
          ),
        ),
      ],
    );
  }

  Widget _kvRow(
    String label,
    String value,
    TerminalThemeContext t, {
    Color? valueColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 124,
          child: Text(
            label,
            style: t.mono(
              size: 10,
              weight: FontWeight.w700,
              color: t.muted,
              letterSpacing: 0.6,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: t
                .mono(
                  size: 11,
                  weight: FontWeight.w700,
                  color: valueColor ?? t.text,
                )
                .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ),
      ],
    );
  }

  Widget _ledgerRow(
    String label,
    double amount,
    TerminalThemeContext t,
    AppLocalizations l10n, {
    bool isTotal = false,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: t.mono(
              size: isTotal ? 12 : 11,
              weight: isTotal ? FontWeight.w800 : FontWeight.w600,
              color: isTotal ? t.text : t.muted,
              letterSpacing: 0.7,
            ),
          ),
        ),
        Text(
          l10n.priceDisplay(l10n.currencySymbol, amount.toStringAsFixed(2)),
          style: t
              .mono(
                size: isTotal ? 16 : 12,
                weight: isTotal ? FontWeight.w800 : FontWeight.w700,
                color: isTotal ? t.lime : t.text,
              )
              .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
        ),
      ],
    );
  }

  Widget _statusRow(
    String label,
    ({String label, Color color}) style,
    TerminalThemeContext t,
  ) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label.toUpperCase(),
            style: t.mono(
              size: 10,
              weight: FontWeight.w700,
              color: t.muted,
              letterSpacing: 0.6,
            ),
          ),
        ),
        TerminalStatusChip(
          label: style.label,
          color: style.color,
          showLed: true,
          fontSize: 9.5,
        ),
      ],
    );
  }

  ({String label, Color color}) _resolveStatusStyle(
    String status,
    TerminalThemeContext t,
    AppLocalizations l10n,
  ) {
    switch (status.toLowerCase()) {
      case 'paid':
        return (label: l10n.paid.toUpperCase(), color: t.lime);
      case 'sent':
        return (label: l10n.sent.toUpperCase(), color: t.cobalt);
      case 'overdue':
        return (label: l10n.overdue.toUpperCase(), color: t.error);
      case 'partial':
      case 'pending':
        return (label: l10n.pending.toUpperCase(), color: t.orange);
      default:
        return (label: status.toUpperCase(), color: t.muted);
    }
  }

  String _safePersonName(String? raw, String fallback) {
    final trimmed = (raw ?? '').trim();
    if (trimmed.isEmpty || trimmed.contains('@')) return fallback;
    return trimmed;
  }

  void _showSnack(String message, Color bg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: TerminalTheme.mono(
            size: 11.5,
            weight: FontWeight.w700,
            color: terminalInkOn(bg),
          ),
        ),
        backgroundColor: bg,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _shareInvoice(InvoiceListModel invoice) async {
    final shareMethod = await InvoiceShareService.showShareOptionsDialog(
      context,
    );

    if (!mounted) return;

    if (shareMethod == ShareMethod.email) {
      await sendInvoiceDocument(
        context,
        ref,
        invoice: invoice,
        organizationId: widget.organizationId,
        onSent: _reload,
      );
      return;
    }

    if (shareMethod != null) {
      final t = TerminalTheme.forContext(context);
      final invoiceService = ref.read(invoiceManagementServiceProvider);
      final shareService = InvoiceShareService(
        invoiceService,
        apiMethod: ref.read(app_providers.apiMethodProvider),
      );

      final l10n = AppLocalizations.of(context)!;
      _showSnack(l10n.sharingInvoiceMessage(invoice.invoiceNumber), t.lime);

      final result = await shareService.shareInvoice(
        invoice: invoice,
        organizationId: widget.organizationId,
        method: shareMethod,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      _showSnack(
        result['message'] ?? l10n.invoiceSharedSuccess,
        result['success'] == true ? t.lime : t.error,
      );
    }
  }

  void _deleteInvoice(InvoiceListModel invoice) async {
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return BauhausDialog(
          tone: BauhausDialogTone.danger,
          icon: Icons.delete_outline,
          title: Text(l10n.deleteInvoiceConfirmTitle),
          content: Text(
            l10n.deleteInvoiceConfirmMessage(invoice.invoiceNumber),
            style: t.mono(
              size: 12,
              weight: FontWeight.w500,
              color: t.text,
              height: 1.45,
            ),
          ),
          actions: [
            TerminalActionButton(
              label: l10n.cancel,
              outlined: true,
              expand: false,
              height: 40,
              borderColor: t.line,
              foreground: t.text,
              onPressed: () => Navigator.of(dialogContext).pop(false),
            ),
            TerminalActionButton(
              label: l10n.delete,
              expand: false,
              height: 40,
              background: t.error,
              foreground: terminalInkOn(t.error),
              onPressed: () => Navigator.of(dialogContext).pop(true),
            ),
          ],
        );
      },
    );

    if (!mounted) return;

    if (confirmed == true) {
      _showSnack(l10n.deletingInvoiceMessage, t.error);

      try {
        await ref
            .read(invoiceDetailViewModelProvider.notifier)
            .deleteInvoice(invoice.id, widget.organizationId);

        if (!mounted) return;
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        _showSnack(l10n.invoiceDeletedSuccess, t.lime);
        Navigator.of(context).pop();
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        _showSnack(l10n.invoiceDeleteError(e.toString()), t.error);
      }
    }
  }

  void _viewInvoice(InvoiceListModel invoice) async {
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    try {
      _showSnack(l10n.loadingInvoiceMessage(invoice.invoiceNumber), t.lime);

      final invoiceService = ref.read(invoiceManagementServiceProvider);
      final shareService = InvoiceShareService(
        invoiceService,
        apiMethod: ref.read(app_providers.apiMethodProvider),
      );

      final result = await shareService.generatePdfForViewing(
        invoice,
        widget.organizationId,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();

      if (result['success'] == true && result['pdfPath'] != null) {
        final wasRegenerated = result['regenerated'] == true;
        if (wasRegenerated) {
          _showSnack(
            l10n.pdfRegeneratedMessage(invoice.invoiceNumber),
            t.orange,
          );
        }

        debugPrint('🚀 InvoiceDetailView: Navigating to PDF Viewer');
        debugPrint(
          '🚀 InvoiceDetailView: Invoice has ${invoice.receiptUrls.length} receipt URLs',
        );
        debugPrint('🚀 InvoiceDetailView: URLs: ${invoice.receiptUrls}');

        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PdfViewPage(
              pdfPath: result['pdfPath'],
              receiptUrls: invoice.receiptUrls,
            ),
          ),
        );
      } else {
        _showSnack(result['message'] ?? l10n.pdfLoadError, t.error);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      _showSnack(l10n.pdfViewError(e.toString()), t.error);
    }
  }
}
