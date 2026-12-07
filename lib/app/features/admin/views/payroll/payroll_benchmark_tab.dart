import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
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

    if (state.benchmarkLoading && summary == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (summary == null) {
      return const SizedBox.shrink();
    }

    return RefreshIndicator(
      onRefresh: () =>
          ref.read(payrollAdjustmentViewModelProvider.notifier).loadBenchmark(),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SummaryHeader(summary: summary, l10n: l10n),
          const SizedBox(height: 16),
          if (summary.byLevel.isNotEmpty) ...[
            _SectionTitle(l10n.payrollBenchmarkByLevel),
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
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: BauhausDesign.error.withOpacity(0.12),
                border: Border.all(color: BauhausDesign.error),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.trending_down_rounded,
                    color: BauhausDesign.error,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l10n.payrollBelowCostAlert(summary.belowCostCount),
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          _SectionTitle(
            '${l10n.payrollBenchmarkEmployees} (${summary.employees.length})',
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
    String fmt(double? v) => v == null ? '—' : '\$${v.toStringAsFixed(2)}';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.06)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.payrollBenchmarkTitle,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${l10n.payrollBenchmarkModel}: ${summary.modelVersion ?? '—'}',
            style: const TextStyle(color: Colors.white38, fontSize: 12),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _Stat(
                label: l10n.payrollBenchmarkWorkforce,
                value: '${summary.workforceSize}',
              ),
              _Stat(
                label: l10n.payrollBenchmarkedLabel,
                value: '${summary.benchmarked}',
              ),
              _Stat(
                label: l10n.payrollBenchmarkUnmappedLabel,
                value: '${summary.unmapped}',
                color: summary.unmapped > 0 ? BauhausDesign.warning : null,
              ),
              _Stat(
                label: l10n.payrollBelowCostLabel,
                value: '${summary.belowCostCount}',
                color: summary.belowCostCount > 0 ? BauhausDesign.error : null,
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
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
          if (summary.averageHeadroom != null) ...[
            const SizedBox(height: 4),
            Text(
              '${l10n.payrollAverageHeadroom}: ${fmt(summary.averageHeadroom)}',
              style: const TextStyle(
                color: BauhausDesign.primary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  final Color? color;
  const _Stat({required this.label, required this.value, this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              color: color ?? Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            label,
            style: const TextStyle(color: Colors.white38, fontSize: 10),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        border: Border.all(color: Colors.white24),
      ),
      child: Text(
        '${level.level.toUpperCase()}  •  ${level.count}'
        '${cost != null ? '  •  \$${cost.toStringAsFixed(2)}/hr' : ''}',
        style: const TextStyle(color: Colors.white70, fontSize: 12),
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
    String fmt(double? v) => v == null ? '—' : '\$${v.toStringAsFixed(2)}';
    final below = row.belowCost;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: below
            ? BauhausDesign.error.withOpacity(0.10)
            : Colors.white.withOpacity(0.04),
        border: below ? Border.all(color: BauhausDesign.error) : null,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  row.employeeName ?? row.employeeId,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    if (row.dswLevel != null) row.dswLevel!.toUpperCase(),
                    if (row.payPoint != null) 'pay point ${row.payPoint}',
                    if (row.currentBaseRate != null)
                      '${l10n.payrollCurrentRate}: ${fmt(row.currentBaseRate)}',
                  ].join('  •  '),
                  style: const TextStyle(color: Colors.white38, fontSize: 11),
                ),
                if (row.note != null && row.note!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    row.note!,
                    style: const TextStyle(color: Colors.white38, fontSize: 11),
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
              Text(
                below ? l10n.payrollBelowCostShort : l10n.payrollAboveCostShort,
                style: TextStyle(
                  color: below ? BauhausDesign.error : BauhausDesign.success,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (row.headroom != null)
                Text(
                  '${l10n.payrollHeadroom}: ${fmt(row.headroom)}',
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
              if (row.modelCostPerBillableHour != null)
                Text(
                  '${l10n.payrollModelCost}: ${fmt(row.modelCostPerBillableHour)}',
                  style: const TextStyle(color: Colors.white38, fontSize: 11),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle(this.title);

  @override
  Widget build(BuildContext context) {
    return Text(
      title.toUpperCase(),
      style: const TextStyle(
        color: Colors.white38,
        fontSize: 11,
        letterSpacing: 1.1,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}
