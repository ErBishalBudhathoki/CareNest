import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/invoice/widgets/bauhaus_date_range_picker.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../controllers/analytics_controller.dart';
import '../providers/analytics_provider.dart';
import '../widgets/bauhaus_empty_state.dart';
import '../widgets/bauhaus_loader.dart';
import '../widgets/financial_trend_chart.dart';
import '../widgets/overtime_heatmap.dart';
import '../widgets/reliability_table.dart';
import '../widgets/utilization_gauge.dart';

class AnalyticsDashboardView extends ConsumerWidget {
  const AnalyticsDashboardView({super.key});

  int _selectedPresetIndex(AnalyticsFilter filter) {
    final days = filter.endDate.difference(filter.startDate).inDays;
    final now = DateTime.now();
    final isThisWeek =
        days <= 7 &&
        now.difference(filter.endDate).inDays.abs() <= 1 &&
        filter.startDate.weekday == DateTime.monday;
    if (isThisWeek) return 0;
    if (days >= 27 &&
        days <= 31 &&
        now.difference(filter.endDate).inDays <= 1) {
      return 1;
    }
    if (filter.startDate.day == 1 &&
        filter.endDate.month == filter.startDate.month &&
        filter.endDate.year == filter.startDate.year) {
      return 2;
    }
    return 3;
  }

