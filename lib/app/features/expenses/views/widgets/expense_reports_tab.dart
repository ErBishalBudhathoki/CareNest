import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:carenest/app/features/expenses/providers/expense_provider.dart';
import 'package:carenest/app/features/expenses/views/widgets/expense_dashboard_tab.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';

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
        if (mounted) {
          _snack('No expenses to export for this period', isError: true);
        }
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
          _isPickerCancel(e)
              ? 'Save cancelled'
              : 'Export failed: ${e.message ?? e.code}',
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
    final t = TerminalTheme.forContext(context);
    final bg = isError ? t.error : t.lime;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: t.mono(
            size: 12,
            weight: FontWeight.w700,
            color: terminalInkOn(bg),
          ),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: bg,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final state = ref.watch(expenseProvider);
    final analytics = state.analytics;
    final currency = NumberFormat.currency(symbol: '\$');

    if (state.analyticsLoading && analytics == null) {
      return Center(child: CircularProgressIndicator(color: t.lime));
    }

    final summary = analytics?.summary;
    final total = summary?.totalAmount ?? 0;
    final count = summary?.totalCount ?? 0;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        96 + MediaQuery.of(context).padding.bottom,
      ),
      children: [
        ExpensePeriodSelector(
          period: widget.period,
          onChanged: widget.onPeriodChanged,
        ),
        const SizedBox(height: 14),
        if (analytics == null || count == 0)
          TerminalPanel(
            color: t.card,
            borderColor: t.line,
            stripeColor: t.line,
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Icon(Icons.bar_chart_rounded, size: 42, color: t.muted),
                const SizedBox(height: 10),
                Text(
                  'No expense data for this period',
                  textAlign: TextAlign.center,
                  style: t.display(
                    size: 16,
                    weight: FontWeight.w800,
                    color: t.text,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Pick a wider period or add expenses to generate reports.',
                  textAlign: TextAlign.center,
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w500,
                    color: t.muted,
                  ),
                ),
              ],
            ),
          )
        else ...[
          TerminalContextBanner(
            label: 'REPORT TELEMETRY · ${widget.period.label}',
            title: currency.format(total),
            subtitle:
                '$count record${count == 1 ? '' : 's'} · average ${currency.format(summary!.averageAmount)} per expense',
            accent: t.lime,
            trailing: TerminalStatusChip(
              label: '$count RECORDS',
              color: t.lime,
              filled: true,
              fontSize: 9,
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            ),
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              const gap = 10.0;
              final w = (constraints.maxWidth - gap) / 2;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  SizedBox(
                    width: w,
                    child: TerminalKpiTile(
                      label: 'Total expenses',
                      value: '$count',
                      accent: t.cobalt,
                    ),
                  ),
                  SizedBox(
                    width: w,
                    child: TerminalKpiTile(
                      label: 'Total amount',
                      value: currency.format(total),
                      accent: t.lime,
                      valueColor: t.lime,
                    ),
                  ),
                  SizedBox(
                    width: w,
                    child: TerminalKpiTile(
                      label: 'Approved',
                      value: currency.format(summary.approvedAmount),
                      detail: '${summary.approvedCount} approved',
                      accent: t.lime,
                    ),
                  ),
                  SizedBox(
                    width: w,
                    child: TerminalKpiTile(
                      label: 'Pending',
                      value: currency.format(summary.pendingAmount),
                      detail: '${summary.pendingCount} waiting',
                      accent: t.orange,
                      valueColor: summary.pendingCount > 0 ? t.orange : t.text,
                    ),
                  ),
                  SizedBox(
                    width: w,
                    child: TerminalKpiTile(
                      label: 'Rejected',
                      value: currency.format(summary.rejectedAmount),
                      detail: '${summary.rejectedCount} rejected',
                      accent: t.error,
                      valueColor: summary.rejectedCount > 0 ? t.error : t.text,
                    ),
                  ),
                  SizedBox(
                    width: w,
                    child: TerminalKpiTile(
                      label: 'Average',
                      value: currency.format(summary.averageAmount),
                      detail: 'per expense',
                      accent: t.cobalt,
                    ),
                  ),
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
          const SizedBox(height: 18),
          TerminalSectionBar(
            title: 'Export ledgers',
            trailing: '$count RECORDS',
            accent: t.lime,
          ),
          const SizedBox(height: 10),
          TerminalPanel(
            color: t.card,
            borderColor: t.line,
            stripeColor: t.lime,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CSV LEDGER',
                  style: t.display(
                    size: 14.5,
                    weight: FontWeight.w800,
                    color: t.text,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Exports the expenses in the selected period with category, client, status and receipt columns.',
                  style: t.mono(
                    size: 10.5,
                    weight: FontWeight.w500,
                    color: t.muted,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 12),
                TerminalActionButton(
                  key: const Key('expense-export-csv'),
                  label: 'Export report (CSV)',
                  icon: Icons.download,
                  isLoading: _exporting,
                  uppercase: false,
                  onPressed: _exporting ? null : _exportCsv,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
