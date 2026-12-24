import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import '../controllers/analytics_controller.dart';
import '../providers/analytics_provider.dart';
import '../widgets/bauhaus_container.dart';
import '../widgets/financial_trend_chart.dart';
import '../widgets/overtime_heatmap.dart';
import '../widgets/utilization_gauge.dart';
import '../widgets/reliability_table.dart';
import '../widgets/bauhaus_loader.dart';
import '../widgets/bauhaus_empty_state.dart';
import 'package:carenest/app/features/invoice/widgets/bauhaus_date_range_picker.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

class AnalyticsDashboardView extends ConsumerWidget {
  const AnalyticsDashboardView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(analyticsDateRangeProvider);
    final analyticsState = ref.watch(analyticsControllerProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(
          'WORKFORCE ANALYTICS',
          style: TerminalTheme.textTheme(context).titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: Theme.of(context).colorScheme.onPrimary,
          ),
        ),
        centerTitle: true,
        backgroundColor: TerminalTheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        elevation: 0,
        shape: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.onSurface,
            width: 2,
          ),
        ),
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _DashboardStatusStrip(
                    activeLabel:
                        '${DateFormat('dd/MM').format(filter.startDate)} - ${DateFormat('dd/MM').format(filter.endDate)}',
                  ),
                  const SizedBox(height: BauhausDesign.space3),
                  Container(
                    padding: const EdgeInsets.all(BauhausDesign.space3),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(
                        BauhausDesign.radiusSm,
                      ),
                      border: Border.all(
                        color: Theme.of(context).colorScheme.outline,
                        width: 2,
                      ),
                      boxShadow: const [BauhausDesign.shadowHardSm],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          'PERIOD:',
                          style: TerminalTheme.textTheme(context).labelMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w900,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                        ),
                        const SizedBox(width: 8),
                        _DateFilterButton(
                          currentRange:
                              '${DateFormat('dd/MM').format(filter.startDate)} - ${DateFormat('dd/MM').format(filter.endDate)}',
                          onTap: () => _showFilterOptions(context, ref, filter),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (analyticsState.value?.hasFinancialLoss == true)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16.0),
                      child: Container(
                        padding: const EdgeInsets.all(BauhausDesign.space3),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surface,
                          borderRadius: BorderRadius.circular(
                            BauhausDesign.radiusSm,
                          ),
                          border: Border.all(
                            color: TerminalTheme.error,
                            width: 2,
                          ),
                          boxShadow: const [BauhausDesign.shadowHardSm],
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.warning,
                              color: TerminalTheme.error,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'ALERT: REVENUE BELOW LABOR COST',
                                style: TerminalTheme.textTheme(context)
                                    .titleMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurface,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  analyticsState.when(
                    data: (data) {
                      if (data.isEmpty) {
                        return const BauhausEmptyState(
                          message: 'No data for this period',
                        );
                      }
                      return Column(
                        children: [
                          // BLOCK 1: FINANCIAL TREND (Full Width)
                          FinancialTrendChart(metrics: data.financials),
                          const SizedBox(height: 16),

                          // BLOCK 2 & 3: OVERTIME & UTILIZATION (Grid)
                          LayoutBuilder(
                            builder: (context, constraints) {
                              if (constraints.maxWidth < 800) {
                                return Column(
                                  children: [
                                    OvertimeHeatmap(metrics: data.overtime),
                                    const SizedBox(height: 16),
                                    UtilizationGauge(metrics: data.utilization),
                                  ],
                                );
                              } else {
                                return Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: OvertimeHeatmap(
                                        metrics: data.overtime,
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: UtilizationGauge(
                                        metrics: data.utilization,
                                      ),
                                    ),
                                  ],
                                );
                              }
                            },
                          ),
                          const SizedBox(height: 16),

                          // BLOCK 4: RELIABILITY TABLE (Full Width)
                          ReliabilityTable(metrics: data.reliability),
                          const SizedBox(height: 32),
                        ],
                      );
                    },
                    loading: () => const SizedBox(
                      height: 400,
                      child: BauhausLoader(size: 60),
                    ),
                    error: (e, s) =>
                        _ErrorBlock(error: e.toString(), height: 300),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showFilterOptions(
    BuildContext context,
    WidgetRef ref,
    AnalyticsFilter currentFilter,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          border: Border.all(
            color: Theme.of(context).colorScheme.outline,
            width: 2,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'SELECT PERIOD',
              style: TerminalTheme.textTheme(context).headlineSmall
                  ?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
            ),
            const SizedBox(height: 24),
            _FilterOption(
              label: 'This Week',
              onTap: () {
                ref
                    .read(analyticsControllerProvider.notifier)
                    .setPresetFilter('This Week');
                Navigator.pop(context);
              },
            ),
            const SizedBox(height: 12),
            _FilterOption(
              label: 'Last Month',
              onTap: () {
                ref
                    .read(analyticsControllerProvider.notifier)
                    .setPresetFilter('Last Month');
                Navigator.pop(context);
              },
            ),
            const SizedBox(height: 12),
            _FilterOption(
              label: 'Custom Range',
              onTap: () async {
                Navigator.pop(context);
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
    );
  }
}

