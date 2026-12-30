import 'dart:math' as math;

import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/payroll_adjustment_state.dart';
import '../../viewmodels/payroll_adjustment_view_model.dart';

/// Tab 3 — NDIA cost-model benchmarking: is the workforce paid above the
/// NDIA modelled cost of delivering support, and how much headroom is left
/// under the reference price cap?
class PayrollBenchmarkTab extends ConsumerStatefulWidget {
  const PayrollBenchmarkTab({super.key});

  @override
  ConsumerState<PayrollBenchmarkTab> createState() =>
      _PayrollBenchmarkTabState();
}

class _PayrollBenchmarkTabState extends ConsumerState<PayrollBenchmarkTab> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        ref.read(payrollAdjustmentViewModelProvider.notifier).loadBenchmark();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(payrollAdjustmentViewModelProvider);
    final summary = state.benchmark;

    if (summary == null) {
      if (state.error != null && !state.benchmarkLoading) {
        return BauhausErrorState(
          onRetry: () => ref
              .read(payrollAdjustmentViewModelProvider.notifier)
              .loadBenchmark(),
          retryText: l10n.payrollRetry,
        );
      }
      return const BauhausLoadingState();
    }

    final levelStats = _computeLevelStats(summary);

    return RefreshIndicator(
      color: t.lime,
      backgroundColor: t.panel,
      onRefresh: () =>
          ref.read(payrollAdjustmentViewModelProvider.notifier).loadBenchmark(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 36),
        children: [
          _ModelSyncStrip(summary: summary, l10n: l10n),
          const SizedBox(height: 10),
          _KpiStrip(summary: summary, l10n: l10n),
          const SizedBox(height: 10),
          _ReferenceCapBar(summary: summary, l10n: l10n),
          if (levelStats.isNotEmpty) ...[
            const SizedBox(height: 14),
            _RateComparisonChart(stats: levelStats),
          ],
          if (summary.belowCostCount > 0) ...[
            const SizedBox(height: 14),
            TerminalNoticeBanner(
              label: 'ALERT',
              message: l10n.payrollBelowCostAlert(summary.belowCostCount),
              isError: true,
            ),
          ],
          if (levelStats.isNotEmpty) ...[
            const SizedBox(height: 14),
            TerminalSectionBar(
              title: '02 // ${l10n.payrollBenchmarkByLevel}',
              trailing: '${levelStats.length} LEVELS',
              accent: t.secondary,
            ),
            const SizedBox(height: 8),
            for (final stat in levelStats) ...[
              _RoleBreakdownRow(stat: stat),
              const SizedBox(height: 8),
            ],
          ],
          const SizedBox(height: 14),
          TerminalSectionBar(
            title: '03 // ${l10n.payrollBenchmarkEmployees}',
            trailing: '${summary.employees.length} STAFF',
            accent: t.lime,
          ),
          const SizedBox(height: 8),
          for (final row in summary.employees) ...[
            _EmployeeRow(row: row, l10n: l10n),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }

  List<_LevelStat> _computeLevelStats(PayrollBenchmarkSummary summary) {
    final ratesByLevel = <String, List<double>>{};
    final labelsByLevel = <String, String>{};
    for (final emp in summary.employees) {
      final levelKey = emp.dswLevel?.trim();
      if (levelKey == null || levelKey.isEmpty) continue;
      if (emp.currentBaseRate != null) {
        ratesByLevel.putIfAbsent(levelKey, () => []).add(emp.currentBaseRate!);
      }
      if (emp.dswLabel != null && emp.dswLabel!.trim().isNotEmpty) {
        labelsByLevel[levelKey] = emp.dswLabel!.trim();
      }
    }

    return summary.byLevel.map((level) {
      final samples = ratesByLevel[level.level] ?? const <double>[];
      final orgAvg = samples.isEmpty
          ? null
          : samples.reduce((a, b) => a + b) / samples.length;
      final modelCost = level.modelCostPerBillableHour;
      final variance = (orgAvg != null && modelCost != null)
          ? orgAvg - modelCost
          : null;
      return _LevelStat(
        level: level.level,
        label: labelsByLevel[level.level] ?? level.level,
        count: level.count,
        orgAvgRate: orgAvg,
        modelCost: modelCost,
        variance: variance,
      );
    }).toList();
  }
}

class _LevelStat {
  final String level;
  final String label;
  final int count;
  final double? orgAvgRate;
  final double? modelCost;
  final double? variance;

  const _LevelStat({
    required this.level,
    required this.label,
    required this.count,
    this.orgAvgRate,
    this.modelCost,
    this.variance,
  });
}

String _fmtMoney(double? v) => v == null ? '—' : '\$${v.toStringAsFixed(2)}';

class _ModelSyncStrip extends StatelessWidget {
  final PayrollBenchmarkSummary summary;
  final AppLocalizations l10n;
  const _ModelSyncStrip({required this.summary, required this.l10n});

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: t.panel,
        border: Border.all(color: t.line, width: 1),
      ),
      child: Row(
        children: [
          Container(width: 7, height: 7, color: t.lime),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${l10n.payrollBenchmarkModel.toUpperCase()} // '
              '${(summary.modelVersion ?? 'NDIA').toUpperCase()}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.mono(
                size: 10,
                weight: FontWeight.w700,
                color: t.text,
                letterSpacing: 0.7,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            'LIVE SYNC',
            style: t.mono(
              size: 9.5,
              weight: FontWeight.w800,
              color: t.lime,
              letterSpacing: 0.7,
            ),
          ),
        ],
      ),
    );
  }
}

