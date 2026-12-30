import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:carenest/app/features/expenses/models/expense_analytics_model.dart';
import 'package:carenest/app/features/expenses/models/expense_model.dart';
import 'package:carenest/app/features/expenses/providers/expense_provider.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';

/// Reporting window for the dashboard.
enum ExpensePeriod { thisMonth, last30Days, thisQuarter, thisYear }

extension ExpensePeriodX on ExpensePeriod {
  String get label => switch (this) {
    ExpensePeriod.thisMonth => 'This month',
    ExpensePeriod.last30Days => 'Last 30 days',
    ExpensePeriod.thisQuarter => 'This quarter',
    ExpensePeriod.thisYear => 'This year',
  };

  /// Inclusive [start, end] bounds for the period.
  (DateTime, DateTime) range([DateTime? now]) {
    final n = now ?? DateTime.now();
    final end = DateTime(n.year, n.month, n.day, 23, 59, 59);
    switch (this) {
      case ExpensePeriod.thisMonth:
        return (DateTime(n.year, n.month, 1), end);
      case ExpensePeriod.last30Days:
        return (
          DateTime(n.year, n.month, n.day).subtract(const Duration(days: 29)),
          end,
        );
      case ExpensePeriod.thisQuarter:
        final qStartMonth = ((n.month - 1) ~/ 3) * 3 + 1;
        return (DateTime(n.year, qStartMonth, 1), end);
      case ExpensePeriod.thisYear:
        return (DateTime(n.year, 1, 1), end);
    }
  }
}

/// Redesigned Expense Management dashboard: server-side analytics, role-aware
/// (admins see the organisation, employees see their own expenses).
class ExpenseDashboardTab extends ConsumerWidget {
  final String organizationId;
  final bool isAdmin;
  final ExpensePeriod period;
  final ValueChanged<ExpensePeriod> onPeriodChanged;
  final VoidCallback onRefresh;
  final VoidCallback onOpenAdd;
  final VoidCallback onOpenList;
  final VoidCallback onOpenApprovals;
  final VoidCallback onOpenReports;
  final void Function(ExpenseModel expense) onOpenDetail;
  final Future<void> Function(ExpenseModel expense) onApprove;
  final Future<void> Function(ExpenseModel expense) onReject;

