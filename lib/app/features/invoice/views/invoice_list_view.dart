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
          const SizedBox(height: BauhausDesign.space4),
          Row(
            children: [
              Text(
                l10n.statusLabel,
                style: TerminalTheme.textTheme(context).labelMedium
                    ?.copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(width: BauhausDesign.space2),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: BauhausDesign.space3,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(BauhausDesign.radiusSm),
                    border: Border.all(
                      color: Theme.of(context).colorScheme.onSurface,
                      width: 2,
                    ),
                    boxShadow: const [BauhausDesign.shadowHardSm],
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _statusFilter,
                      isExpanded: true,
                      dropdownColor: Theme.of(context).colorScheme.surface,
                      icon: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                      items: [
                        DropdownMenuItem(
                          value: 'all',
                          child: Text(l10n.statusAll),
                        ),
                        DropdownMenuItem(
                          value: 'draft',
                          child: Text(l10n.statusDraft),
                        ),
                        DropdownMenuItem(
                          value: 'sent',
                          child: Text(l10n.statusSent),
                        ),
                        DropdownMenuItem(
                          value: 'paid',
                          child: Text(l10n.statusPaid),
                        ),
                        DropdownMenuItem(
                          value: 'overdue',
                          child: Text(l10n.statusOverdue),
                        ),
                      ],
                      style: TerminalTheme.textTheme(context).bodyMedium
                          ?.copyWith(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                      onChanged: (value) {
                        setState(() {
                          _statusFilter = value ?? 'all';
                        });
                        _filterInvoices();
                      },
                    ),
                  ),
                ),
              ),
            ],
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
    return BauhausCard(
      onTap: () => _viewInvoiceDetails(invoice),
      padding: const EdgeInsets.all(BauhausDesign.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  invoice.invoiceNumber,
                  style: TerminalTheme.textTheme(context).titleMedium
                      ?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: BauhausDesign.space3),
              _buildStatusChip(_displayStatus(invoice), l10n),
            ],
          ),
          const SizedBox(height: BauhausDesign.space2),
          Text(
            invoice.clientName,
            style: TerminalTheme.textTheme(context).bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: BauhausDesign.space1),
          Text(
            // dueLabel already ends with "Due: " (B57).
            '${l10n.dueLabel}${DateFormat.yMMMd(l10n.localeName).format(invoice.dueDate)}',
            style: TerminalTheme.textTheme(context).labelSmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: BauhausDesign.space3),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                l10n.priceDisplay(
                  l10n.currencySymbol,
                  invoice.totalAmount.toStringAsFixed(2),
                ),
                style: TerminalTheme.textTheme(context).titleMedium
                    ?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: TerminalTheme.primary,
                    ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_displayStatus(invoice).toLowerCase() != 'paid') ...[
                    BauhausActionButton(
                      onPressed: isOnline
                          ? () => _markAsPaid(invoice, l10n)
                          : null,
                      icon: Icons.check_circle,
                      tooltip: l10n.markAsPaidTitle,
                      variant: BauhausActionVariant.ghost,
                      textColor: TerminalTheme.success,
                      isSmall: true,
                    ),
                    const SizedBox(width: BauhausDesign.space2),
                  ],
                  BauhausActionButton(
                    onPressed: isOnline
                        ? () => sendInvoiceDocument(
                            context,
                            ref,
                            invoice: invoice,
                            organizationId: widget.organizationId,
                            adminEmail: widget.userEmail,
                          )
                        : null,
                    icon: Icons.send_rounded,
                    tooltip: 'Send invoice',
                    variant: BauhausActionVariant.ghost,
                    isSmall: true,
                  ),
                  const SizedBox(width: BauhausDesign.space2),
                  BauhausActionButton(
                    onPressed: isOnline ? () => _shareInvoice(invoice) : null,
                    icon: Icons.share,
                    tooltip: l10n.share,
                    variant: BauhausActionVariant.ghost,
                    isSmall: true,
                  ),
                  const SizedBox(width: BauhausDesign.space2),
                  BauhausActionButton(
                    onPressed: () => _deleteInvoice(invoice, l10n),
                    icon: Icons.delete_outline,
                    tooltip: l10n.delete,
                    variant: BauhausActionVariant.ghost,
                    textColor: TerminalTheme.error,
                    isSmall: true,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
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
    BauhausChipVariant variant;
    IconData icon;
    String label;

    switch (status.toLowerCase()) {
      case 'paid':
        variant = BauhausChipVariant.success;
        icon = Icons.check_circle_outline;
        label = l10n.statusPaid;
        break;
      case 'partial':
        variant = BauhausChipVariant.warning;
        icon = Icons.timelapse;
        label = l10n.statusPartial;
        break;
      case 'refunded':
      case 'cancelled':
        variant = BauhausChipVariant.neutral;
        icon = Icons.undo;
        label = l10n.statusDraft;
        break;
      case 'sent':
        variant = BauhausChipVariant.secondary;
        icon = Icons.send_outlined;
        label = l10n.statusSent;
        break;
      case 'overdue':
        variant = BauhausChipVariant.error;
        icon = Icons.warning_amber_rounded;
        label = l10n.statusOverdue;
        break;
      case 'draft':
      default:
        variant = BauhausChipVariant.neutral;
        icon = Icons.edit_note;
        label = l10n.statusDraft;
        break;
    }

    return BauhausChip(
      label: label,
      icon: icon,
      variant: variant,
      isSmall: true,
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