  String _formatCompactCurrency(double value) {
    final abs = value.abs();
    final sign = value < 0 ? '-' : '';
    if (abs >= 1000000) {
      return '$sign\$${(abs / 1000000).toStringAsFixed(1)}M';
    }
    if (abs >= 1000) {
      return '$sign\$${(abs / 1000).toStringAsFixed(1)}K';
    }
    return '$sign\$${abs.toStringAsFixed(0)}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(analyticsDateRangeProvider);
    final analyticsState = ref.watch(analyticsControllerProvider);
    final rangeLabel =
        '${DateFormat('dd/MM').format(filter.startDate)} - ${DateFormat('dd/MM').format(filter.endDate)}';

    return Theme(
      data: TerminalTheme.ambient(context),
      child: Builder(
        builder: (context) {
          final t = TerminalTheme.forContext(context);
          final data = analyticsState.value;

          final avgUtilization = data != null && data.utilization.isNotEmpty
              ? data.utilization
                        .map((u) => u.utilizationRate)
                        .reduce((a, b) => a + b) /
                    data.utilization.length
              : null;
          final utilPct = avgUtilization == null
              ? 'N/A'
              : '${(avgUtilization <= 1 ? avgUtilization * 100 : avgUtilization).toStringAsFixed(0)}%';

          final totalRevenue = data != null && data.financials.isNotEmpty
              ? data.financials.map((f) => f.revenue).reduce((a, b) => a + b)
              : null;
          final totalLabor = data != null && data.financials.isNotEmpty
              ? data.financials.map((f) => f.laborCost).reduce((a, b) => a + b)
              : 0.0;
          final revenueDetail = totalRevenue != null && totalLabor > 0
              ? 'COST ${_formatCompactCurrency(totalLabor)}'
              : 'PERIOD TOTAL';

          final totalScheduled = data != null && data.reliability.isNotEmpty
              ? data.reliability
                    .map((r) => r.totalScheduled)
                    .reduce((a, b) => a + b)
              : null;
          final totalFilled = data != null && data.reliability.isNotEmpty
              ? data.reliability
                    .map((r) => r.filledShifts)
                    .reduce((a, b) => a + b)
              : 0;
          final fillDetail = totalScheduled != null && totalScheduled > 0
              ? '${((totalFilled / totalScheduled) * 100).toStringAsFixed(0)}% FILLED'
              : 'NO SHIFT DATA';

          return Scaffold(
            backgroundColor: t.bg,
            appBar: TerminalAppBar(
              title: 'WORKFORCE ANALYTICS',
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: t.onPrimary, width: 1.5),
                      ),
                      child: Text(
                        'NDIS // LIVE',
                        style: t.mono(
                          size: 9.5,
                          weight: FontWeight.w800,
                          color: t.onPrimary,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            body: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TerminalFilterBar(
                          labels: const ['7D', '30D', 'LAST MO', 'RANGE'],
                          selectedIndex: _selectedPresetIndex(filter),
                          onSelected: (index) {
                            final notifier = ref.read(
                              analyticsControllerProvider.notifier,
                            );
                            if (index == 0) {
                              notifier.setPresetFilter('This Week');
                            } else if (index == 1) {
                              notifier.setPresetFilter('30D');
                            } else if (index == 2) {
                              notifier.setPresetFilter('Last Month');
                            } else {
                              _showFilterOptions(context, ref, filter);
                            }
                          },
                        ),
                        const SizedBox(height: 12),
                        TerminalContextBanner(
                          label: 'Monitoring period',
                          title: rangeLabel,
                          subtitle: 'Workforce telemetry & billing performance',
                          trailing: _DateFilterButton(
                            currentRange: rangeLabel,
                            onTap: () =>
                                _showFilterOptions(context, ref, filter),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TerminalKpiTile(
                                label: 'UTILISATION',
                                value: utilPct,
                                detail: data != null
                                    ? '${data.utilization.length} STAFF'
                                    : 'LOADING',
                                accent: t.lime,
                                valueColor: t.lime,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TerminalKpiTile(
                                label: 'REVENUE',
                                value: totalRevenue == null
                                    ? 'N/A'
                                    : _formatCompactCurrency(totalRevenue),
                                detail: revenueDetail,
                                accent: t.cobalt,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TerminalKpiTile(
                                label: 'SHIFTS',
                                value: totalScheduled == null
                                    ? 'N/A'
                                    : '$totalScheduled',
                                detail: fillDetail,
                                accent: t.orange,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        if (analyticsState.value?.hasFinancialLoss == true) ...[
                          const TerminalNoticeBanner(
                            label: 'ALERT',
                            message: 'ALERT: REVENUE BELOW LABOR COST',
                            isError: true,
                          ),
                          const SizedBox(height: 14),
                        ],
                        analyticsState.when(
                          data: (data) {
                            if (data.isEmpty) {
                              return TerminalPanel(
                                padding: const EdgeInsets.all(24),
                                child: const BauhausEmptyState(
                                  message: 'No data for this period',
                                ),
                              );
                            }
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                TerminalSectionBar(
                                  title: 'Financial Trend',
                                  trailing: rangeLabel,
                                  accent: t.lime,
                                ),
                                const SizedBox(height: 8),
                                FinancialTrendChart(metrics: data.financials),
                                const SizedBox(height: 16),
                                LayoutBuilder(
                                  builder: (context, constraints) {
                                    final overtimeSection = Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        TerminalSectionBar(
                                          title: 'Overtime',
                                          trailing:
                                              '${data.overtime.length} STAFF',
                                          accent: t.orange,
                                        ),
                                        const SizedBox(height: 8),
                                        OvertimeHeatmap(metrics: data.overtime),
                                      ],
                                    );
                                    final utilizationSection = Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        TerminalSectionBar(
                                          title: 'Utilization',
                                          trailing: utilPct,
                                          accent: t.cobalt,
                                        ),
                                        const SizedBox(height: 8),
                                        UtilizationGauge(
                                          metrics: data.utilization,
                                        ),
                                      ],
                                    );

                                    if (constraints.maxWidth < 800) {
                                      return Column(
                                        children: [
                                          overtimeSection,
                                          const SizedBox(height: 16),
                                          utilizationSection,
                                        ],
                                      );
                                    }
                                    return Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(child: overtimeSection),
                                        const SizedBox(width: 14),
                                        Expanded(child: utilizationSection),
                                      ],
                                    );
                                  },
                                ),
                                const SizedBox(height: 16),
                                TerminalSectionBar(
                                  title: 'Reliability',
                                  trailing: '${data.reliability.length} STAFF',
                                  accent: t.lime,
                                ),
                                const SizedBox(height: 8),
                                ReliabilityTable(metrics: data.reliability),
                                const SizedBox(height: 28),
                              ],
                            );
                          },
                          loading: () => const SizedBox(
                            height: 360,
                            child: Center(child: BauhausLoader(size: 56)),
                          ),
                          error: (e, s) => _ErrorBlock(error: e.toString()),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showFilterOptions(
    BuildContext context,
    WidgetRef ref,
    AnalyticsFilter currentFilter,
  ) {
    final t = TerminalTheme.forContext(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: t.panel,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      builder: (sheetContext) => Theme(
        data: TerminalTheme.ambient(sheetContext),
        child: Container(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            20 + MediaQuery.of(sheetContext).padding.bottom,
          ),
          decoration: BoxDecoration(
            color: t.panel,
            border: Border(top: BorderSide(color: t.lime, width: 2)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TerminalSectionBar(
                title: 'SELECT PERIOD',
                trailing: 'PRESETS',
                accent: t.lime,
              ),
              const SizedBox(height: 16),
              _FilterOption(
                label: 'This Week',
                onTap: () {
                  ref
                      .read(analyticsControllerProvider.notifier)
                      .setPresetFilter('This Week');
                  Navigator.pop(sheetContext);
                },
              ),
              const SizedBox(height: 10),
              _FilterOption(
                label: 'Last Month',
                onTap: () {
                  ref
                      .read(analyticsControllerProvider.notifier)
                      .setPresetFilter('Last Month');
                  Navigator.pop(sheetContext);
                },
              ),
              const SizedBox(height: 10),
              _FilterOption(
                label: 'Custom Range',
                onTap: () async {
                  Navigator.pop(sheetContext);
                  final picked = await showBauhausDateRangePicker(
                    context: context,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                    initialStart: currentFilter.startDate,
                    initialEnd: currentFilter.endDate,
                  );
                  if (picked != null) {
                    ref
                        .read(analyticsControllerProvider.notifier)
                        .updateDateFilter(picked);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterOption extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _FilterOption({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return Material(
      color: t.card,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
          decoration: BoxDecoration(
            border: Border.all(color: t.line, width: 1.5),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: t.display(
                  size: 14,
                  weight: FontWeight.w800,
                  color: t.text,
                ),
              ),
              Icon(Icons.arrow_forward, size: 18, color: t.lime),
            ],
          ),
        ),
      ),
    );
  }
}

class _DateFilterButton extends StatelessWidget {
  final String currentRange;
  final VoidCallback onTap;

  const _DateFilterButton({required this.currentRange, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return Material(
      color: t.panel,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            border: Border.all(color: t.lime, width: 1.5),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.calendar_today, size: 13, color: t.lime),
              const SizedBox(width: 6),
              Text(
                'FILTER',
                style: t.mono(
                  size: 10,
                  weight: FontWeight.w800,
                  color: t.text,
                  letterSpacing: 0.7,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorBlock extends StatelessWidget {
  final String error;
  const _ErrorBlock({required this.error});

  @override
  Widget build(BuildContext context) {
    return TerminalNoticeBanner(
      label: 'ERROR',
      message: 'Error loading data: $error',
      isError: true,
    );
  }
}
