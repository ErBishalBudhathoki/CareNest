import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/offline_banner.dart';
import 'package:carenest/app/core/providers/connectivity_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/app/features/invoice/models/invoice_list_model.dart';
import 'package:carenest/app/features/invoice/viewmodels/invoice_list_viewmodel.dart';
import 'package:carenest/app/features/invoice/services/invoice_share_service.dart';
import 'package:carenest/app/features/documents/helpers/invoice_send_helper.dart';
import 'package:carenest/app/core/providers/app_providers.dart' as app_providers;
import 'package:carenest/app/features/admin/providers/invoicing_email_setup_provider.dart';
import 'package:carenest/app/features/admin/utils/email_settings_navigation.dart';
import 'package:carenest/app/features/admin/utils/invoicing_email_gate.dart';
import 'package:carenest/app/routes/app_pages.dart';
import 'package:intl/intl.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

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

  /// Gate the invoice-creation FAB on invoicing email setup — the same rule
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

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(
          l10n.allInvoices,
          style: TerminalTheme.textTheme(context).titleLarge?.copyWith(
            color: Theme.of(context).colorScheme.onPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        centerTitle: true,
        backgroundColor: TerminalTheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        surfaceTintColor: Colors.transparent, // Disable surface tint
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        elevation: 0,
        shape: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.onSurface,
            width: 2,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Column(
            children: [
              TabBar(
                controller: _tabController,
                labelColor: Theme.of(context).colorScheme.onPrimary,
                unselectedLabelColor: Theme.of(
                  context,
                ).colorScheme.onPrimary.withValues(alpha: 0.65),
                indicatorColor: Theme.of(context).colorScheme.onPrimary,
                indicatorWeight: 4,
                labelStyle: TerminalTheme.textTheme(
                  context,
                ).labelLarge?.copyWith(fontWeight: FontWeight.w800),
                unselectedLabelStyle: TerminalTheme.textTheme(
                  context,
                ).labelLarge?.copyWith(fontWeight: FontWeight.w600),
                tabs: [
                  Tab(text: l10n.clientInvoicesTab),
                  Tab(text: l10n.employeeInvoicesTab),
                ],
              ),
            ],
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(
              Icons.refresh,
              color: Theme.of(context).colorScheme.onPrimary,
            ),
            tooltip: l10n.refreshAction,
            onPressed: _loadInvoices,
          ),
        ],
      ),
      body: Column(
        children: [
          const BauhausOfflineBanner(),
          _buildSearchAndFilter(l10n),
          Expanded(child: _buildInvoiceList(invoiceListState, l10n, isOnline)),
        ],
      ),
      floatingActionButton: Tooltip(
        message: l10n.createInvoice,
        child: Container(
          height: 56,
          width: 56,
          decoration: BoxDecoration(
            color: TerminalTheme.primary,
            borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
            border: Border.all(
              color: Theme.of(context).colorScheme.onSurface,
              width: 2,
            ),
            boxShadow: const [BauhausDesign.shadowHard],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _openInvoiceCreation,
              borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
              child: Icon(
                Icons.add,
                color: Theme.of(context).colorScheme.onPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchAndFilter(AppLocalizations l10n) {
    return Container(
      padding: const EdgeInsets.all(BauhausDesign.space4),
      color: Theme.of(context).colorScheme.surface,
      child: Column(
        children: [
          BauhausSearchBar(
            controller: _searchController,
            hintText: l10n.searchInvoices,
            onChanged: (value) {
              setState(() {
                _searchQuery = value;
              });
              _filterInvoices();
            },
            onClear: () {
              setState(() {
                _searchQuery = '';
                _searchController.clear();
              });
              _filterInvoices();
            },
          ),
          const SizedBox(height: BauhausDesign.space3),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final (label, value) in [
                  (l10n.statusAll, 'all'),
                  (l10n.statusDraft, 'draft'),
                  (l10n.statusSent, 'sent'),
                  (l10n.statusPaid, 'paid'),
                  (l10n.statusOverdue, 'overdue'),
                ]) ...[
                  _StatusFilterChip(
                    label: label.toUpperCase(),
                    active: _statusFilter == value,
                    onTap: () {
                      setState(() => _statusFilter = value);
                      _filterInvoices();
                    },
                  ),
                  const SizedBox(width: 6),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInvoiceList(
    InvoiceListState state,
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
        onRetry: () {
          ref
              .read(invoiceListViewModelProvider.notifier)
              .loadInvoices(widget.organizationId);
        },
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
      color: TerminalTheme.primary,
      child: ListView.separated(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(BauhausDesign.space4),
        itemCount: filteredInvoices.length,
        separatorBuilder: (context, index) =>
            const SizedBox(height: BauhausDesign.space3),
        itemBuilder: (context, index) {
          final invoice = filteredInvoices[index];
          return _buildInvoiceCard(invoice, l10n, isOnline);
        },
      ),
    );
  }

  Widget _buildInvoiceCard(
    InvoiceListModel invoice,
    AppLocalizations l10n,
    bool isOnline,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final status = _displayStatus(invoice);
    return Material(
      color: scheme.surface,
      child: InkWell(
        onTap: () => _viewInvoiceDetails(invoice),
        child: Container(
          decoration: BoxDecoration(border: Border.all(color: scheme.outline)),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 6, color: _statusStripe(status)),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                invoice.invoiceNumber,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TerminalTheme.mono(
                                  size: 12,
                                  weight: FontWeight.w700,
                                  color: scheme.primary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            _buildStatusChip(status, l10n),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          invoice.clientName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TerminalTheme.display(
                            size: 14,
                            weight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          // dueLabel already ends with "Due: " (B57).
                          '${l10n.dueLabel}${DateFormat.yMMMd(l10n.localeName).format(invoice.dueDate)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TerminalTheme.mono(
                            size: 11,
                            weight: FontWeight.w500,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                l10n.priceDisplay(
                                  l10n.currencySymbol,
                                  invoice.totalAmount.toStringAsFixed(2),
                                ),
                                style: TerminalTheme.mono(
                                  size: 14,
                                  weight: FontWeight.w700,
                                  color: scheme.onSurface,
                                ),
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (status.toLowerCase() != 'paid') ...[
                                  _RowIconButton(
                                    icon: Icons.check_circle_outline,
                                    color: scheme.primary,
                                    tooltip: l10n.markAsPaidTitle,
                                    onTap: isOnline
                                        ? () => _markAsPaid(invoice, l10n)
                                        : null,
                                  ),
                                  const SizedBox(width: 6),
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
                                const SizedBox(width: 6),
                                _RowIconButton(
                                  icon: Icons.share,
                                  tooltip: l10n.share,
                                  onTap: isOnline
                                      ? () => _shareInvoice(invoice)
                                      : null,
                                ),
                                const SizedBox(width: 6),
                                _RowIconButton(
                                  icon: Icons.delete_outline,
                                  color: scheme.error,
                                  tooltip: l10n.delete,
                                  onTap: () => _deleteInvoice(invoice, l10n),
                                ),
                              ],
                            ),
                          ],
                        ),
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

  Color _statusStripe(String status) {
    final scheme = Theme.of(context).colorScheme;
    switch (status.toLowerCase()) {
      case 'paid':
        return scheme.primary;
      case 'sent':
        return scheme.secondary;
      case 'overdue':
      case 'partial':
        return scheme.tertiary;
      case 'refunded':
      case 'cancelled':
        return scheme.onSurfaceVariant;
      case 'draft':
      default:
        return scheme.outline;
    }
  }

  void _showOfflineBlocked(AppLocalizations l10n) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          l10n.offlineActionBlocked,
          style: TerminalTheme.textTheme(
            context,
          ).bodyMedium?.copyWith(color: Theme.of(context).colorScheme.surface),
        ),
        backgroundColor: TerminalTheme.warning,
      ),
    );
  }

  void _markAsPaid(InvoiceListModel invoice, AppLocalizations l10n) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Theme.of(context).colorScheme.surface,
          title: Text(
            l10n.markAsPaidTitle,
            style: TerminalTheme.textTheme(context).titleLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          content: Text(
            l10n.markAsPaidConfirm(invoice.invoiceNumber),
            style: TerminalTheme.textTheme(context).bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                l10n.cancel,
                style: TerminalTheme.textTheme(context).labelLarge?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            TextButton(
              onPressed: () async {
                Navigator.of(context).pop();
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
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      success
                          ? l10n.markAsPaidSuccess(invoice.invoiceNumber)
                          : l10n.markAsPaidError(invoice.invoiceNumber),
                      style: TerminalTheme.textTheme(context).bodyMedium
                          ?.copyWith(
                            color: Theme.of(context).colorScheme.surface,
                          ),
                    ),
                    backgroundColor: success
                        ? TerminalTheme.success
                        : TerminalTheme.error,
                  ),
                );
              },
              child: Text(
                l10n.markAsPaid,
                style: TerminalTheme.textTheme(context).labelLarge?.copyWith(
                  color: TerminalTheme.success,
                  fontWeight: FontWeight.bold,
                ),
              ),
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

  Widget _buildStatusChip(String status, AppLocalizations l10n) {
    final scheme = Theme.of(context).colorScheme;
    String label;
    Color fg;
    Color bg;

    switch (status.toLowerCase()) {
      case 'paid':
        label = l10n.statusPaid.toUpperCase();
        fg = scheme.onPrimary;
        bg = scheme.primary;
        break;
      case 'partial':
        label = l10n.statusPartial.toUpperCase();
        fg = scheme.onTertiary;
        bg = scheme.tertiary;
        break;
      case 'sent':
        label = l10n.statusSent.toUpperCase();
        fg = scheme.onSecondary;
        bg = scheme.secondary;
        break;
      case 'overdue':
        label = l10n.statusOverdue.toUpperCase();
        fg = scheme.onError;
        bg = scheme.error;
        break;
      case 'refunded':
      case 'cancelled':
      case 'draft':
      default:
        label = l10n.statusDraft.toUpperCase();
        fg = scheme.onSurfaceVariant;
        bg = scheme.surfaceContainerHighest;
        break;
    }

    return Container(
      color: bg,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      child: Text(
        label,
        style: TerminalTheme.mono(size: 10, weight: FontWeight.w700, color: fg),
      ),
    );
  }

  List<InvoiceListModel> _getFilteredInvoices(List<InvoiceListModel> invoices) {
    return invoices.where((invoice) {
      final matchesSearch =
          _searchQuery.isEmpty ||
          invoice.invoiceNumber.toLowerCase().contains(
            _searchQuery.toLowerCase(),
          ) ||
          invoice.clientName.toLowerCase().contains(_searchQuery.toLowerCase());

      final matchesStatus =
          _statusFilter == 'all' ||
          _displayStatus(invoice).toLowerCase() == _statusFilter.toLowerCase();

      return matchesSearch && matchesStatus;
    }).toList();
  }

  void _filterInvoices() {
    setState(() {});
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
    if ((ref.read(isOnlineProvider).value ?? true) == false) {
      _showOfflineBlocked(l10n);
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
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
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          result['message']?.toString() ??
              (result['success'] == true
                  ? 'Invoice link ready to share'
                  : 'Failed to share invoice'),
        ),
        backgroundColor: result['success'] == true
            ? TerminalTheme.success
            : TerminalTheme.error,
      ),
    );
  }

  void _deleteInvoice(InvoiceListModel invoice, AppLocalizations l10n) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Theme.of(context).colorScheme.surface,
          title: Text(
            l10n.deleteInvoice,
            style: TerminalTheme.textTheme(context).titleLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          content: Text(
            l10n.deleteInvoiceConfirm(invoice.invoiceNumber),
            style: TerminalTheme.textTheme(context).bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                l10n.cancel,
                style: TerminalTheme.textTheme(context).labelLarge?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                ref
                    .read(invoiceListViewModelProvider.notifier)
                    .deleteInvoice(invoice.id, widget.organizationId);
              },
              child: Text(
                l10n.delete,
                style: TerminalTheme.textTheme(context).labelLarge?.copyWith(
                  color: TerminalTheme.error,
                  fontWeight: FontWeight.bold,
                ),
              ),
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
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: active ? scheme.primary : scheme.surface,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(color: active ? scheme.primary : scheme.outline),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          child: Text(
            label,
            style: TerminalTheme.mono(
              size: 11,
              weight: FontWeight.w700,
              color: active ? scheme.onPrimary : scheme.onSurface,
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
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: scheme.surfaceContainerHighest,
        child: InkWell(
          onTap: onTap,
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(border: Border.all(color: scheme.outline)),
            child: Icon(
              icon,
              size: 16,
              color: color ?? scheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}
