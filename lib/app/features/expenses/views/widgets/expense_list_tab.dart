import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:carenest/app/features/expenses/models/expense_model.dart';
import 'package:carenest/app/features/expenses/providers/expense_provider.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';

/// Filterable, paginated expense list backed by the server-side filters.
class ExpenseListTab extends ConsumerStatefulWidget {
  final String organizationId;
  final bool isAdmin;
  final VoidCallback onAdd;
  final void Function(ExpenseModel expense) onOpenDetail;

  const ExpenseListTab({
    super.key,
    required this.organizationId,
    required this.isAdmin,
    required this.onAdd,
    required this.onOpenDetail,
  });

  @override
  ConsumerState<ExpenseListTab> createState() => _ExpenseListTabState();
}

class _ExpenseListTabState extends ConsumerState<ExpenseListTab> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;
  static const _statuses = ['all', 'pending', 'approved', 'rejected'];
  static const _defaultCategories = [
    'Travel',
    'Supplies',
    'Professional Services',
    'Client Support',
    'Administration',
    'Other',
  ];

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () {
      ref
          .read(expenseProvider.notifier)
          .applyFilters(widget.organizationId, search: value);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final state = ref.watch(expenseProvider);
    final notifier = ref.read(expenseProvider.notifier);
    final expenses = state.expenses;
    final currency = NumberFormat.currency(symbol: '\$');

    final categories = <String>{..._defaultCategories};
    for (final e in expenses) {
      if (e.category.trim().isNotEmpty) categories.add(e.category);
    }
    final selectedCategory = categories.contains(state.categoryFilter)
        ? state.categoryFilter
        : 'all';

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _searchController,
                onChanged: _onSearchChanged,
                textInputAction: TextInputAction.search,
                style: t.mono(size: 12, weight: FontWeight.w600, color: t.text),
                decoration: InputDecoration(
                  hintText: 'SEARCH MERCHANT, ITEM OR NOTES…',
                  hintStyle: t.mono(
                    size: 11,
                    weight: FontWeight.w500,
                    color: t.muted,
                    letterSpacing: 0.5,
                  ),
                  prefixIcon: Icon(Icons.search, color: t.muted, size: 18),
                  filled: true,
                  fillColor: t.card,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.zero,
                    borderSide: BorderSide(color: t.line, width: 1.5),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.zero,
                    borderSide: BorderSide(color: t.lime, width: 2),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _statuses.map((s) {
                    final selected = state.statusFilter == s;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: InkWell(
                        onTap: () => notifier.applyFilters(
                          widget.organizationId,
                          status: s,
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: selected ? t.lime : t.card,
                            border: Border.all(
                              color: selected ? t.lime : t.line,
                              width: 1.5,
                            ),
                          ),
                          child: Text(
                            s.toUpperCase(),
                            style: t.mono(
                              size: 10.5,
                              weight: FontWeight.w800,
                              color: selected ? terminalInkOn(t.lime) : t.muted,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: selectedCategory,
                      isExpanded: true,
                      dropdownColor: t.panel,
                      style: t.mono(
                        size: 11.5,
                        weight: FontWeight.w600,
                        color: t.text,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Category',
                        labelStyle: t.mono(
                          size: 10.5,
                          weight: FontWeight.w700,
                          color: t.muted,
                        ),
                        filled: true,
                        fillColor: t.card,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 9,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.zero,
                          borderSide: BorderSide(color: t.line, width: 1.5),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.zero,
                          borderSide: BorderSide(color: t.lime, width: 2),
                        ),
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: 'all',
                          child: Text('All categories'),
                        ),
                        ...categories.map(
                          (c) => DropdownMenuItem(value: c, child: Text(c)),
                        ),
                      ],
                      onChanged: (value) => notifier.applyFilters(
                        widget.organizationId,
                        category: value ?? 'all',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: t.card,
                      border: Border.all(color: t.line, width: 1.5),
                    ),
                    child: Text(
                      '${state.totalRecords} TOTAL',
                      style: t.mono(
                        size: 10.5,
                        weight: FontWeight.w800,
                        color: t.muted,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: state.isLoading && expenses.isEmpty
              ? Center(child: CircularProgressIndicator(color: t.lime))
              : expenses.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: TerminalPanel(
                      color: t.card,
                      borderColor: t.line,
                      stripeColor: t.lime,
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.receipt_long_outlined,
                            size: 40,
                            color: t.muted,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            state.statusFilter == 'all' &&
                                    state.searchQuery.isEmpty
                                ? 'No expenses yet'
                                : 'No expenses match these filters',
                            textAlign: TextAlign.center,
                            style: t.display(
                              size: 16,
                              weight: FontWeight.w800,
                              color: t.text,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            state.statusFilter == 'all' &&
                                    state.searchQuery.isEmpty
                                ? 'Add your first expense to get started.'
                                : 'Try a different status, category or search.',
                            textAlign: TextAlign.center,
                            style: t.mono(
                              size: 11,
                              weight: FontWeight.w500,
                              color: t.muted,
                            ),
                          ),
                          const SizedBox(height: 16),
                          TerminalActionButton(
                            label: 'Add Expense',
                            icon: Icons.add,
                            expand: false,
                            height: 40,
                            uppercase: false,
                            onPressed: widget.onAdd,
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : RefreshIndicator(
                  color: t.lime,
                  backgroundColor: t.panel,
                  onRefresh: () =>
                      notifier.fetchExpenses(widget.organizationId),
                  child: ListView.builder(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      4,
                      16,
                      96 + MediaQuery.of(context).padding.bottom,
                    ),
                    itemCount: expenses.length + (state.hasNextPage ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index >= expenses.length) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: TerminalActionButton(
                            label:
                                'Load more (${state.totalRecords - expenses.length} remaining)',
                            outlined: true,
                            isLoading: state.loadingMore,
                            height: 42,
                            uppercase: false,
                            onPressed: state.loadingMore
                                ? null
                                : () =>
                                      notifier.loadMore(widget.organizationId),
                          ),
                        );
                      }
                      final expense = expenses[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _ExpenseListCard(
                          expense: expense,
                          currency: currency,
                          onTap: () => widget.onOpenDetail(expense),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}

class _ExpenseListCard extends StatelessWidget {
  final ExpenseModel expense;
  final NumberFormat currency;
  final VoidCallback onTap;
  const _ExpenseListCard({
    required this.expense,
    required this.currency,
    required this.onTap,
  });

  IconData _categoryIcon(String category) {
    final c = category.toLowerCase();
    if (c.contains('travel') || c.contains('transport') || c.contains('park')) {
      return Icons.local_parking_outlined;
    }
    if (c.contains('fuel') || c.contains('mileage') || c.contains('vehicle')) {
      return Icons.local_gas_station_outlined;
    }
    if (c.contains('meal') || c.contains('food') || c.contains('cafe')) {
      return Icons.restaurant_outlined;
    }
    if (c.contains('client') ||
        c.contains('medical') ||
        c.contains('support')) {
      return Icons.medical_services_outlined;
    }
    if (c.contains('suppl') || c.contains('office') || c.contains('admin')) {
      return Icons.shopping_bag_outlined;
    }
    return Icons.receipt_long_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final dateFormat = DateFormat('dd MMM yyyy');
    final hasReceipt =
        (expense.receiptUrl ?? '').isNotEmpty ||
        (expense.receiptFiles?.isNotEmpty ?? false) ||
        (expense.receiptPhotos?.isNotEmpty ?? false);
    final statusColor = switch (expense.status.toLowerCase()) {
      'approved' => t.lime,
      'rejected' => t.error,
      _ => t.orange,
    };

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: TerminalPanel(
          color: t.card,
          borderColor: t.line,
          stripeColor: statusColor,
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: t.panel,
                  border: Border.all(color: t.line, width: 1.5),
                ),
                child: Icon(
                  _categoryIcon(expense.category),
                  size: 20,
                  color: t.text,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            expense.title,
                            style: t.display(
                              size: 14,
                              weight: FontWeight.w800,
                              color: t.text,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          currency.format(expense.amount),
                          style: t
                              .mono(
                                size: 13.5,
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
                    const SizedBox(height: 3),
                    Text(
                      expense.submittedBy.isNotEmpty
                          ? '${expense.submittedBy} · ${expense.category}'
                          : expense.category,
                      style: t.mono(
                        size: 10.5,
                        weight: FontWeight.w500,
                        color: t.muted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            dateFormat.format(expense.date).toUpperCase(),
                            style: t.mono(
                              size: 10,
                              weight: FontWeight.w600,
                              color: t.muted,
                              letterSpacing: 0.6,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (hasReceipt) ...[
                          const SizedBox(width: 8),
                          Icon(Icons.attach_file, size: 13, color: t.lime),
                        ],
                        if (expense.isRecurring) ...[
                          const SizedBox(width: 4),
                          Icon(Icons.repeat, size: 13, color: t.cobalt),
                        ],
                        const Spacer(),
                        TerminalStatusChip(
                          label: expense.status,
                          color: statusColor,
                          showLed: true,
                          fontSize: 9,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
