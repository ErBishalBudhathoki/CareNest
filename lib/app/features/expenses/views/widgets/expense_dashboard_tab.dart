import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:carenest/app/features/expenses/models/expense_model.dart';
import 'package:carenest/app/features/expenses/models/expense_analytics_model.dart';
import 'package:carenest/app/features/expenses/providers/expense_provider.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';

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
        return (DateTime(n.year, n.month, n.day).subtract(const Duration(days: 29)), end);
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
    final state = ref.watch(expenseProvider);
    final analytics = state.analytics;
    final currency = NumberFormat.currency(symbol: '\$');
    final loading = state.analyticsLoading && analytics == null;

    if (loading) {
      return const Center(
        child: CircularProgressIndicator(color: BauhausDesign.primary),
      );
    }

    final empty =
        analytics == null ||
        (analytics.summary.totalCount == 0 && state.expenses.isEmpty);

    return RefreshIndicator(
      onRefresh: () async => onRefresh(),
      child: ListView(
        padding: EdgeInsets.only(
          left: BauhausDesign.space4,
          right: BauhausDesign.space4,
          top: BauhausDesign.space4,
          bottom: MediaQuery.of(context).padding.bottom + 96,
        ),
        children: [
          ExpensePeriodSelector(period: period, onChanged: onPeriodChanged),
          if (state.analyticsError != null) ...[
            const SizedBox(height: BauhausDesign.space3),
            _NoticeBanner(message: state.analyticsError!, onRetry: onRefresh),
          ],
          const SizedBox(height: BauhausDesign.space4),
          if (empty)
            _EmptyDashboard(isAdmin: isAdmin, onOpenAdd: onOpenAdd)
          else ...[
            _KpiGrid(
              analytics: analytics,
              isAdmin: isAdmin,
              currency: currency,
            ),
            if (isAdmin && analytics.approvals.pendingCount > 0) ...[
              const SizedBox(height: BauhausDesign.space4),
              _ApprovalsSnapshotCard(
                snapshot: analytics.approvals,
                currency: currency,
                onOpenApprovals: onOpenApprovals,
                onApprove: (e) => onApprove(e),
                onReject: (e) => onReject(e),
              ),
            ],
            const SizedBox(height: BauhausDesign.space4),
            ExpenseSpendTrendCard(trend: analytics.trend, currency: currency),
            const SizedBox(height: BauhausDesign.space4),
            ExpenseCategoryBreakdownCard(
              categories: analytics.categories,
              total: analytics.summary.totalAmount,
              currency: currency,
            ),
            const SizedBox(height: BauhausDesign.space4),
            _InsightsCard(
              analytics: analytics,
              isAdmin: isAdmin,
              currency: currency,
              onOpenReports: onOpenReports,
            ),
            const SizedBox(height: BauhausDesign.space4),
            _QuickActionsCard(
              isAdmin: isAdmin,
              onOpenAdd: onOpenAdd,
              onOpenApprovals: onOpenApprovals,
              onOpenReports: onOpenReports,
            ),
          ],
          const SizedBox(height: BauhausDesign.space4),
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

class _BauhausPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const _BauhausPanel({
    required this.child,
    this.padding = const EdgeInsets.all(BauhausDesign.space4),
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border.all(color: scheme.outline, width: 2),
        boxShadow: [
          BoxShadow(color: scheme.outline.withValues(alpha: 0.35), offset: const Offset(4, 4)),
        ],
      ),
      child: child,
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? action;
  const _SectionTitle({required this.title, this.subtitle, this.action});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title.toUpperCase(),
                style: BauhausDesign.getTextTheme(context).titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: scheme.onSurface,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: BauhausDesign.getTextTheme(context).bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (action != null) action!,
      ],
    );
  }
}