class _KpiStrip extends StatelessWidget {
  final PayrollBenchmarkSummary summary;
  final AppLocalizations l10n;
  const _KpiStrip({required this.summary, required this.l10n});

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final headroom = summary.averageHeadroom;
    final headroomLabel = headroom == null
        ? '—'
        : '${headroom >= 0 ? '+' : ''}${_fmtMoney(headroom)}';

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: t.panel,
                border: Border.all(color: t.line, width: 1),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    l10n.payrollBenchmarkWorkforce.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.mono(
                      size: 9,
                      weight: FontWeight.w700,
                      color: t.muted,
                      letterSpacing: 0.7,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${summary.workforceSize}',
                    style: t
                        .mono(size: 18, weight: FontWeight.w800, color: t.text)
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${summary.benchmarked} ${l10n.payrollBenchmarkedLabel.toUpperCase()}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.mono(
                      size: 8.5,
                      weight: FontWeight.w600,
                      color: t.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: t.primaryContainer,
                border: Border.all(color: t.lime, width: 1.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    l10n.payrollHeadroom.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.mono(
                      size: 9,
                      weight: FontWeight.w800,
                      color: t.onPrimaryContainer,
                      letterSpacing: 0.7,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    headroomLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t
                        .mono(
                          size: 17,
                          weight: FontWeight.w800,
                          color: t.onPrimaryContainer,
                        )
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'AVG / HR',
                    style: t.mono(
                      size: 8.5,
                      weight: FontWeight.w700,
                      color: t.onPrimaryContainer.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: t.panel,
                border: Border.all(
                  color: summary.belowCostCount > 0 ? t.error : t.line,
                  width: 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    l10n.payrollBelowCostLabel.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.mono(
                      size: 9,
                      weight: FontWeight.w700,
                      color: t.muted,
                      letterSpacing: 0.7,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${summary.belowCostCount}',
                    style: t
                        .mono(
                          size: 18,
                          weight: FontWeight.w800,
                          color: summary.belowCostCount > 0 ? t.error : t.lime,
                        )
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${summary.unmapped} ${l10n.payrollBenchmarkUnmappedLabel.toUpperCase()}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.mono(
                      size: 8.5,
                      weight: FontWeight.w600,
                      color: summary.unmapped > 0 ? t.orange : t.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReferenceCapBar extends StatelessWidget {
  final PayrollBenchmarkSummary summary;
  final AppLocalizations l10n;
  const _ReferenceCapBar({required this.summary, required this.l10n});

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final refText = summary.referenceItemName != null
        ? '${summary.referenceItemName}'
              '${summary.referenceCap != null ? '  •  ${_fmtMoney(summary.referenceCap)}' : ''}'
        : l10n.payrollBenchmarkReferenceFallback;
    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      child: Row(
        children: [
          Text(
            l10n.payrollBenchmarkReference.toUpperCase(),
            style: t.mono(
              size: 9,
              weight: FontWeight.w700,
              color: t.muted,
              letterSpacing: 0.7,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              refText,
              textAlign: TextAlign.right,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: t
                  .mono(size: 10, weight: FontWeight.w700, color: t.text)
                  .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ),
        ],
      ),
    );
  }
}

class _RateComparisonChart extends StatelessWidget {
  final List<_LevelStat> stats;
  const _RateComparisonChart({required this.stats});

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final chartStats = stats
        .where((s) => s.orgAvgRate != null || s.modelCost != null)
        .toList();
    if (chartStats.isEmpty) return const SizedBox.shrink();

    double maxVal = 0;
    for (final s in chartStats) {
      maxVal = math.max(maxVal, s.orgAvgRate ?? 0);
      maxVal = math.max(maxVal, s.modelCost ?? 0);
    }
    final maxY = maxVal <= 0 ? 60.0 : (maxVal * 1.2).ceilToDouble();
    final yInterval = math.max(10.0, (maxY / 4).roundToDouble());

    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '01 // RATE COMPARISON',
                      style: t.display(
                        size: 13.5,
                        weight: FontWeight.w800,
                        color: t.text,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'HOURLY BASE (\$ AUD)',
                      style: t.mono(
                        size: 9.5,
                        weight: FontWeight.w600,
                        color: t.muted,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _legendItem(t, t.lime, 'ORG RATE'),
                  const SizedBox(height: 3),
                  _legendItem(t, t.cobalt, 'MODEL COST'),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 190,
            child: BarChart(
              BarChartData(
                maxY: maxY,
                alignment: BarChartAlignment.spaceAround,
                barTouchData: BarTouchData(
                  enabled: true,
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => t.bg,
                    tooltipBorder: BorderSide(color: t.lime, width: 1),
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final tag = rodIndex == 0 ? 'ORG' : 'MOD';
                      return BarTooltipItem(
                        '$tag \$${rod.toY.toStringAsFixed(2)}',
                        t.mono(
                          size: 10,
                          weight: FontWeight.w800,
                          color: rodIndex == 0 ? t.lime : t.cobalt,
                        ),
                      );
                    },
                  ),
                ),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: yInterval,
                  getDrawingHorizontalLine: (_) =>
                      FlLine(color: t.line, strokeWidth: 1),
                ),
                borderData: FlBorderData(
                  show: true,
                  border: Border(
                    left: BorderSide(color: t.line, width: 1),
                    bottom: BorderSide(color: t.line, width: 1),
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
                      reservedSize: 38,
                      interval: yInterval,
                      getTitlesWidget: (value, meta) => Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: Text(
                          '\$${value.toInt()}',
                          textAlign: TextAlign.right,
                          style: t
                              .mono(
                                size: 9,
                                weight: FontWeight.w600,
                                color: t.muted,
                              )
                              .copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                        ),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 26,
                      getTitlesWidget: (value, _) {
                        final i = value.toInt();
                        if (i < 0 || i >= chartStats.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            chartStats[i].level.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.mono(
                              size: 9,
                              weight: FontWeight.w700,
                              color: t.muted,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: [
                  for (var i = 0; i < chartStats.length; i++)
                    BarChartGroupData(
                      x: i,
                      barsSpace: 3,
                      barRods: [
                        BarChartRodData(
                          toY: chartStats[i].orgAvgRate ?? 0,
                          color: t.lime,
                          width: chartStats.length <= 4 ? 14 : 10,
                          borderRadius: BorderRadius.zero,
                        ),
                        BarChartRodData(
                          toY: chartStats[i].modelCost ?? 0,
                          color: t.cobalt,
                          width: chartStats.length <= 4 ? 14 : 10,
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

  Widget _legendItem(TerminalThemeContext t, Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 8, height: 8, color: color),
        const SizedBox(width: 5),
        Text(
          label,
          style: t.mono(
            size: 9,
            weight: FontWeight.w700,
            color: t.muted,
            letterSpacing: 0.6,
          ),
        ),
      ],
    );
  }
}

class _RoleBreakdownRow extends StatelessWidget {
  final _LevelStat stat;
  const _RoleBreakdownRow({required this.stat});

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final v = stat.variance;
    final isNeg = v != null && v < 0;
    final badgeColor = v == null ? t.muted : (isNeg ? t.error : t.lime);
    final badgeText = v == null
        ? '${stat.count} STAFF'
        : '${v >= 0 ? '+' : '-'}\$${v.abs().toStringAsFixed(2)}';

    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      stripeColor: badgeColor,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  stat.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.display(
                    size: 14,
                    weight: FontWeight.w800,
                    color: t.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${stat.level.toUpperCase()}  •  ${stat.count} STAFF',
                  style: t.mono(
                    size: 9.5,
                    weight: FontWeight.w600,
                    color: t.muted,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 5),
                Wrap(
                  spacing: 12,
                  runSpacing: 2,
                  children: [
                    Text(
                      'ORG ${_fmtMoney(stat.orgAvgRate)}',
                      style: t
                          .mono(
                            size: 10.5,
                            weight: FontWeight.w700,
                            color: t.lime,
                          )
                          .copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                    Text(
                      'MOD ${_fmtMoney(stat.modelCost)}',
                      style: t
                          .mono(
                            size: 10.5,
                            weight: FontWeight.w700,
                            color: t.cobalt,
                          )
                          .copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          TerminalStatusChip(
            label: badgeText,
            color: badgeColor,
            fontSize: 10.5,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          ),
        ],
      ),
    );
  }
}

class _EmployeeRow extends StatelessWidget {
  final PayrollBenchmarkRow row;
  final AppLocalizations l10n;
  const _EmployeeRow({required this.row, required this.l10n});

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final below = row.belowCost;
    final unmapped = row.dswLevel == null;
    final accent = below ? t.error : (unmapped ? t.orange : t.lime);
    final chipLabel = below
        ? l10n.payrollBelowCostShort
        : (unmapped ? l10n.payrollUnmappedChip : l10n.payrollAboveCostShort);
    final displayName = (row.employeeName?.trim().isNotEmpty ?? false)
        ? row.employeeName!.trim()
        : l10n.payrollEmployeeFallback;

    return TerminalPanel(
      color: below ? t.error.withValues(alpha: t.isLight ? 0.08 : 0.1) : t.card,
      borderColor: below ? t.error : t.line,
      stripeColor: accent,
      padding: const EdgeInsets.all(11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TerminalMonogramTile(name: displayName, accent: accent, size: 38),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.display(
                    size: 13.5,
                    weight: FontWeight.w800,
                    color: t.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    if (row.payPoint != null && row.payPoint!.isNotEmpty)
                      row.payPoint!.toUpperCase(),
                    if (row.currentBaseRate != null)
                      '${l10n.payrollCurrentRate.toUpperCase()}: ${_fmtMoney(row.currentBaseRate)}',
                  ].join('  •  '),
                  style: t
                      .mono(size: 10, weight: FontWeight.w600, color: t.muted)
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
                if (row.note != null && row.note!.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    row.note!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: t.mono(
                      size: 9.5,
                      weight: FontWeight.w500,
                      color: t.muted.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              TerminalStatusChip(
                label: chipLabel,
                color: accent,
                fontSize: 9,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              ),
              if (row.headroom != null) ...[
                const SizedBox(height: 5),
                Text(
                  '${l10n.payrollHeadroom.toUpperCase()}: ${_fmtMoney(row.headroom)}',
                  style: t
                      .mono(
                        size: 9.5,
                        weight: FontWeight.w700,
                        color: below ? t.error : t.text,
                      )
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ],
              if (row.modelCostPerBillableHour != null)
                Text(
                  '${l10n.payrollModelCost.toUpperCase()}: '
                  '${_fmtMoney(row.modelCostPerBillableHour)}',
                  style: t
                      .mono(size: 9, weight: FontWeight.w600, color: t.muted)
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
