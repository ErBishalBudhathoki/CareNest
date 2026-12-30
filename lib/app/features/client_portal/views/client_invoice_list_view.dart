import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import '../viewmodels/client_invoice_viewmodel.dart';
import '../models/client_portal_models.dart';
import 'client_invoice_detail_view.dart';
import 'package:intl/intl.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

class ClientInvoiceListView extends ConsumerStatefulWidget {
  final bool isFamilyViewer;

  const ClientInvoiceListView({super.key, this.isFamilyViewer = false});

  @override
  ConsumerState<ClientInvoiceListView> createState() =>
      _ClientInvoiceListViewState();
}

class _ClientInvoiceListViewState extends ConsumerState<ClientInvoiceListView> {
  String _selectedFilter = 'all';
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  final List<Map<String, dynamic>> _statusFilters = [
    {'value': 'all', 'label': 'All', 'icon': Icons.list},
    {'value': 'pending', 'label': 'Pending', 'icon': Icons.pending_outlined},
    {
      'value': 'approved',
      'label': 'Approved',
      'icon': Icons.check_circle_outline,
    },
    {'value': 'paid', 'label': 'Paid', 'icon': Icons.paid_outlined},
    {
      'value': 'overdue',
      'label': 'Overdue',
      'icon': Icons.warning_amber_outlined,
    },
    {
      'value': 'disputed',
      'label': 'Disputed',
      'icon': Icons.report_problem_outlined,
    },
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<ClientInvoice> _filterInvoices(List<ClientInvoice> invoices) {
    var filtered = invoices;

    if (_selectedFilter != 'all') {
      filtered = filtered.where((invoice) {
        return invoice.displayStatus == _selectedFilter;
      }).toList();
    }

    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((invoice) {
        final number = invoice.invoiceNumber.toLowerCase();
        final amount =
            invoice.financialSummary['totalAmount']?.toString() ?? '';
        return number.contains(_searchQuery.toLowerCase()) ||
            amount.contains(_searchQuery);
      }).toList();
    }

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final invoicesState = ref.watch(clientInvoicesProvider);

    return Column(
      children: [
        _buildFilterBar(context),
        Expanded(
          child: invoicesState.when(
            data: (invoices) {
              final filteredInvoices = _filterInvoices(invoices);

              if (filteredInvoices.isEmpty) {
                return _buildEmptyState(context, invoices.isEmpty);
              }

              return _buildInvoiceList(context, filteredInvoices);
            },
            loading: () => const Center(child: BauhausLoadingState()),
            error: (e, _) => Center(
              child: BauhausErrorState(
                title: 'Error Loading Invoices',
                message: e.toString(),
                onRetry: () => ref.invalidate(clientInvoicesProvider),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFilterBar(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.outline,
            width: 1,
          ),
        ),
      ),
      padding: const EdgeInsets.all(BauhausDesign.space4),
      child: Column(
        children: [
          BauhausSearchBar(
            controller: _searchController,
            hintText: 'Search invoices...',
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
          const SizedBox(height: BauhausDesign.space3),
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _statusFilters.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(width: BauhausDesign.space2),
              itemBuilder: (context, index) {
                final filter = _statusFilters[index];
                final isSelected = _selectedFilter == filter['value'];

                return GestureDetector(
                  onTap: () {
                    setState(() => _selectedFilter = filter['value'] as String);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: BauhausDesign.space3,
                      vertical: BauhausDesign.space2,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? TerminalTheme.primaryFor(context)
                          : Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(
                        BauhausDesign.radiusSm,
                      ),
                      border: Border.all(
                        color: isSelected
                            ? TerminalTheme.primaryFor(context)
                            : Theme.of(context).colorScheme.outline,
                        width: 1.5,
                      ),
                      boxShadow: const [],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          filter['icon'] as IconData,
                          size: 16,
                          color: isSelected
                              ? Theme.of(context).colorScheme.onPrimary
                              : Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: BauhausDesign.space1),
                        Text(
                          filter['label'] as String,
                          style: TerminalTheme.display(
                            size: 12,
                            weight: isSelected
                                ? FontWeight.bold
                                : FontWeight.w500,
                            color: isSelected
                                ? Theme.of(context).colorScheme.onPrimary
                                : Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, bool isNoData) {
    return BauhausEmptyState(
      title: isNoData ? 'No Invoices Yet' : 'No Matching Invoices',
      message: isNoData
          ? 'Your invoices will appear here once generated.'
          : 'Try adjusting your search or filter criteria.',
      icon: Icons.receipt_long_outlined,
    );
  }

  Widget _buildInvoiceList(BuildContext context, List<ClientInvoice> invoices) {
    return RefreshIndicator(
      color: TerminalTheme.primaryFor(context),
      backgroundColor: Theme.of(context).colorScheme.surface,
      onRefresh: () async => ref.invalidate(clientInvoicesProvider),
      child: ListView.separated(
        padding: const EdgeInsets.all(BauhausDesign.space4),
        itemCount: invoices.length,
        separatorBuilder: (_, _) =>
            const SizedBox(height: BauhausDesign.space3),
        itemBuilder: (context, index) {
          final invoice = invoices[index];
          return _InvoiceCard(invoice: invoice);
        },
      ),
    );
  }
}

class _InvoiceCard extends StatelessWidget {
  final ClientInvoice invoice;

  const _InvoiceCard({required this.invoice});

  List<Color> _getStatusColors(BuildContext context, String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return [
          TerminalTheme.primaryFor(context),
          TerminalTheme.primaryFor(context),
        ];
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
      case 'partial':
        return Icons.timelapse;
      case 'pending_approval':
      case 'pending':
        return Icons.pending_outlined;
      default:
        return Icons.receipt_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = invoice.displayStatus;
    final total = invoice.financialSummary['totalAmount'] ?? 0.0;
    final dueDate = invoice.financialSummary['dueDate'];
    final statusColors = _getStatusColors(context, status);
    final bgColor = statusColors[0];
    // Chip ink follows the fill's luminance: white on cobalt/dark fills,
    // near-black on lime/olive. The old onInverseSurface ink was dark-on-
    // dark on the cobalt pending fill in dark mode.
    final chipInk =
        ThemeData.estimateBrightnessForColor(bgColor) == Brightness.dark
        ? Colors.white
        : const Color(0xFF0E0E0E);

    return BauhausCard(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ClientInvoiceDetailView(invoiceId: invoice.id),
          ),
        );
      },
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(BauhausDesign.space4),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.inverseSurface,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(BauhausDesign.radiusMd),
                topRight: Radius.circular(BauhausDesign.radiusMd),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Icon(
                        Icons.receipt,
                        color: Theme.of(context).colorScheme.onInverseSurface,
                        size: 18,
                      ),
                      const SizedBox(width: BauhausDesign.space2),
                      Flexible(
                        child: Text(
                          invoice.invoiceNumber,
                          style: TerminalTheme.display(
                            size: 18,
                            weight: FontWeight.bold,
                            color: Theme.of(
                              context,
                            ).colorScheme.onInverseSurface,
                            letterSpacing: 0.5,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: BauhausDesign.space2,
                    vertical: BauhausDesign.space1,
                  ),
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(BauhausDesign.radiusXs),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(_getStatusIcon(status), color: chipInk, size: 12),
                      const SizedBox(width: 4),
                      Text(
                        status.toUpperCase(),
                        style: TerminalTheme.display(
                          color: chipInk,
                          weight: FontWeight.bold,
                          size: 10,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(BauhausDesign.space4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'AMOUNT DUE',
                          style: TerminalTheme.textTheme(context).labelSmall
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '\$${total.toStringAsFixed(2)}',
                          style: TerminalTheme.display(
                            size: 28,
                            weight: FontWeight.bold,
                            color: TerminalTheme.primaryFor(context),
                          ),
                        ),
                      ],
                    ),
                    if (dueDate != null)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'DUE DATE',
                            style: TerminalTheme.textTheme(context).labelSmall
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _formatDate(dueDate),
                            style: TerminalTheme.textTheme(
                              context,
                            ).bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: BauhausDesign.space3),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: BauhausDesign.space3,
                    vertical: BauhausDesign.space2,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(BauhausDesign.radiusSm),
                    border: Border.all(
                      color: Theme.of(
                        context,
                      ).colorScheme.outline.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.arrow_forward,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        size: 14,
                      ),
                      const SizedBox(width: BauhausDesign.space2),
                      Text(
                        'Tap to view details',
                        style: TerminalTheme.textTheme(context).bodySmall
                            ?.copyWith(
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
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
}