  const ExpenseDashboardTab({
    super.key,
    required this.organizationId,
    required this.isAdmin,
    required this.period,
    required this.onPeriodChanged,
    required this.onRefresh,
    required this.onOpenAdd,
    required this.onOpenList,
    required this.onOpenApprovals,
    required this.onOpenReports,
    required this.onOpenDetail,
    required this.onApprove,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = TerminalTheme.forContext(context);
    final state = ref.watch(expenseProvider);
    final analytics = state.analytics;
    final currency = NumberFormat.currency(symbol: '\$');
    final loading = state.analyticsLoading && analytics == null;

    if (loading) {
      return Center(child: CircularProgressIndicator(color: t.lime));
    }

    final empty =
        analytics == null ||
        (analytics.summary.totalCount == 0 && state.expenses.isEmpty);

    return RefreshIndicator(
      color: t.lime,
      backgroundColor: t.panel,
      onRefresh: () async => onRefresh(),
      child: ListView(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: MediaQuery.of(context).padding.bottom + 96,
        ),
        children: [
          ExpensePeriodSelector(period: period, onChanged: onPeriodChanged),
          const SizedBox(height: 14),
          _ExpenseTelemetryHero(
            analytics: analytics,
            currency: currency,
            periodLabel: period.name.toUpperCase().replaceAll('_', ' '),
          ),
          if (state.analyticsError != null) ...[
            const SizedBox(height: 12),
            _NoticeBanner(message: state.analyticsError!, onRetry: onRefresh),
          ],
          const SizedBox(height: 14),
          if (empty)
            _EmptyDashboard(isAdmin: isAdmin, onOpenAdd: onOpenAdd)
          else ...[
            _KpiGrid(
              analytics: analytics,
              isAdmin: isAdmin,
              currency: currency,
            ),
            if (isAdmin && analytics.approvals.pendingCount > 0) ...[
              const SizedBox(height: 14),
              _ApprovalsSnapshotCard(
                snapshot: analytics.approvals,
                currency: currency,
                onOpenApprovals: onOpenApprovals,
                onApprove: (e) => onApprove(e),
                onReject: (e) => onReject(e),
              ),
            ],
            const SizedBox(height: 14),
            ExpenseSpendTrendCard(trend: analytics.trend, currency: currency),
            const SizedBox(height: 14),
            ExpenseCategoryBreakdownCard(
              categories: analytics.categories,
              total: analytics.summary.totalAmount,
              currency: currency,
            ),
            const SizedBox(height: 14),
            _InsightsCard(
              analytics: analytics,
              isAdmin: isAdmin,
              currency: currency,
              onOpenReports: onOpenReports,
            ),
            const SizedBox(height: 14),
            _QuickActionsCard(
              isAdmin: isAdmin,
              onOpenAdd: onOpenAdd,
              onOpenApprovals: onOpenApprovals,
              onOpenReports: onOpenReports,
            ),
          ],
          const SizedBox(height: 18),
          _RecentExpensesSection(
            expenses: state.expenses,
            currency: currency,
            onOpenList: onOpenList,
            onOpenDetail: onOpenDetail,
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Building blocks
// ---------------------------------------------------------------------------

class ExpensePeriodSelector extends StatelessWidget {
  final ExpensePeriod period;
  final ValueChanged<ExpensePeriod> onChanged;
  const ExpensePeriodSelector({
    super.key,
    required this.period,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: ExpensePeriod.values.map((p) {
          final selected = p == period;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              onTap: () => onChanged(p),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: selected ? t.lime : t.card,
                  border: Border.all(
                    color: selected ? t.lime : t.line,
                    width: 1.5,
                  ),
                ),
                child: Text(
                  p.label,
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w800,
                    color: selected ? terminalInkOn(t.lime) : t.muted,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _NoticeBanner extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _NoticeBanner({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TerminalNoticeBanner(message: message, isError: true, label: 'ERROR'),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: TerminalActionButton(
            label: 'Retry',
            icon: Icons.refresh,
            outlined: true,
            expand: false,
            height: 36,
            borderColor: t.error,
            foreground: t.error,
            uppercase: false,
            onPressed: onRetry,
          ),
        ),
      ],
    );
  }
}

class _EmptyDashboard extends StatelessWidget {
  final bool isAdmin;
  final VoidCallback onOpenAdd;
  const _EmptyDashboard({required this.isAdmin, required this.onOpenAdd});

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      stripeColor: t.lime,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: t.lime.withValues(alpha: t.isLight ? 0.14 : 0.16),
              border: Border.all(color: t.lime, width: 1.5),
            ),
            child: Icon(Icons.receipt_long_outlined, color: t.lime, size: 24),
          ),
          const SizedBox(height: 14),
          Text(
            'No expenses in this period',
            style: t.display(size: 18, weight: FontWeight.w800, color: t.text),
          ),
          const SizedBox(height: 6),
          Text(
            isAdmin
                ? 'Add an expense or pick a wider period to see organisation spend, approvals and trends.'
                : 'Log an expense with its receipt — cab fares, supplies, parking — and track its approval and reimbursement here.',
            style: t.mono(
              size: 11,
              weight: FontWeight.w500,
              color: t.muted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          TerminalActionButton(
            label: 'Add expense',
            icon: Icons.add,
            uppercase: false,
            onPressed: onOpenAdd,
          ),
        ],
      ),
    );
  }
}

class _KpiGrid extends StatelessWidget {
  final ExpenseAnalytics analytics;
  final bool isAdmin;
  final NumberFormat currency;
  const _KpiGrid({
    required this.analytics,
    required this.isAdmin,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final s = analytics.summary;
    final tiles = <_KpiData>[
      _KpiData(
        label: isAdmin ? 'Total spend' : 'My spend',
        value: currency.format(s.totalAmount),
        caption: '${s.totalCount} expense${s.totalCount == 1 ? '' : 's'}',
        icon: Icons.account_balance_wallet_outlined,
        accent: t.cobalt,
      ),
      _KpiData(
        label: 'Pending approval',
        value: currency.format(s.pendingAmount),
        caption: '${s.pendingCount} waiting',
        icon: Icons.hourglass_bottom_rounded,
        accent: t.orange,
        valueColor: s.pendingCount > 0 ? t.orange : t.text,
      ),
      _KpiData(
        label: 'Approved',
        value: currency.format(s.approvedAmount),
        caption: '${s.approvedCount} approved',
        icon: Icons.check_circle_outline,
        accent: t.lime,
      ),
      _KpiData(
        label: 'Rejected',
        value: currency.format(s.rejectedAmount),
        caption: '${s.rejectedCount} rejected',
        icon: Icons.cancel_outlined,
        accent: t.error,
        valueColor: s.rejectedCount > 0 ? t.error : t.text,
      ),
      _KpiData(
        label: 'Reimbursable',
        value: currency.format(s.reimbursableAmount),
        caption: 'to be paid back',
        icon: Icons.payments_outlined,
        accent: t.cobalt,
      ),
      _KpiData(
        label: 'Average expense',
        value: currency.format(s.averageAmount),
        caption: 'per expense',
        icon: Icons.analytics_outlined,
        accent: t.lime,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 10.0;
        final columns = constraints.maxWidth >= 720 ? 3 : 2;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: tiles
              .map(
                (data) => SizedBox(
                  width: width,
                  child: _KpiTile(data: data),
                ),
              )
              .toList(),
        );
      },
    );
  }
}

class _KpiData {
  final String label;
  final String value;
  final String caption;
  final IconData icon;
  final Color accent;
  final Color? valueColor;
  const _KpiData({
    required this.label,
    required this.value,
    required this.caption,
    required this.icon,
    required this.accent,
    this.valueColor,
  });
}

class _KpiTile extends StatelessWidget {
  final _KpiData data;
  const _KpiTile({required this.data});

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return Container(
      decoration: BoxDecoration(
        color: t.card,
        border: Border.all(color: t.line, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(height: 3, width: double.infinity, color: data.accent),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 9),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(data.icon, size: 13, color: data.accent),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        data.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.mono(
                          size: 10,
                          weight: FontWeight.w700,
                          color: t.muted,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    data.value,
                    style: t
                        .mono(
                          size: 18,
                          weight: FontWeight.w800,
                          color: data.valueColor ?? t.text,
                        )
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                          height: 1.05,
                        ),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  data.caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 9.5,
                    weight: FontWeight.w500,
                    color: t.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ApprovalsSnapshotCard extends StatelessWidget {
  final ApprovalsSnapshot snapshot;
  final NumberFormat currency;
  final VoidCallback onOpenApprovals;
  final Future<void> Function(ExpenseModel expense) onApprove;
  final Future<void> Function(ExpenseModel expense) onReject;

  const _ApprovalsSnapshotCard({
    required this.snapshot,
    required this.currency,
    required this.onOpenApprovals,
    required this.onApprove,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final oldest = snapshot.oldestPending;
    final dateFormat = DateFormat('dd MMM');
    return TerminalPanel(
      color: t.card,
      borderColor: t.orange,
      borderWidth: 1.5,
      stripeColor: t.orange,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TerminalSectionBar(
                  title: 'Approvals waiting',
                  subtitle:
                      '${snapshot.pendingCount} expense${snapshot.pendingCount == 1 ? '' : 's'} · ${currency.format(snapshot.pendingAmount)}',
                  accent: t.orange,
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: onOpenApprovals,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: t.line, width: 1),
                  ),
                  child: Text(
                    'Open queue',
                    style: t.mono(
                      size: 10,
                      weight: FontWeight.w700,
                      color: t.text,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (oldest != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: t.orange.withValues(alpha: t.isLight ? 0.08 : 0.12),
                border: Border.all(color: t.orange, width: 1),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Oldest waiting',
                        style: t.mono(
                          size: 10,
                          weight: FontWeight.w700,
                          color: t.orange,
                          letterSpacing: 0.4,
                        ),
                      ),
                      const Spacer(),
                      TerminalStatusChip(
                        label: 'FLAGGED',
                        color: t.orange,
                        filled: true,
                        fontSize: 8.5,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              oldest.description,
                              style: t.display(
                                size: 14,
                                weight: FontWeight.w800,
                                color: t.text,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${oldest.submittedBy}'
                              '${oldest.expenseDate != null ? ' · ${dateFormat.format(oldest.expenseDate!)}' : ''}',
                              style: t.mono(
                                size: 10,
                                weight: FontWeight.w500,
                                color: t.muted,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        currency.format(oldest.amount),
                        style: t
                            .mono(
                              size: 15,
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
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TerminalActionButton(
                          label: 'Approve',
                          icon: Icons.check,
                          background: t.lime,
                          height: 38,
                          uppercase: false,
                          onPressed: () => onApprove(
                            ExpenseModel(
                              id: oldest.id,
                              title: oldest.description,
                              amount: oldest.amount,
                              category: oldest.category,
                              date: oldest.expenseDate ?? DateTime.now(),
                              status: 'pending',
                              submittedBy: oldest.submittedBy,
                              createdAt: oldest.expenseDate ?? DateTime.now(),
                              isRecurring: false,
                              organizationId: '',
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TerminalActionButton(
                          label: 'Reject',
                          icon: Icons.close,
                          background: t.error,
                          height: 38,
                          uppercase: false,
                          onPressed: () => onReject(
                            ExpenseModel(
                              id: oldest.id,
                              title: oldest.description,
                              amount: oldest.amount,
                              category: oldest.category,
                              date: oldest.expenseDate ?? DateTime.now(),
                              status: 'pending',
                              submittedBy: oldest.submittedBy,
                              createdAt: oldest.expenseDate ?? DateTime.now(),
                              isRecurring: false,
                              organizationId: '',
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class ExpenseSpendTrendCard extends StatelessWidget {
  final List<MonthlySpend> trend;
  final NumberFormat currency;
  const ExpenseSpendTrendCard({
    super.key,
    required this.trend,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final hasData = trend.any((item) => item.amount > 0);
    final maxAmount = trend.fold<double>(
      0,
      (m, item) => item.amount > m ? item.amount : m,
    );
    final maxY = maxAmount <= 0 ? 10.0 : maxAmount * 1.25;
    final monthFmt = DateFormat('MMM');

    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TerminalSectionBar(
            title: 'Spend trend',
            subtitle: 'Monthly total, last 6 months',
            accent: t.cobalt,
          ),
          const SizedBox(height: 14),
          if (!hasData)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  'No spend recorded in the last 6 months',
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w500,
                    color: t.muted,
                  ),
                ),
              ),
            )
          else
            SizedBox(
              height: 190,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: maxY,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (v) =>
                        FlLine(color: t.line, strokeWidth: 1),
                  ),
                  borderData: FlBorderData(
                    show: true,
                    border: Border(
                      left: BorderSide(color: t.line, width: 1.5),
                      bottom: BorderSide(color: t.line, width: 1.5),
                    ),
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 44,
                        getTitlesWidget: (value, meta) {
                          if (value == 0) return const SizedBox.shrink();
                          return Text(
                            _compactCurrency(value),
                            style: t.mono(
                              size: 9,
                              weight: FontWeight.w600,
                              color: t.muted,
                            ),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 24,
                        getTitlesWidget: (value, meta) {
                          final i = value.toInt();
                          if (i < 0 || i >= trend.length) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              monthFmt.format(trend[i].date).toUpperCase(),
                              style: t.mono(
                                size: 9.5,
                                weight: FontWeight.w700,
                                color: i == trend.length - 1 ? t.lime : t.muted,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      tooltipBorderRadius: BorderRadius.zero,
                      getTooltipColor: (_) => t.panel,
                      tooltipBorder: BorderSide(color: t.lime, width: 1),
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        final item = trend[group.x];
                        return BarTooltipItem(
                          '${monthFmt.format(item.date)}: ${currency.format(item.amount)}',
                          t.mono(
                            size: 11,
                            weight: FontWeight.w700,
                            color: t.text,
                          ),
                        );
                      },
                    ),
                  ),
                  barGroups: [
                    for (var i = 0; i < trend.length; i++)
                      BarChartGroupData(
                        x: i,
                        barRods: [
                          BarChartRodData(
                            toY: trend[i].amount,
                            width: 18,
                            color: i == trend.length - 1 ? t.lime : t.cobalt,
                            borderSide: BorderSide(color: t.line, width: 1),
                            borderRadius: BorderRadius.zero,
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  static String _compactCurrency(double v) {
    if (v >= 1000) {
      return '\$${(v / 1000).toStringAsFixed(v >= 10000 ? 0 : 1)}k';
    }
    return '\$${v.toStringAsFixed(0)}';
  }
}

class ExpenseCategoryBreakdownCard extends StatelessWidget {
  final List<CategorySpend> categories;
  final double total;
  final NumberFormat currency;
  const ExpenseCategoryBreakdownCard({
    super.key,
    required this.categories,
    required this.total,
    required this.currency,
  });

  List<Color> _palette(TerminalThemeContext t) => [
    t.lime,
    t.cobalt,
    t.orange,
    t.error,
    t.muted,
  ];

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final colors = _palette(t);
    final pct = NumberFormat.percentPattern();
    final maxAmount = categories.fold<double>(
      0,
      (m, c) => c.amount > m ? c.amount : m,
    );

    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TerminalSectionBar(
            title: 'By category',
            subtitle: 'Where the money goes in this period',
            trailing: currency.format(total),
            accent: t.lime,
          ),
          const SizedBox(height: 14),
          if (categories.isEmpty)
            Text(
              'No categorised expenses yet',
              style: t.mono(size: 11, weight: FontWeight.w500, color: t.muted),
            )
          else ...[
            if (total > 0) ...[
              Container(
                height: 18,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: t.panel,
                  border: Border.all(color: t.line, width: 1),
                ),
                child: Row(
                  children: [
                    for (var i = 0; i < categories.length; i++)
                      if (categories[i].amount > 0)
                        Expanded(
                          flex: ((categories[i].amount / total) * 1000)
                              .round()
                              .clamp(1, 1000),
                          child: Container(
                            decoration: BoxDecoration(
                              color: colors[i % colors.length],
                              border: i > 0
                                  ? Border(
                                      left: BorderSide(color: t.bg, width: 1),
                                    )
                                  : null,
                            ),
                          ),
                        ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '0%',
                    style: t.mono(
                      size: 9,
                      weight: FontWeight.w600,
                      color: t.muted,
                    ),
                  ),
                  Text(
                    '50%',
                    style: t.mono(
                      size: 9,
                      weight: FontWeight.w600,
                      color: t.muted,
                    ),
                  ),
                  Text(
                    '100%',
                    style: t.mono(
                      size: 9,
                      weight: FontWeight.w600,
                      color: t.muted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
            ],
            ...categories.asMap().entries.map((entry) {
              final i = entry.key;
              final c = entry.value;
              final color = colors[i % colors.length];
              final share = total > 0 ? c.amount / total : 0.0;
              final bar = maxAmount > 0 ? c.amount / maxAmount : 0.0;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(width: 8, height: 8, color: color),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            c.category,
                            style: t.display(
                              size: 13,
                              weight: FontWeight.w700,
                              color: t.text,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${currency.format(c.amount)} · ${pct.format(share)}',
                          style: t
                              .mono(
                                size: 10.5,
                                weight: FontWeight.w700,
                                color: color,
                              )
                              .copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TerminalProgressBar(value: bar, color: color, height: 7),
                    const SizedBox(height: 4),
                    Text(
                      '${c.count} expense${c.count == 1 ? '' : 's'}',
                      style: t.mono(
                        size: 9.5,
                        weight: FontWeight.w500,
                        color: t.muted,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

class _InsightsCard extends StatelessWidget {
  final ExpenseAnalytics analytics;
  final bool isAdmin;
  final NumberFormat currency;
  final VoidCallback onOpenReports;
  const _InsightsCard({
    required this.analytics,
    required this.isAdmin,
    required this.currency,
    required this.onOpenReports,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final s = analytics.summary;
    final receiptsTotal = s.withReceiptsCount + s.missingReceiptsCount;
    final coverage = receiptsTotal > 0
        ? s.withReceiptsCount / receiptsTotal
        : 0.0;
    final pct = NumberFormat.percentPattern();

    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TerminalSectionBar(
            title: 'Insights',
            subtitle: 'Receipts, people and recurring commitments',
            accent: t.lime,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Receipt coverage',
                  style: t.display(
                    size: 13,
                    weight: FontWeight.w700,
                    color: t.text,
                  ),
                ),
              ),
              Text(
                '${s.withReceiptsCount}/$receiptsTotal · ${pct.format(coverage)}',
                style: t
                    .mono(size: 10.5, weight: FontWeight.w700, color: t.lime)
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          TerminalProgressBar(
            value: coverage,
            color: s.missingReceiptsCount > 0 ? t.orange : t.lime,
            height: 8,
          ),
          if (s.missingReceiptsCount > 0) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: t.error.withValues(alpha: t.isLight ? 0.08 : 0.14),
                border: Border.all(color: t.error, width: 1),
              ),
              child: Text(
                '${s.missingReceiptsCount} expense${s.missingReceiptsCount == 1 ? '' : 's'} missing a receipt',
                style: t.mono(
                  size: 10,
                  weight: FontWeight.w700,
                  color: t.error,
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          Divider(color: t.line, height: 1, thickness: 1),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(Icons.autorenew, size: 16, color: t.cobalt),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  analytics.recurring.active > 0
                      ? '${analytics.recurring.active} active recurring · ${currency.format(analytics.recurring.monthlyAmount)}/mo'
                      : 'No active recurring expenses',
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w600,
                    color: t.text,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          if (isAdmin && analytics.topSubmitters.isNotEmpty) ...[
            const SizedBox(height: 14),
            Divider(color: t.line, height: 1, thickness: 1),
            const SizedBox(height: 12),
            Text(
              'Top submitters',
              style: t.display(
                size: 13,
                weight: FontWeight.w700,
                color: t.text,
              ),
            ),
            const SizedBox(height: 8),
            ...analytics.topSubmitters.map(
              (sub) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Container(width: 3, height: 18, color: t.cobalt),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        sub.email,
                        style: t.mono(
                          size: 11,
                          weight: FontWeight.w600,
                          color: t.text,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${currency.format(sub.amount)} · ${sub.count}',
                      style: t
                          .mono(
                            size: 10.5,
                            weight: FontWeight.w700,
                            color: t.muted,
                          )
                          .copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (isAdmin && analytics.clients.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'By client',
              style: t.display(
                size: 13,
                weight: FontWeight.w700,
                color: t.text,
              ),
            ),
            const SizedBox(height: 8),
            ...analytics.clients.map(
              (c) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Container(width: 3, height: 18, color: t.lime),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        c.clientName,
                        style: t.mono(
                          size: 11,
                          weight: FontWeight.w600,
                          color: t.text,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${currency.format(c.amount)} · ${c.count}',
                      style: t
                          .mono(
                            size: 10.5,
                            weight: FontWeight.w700,
                            color: t.muted,
                          )
                          .copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          TerminalActionButton(
            label: 'Open reports',
            icon: Icons.bar_chart_outlined,
            outlined: true,
            height: 38,
            uppercase: false,
            onPressed: onOpenReports,
          ),
        ],
      ),
    );
  }
}

class _QuickActionsCard extends StatelessWidget {
  final bool isAdmin;
  final VoidCallback onOpenAdd;
  final VoidCallback onOpenApprovals;
  final VoidCallback onOpenReports;
  const _QuickActionsCard({
    required this.isAdmin,
    required this.onOpenAdd,
    required this.onOpenApprovals,
    required this.onOpenReports,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TerminalSectionBar(title: 'Quick actions', accent: t.lime),
          const SizedBox(height: 12),
          _QuickActionRow(
            title: 'Add expense',
            subtitle: 'Log a receipt, cab fare or supplies',
            icon: Icons.add_circle_outline,
            color: t.lime,
            onTap: onOpenAdd,
          ),
          if (isAdmin) ...[
            const SizedBox(height: 8),
            _QuickActionRow(
              title: 'Approvals',
              subtitle: 'Review pending expense claims',
              icon: Icons.approval_outlined,
              color: t.orange,
              onTap: onOpenApprovals,
            ),
          ],
          const SizedBox(height: 8),
          _QuickActionRow(
            title: 'Reports',
            subtitle: 'Category split, trend and CSV export',
            icon: Icons.bar_chart_outlined,
            color: t.cobalt,
            onTap: onOpenReports,
          ),
        ],
      ),
    );
  }
}

class _QuickActionRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _QuickActionRow({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: t.isLight ? 0.08 : 0.1),
            border: Border.all(color: t.line, width: 1),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color,
                  border: Border.all(color: t.line, width: 1),
                ),
                child: Icon(icon, color: terminalInkOn(color), size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: t.display(
                        size: 13,
                        weight: FontWeight.w800,
                        color: t.text,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      subtitle,
                      style: t.mono(
                        size: 10,
                        weight: FontWeight.w500,
                        color: t.muted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward, size: 16, color: t.muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentExpensesSection extends StatelessWidget {
  final List<ExpenseModel> expenses;
  final NumberFormat currency;
  final VoidCallback onOpenList;
  final void Function(ExpenseModel expense) onOpenDetail;
  const _RecentExpensesSection({
    required this.expenses,
    required this.currency,
    required this.onOpenList,
    required this.onOpenDetail,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final sorted = List<ExpenseModel>.from(expenses)
      ..sort((a, b) => b.date.compareTo(a.date));
    final latest = sorted.take(5).toList();
    final dateFormat = DateFormat('dd/MM/yyyy');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: TerminalSectionBar(
                title: 'Recent transactions',
                accent: t.lime,
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              onTap: onOpenList,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: t.card,
                  border: Border.all(color: t.line, width: 1),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.list, size: 14, color: t.text),
                    const SizedBox(width: 4),
                    Text(
                      'View all',
                      style: t.mono(
                        size: 10,
                        weight: FontWeight.w700,
                        color: t.text,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (latest.isEmpty)
          TerminalPanel(
            color: t.card,
            borderColor: t.line,
            child: Text(
              'No expenses yet',
              style: t.mono(size: 11, weight: FontWeight.w500, color: t.muted),
            ),
          )
        else
          ...latest.map(
            (expense) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _RecentExpenseRow(
                expense: expense,
                currency: currency,
                dateFormat: dateFormat,
                onTap: () => onOpenDetail(expense),
              ),
            ),
          ),
      ],
    );
  }
}

class _RecentExpenseRow extends StatelessWidget {
  final ExpenseModel expense;
  final NumberFormat currency;
  final DateFormat dateFormat;
  final VoidCallback onTap;
  const _RecentExpenseRow({
    required this.expense,
    required this.currency,
    required this.dateFormat,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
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
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      expense.title,
                      style: t.display(
                        size: 13.5,
                        weight: FontWeight.w800,
                        color: t.text,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${expense.category} • ${dateFormat.format(expense.date)}',
                      style: t.mono(
                        size: 10,
                        weight: FontWeight.w500,
                        color: t.muted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    currency.format(expense.amount),
                    style: t
                        .mono(size: 13, weight: FontWeight.w800, color: t.text)
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                  const SizedBox(height: 6),
                  TerminalStatusChip(
                    label: expense.status,
                    color: statusColor,
                    showLed: true,
                    fontSize: 8.5,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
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

/// Stitch2 expense hero: sharp telemetry panel with the period total.
class _ExpenseTelemetryHero extends StatelessWidget {
  const _ExpenseTelemetryHero({
    required this.analytics,
    required this.currency,
    required this.periodLabel,
  });

  final ExpenseAnalytics? analytics;
  final NumberFormat currency;
  final String periodLabel;

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final total = analytics?.summary.totalAmount ?? 0;
    final count = analytics?.summary.totalCount ?? 0;
    return TerminalPanel(
      color: t.isLight ? t.card : TerminalTheme.darkPrimaryContainer,
      borderColor: t.lime,
      borderWidth: 1.5,
      stripeColor: t.lime,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'TOTAL EXPENSE TELEMETRY',
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w700,
                    color: t.isLight ? t.muted : t.lime.withValues(alpha: 0.85),
                    letterSpacing: 1.1,
                  ),
                ),
              ),
              TerminalStatusChip(
                label: '$count ITEMS',
                color: t.lime,
                filled: true,
                fontSize: 9,
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              currency.format(total),
              style: t
                  .mono(size: 32, weight: FontWeight.w800, color: t.lime)
                  .copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                    height: 1.0,
                  ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'PERIOD: $periodLabel • $count EXPENSES',
            style: t.mono(
              size: 10,
              weight: FontWeight.w600,
              color: t.muted,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }
}
