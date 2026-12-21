import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:carenest/app/features/expenses/providers/expense_provider.dart';
import 'package:carenest/app/features/expenses/views/widgets/expense_dashboard_tab.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';

/// Reports tab: period analytics, category split, trend and CSV export.
class ExpenseReportsTab extends ConsumerStatefulWidget {
  final String organizationId;
  final bool isAdmin;
  final ExpensePeriod period;
  final ValueChanged<ExpensePeriod> onPeriodChanged;

  const ExpenseReportsTab({
    super.key,
    required this.organizationId,
    required this.isAdmin,
    required this.period,
    required this.onPeriodChanged,
  });

  @override
  ConsumerState<ExpenseReportsTab> createState() => _ExpenseReportsTabState();
}

class _ExpenseReportsTabState extends ConsumerState<ExpenseReportsTab> {
  bool _exporting = false;
  bool _pickerOpen = false;

  /// True when the platform error means the user backed out of the save
  /// picker (or a second picker was opened while one is already active).
  static bool _isPickerCancel(Object error) {
    if (error is! PlatformException) return false;
    final code = error.code.toLowerCase();
    final message = (error.message ?? '').toLowerCase();
    return code == 'cancel' ||
        code == 'cancelled' ||
        code == 'canceled' ||
        code == 'already_active' ||
        message.contains('cancel');
  }

  /// Fetches the CSV for the selected period and opens the system "Save to"
  /// picker (Storage Access Framework on Android, document picker on iOS) so
  /// the user chooses where to save it. Cancelling the picker is not an error.
  Future<void> _exportCsv() async {
    if (_pickerOpen || _exporting) return;
    _pickerOpen = true;
    setState(() => _exporting = true);
    try {
      final (start, end) = widget.period.range();
      final result = await ref
          .read(expenseRepositoryProvider)
          .exportExpensesCsv(
            widget.organizationId,
            startDate: start,
            endDate: end,
          );
      final csv = (result['csv'] ?? '').toString();
      final filename = (result['filename'] ?? 'expenses.csv').toString();
      final rows = result['rowCount'] ?? 0;
      if (csv.isEmpty) {
        if (mounted) _snack('No expenses to export for this period', isError: true);
        return;
      }
      String? savedPath;
      try {
        savedPath = await FilePicker.saveFile(
          dialogTitle: 'Save expense report',
          fileName: filename,
          type: FileType.custom,
          allowedExtensions: const ['csv'],
          bytes: Uint8List.fromList(utf8.encode(csv)),
        );
      } on PlatformException catch (e) {
        if (_isPickerCancel(e)) {
          if (mounted) _snack('Save cancelled');
          return;
        }
        rethrow;
      }
      if (!mounted) return;
      if (savedPath == null) {
        _snack('Save cancelled');
      } else {
        _snack('Saved $rows expense${rows == 1 ? '' : 's'} to $savedPath');
      }
    } on PlatformException catch (e) {
      if (mounted) {
        _snack(
          _isPickerCancel(e) ? 'Save cancelled' : 'Export failed: ${e.message ?? e.code}',
          isError: !_isPickerCancel(e),
        );
      }
    } catch (e) {
      if (mounted) _snack('Export failed: $e', isError: true);
    } finally {
      _pickerOpen = false;
      if (mounted) setState(() => _exporting = false);
    }
  }

  void _snack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? BauhausDesign.error : BauhausDesign.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final state = ref.watch(expenseProvider);
    final analytics = state.analytics;
    final currency = NumberFormat.currency(symbol: '\$');

    if (state.analyticsLoading && analytics == null) {
      return const Center(child: CircularProgressIndicator(color: BauhausDesign.primary));
    }

    final summary = analytics?.summary;
    final total = summary?.totalAmount ?? 0;
    final count = summary?.totalCount ?? 0;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        ExpensePeriodSelector(
          period: widget.period,
          onChanged: widget.onPeriodChanged,
        ),
        const SizedBox(height: 14),
        if (analytics == null || count == 0)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: scheme.surface,
              border: Border.all(color: scheme.outline, width: 2),
            ),
            child: Column(
              children: [
                Icon(Icons.bar_chart_rounded, size: 44, color: scheme.onSurfaceVariant),
                const SizedBox(height: 10),
                Text(
                  'No expense data for this period',
                  style: BauhausDesign.getTextTheme(context).titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Pick a wider period or add expenses to generate reports.',
                  textAlign: TextAlign.center,
                  style: BauhausDesign.getTextTheme(context).bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          )
        else ...[
          LayoutBuilder(
            builder: (context, constraints) {
              const gap = 10.0;
              final w = (constraints.maxWidth - gap) / 2;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  _ReportTile(width: w, label: 'Total expenses', value: '$count', accent: BauhausDesign.info),
                  _ReportTile(width: w, label: 'Total amount', value: currency.format(total), accent: BauhausDesign.success),
                  _ReportTile(width: w, label: 'Approved', value: '${summary!.approvedCount} · ${currency.format(summary.approvedAmount)}', accent: BauhausDesign.success),
                  _ReportTile(width: w, label: 'Pending', value: '${summary.pendingCount} · ${currency.format(summary.pendingAmount)}', accent: BauhausDesign.warning),
                  _ReportTile(width: w, label: 'Rejected', value: '${summary.rejectedCount} · ${currency.format(summary.rejectedAmount)}', accent: BauhausDesign.error),
                  _ReportTile(width: w, label: 'Average', value: currency.format(summary.averageAmount), accent: BauhausDesign.primary),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          ExpenseCategoryBreakdownCard(
            categories: analytics.categories,
            total: total,
            currency: currency,
          ),
          const SizedBox(height: 14),
          ExpenseSpendTrendCard(trend: analytics.trend, currency: currency),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const Key('expense-export-csv'),
              style: FilledButton.styleFrom(
                backgroundColor: BauhausDesign.primary,
                foregroundColor: scheme.onPrimary,
                shape: const RoundedRectangleBorder(),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: _exporting ? null : _exportCsv,
              icon: _exporting
                  ? SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: scheme.onPrimary),
                    )
                  : Icon(Icons.download, color: scheme.onPrimary),
              label: Text(
                'Export report (CSV)',
                style: BauhausDesign.getTextTheme(context).labelLarge?.copyWith(
                  color: scheme.onPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Exports the expenses in the selected period with category, client, status and receipt columns.',
            style: BauhausDesign.getTextTheme(context).bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

class _ReportTile extends StatelessWidget {
  final double width;
  final String label;
  final String value;
  final Color accent;
  const _ReportTile({
    required this.width,
    required this.label,
    required this.value,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: width,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border.all(color: scheme.outline, width: 2),
        boxShadow: [
          BoxShadow(color: scheme.outline.withValues(alpha: 0.3), offset: const Offset(3, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(width: 22, height: 6, color: accent),
          const SizedBox(height: 8),
          Text(
            label,
            style: BauhausDesign.getTextTheme(context).labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: scheme.onSurfaceVariant,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: BauhausDesign.getTextTheme(context).titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: scheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