class ExpensePeriodSelector extends StatelessWidget {
  final ExpensePeriod period;
  final ValueChanged<ExpensePeriod> onChanged;
  const ExpensePeriodSelector({super.key, required this.period, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: ExpensePeriod.values.map((p) {
          final selected = p == period;
          return Padding(
            padding: const EdgeInsets.only(right: BauhausDesign.space2),
            child: InkWell(
              onTap: () => onChanged(p),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: selected ? BauhausDesign.primary : scheme.surface,
                  border: Border.all(color: scheme.outline, width: 2),
                ),
                child: Text(
                  p.label,
                  style: BauhausDesign.getTextTheme(context).labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: selected
                        ? scheme.onPrimary
                        : scheme.onSurfaceVariant,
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
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: BauhausDesign.error.withValues(alpha: 0.12),
        border: Border.all(color: BauhausDesign.error, width: 2),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: BauhausDesign.error, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: BauhausDesign.getTextTheme(context).bodySmall?.copyWith(
                color: scheme.onSurface,
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: Text('Retry', style: TextStyle(color: scheme.onSurface)),
          ),
        ],
      ),
    );
  }
}

class _EmptyDashboard extends StatelessWidget {
  final bool isAdmin;
  final VoidCallback onOpenAdd;
  const _EmptyDashboard({required this.isAdmin, required this.onOpenAdd});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return _BauhausPanel(
      padding: const EdgeInsets.all(BauhausDesign.space6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: BauhausDesign.primary,
              border: Border.all(color: scheme.outline, width: 2),
            ),
            child: Icon(Icons.receipt_long_outlined, color: scheme.onPrimary, size: 28),
          ),
          const SizedBox(height: BauhausDesign.space4),
          Text(
            'No expenses in this period',
            style: BauhausDesign.getTextTheme(context).titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: BauhausDesign.space2),
          Text(
            isAdmin
                ? 'Add an expense or pick a wider period to see organisation spend, approvals and trends.'
                : 'Log an expense with its receipt — cab fares, supplies, parking — and track its approval and reimbursement here.',
            style: BauhausDesign.getTextTheme(context).bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: BauhausDesign.space4),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: BauhausDesign.primary,
                foregroundColor: scheme.onPrimary,
                shape: const RoundedRectangleBorder(),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: onOpenAdd,
              icon: const Icon(Icons.add),
              label: Text(
                'Add expense',
                style: BauhausDesign.getTextTheme(context).labelLarge?.copyWith(
                  color: scheme.onPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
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
  const _KpiGrid({required this.analytics, required this.isAdmin, required this.currency});

  @override
  Widget build(BuildContext context) {
    final s = analytics.summary;
    final tiles = <_KpiData>[
      _KpiData(
        label: isAdmin ? 'Total spend' : 'My spend',
        value: currency.format(s.totalAmount),
        caption: '${s.totalCount} expense${s.totalCount == 1 ? '' : 's'}',
        icon: Icons.account_balance_wallet_outlined,
        accent: BauhausDesign.info,
      ),
      _KpiData(
        label: 'Pending approval',
        value: currency.format(s.pendingAmount),
        caption: '${s.pendingCount} waiting',
        icon: Icons.hourglass_bottom_rounded,
        accent: BauhausDesign.warning,
      ),
      _KpiData(
        label: 'Approved',
        value: currency.format(s.approvedAmount),
        caption: '${s.approvedCount} approved',
        icon: Icons.check_circle_outline,
        accent: BauhausDesign.success,
      ),
      _KpiData(
        label: 'Rejected',
        value: currency.format(s.rejectedAmount),
        caption: '${s.rejectedCount} rejected',
        icon: Icons.cancel_outlined,
        accent: BauhausDesign.error,
      ),
      _KpiData(
        label: 'Reimbursable',
        value: currency.format(s.reimbursableAmount),
        caption: 'to be paid back',
        icon: Icons.payments_outlined,
        accent: BauhausDesign.secondary,
      ),
      _KpiData(
        label: 'Average expense',
        value: currency.format(s.averageAmount),
        caption: 'per expense',
        icon: Icons.analytics_outlined,
        accent: BauhausDesign.primary,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = BauhausDesign.space3;
        final columns = constraints.maxWidth >= 720 ? 3 : 2;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: tiles
              .map((t) => SizedBox(width: width, child: _KpiTile(data: t)))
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
  const _KpiData({
    required this.label,
    required this.value,
    required this.caption,
    required this.icon,
    required this.accent,
  });
}

class _KpiTile extends StatelessWidget {
  final _KpiData data;
  const _KpiTile({required this.data});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isYellow = data.accent == BauhausDesign.primary;
    final onAccent = isYellow ? BauhausDesign.textDark : scheme.onPrimary;
    return _BauhausPanel(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: data.accent,
                  border: Border.all(color: scheme.outline, width: 2),
                ),
                child: Icon(data.icon, size: 18, color: onAccent),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  data.label,
                  style: BauhausDesign.getTextTheme(context).labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurfaceVariant,
                    letterSpacing: 0.4,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              data.value,
              style: BauhausDesign.getTextTheme(context).headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: scheme.onSurface,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            data.caption,
            style: BauhausDesign.getTextTheme(context).bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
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
    final scheme = Theme.of(context).colorScheme;
    final oldest = snapshot.oldestPending;
    final dateFormat = DateFormat('dd MMM');
    return _BauhausPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionTitle(
            title: 'Approvals waiting',
            subtitle:
                '${snapshot.pendingCount} expense${snapshot.pendingCount == 1 ? '' : 's'} · ${currency.format(snapshot.pendingAmount)}',
            action: TextButton(
              onPressed: onOpenApprovals,
              child: Text('Open queue', style: TextStyle(color: scheme.onSurface)),
            ),
          ),
          if (oldest != null) ...[
            const SizedBox(height: BauhausDesign.space3),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: BauhausDesign.warning.withValues(alpha: 0.16),
                border: Border.all(color: scheme.outline, width: 1.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Oldest waiting',
                    style: BauhausDesign.getTextTheme(context).labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              oldest.description,
                              style: BauhausDesign.getTextTheme(context).labelLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: scheme.onSurface,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${oldest.submittedBy}'
                              '${oldest.expenseDate != null ? ' · ${dateFormat.format(oldest.expenseDate!)}' : ''}',
                              style: BauhausDesign.getTextTheme(context).bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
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
                        style: BauhausDesign.getTextTheme(context).titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: scheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _MiniActionButton(
                          label: 'Approve',
                          icon: Icons.check,
                          color: BauhausDesign.success,
                          onTap: () => onApprove(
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
                        child: _MiniActionButton(
                          label: 'Reject',
                          icon: Icons.close,
                          color: BauhausDesign.error,
                          onTap: () => onReject(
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

class _MiniActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _MiniActionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: color,
          border: Border.all(color: scheme.outline, width: 2),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: scheme.onPrimary),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: BauhausDesign.getTextTheme(context).labelMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: scheme.onPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ExpenseSpendTrendCard extends StatelessWidget {
  final List<MonthlySpend> trend;
  final NumberFormat currency;
  const ExpenseSpendTrendCard({super.key, required this.trend, required this.currency});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hasData = trend.any((t) => t.amount > 0);
    final maxAmount = trend.fold<double>(0, (m, t) => t.amount > m ? t.amount : m);
    final maxY = maxAmount <= 0 ? 10.0 : maxAmount * 1.25;
    final monthFmt = DateFormat('MMM');

    return _BauhausPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(
            title: 'Spend trend',
            subtitle: 'Monthly total, last 6 months',
          ),
          const SizedBox(height: BauhausDesign.space4),
          if (!hasData)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  'No spend recorded in the last 6 months',
                  style: BauhausDesign.getTextTheme(context).bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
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
                    getDrawingHorizontalLine: (v) => FlLine(
                      color: scheme.outlineVariant.withValues(alpha: 0.4),
                      strokeWidth: 1,
                    ),
                  ),
                  borderData: FlBorderData(
                    show: true,
                    border: Border(
                      left: BorderSide(color: scheme.outline, width: 2),
                      bottom: BorderSide(color: scheme.outline, width: 2),
                    ),
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 44,
                        getTitlesWidget: (value, meta) {
                          if (value == 0) return const SizedBox.shrink();
                          return Text(
                            _compactCurrency(value),
                            style: BauhausDesign.getTextTheme(context).labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                              fontSize: 9,
                            ),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 26,
                        getTitlesWidget: (value, meta) {
                          final i = value.toInt();
                          if (i < 0 || i >= trend.length) return const SizedBox.shrink();
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              monthFmt.format(trend[i].date),
                              style: BauhausDesign.getTextTheme(context).labelSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipColor: (_) => scheme.inverseSurface,
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        final item = trend[group.x];
                        return BarTooltipItem(
                          '${monthFmt.format(item.date)}: ${currency.format(item.amount)}',
                          TextStyle(color: scheme.onInverseSurface, fontWeight: FontWeight.w700, fontSize: 11),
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
                            color: i == trend.length - 1
                                ? BauhausDesign.primary
                                : scheme.primary.withValues(alpha: 0.55),
                            borderSide: BorderSide(color: scheme.outline, width: 1.5),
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
    if (v >= 1000) return '\$${(v / 1000).toStringAsFixed(v >= 10000 ? 0 : 1)}k';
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

  static const List<Color> _palette = [
    Color(0xFF1D4ED8),
    Color(0xFF028090),
    Color(0xFFE63946),
    Color(0xFF7C3AED),
    Color(0xFF0F766E),
    Color(0xFFB45309),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final pct = NumberFormat.percentPattern();
    final maxAmount = categories.fold<double>(0, (m, c) => c.amount > m ? c.amount : m);

    return _BauhausPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(
            title: 'By category',
            subtitle: 'Where the money goes in this period',
          ),
          const SizedBox(height: BauhausDesign.space3),
          if (categories.isEmpty)
            Text(
              'No categorised expenses yet',
              style: BauhausDesign.getTextTheme(context).bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            )
          else
            ...categories.asMap().entries.map((entry) {
              final i = entry.key;
              final c = entry.value;
              final share = total > 0 ? c.amount / total : 0.0;
              final bar = maxAmount > 0 ? c.amount / maxAmount : 0.0;
              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            c.category,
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
                          '${currency.format(c.amount)} · ${pct.format(share)}',
                          style: BauhausDesign.getTextTheme(context).labelMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Container(
                      height: 14,
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHighest,
                        border: Border.all(color: scheme.outline, width: 1.5),
                      ),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: bar.clamp(0.0, 1.0),
                        child: Container(
                          color: _palette[i % _palette.length],
                        ),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${c.count} expense${c.count == 1 ? '' : 's'}',
                      style: BauhausDesign.getTextTheme(context).labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              );
            }),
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
    final scheme = Theme.of(context).colorScheme;
    final s = analytics.summary;
    final receiptsTotal = s.withReceiptsCount + s.missingReceiptsCount;
    final coverage = receiptsTotal > 0 ? s.withReceiptsCount / receiptsTotal : 0.0;
    final pct = NumberFormat.percentPattern();

    return _BauhausPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(
            title: 'Insights',
            subtitle: 'Receipts, people and recurring commitments',
          ),
          const SizedBox(height: BauhausDesign.space3),
          // Receipt coverage
          Row(
            children: [
              Expanded(
                child: Text(
                  'Receipt coverage',
                  style: BauhausDesign.getTextTheme(context).labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
              ),
              Text(
                '${s.withReceiptsCount}/$receiptsTotal · ${pct.format(coverage)}',
                style: BauhausDesign.getTextTheme(context).labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            height: 12,
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              border: Border.all(color: scheme.outline, width: 1.5),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: coverage.clamp(0.0, 1.0),
              child: Container(color: BauhausDesign.success),
            ),
          ),
          if (s.missingReceiptsCount > 0) ...[
            const SizedBox(height: 6),
            Text(
              '${s.missingReceiptsCount} expense${s.missingReceiptsCount == 1 ? '' : 's'} missing a receipt',
              style: BauhausDesign.getTextTheme(context).labelSmall?.copyWith(
                color: BauhausDesign.error,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: BauhausDesign.space4),
          // Recurring
          Row(
            children: [
              Icon(Icons.autorenew, size: 18, color: scheme.onSurfaceVariant),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  analytics.recurring.active > 0
                      ? '${analytics.recurring.active} active recurring · ${currency.format(analytics.recurring.monthlyAmount)}/mo'
                      : 'No active recurring expenses',
                  style: BauhausDesign.getTextTheme(context).bodyMedium?.copyWith(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          if (isAdmin && analytics.topSubmitters.isNotEmpty) ...[
            const SizedBox(height: BauhausDesign.space4),
            Text(
              'Top submitters',
              style: BauhausDesign.getTextTheme(context).labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            ...analytics.topSubmitters.map(
              (t) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        t.email,
                        style: BauhausDesign.getTextTheme(context).bodyMedium?.copyWith(
                          color: scheme.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${currency.format(t.amount)} · ${t.count}',
                      style: BauhausDesign.getTextTheme(context).labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (isAdmin && analytics.clients.isNotEmpty) ...[
            const SizedBox(height: BauhausDesign.space2),
            Text(
              'By client',
              style: BauhausDesign.getTextTheme(context).labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            ...analytics.clients.map(
              (c) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        c.clientName,
                        style: BauhausDesign.getTextTheme(context).bodyMedium?.copyWith(
                          color: scheme.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${currency.format(c.amount)} · ${c.count}',
                      style: BauhausDesign.getTextTheme(context).labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: BauhausDesign.space2),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: onOpenReports,
              icon: Icon(Icons.bar_chart_outlined, color: scheme.onSurface, size: 18),
              label: Text(
                'Open reports',
                style: BauhausDesign.getTextTheme(context).labelLarge?.copyWith(
                  color: scheme.onSurface,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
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
    return _BauhausPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(title: 'Quick actions'),
          const SizedBox(height: BauhausDesign.space3),
          _QuickActionRow(
            title: 'Add expense',
            subtitle: 'Log a receipt, cab fare or supplies',
            icon: Icons.add_circle_outline,
            color: BauhausDesign.success,
            onTap: onOpenAdd,
          ),
          if (isAdmin) ...[
            const SizedBox(height: BauhausDesign.space2),
            _QuickActionRow(
              title: 'Approvals',
              subtitle: 'Review pending expense claims',
              icon: Icons.approval_outlined,
              color: BauhausDesign.warning,
              onTap: onOpenApprovals,
            ),
          ],
          const SizedBox(height: BauhausDesign.space2),
          _QuickActionRow(
            title: 'Reports',
            subtitle: 'Category split, trend and CSV export',
            icon: Icons.bar_chart_outlined,
            color: BauhausDesign.info,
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
    final scheme = Theme.of(context).colorScheme;
    final isYellow = color == BauhausDesign.warning || color == BauhausDesign.primary;
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          border: Border.all(color: scheme.outline, width: 1.5),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color,
                border: Border.all(color: scheme.outline, width: 1.5),
              ),
              child: Icon(icon, color: isYellow ? BauhausDesign.textDark : scheme.onPrimary, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: BauhausDesign.getTextTheme(context).labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    subtitle,
                    style: BauhausDesign.getTextTheme(context).bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, size: 14, color: scheme.onSurfaceVariant),
          ],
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
    final scheme = Theme.of(context).colorScheme;
    final sorted = List<ExpenseModel>.from(expenses)
      ..sort((a, b) => b.date.compareTo(a.date));
    final latest = sorted.take(5).toList();
    final dateFormat = DateFormat('dd/MM/yyyy');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                'Recent Expenses',
                style: BauhausDesign.getTextTheme(context).headlineSmall,
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ),
            const SizedBox(width: BauhausDesign.space2),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TextButton.icon(
                onPressed: onOpenList,
                icon: Icon(Icons.list, size: 18, color: scheme.onSurface),
                label: Text(
                  'View all',
                  style: BauhausDesign.getTextTheme(context).labelLarge?.copyWith(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (latest.isEmpty)
          _BauhausPanel(
            child: Text(
              'No expenses yet',
              style: BauhausDesign.getTextTheme(context).bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          )
        else
          ...latest.map(
            (expense) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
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
    final scheme = Theme.of(context).colorScheme;
    final statusColor = switch (expense.status.toLowerCase()) {
      'approved' => BauhausDesign.success,
      'rejected' => BauhausDesign.error,
      _ => BauhausDesign.warning,
    };
    return InkWell(
      onTap: onTap,
      child: _BauhausPanel(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    expense.title,
                    style: BauhausDesign.getTextTheme(context).labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${expense.category} • ${dateFormat.format(expense.date)}',
                    style: BauhausDesign.getTextTheme(context).bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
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
                  style: BauhausDesign.getTextTheme(context).labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 6),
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
              ],
            ),
          ],
        ),
      ),
    );
  }
}