class _DashboardStatusStrip extends StatelessWidget {
  final String activeLabel;
  const _DashboardStatusStrip({required this.activeLabel});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(BauhausDesign.space3),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(BauhausDesign.radiusSm),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline,
          width: 2,
        ),
        boxShadow: const [BauhausDesign.shadowHardSm],
      ),
      child: Row(
        children: [
          const Icon(Icons.insights, color: TerminalTheme.secondary),
          const SizedBox(width: BauhausDesign.space3),
          Expanded(
            child: Text(
              'Monitoring period',
              style: TerminalTheme.textTheme(context).bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: BauhausDesign.space2,
              vertical: BauhausDesign.space1,
            ),
            decoration: BoxDecoration(
              color: TerminalTheme.secondary,
              border: Border.all(
                color: Theme.of(context).colorScheme.outline,
                width: 1,
              ),
            ),
            child: Text(
              activeLabel,
              style: TerminalTheme.textTheme(context).labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSecondary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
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
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
        decoration: BoxDecoration(
          border: Border.all(
            color: Theme.of(context).colorScheme.outline,
            width: 2,
          ),
          color: Theme.of(context).colorScheme.surface,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TerminalTheme.textTheme(context).titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: Theme.of(
                  context,
                ).colorScheme.onSurface, // Ensure visible text
              ),
            ),
            Icon(
              Icons.arrow_forward,
              color: Theme.of(context).colorScheme.onSurface,
            ), // Ensure visible icon
          ],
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
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          border: Border.all(
            color: Theme.of(context).colorScheme.outline,
            width: 2,
          ),
        ),
        child: Row(
          children: [
            Text(
              currentRange,
              style: TerminalTheme.textTheme(context).labelMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: Theme.of(
                  context,
                ).colorScheme.onSurface, // Ensure visible text
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.calendar_today,
              size: 16,
              color: Theme.of(context).colorScheme.onSurface,
            ), // Ensure visible icon
          ],
        ),
      ),
    );
  }
}

class _ErrorBlock extends StatelessWidget {
  final String error;
  final double height;
  const _ErrorBlock({required this.error, required this.height});

  @override
  Widget build(BuildContext context) {
    return BauhausContainer(
      height: height,
      color: TerminalTheme.error.withValues(alpha: 0.1),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, color: TerminalTheme.error, size: 32),
            const SizedBox(height: 8),
            Text(
              'Error loading data',
              style: TerminalTheme.textTheme(
                context,
              ).titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            Text(
              error,
              style: TerminalTheme.textTheme(
                context,
              ).bodySmall?.copyWith(fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }
}
