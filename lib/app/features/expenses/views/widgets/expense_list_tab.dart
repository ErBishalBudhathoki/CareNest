import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:carenest/app/features/expenses/models/expense_model.dart';
import 'package:carenest/app/features/expenses/providers/expense_provider.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';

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
    final scheme = Theme.of(context).colorScheme;
    final state = ref.watch(expenseProvider);
    final notifier = ref.read(expenseProvider.notifier);
    final expenses = state.expenses;
    final currency = NumberFormat.currency(symbol: '\$');

    final categories = <String>{..._defaultCategories};
    for (final e in expenses) {
      if (e.category.trim().isNotEmpty) categories.add(e.category);
    }
    final selectedCategory =
        categories.contains(state.categoryFilter) ? state.categoryFilter : 'all';

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _searchController,
                onChanged: _onSearchChanged,
                textInputAction: TextInputAction.search,
                style: BauhausDesign.getTextTheme(context).bodyMedium?.copyWith(
                  color: scheme.onSurface,
                ),
                decoration: InputDecoration(
                  hintText: 'Search description, support item or notes…',
                  hintStyle: BauhausDesign.getTextTheme(context).bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                  prefixIcon: Icon(Icons.search, color: scheme.onSurfaceVariant),
                  filled: true,
                  fillColor: scheme.surface,
                  isDense: true,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.zero,
                    borderSide: BorderSide(color: scheme.outline, width: 2),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.zero,
                    borderSide: BorderSide(color: scheme.primary, width: 2),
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
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            color: selected ? BauhausDesign.primary : scheme.surface,
                            border: Border.all(color: scheme.outline, width: 2),
                          ),
                          child: Text(
                            s == 'all' ? 'All' : s[0].toUpperCase() + s.substring(1),
                            style: BauhausDesign.getTextTheme(context).labelMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: selected ? scheme.onPrimary : scheme.onSurfaceVariant,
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
                      dropdownColor: scheme.surface,
                      style: BauhausDesign.getTextTheme(context).bodyMedium?.copyWith(
                        color: scheme.onSurface,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Category',
                        labelStyle: BauhausDesign.getTextTheme(context).bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                        filled: true,
                        fillColor: scheme.surface,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.zero,
                          borderSide: BorderSide(color: scheme.outline, width: 2),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.zero,
                          borderSide: BorderSide(color: scheme.primary, width: 2),
                        ),
                      ),
                      items: [
                        const DropdownMenuItem(value: 'all', child: Text('All categories')),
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
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    decoration: BoxDecoration(
                      color: scheme.surface,
                      border: Border.all(color: scheme.outline, width: 2),
                    ),
                    child: Text(
                      '${state.totalRecords} total',
                      style: BauhausDesign.getTextTheme(context).labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurfaceVariant,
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
              ? const Center(child: CircularProgressIndicator(color: BauhausDesign.primary))
              : expenses.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.receipt_long_outlined, size: 48, color: scheme.onSurfaceVariant),
                            const SizedBox(height: 12),
                            Text(
                              state.statusFilter == 'all' && state.searchQuery.isEmpty
                                  ? 'No expenses yet'
                                  : 'No expenses match these filters',
                              style: BauhausDesign.getTextTheme(context).titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: scheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              state.statusFilter == 'all' && state.searchQuery.isEmpty
                                  ? 'Add your first expense to get started.'
                                  : 'Try a different status, category or search.',
                              textAlign: TextAlign.center,
                              style: BauhausDesign.getTextTheme(context).bodyMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 16),
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: BauhausDesign.primary,
                                foregroundColor: scheme.onPrimary,
                                shape: const RoundedRectangleBorder(),
                              ),
                              onPressed: widget.onAdd,
                              icon: const Icon(Icons.add),
                              label: Text(
                                'Add Expense',
                                style: TextStyle(color: scheme.onPrimary, fontWeight: FontWeight.w800),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: () => notifier.fetchExpenses(widget.organizationId),
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                        itemCount: expenses.length + (state.hasNextPage ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index >= expenses.length) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: scheme.onSurface,
                                  side: BorderSide(color: scheme.outline, width: 2),
                                  shape: const RoundedRectangleBorder(),
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                ),
                                onPressed: state.loadingMore
                                    ? null
                                    : () => notifier.loadMore(widget.organizationId),
                                child: state.loadingMore
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(strokeWidth: 2),
                                      )
                                    : Text(
                                        'Load more (${state.totalRecords - expenses.length} remaining)',
                                        style: TextStyle(fontWeight: FontWeight.w700),
                                      ),
                              ),
                            );
                          }
                          final expense = expenses[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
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

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dateFormat = DateFormat('dd/MM/yyyy');
    final hasReceipt = (expense.receiptUrl ?? '').isNotEmpty ||
        (expense.receiptFiles?.isNotEmpty ?? false) ||
        (expense.receiptPhotos?.isNotEmpty ?? false);
    final statusColor = switch (expense.status.toLowerCase()) {
      'approved' => BauhausDesign.success,
      'rejected' => BauhausDesign.error,
      _ => BauhausDesign.warning,
    };

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: scheme.surface,
            border: Border.all(color: scheme.outline, width: 2),
            boxShadow: [
              BoxShadow(color: scheme.outline.withValues(alpha: 0.35), offset: const Offset(4, 4)),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      expense.title,
                      style: BauhausDesign.getTextTheme(context).labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    currency.format(expense.amount),
                    style: BauhausDesign.getTextTheme(context).titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: scheme.onSurface,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(Icons.category_outlined, size: 14, color: scheme.onSurfaceVariant),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      expense.category,
                      style: BauhausDesign.getTextTheme(context).bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Icon(Icons.calendar_today_outlined, size: 14, color: scheme.onSurfaceVariant),
                  const SizedBox(width: 4),
                  Text(
                    dateFormat.format(expense.date),
                    style: BauhausDesign.getTextTheme(context).bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: statusColor,
                      border: Border.all(color: scheme.outline, width: 1),
                    ),
                    child: Text(
                      expense.status.toUpperCase(),
                      style: BauhausDesign.getTextTheme(context).labelSmall?.copyWith(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        color: scheme.onPrimary,
                      ),
                    ),
                  ),
                  if (hasReceipt) ...[
                    const SizedBox(width: 8),
                    Icon(Icons.attach_file, size: 14, color: scheme.onSurfaceVariant),
                    Text(
                      'Receipt',
                      style: BauhausDesign.getTextTheme(context).labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                  if (expense.isRecurring) ...[
                    const SizedBox(width: 8),
                    Icon(Icons.repeat, size: 14, color: scheme.onSurfaceVariant),
                    Text(
                      'Recurring',
                      style: BauhausDesign.getTextTheme(context).labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                  const Spacer(),
                  if (expense.submittedBy.isNotEmpty)
                    Flexible(
                      child: Text(
                        expense.submittedBy,
                        style: BauhausDesign.getTextTheme(context).labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
