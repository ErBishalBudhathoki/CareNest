import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import '../../models/payroll_adjustment_state.dart';
import '../../viewmodels/payroll_adjustment_view_model.dart';

/// Tab 3 — NDIA cost-model benchmarking: is the workforce paid above the
/// NDIA modelled cost of delivering support, and how much headroom is left
/// under the reference price cap?
///
/// Data source: backend config/ndisCostModel.js (NDIA Disability Support
/// Worker Cost Model 2026-27, CC NC — figures used as data with attribution).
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
    // Load on first open. The provider may already hold data from a previous
    // tab visit; loadBenchmark is idempotent and refreshes.
    Future.microtask(() {
      if (mounted) {
        ref.read(payrollAdjustmentViewModelProvider.notifier).loadBenchmark();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(payrollAdjustmentViewModelProvider);
    final summary = state.benchmark;

    if (summary == null) {
      // First frames before the microtask load lands: stay on the loading
      // state; only surface the error state once a fetch actually failed.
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

    return RefreshIndicator(
      onRefresh: () =>
          ref.read(payrollAdjustmentViewModelProvider.notifier).loadBenchmark(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          _SummaryHeader(summary: summary, l10n: l10n),
          const SizedBox(height: 16),
          if (summary.byLevel.isNotEmpty) ...[
            BauhausSectionHeader(title: l10n.payrollBenchmarkByLevel),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: summary.byLevel
                  .map((level) => _LevelChip(level: level))
                  .toList(),
            ),
            const SizedBox(height: 16),
          ],
          if (summary.belowCostCount > 0) ...[
            _BelowCostAlert(count: summary.belowCostCount, l10n: l10n),
            const SizedBox(height: 16),
          ],
          BauhausSectionHeader(
            title:
                '${l10n.payrollBenchmarkEmployees} '
                '(${summary.employees.length})',
          ),
          const SizedBox(height: 8),
          ...summary.employees.map((row) => _EmployeeRow(row: row, l10n: l10n)),
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}

class _SummaryHeader extends StatelessWidget {
  final PayrollBenchmarkSummary summary;
  final AppLocalizations l10n;
  const _SummaryHeader({required this.summary, required this.l10n});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    String fmt(double? v) => v == null ? '—' : '\$${v.toStringAsFixed(2)}';
    return BauhausCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.payrollBenchmarkTitle,
            style: BauhausDesign.getTextTheme(context).titleMedium?.copyWith(
              color: cs.onSurface,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${l10n.payrollBenchmarkModel}: ${summary.modelVersion ?? '—'}',
            style: BauhausDesign.neoMonoStyle(
              context,
              color: cs.onSurfaceVariant,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 12),
          // 2x2 metric micro-grid (DESIGN.md "Metric Micro-Card").
          Row(
            children: [
              Expanded(
                child: BauhausStatCard(
                  title: l10n.payrollBenchmarkWorkforce,
                  value: '${summary.workforceSize}',
                  icon: Icons.groups_rounded,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: BauhausStatCard(
                  title: l10n.payrollBenchmarkedLabel,
                  value: '${summary.benchmarked}',
                  icon: Icons.check_rounded,
                  iconColor: cs.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: BauhausStatCard(
                  title: l10n.payrollBenchmarkUnmappedLabel,
                  value: '${summary.unmapped}',
                  icon: Icons.help_outline_rounded,
                  iconColor: summary.unmapped > 0
                      ? BauhausDesign.warning
                      : null,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: BauhausStatCard(
                  title: l10n.payrollBelowCostLabel,
                  value: '${summary.belowCostCount}',
                  icon: Icons.trending_down_rounded,
                  iconColor: summary.belowCostCount > 0
                      ? BauhausDesign.error
                      : cs.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            summary.referenceItemName != null
                ? '${l10n.payrollBenchmarkReference}: '
                      '${summary.referenceItemName} '
                      '${summary.referenceCap != null ? '(${fmt(summary.referenceCap)})' : ''}'
                : l10n.payrollBenchmarkReferenceFallback,
            style: BauhausDesign.neoMonoStyle(
              context,
              color: cs.onSurfaceVariant,
              fontSize: 12,
            ),
          ),
          if (summary.averageHeadroom != null) ...[
            const SizedBox(height: 4),
            Text(
              '${l10n.payrollAverageHeadroom}: ${fmt(summary.averageHeadroom)}',
              style: BauhausDesign.neoMonoStyle(
                context,
                color: cs.primary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LevelChip extends StatelessWidget {
  final PayrollBenchmarkLevel level;
  const _LevelChip({required this.level});

  @override
  Widget build(BuildContext context) {
    final cost = level.modelCostPerBillableHour;
    return BauhausChip(
      label:
          '${level.level.toUpperCase()}  •  ${level.count}'
          '${cost != null ? '  •  \$${cost.toStringAsFixed(2)}/hr' : ''}',
      variant: BauhausChipVariant.outlined,
      size: BauhausChipSize.small,
    );
  }
}

class _BelowCostAlert extends StatelessWidget {
  final int count;
  final AppLocalizations l10n;
  const _BelowCostAlert({required this.count, required this.l10n});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return BauhausCard(
      backgroundColor: cs.errorContainer,
      borderColor: cs.onErrorContainer,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Icon(Icons.trending_down_rounded, color: cs.onErrorContainer),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              l10n.payrollBelowCostAlert(count),
              style: TextStyle(
                color: cs.onErrorContainer,
                fontWeight: FontWeight.w600,
              ),
            ),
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
    final cs = Theme.of(context).colorScheme;
    String fmt(double? v) => v == null ? '—' : '\$${v.toStringAsFixed(2)}';
    final below = row.belowCost;
    final unmapped = row.dswLevel == null;
    final (chipLabel, chipVariant) = below
        ? (l10n.payrollBelowCostShort, BauhausChipVariant.error)
        : unmapped
        ? (l10n.payrollUnmappedChip, BauhausChipVariant.neutral)
        : (l10n.payrollAboveCostShort, BauhausChipVariant.success);
    return BauhausCard(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 8),
      backgroundColor: below ? cs.errorContainer : null,
      borderColor: below ? cs.onErrorContainer : null,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  // Name (first + last) only — never the raw id.
                  row.employeeName ?? l10n.payrollEmployeeFallback,
                  style: BauhausDesign.getTextTheme(context).bodyMedium
                      ?.copyWith(
                        color: below ? cs.onErrorContainer : cs.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    if (row.payPoint != null) row.payPoint!,
                    if (row.currentBaseRate != null)
                      '${l10n.payrollCurrentRate}: ${fmt(row.currentBaseRate)}',
                  ].join('  •  '),
                  style: BauhausDesign.neoMonoStyle(
                    context,
                    color: (below ? cs.onErrorContainer : cs.onSurfaceVariant)
                        .withValues(alpha: 0.85),
                    fontSize: 11,
                  ),
                ),
                if (row.note != null && row.note!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    row.note!,
                    style: BauhausDesign.neoMonoStyle(
                      context,
                      color: (below ? cs.onErrorContainer : cs.onSurfaceVariant)
                          .withValues(alpha: 0.7),
                      fontSize: 11,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              BauhausChip(
                label: chipLabel,
                variant: chipVariant,
                size: BauhausChipSize.small,
              ),
              if (row.headroom != null) ...[
                const SizedBox(height: 4),
                Text(
                  '${l10n.payrollHeadroom}: ${fmt(row.headroom)}',
                  style: BauhausDesign.neoMonoStyle(
                    context,
                    color: below ? cs.onErrorContainer : cs.onSurfaceVariant,
                    fontSize: 11,
                  ),
                ),
              ],
              if (row.modelCostPerBillableHour != null)
                Text(
                  '${l10n.payrollModelCost}: '
                  '${fmt(row.modelCostPerBillableHour)}',
                  style: BauhausDesign.neoMonoStyle(
                    context,
                    color: (below ? cs.onErrorContainer : cs.onSurfaceVariant)
                        .withValues(alpha: 0.7),
                    fontSize: 11,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
