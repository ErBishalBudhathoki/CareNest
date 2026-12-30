import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/core/providers/connectivity_providers.dart';
import 'package:carenest/app/features/admin/providers/invoicing_email_setup_provider.dart';
import 'package:carenest/app/features/admin/utils/email_settings_navigation.dart';
import 'package:carenest/app/features/admin/utils/invoicing_email_gate.dart';
import 'package:carenest/app/features/documents/helpers/invoice_send_helper.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/invoice/models/invoice_list_model.dart';
import 'package:carenest/app/features/invoice/services/invoice_share_service.dart';
import 'package:carenest/app/features/invoice/viewmodels/invoice_list_viewmodel.dart';
import 'package:carenest/app/routes/app_pages.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/offline_banner.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';

class InvoiceListView extends ConsumerStatefulWidget {
  final String organizationId;
  final String userEmail;

  const InvoiceListView({
    super.key,
    required this.organizationId,
    required this.userEmail,
  });

  @override
  ConsumerState<InvoiceListView> createState() => _InvoiceListViewState();
}

class _InvoiceListViewState extends ConsumerState<InvoiceListView>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _statusFilter = 'all';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_handleTabSelection);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadInvoices();
    });
  }

  void _handleTabSelection() {
    if (_tabController.indexIsChanging) {
      _loadInvoices();
    }
  }

  void _loadInvoices() {
    final invoiceType = _tabController.index == 0 ? 'client' : 'employee';
    ref
        .read(invoiceListViewModelProvider.notifier)
        .loadInvoices(widget.organizationId, invoiceType: invoiceType);
  }

  Future<void> _refreshInvoices() async {
    final invoiceType = _tabController.index == 0 ? 'client' : 'employee';
    await ref
        .read(invoiceListViewModelProvider.notifier)
        .loadInvoices(widget.organizationId, invoiceType: invoiceType);
  }

  /// Gate invoice creation on invoicing email setup — the same rule
  /// the Command Desk enforces. Only a positive "no key" blocks; an
  /// unreachable check lets the workflow through.
  Future<void> _openInvoiceCreation() async {
    await ref
        .read(invoicingEmailSetupProvider.notifier)
        .check(widget.userEmail);
    if (!mounted) return;
    final state = ref.read(invoicingEmailSetupProvider);
    if (invoicingWorkflowsBlocked(state)) {
      await showInvoicingEmailSetupRequiredSheet(
        context,
        workflowName: 'Generate Invoices',
        email: widget.userEmail,
        onSetUpNow: () async {
          await openEmailSettingsFlow(context, email: widget.userEmail);
          if (!mounted) return;
          await ref
              .read(invoicingEmailSetupProvider.notifier)
              .check(widget.userEmail);
        },
      );
      return;
    }
    if (!mounted) return;
    // B48: Enhanced Invoice needs a pre-selected employee/client list; opened
    // directly it had nothing to generate. Start at the same selector the
    // Command Desk uses, which then opens it.
    Navigator.pushNamed(
      context,
      Routes.employeeSelection,
      arguments: {
        'email': widget.userEmail,
        'organizationId': widget.organizationId,
        'organizationName': '',
      },
    );
  }

  @override
  void dispose() {
    _tabController.removeListener(_handleTabSelection);
    _tabController.dispose();
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final invoiceListState = ref.watch(invoiceListViewModelProvider);
    final isOnline = ref.watch(isOnlineProvider).value ?? true;
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    final canPop = Navigator.of(context).canPop();

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: l10n.allInvoices,
        centerTitle: false,
        showBack: canPop,
        actions: [
          Tooltip(
            message: l10n.createInvoice,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Material(
                color: t.isLight ? t.panel : t.bg,
                child: InkWell(
                  onTap: _openInvoiceCreation,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: t.isLight ? t.line : t.bg,
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.add, size: 15, color: t.lime),
                        const SizedBox(width: 4),
                        Text(
                          'NEW',
                          style: t.mono(
                            size: 11,
                            weight: FontWeight.w800,
                            color: t.lime,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Tooltip(
            message: l10n.refreshAction,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: _loadInvoices,
                  child: Container(
                    width: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      border: Border.all(color: t.onPrimary, width: 1.5),
                    ),
                    child: Icon(Icons.refresh, size: 18, color: t.onPrimary),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: Column(
        children: [
          const BauhausOfflineBanner(),
          _buildTabStrip(t, l10n),
          _buildSearchField(t, l10n),
          _buildKpiStrip(invoiceListState, t, l10n),
          _buildStatusFilters(t, l10n),
          Expanded(
            child: _buildInvoiceList(invoiceListState, t, l10n, isOnline),
          ),
        ],
      ),
    );
  }

  Widget _buildTabStrip(TerminalThemeContext t, AppLocalizations l10n) {
    return Container(
      decoration: BoxDecoration(
        color: t.panel,
        border: Border(bottom: BorderSide(color: t.line, width: 1.5)),
      ),
      child: TabBar(
        controller: _tabController,
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: BoxDecoration(color: t.lime),
        dividerColor: Colors.transparent,
        labelColor: t.onPrimary,
        unselectedLabelColor: t.muted,
        labelStyle: t.mono(size: 11, weight: FontWeight.w800, letterSpacing: 0.8),
        unselectedLabelStyle: t.mono(
          size: 11,
          weight: FontWeight.w700,
          letterSpacing: 0.8,
        ),
        tabs: [
          Tab(height: 40, text: l10n.clientInvoicesTab.toUpperCase()),
          Tab(height: 40, text: l10n.employeeInvoicesTab.toUpperCase()),
        ],
      ),
    );
  }

  Widget _buildSearchField(TerminalThemeContext t, AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
      child: BauhausSearchBar(
        controller: _searchController,
        hintText: l10n.searchInvoices.toUpperCase(),
        onChanged: (value) {
          setState(() => _searchQuery = value);
        },
        onClear: () {
          setState(() {
            _searchQuery = '';
            _searchController.clear();
          });
        },
      ),
    );
  }

  Widget _buildKpiStrip(
    InvoiceListState invoiceListState,
    TerminalThemeContext t,
    AppLocalizations l10n,
  ) {
    final invoices = invoiceListState.invoices;
    double outstanding = 0;
    double paid = 0;
    int overdue = 0;

    for (final inv in invoices) {
      final st = _displayStatus(inv);
      if (st == 'paid') {
        paid += inv.totalAmount;
      } else if (st != 'refunded' && st != 'cancelled') {
        outstanding += inv.totalAmount;
        if (st == 'overdue') overdue++;
      }
    }

    final moneyFmt = NumberFormat('#,##0', l10n.localeName);

    Widget kpiTile(String label, String value, Color valueColor, Color bar) {
      return Expanded(
        child: Container(
          decoration: BoxDecoration(
            color: t.card,
            border: Border.all(color: t.line, width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(height: 3, width: double.infinity, color: bar),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 7, 10, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.mono(
                        size: 9,
                        weight: FontWeight.w700,
                        color: t.muted,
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
                            .mono(
                              size: 18,
                              weight: FontWeight.w800,
                              color: valueColor,
                            )
                            .copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                              height: 1.05,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
      child: Row(
        children: [
          kpiTile(
            'OUTSTANDING',
            '${l10n.currencySymbol}${moneyFmt.format(outstanding)}',
            outstanding > 0 ? t.orange : t.text,
            outstanding > 0 ? t.orange : t.line,
          ),
          const SizedBox(width: 8),
          kpiTile(
            'PAID',
            '${l10n.currencySymbol}${moneyFmt.format(paid)}',
            t.lime,
            t.lime,
          ),
          const SizedBox(width: 8),
          kpiTile(
            'OVERDUE',
            '$overdue',
            overdue > 0 ? t.error : t.muted,
            overdue > 0 ? t.error : t.line,
          ),
        ],
      ),
    );
  }

  Widget _buildStatusFilters(TerminalThemeContext t, AppLocalizations l10n) {
    final filters = [
      (l10n.statusAll, 'all'),
      (l10n.statusDraft, 'draft'),
      (l10n.statusSent, 'sent'),
      (l10n.statusPaid, 'paid'),
      (l10n.statusOverdue, 'overdue'),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      child: SizedBox(
        height: 34,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: filters.length,
          separatorBuilder: (_, _) => const SizedBox(width: 6),
          itemBuilder: (context, index) {
            final (label, value) = filters[index];
            final active = _statusFilter == value;
            return _StatusFilterChip(
              label: label.toUpperCase(),
              active: active,
              onTap: () => setState(() => _statusFilter = value),
            );
          },
        ),
      ),
    );
  }

  Widget _buildInvoiceList(
    InvoiceListState state,
    TerminalThemeContext t,
    AppLocalizations l10n,
    bool isOnline,
  ) {
    if (state.isLoading) {
      return Center(child: BauhausLoadingState(message: l10n.loadingInvoices));
    }

    if (state.error != null) {
      return BauhausErrorState(
        title: l10n.errorLoadingInvoices,
        message: state.error!,
        onRetry: _loadInvoices,
      );
    }

    final filteredInvoices = _getFilteredInvoices(state.invoices);

    if (filteredInvoices.isEmpty) {
      return BauhausEmptyState(
        title: l10n.noInvoicesFound,
        message: l10n.createFirstInvoice,
        icon: Icons.receipt_long,
      );
    }

    return RefreshIndicator(
      onRefresh: _refreshInvoices,
      color: t.lime,
      backgroundColor: t.panel,
      child: ListView.separated(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 2, 14, 20),
        itemCount: filteredInvoices.length,
        separatorBuilder: (context, index) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          return _buildInvoiceCard(filteredInvoices[index], t, l10n, isOnline);
        },
      ),
    );
  }

  Widget _buildInvoiceCard(
    InvoiceListModel invoice,
    TerminalThemeContext t,
    AppLocalizations l10n,
    bool isOnline,
  ) {
    final status = _displayStatus(invoice);
    final accent = _statusAccent(status, t);
    final statusLabel = _statusLabel(status, l10n);
    final isEmployee = invoice.invoiceType.toLowerCase() == 'employee';
    final displayName = _safePersonName(
      invoice.clientName,
      isEmployee ? 'Employee' : 'Participant',
    );
    final dueFormatted = DateFormat.yMMMd(
      l10n.localeName,
    ).format(invoice.dueDate).toUpperCase();

    return Material(
      color: t.card,
      child: InkWell(
        onTap: () => _viewInvoiceDetails(invoice),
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 11, 12, 10),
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
                                      size: 11,
                                      weight: FontWeight.w700,
                                      color: t.muted,
                                      letterSpacing: 0.7,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                TerminalStatusChip(
                                  label: statusLabel,
                                  color: accent,
                                  showLed: true,
                                  fontSize: 9.5,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 3,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Expanded(
                                  child: Text(
                                    displayName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: t.display(
                                      size: 16,
                                      weight: FontWeight.w800,
                                      color: t.text,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  l10n.priceDisplay(
                                    l10n.currencySymbol,
                                    invoice.totalAmount.toStringAsFixed(2),
                                  ),
                                  style: t
                                      .mono(
                                        size: 16,
                                        weight: FontWeight.w800,
                                        color: t.text,
                                      )
                                      .copyWith(
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Divider(color: t.line, height: 1, thickness: 1),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 7, 8, 7),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                // dueLabel already ends with "Due: " (B57).
                                '${l10n.dueLabel}$dueFormatted',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.mono(
                                  size: 10,
                                  weight: FontWeight.w600,
                                  color: t.muted,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ),
                            if (status.toLowerCase() != 'paid') ...[
                              _RowIconButton(
                                icon: Icons.check_circle_outline,
                                color: t.lime,
                                tooltip: l10n.markAsPaidTitle,
                                onTap: isOnline
                                    ? () => _markAsPaid(invoice, l10n)
                                    : null,
                              ),
                              const SizedBox(width: 5),
                            ],
                            _RowIconButton(
                              icon: Icons.send,
                              tooltip: 'Send invoice',
                              onTap: isOnline
                                  ? () => sendInvoiceDocument(
                                      context,
                                      ref,
                                      invoice: invoice,
                                      organizationId: widget.organizationId,
                                      adminEmail: widget.userEmail,
                                    )
                                  : null,
                            ),
                            const SizedBox(width: 5),
                            _RowIconButton(
                              icon: Icons.share,
                              tooltip: l10n.share,
                              onTap: isOnline
                                  ? () => _shareInvoice(invoice)
                                  : null,
                            ),
                            const SizedBox(width: 5),
                            _RowIconButton(
                              icon: Icons.delete_outline,
                              color: t.error,
                              tooltip: l10n.delete,
                              onTap: () => _deleteInvoice(invoice, l10n),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.chevron_right,
                              size: 16,
                              color: t.muted,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Color _statusAccent(String status, TerminalThemeContext t) {
    switch (status.toLowerCase()) {
      case 'paid':
        return t.lime;
      case 'sent':
      case 'partial':
        return t.orange;
      case 'overdue':
        return t.error;
      case 'refunded':
      case 'cancelled':
        return t.muted;
      case 'draft':
      default:
        return t.cobalt;
    }
  }

  String _statusLabel(String status, AppLocalizations l10n) {
    switch (status.toLowerCase()) {
      case 'paid':
        return l10n.statusPaid.toUpperCase();
      case 'partial':
        return l10n.statusPartial.toUpperCase();
      case 'sent':
        return l10n.statusSent.toUpperCase();
      case 'overdue':
        return l10n.statusOverdue.toUpperCase();
      case 'refunded':
        return 'REFUNDED';
      case 'cancelled':
        return 'CANCELLED';
      case 'draft':
      default:
        return l10n.statusDraft.toUpperCase();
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
      ),
    );
  }

  void _showOfflineBlocked(AppLocalizations l10n) {
    final t = TerminalTheme.forContext(context);
    _showSnack(l10n.offlineActionBlocked, t.orange);
  }

  void _markAsPaid(InvoiceListModel invoice, AppLocalizations l10n) {
    final t = TerminalTheme.forContext(context);
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return BauhausDialog(
          tone: BauhausDialogTone.primary,
          icon: Icons.check_circle_outline,
          title: Text(l10n.markAsPaidTitle),
          content: Text(
            l10n.markAsPaidConfirm(invoice.invoiceNumber),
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
              onPressed: () => Navigator.of(dialogContext).pop(),
            ),
            TerminalActionButton(
              label: l10n.markAsPaid,
              expand: false,
              height: 40,
              background: t.lime,
              foreground: terminalInkOn(t.lime),
              onPressed: () async {
                Navigator.of(dialogContext).pop();
                if ((ref.read(isOnlineProvider).value ?? true) == false) {
                  if (!mounted) return;
                  _showOfflineBlocked(l10n);
                  return;
                }
                final success = await ref
                    .read(invoiceListViewModelProvider.notifier)
                    .markAsPaid(
                      invoice.id,
                      widget.organizationId,
                      invoice.totalAmount,
                      updatedBy: widget.userEmail,
                    );
                if (!mounted) return;
                _showSnack(
                  success
                      ? l10n.markAsPaidSuccess(invoice.invoiceNumber)
                      : l10n.markAsPaidError(invoice.invoiceNumber),
                  success ? t.lime : t.error,
                );
              },
            ),
          ],
        );
      },
    );
  }

  /// Resolves the status shown in the list, preferring the payment status so
  /// a paid (or partially paid) invoice is not mislabelled by the workflow
  /// status (workflow can lag behind the Stripe webhook).
  String _displayStatus(InvoiceListModel invoice) {
    final payment = invoice.paymentStatus.toLowerCase().trim();
    final workflow = invoice.status.toLowerCase().trim();

    if (payment == 'paid' || workflow == 'paid') return 'paid';
    if (payment == 'partial') return 'partial';
    if (payment == 'refunded') return 'refunded';
    if (payment == 'cancelled') return 'cancelled';
    if (payment == 'overdue') return 'overdue';

    final isPastDue = invoice.dueDate.isBefore(DateTime.now());
    if (isPastDue) return 'overdue';

    if (workflow == 'sent') return 'sent';
    return 'draft';
  }

  List<InvoiceListModel> _getFilteredInvoices(List<InvoiceListModel> invoices) {
    final query = _searchQuery.toLowerCase();
    return invoices.where((invoice) {
      final matchesSearch =
          query.isEmpty ||
          invoice.invoiceNumber.toLowerCase().contains(query) ||
          invoice.clientName.toLowerCase().contains(query);

      final matchesStatus =
          _statusFilter == 'all' ||
          _displayStatus(invoice).toLowerCase() == _statusFilter.toLowerCase();

      return matchesSearch && matchesStatus;
    }).toList();
  }

  void _viewInvoiceDetails(InvoiceListModel invoice) {
    Navigator.pushNamed(
      context,
      Routes.invoiceDetails,
      arguments: {
        'invoiceId': invoice.id,
        'organizationId': widget.organizationId,
        'invoiceData': invoice.toJson(),
      },
    );
  }

  Future<void> _shareInvoice(InvoiceListModel invoice) async {
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    if ((ref.read(isOnlineProvider).value ?? true) == false) {
      _showOfflineBlocked(l10n);
      return;
    }
    final shareService = InvoiceShareService(
      ref.read(invoiceManagementServiceProvider),
      apiMethod: ref.read(app_providers.apiMethodProvider),
    );
    final result = await shareService.shareInvoice(
      invoice: invoice,
      organizationId: widget.organizationId,
      method: ShareMethod.link,
    );
    if (!mounted) return;
    _showSnack(
      result['message']?.toString() ??
          (result['success'] == true
              ? 'Invoice link ready to share'
              : 'Failed to share invoice'),
      result['success'] == true ? t.lime : t.error,
    );
  }

  void _deleteInvoice(InvoiceListModel invoice, AppLocalizations l10n) {
    final t = TerminalTheme.forContext(context);
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return BauhausDialog(
          tone: BauhausDialogTone.danger,
          icon: Icons.delete_outline,
          title: Text(l10n.deleteInvoice),
          content: Text(
            l10n.deleteInvoiceConfirm(invoice.invoiceNumber),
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
              onPressed: () => Navigator.of(dialogContext).pop(),
            ),
            TerminalActionButton(
              label: l10n.delete,
              expand: false,
              height: 40,
              background: t.error,
              foreground: terminalInkOn(t.error),
              onPressed: () {
                Navigator.of(dialogContext).pop();
                ref
                    .read(invoiceListViewModelProvider.notifier)
                    .deleteInvoice(invoice.id, widget.organizationId);
              },
            ),
          ],
        );
      },
    );
  }
}

class _StatusFilterChip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _StatusFilterChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return Material(
      color: active ? t.lime : t.card,
      child: InkWell(
        onTap: onTap,
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border.all(
              color: active ? t.lime : t.line,
              width: 1.5,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            label,
            style: t.mono(
              size: 10.5,
              weight: FontWeight.w800,
              color: active ? t.onPrimary : t.muted,
              letterSpacing: 0.7,
            ),
          ),
        ),
      ),
    );
  }
}

class _RowIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final String tooltip;
  final Color? color;

  const _RowIconButton({
    required this.icon,
    required this.onTap,
    required this.tooltip,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final enabled = onTap != null;
    final fg = enabled ? (color ?? t.text) : t.muted.withValues(alpha: 0.5);
    return Tooltip(
      message: tooltip,
      child: Material(
        color: t.panel,
        child: InkWell(
          onTap: onTap,
          child: Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border.all(color: t.line, width: 1),
            ),
            child: Icon(icon, size: 15, color: fg),
          ),
        ),
      ),
    );
  }
}
