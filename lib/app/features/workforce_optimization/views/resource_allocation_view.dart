import 'package:carenest/app/core/providers/organization_provider.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/workforce_optimization/models/workforce_models.dart';
import 'package:carenest/app/features/workforce_optimization/utils/workforce_export_helper.dart';
import 'package:carenest/app/features/workforce_optimization/viewmodels/resource_allocation_viewmodel.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ResourceAllocationView extends ConsumerStatefulWidget {
  const ResourceAllocationView({super.key});

  @override
  ConsumerState<ResourceAllocationView> createState() =>
      _ResourceAllocationViewState();
}

class _ResourceAllocationViewState
    extends ConsumerState<ResourceAllocationView> {
  static const double _weeklyCapHours = 38.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  void _loadData() {
    final orgState = ref.read(organizationProvider);
    final orgId = orgState.currentOrganization?.id;
    if (orgId != null) {
      ref
          .read(resourceAllocationViewModelProvider.notifier)
          .optimizeAllocation(
            organizationId: orgId,
            date: DateTime.now().toIso8601String(),
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(resourceAllocationViewModelProvider);

    return Theme(
      data: TerminalTheme.ambient(context),
      child: Scaffold(
        backgroundColor: t.bg,
        appBar: TerminalAppBar(
          title: 'Allocation',
          subtitle: 'Resource Balancing',
          centerTitle: false,
          actions: [
            _buildHeaderTag(t, 'NDIS // OPS'),
            IconButton(
              icon: Icon(Icons.refresh, color: t.onPrimary, size: 20),
              tooltip: 'Refresh',
              onPressed: _loadData,
            ),
          ],
        ),
        body: state.isLoading
            ? _buildLoading(t)
            : state.error != null
            ? _buildError(t, l10n, state.error!)
            : Column(
                children: [
                  Expanded(
                    child: RefreshIndicator(
                      color: t.lime,
                      backgroundColor: t.panel,
                      onRefresh: () async => _loadData(),
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
                        children: [
                          _buildKpiRow(t, state),
                          if (state.metrics != null) ...[
                            const SizedBox(height: 14),
                            _buildAllocationSummary(t, state.metrics!),
                          ],
                          const SizedBox(height: 18),
                          TerminalSectionBar(
                            title: 'Worker Capacity',
                            trailing:
                                '${state.workloadAnalysis.length.toString().padLeft(2, '0')} ACTIVE • 38H CAP',
                          ),
                          const SizedBox(height: 10),
                          _buildWorkloadAnalysis(t, state),
                          const SizedBox(height: 18),
                          TerminalSectionBar(
                            title: 'Recommendations',
                            trailing:
                                '${state.recommendations.length.toString().padLeft(2, '0')} MATCHED',
                          ),
                          const SizedBox(height: 10),
                          _buildRecommendations(t, state),
                        ],
                      ),
                    ),
                  ),
                  TerminalBottomActionBar(
                    child: Row(
                      children: [
                        Expanded(
                          child: TerminalActionButton(
                            label: l10n.optimize,
                            icon: Icons.auto_fix_high,
                            uppercase: false,
                            onPressed: _optimize,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TerminalActionButton(
                            label: l10n.export,
                            icon: Icons.download_outlined,
                            outlined: true,
                            uppercase: false,
                            borderColor: t.line,
                            foreground: t.text,
                            onPressed: _exportCsv,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildHeaderTag(TerminalThemeContext t, String label) {
    return Center(
      child: Container(
        margin: const EdgeInsets.only(right: 4),
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          border: Border.all(color: t.onPrimary, width: 1.2),
        ),
        child: Text(
          label,
          style: t.mono(
            size: 9,
            weight: FontWeight.w800,
            color: t.onPrimary,
            letterSpacing: 0.7,
          ),
        ),
      ),
    );
  }

  Widget _buildLoading(TerminalThemeContext t) {
    return Center(
      child: TerminalPanel(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(color: t.lime, strokeWidth: 2),
            ),
            const SizedBox(height: 12),
            Text(
              'BALANCING ALLOCATIONS...',
              style: t.mono(size: 10.5, color: t.muted, letterSpacing: 0.8),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildError(
    TerminalThemeContext t,
    AppLocalizations l10n,
    String error,
  ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TerminalNoticeBanner(message: error, isError: true),
            const SizedBox(height: 16),
            TerminalActionButton(
              label: l10n.retryButton,
              icon: Icons.refresh,
              uppercase: false,
              onPressed: _loadData,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKpiRow(TerminalThemeContext t, ResourceAllocationState state) {
    final utilization = state.metrics?.utilizationRate;
    final capacityText = utilization != null
        ? '${(utilization > 1 ? utilization : utilization * 100).clamp(0, 100).toStringAsFixed(0)}%'
        : '—';
    final overbooked = state.workloadAnalysis
        .where((w) => w.hours > _weeklyCapHours || w.utilization > 1.0)
        .length;
    final available = state.workloadAnalysis
        .where((w) => w.hours <= _weeklyCapHours && w.utilization <= 1.0)
        .length;
    final avgScore = state.metrics?.averageScore;

    return Row(
      children: [
        Expanded(
          child: TerminalKpiTile(
            label: 'Capacity',
            value: capacityText,
            accent: t.lime,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TerminalKpiTile(
            label: 'Overbooked',
            value: '$overbooked',
            accent: overbooked > 0 ? t.error : t.lime,
            valueColor: overbooked > 0 ? t.error : t.lime,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TerminalKpiTile(
            label: state.workloadAnalysis.isNotEmpty
                ? 'Available'
                : 'Match Score',
            value: state.workloadAnalysis.isNotEmpty
                ? '$available'
                : (avgScore != null
                      ? '${(avgScore > 1 ? avgScore : avgScore * 100).clamp(0, 100).toStringAsFixed(0)}%'
                      : '—'),
            accent: t.cobalt,
            valueColor: t.lime,
          ),
        ),
      ],
    );
  }

  Widget _buildAllocationSummary(
    TerminalThemeContext t,
    AllocationMetrics metrics,
  ) {
    return TerminalPanel(
      stripeColor: t.cobalt,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Expanded(
            child: _buildMiniStat(
              t,
              'ASSIGNED',
              '${metrics.totalAllocations}',
              t.lime,
            ),
          ),
          Expanded(
            child: _buildMiniStat(
              t,
              'UNASSIGNED',
              '${metrics.unassignedCount}',
              metrics.unassignedCount > 0 ? t.orange : t.text,
            ),
          ),
          Expanded(
            child: _buildMiniStat(
              t,
              'CONFLICTS',
              '${metrics.conflictCount}',
              metrics.conflictCount > 0 ? t.error : t.text,
            ),
          ),
          Expanded(
            child: _buildMiniStat(
              t,
              'EST COST',
              '\$${metrics.totalCost.toStringAsFixed(0)}',
              t.cobalt,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStat(
    TerminalThemeContext t,
    String label,
    String value,
    Color color,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: t.mono(size: 8.5, weight: FontWeight.w700, color: t.muted),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: t
              .mono(size: 14, weight: FontWeight.w800, color: color)
              .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
        ),
      ],
    );
  }

  Widget _buildWorkloadAnalysis(
    TerminalThemeContext t,
    ResourceAllocationState state,
  ) {
    if (state.workloadAnalysis.isEmpty) {
      return _buildEmptyState(t, 'No workload data available');
    }

    return Column(
      children: [
        for (var i = 0; i < state.workloadAnalysis.length; i++) ...[
          _buildCapacityCard(t, state.workloadAnalysis[i]),
          if (i != state.workloadAnalysis.length - 1)
            const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildCapacityCard(TerminalThemeContext t, WorkloadAnalysis worker) {
    final name = worker.workerName.trim().isNotEmpty
        ? worker.workerName.trim()
        : 'Support Worker';
    final ratio = (worker.hours / _weeklyCapHours).clamp(0.0, 1.0);
    final isOverbooked =
        worker.hours > _weeklyCapHours || worker.utilization > 1.0;
    final isNearCap = !isOverbooked && ratio >= 0.85;
    final accent = isOverbooked
        ? t.error
        : isNearCap
        ? t.orange
        : t.lime;

    return TerminalPanel(
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Container(width: 8, height: 8, color: accent),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.display(
                          size: 14,
                          weight: FontWeight.w800,
                          color: t.text,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${worker.hours.toStringAsFixed(1)} / ${_weeklyCapHours.toStringAsFixed(1)} HRS',
                      style: t
                          .mono(
                            size: 11,
                            weight: FontWeight.w800,
                            color: accent,
                          )
                          .copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${worker.appointments} APPOINTMENTS • '
                  '${(worker.utilization > 1 ? worker.utilization : worker.utilization * 100).toStringAsFixed(0)}% UTIL',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 9.5,
                    weight: FontWeight.w600,
                    color: t.muted,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 8),
                TerminalProgressBar(value: ratio, color: accent, height: 6),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendations(
    TerminalThemeContext t,
    ResourceAllocationState state,
  ) {
    if (state.recommendations.isEmpty) {
      return _buildEmptyState(t, 'No recommendations available');
    }

    final recs = state.recommendations.take(5).toList();
    return Column(
      children: [
        for (var i = 0; i < recs.length; i++) ...[
          _buildRecommendationItem(t, recs[i]),
          if (i != recs.length - 1) const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildRecommendationItem(
    TerminalThemeContext t,
    WorkerRecommendation rec,
  ) {
    final name = rec.workerName.trim().isNotEmpty
        ? rec.workerName.trim()
        : 'Support Worker';
    final score = rec.score > 1.0 ? rec.score / 100.0 : rec.score;
    final clamped = score.clamp(0.0, 1.0);
    final accent = rec.availability ? t.cobalt : t.orange;

    return TerminalPanel(
      stripeColor: accent,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          TerminalMonogramTile(name: name, accent: accent, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.display(size: 14, color: t.text),
                ),
                const SizedBox(height: 4),
                TerminalProgressBar(value: clamped, color: accent, height: 5),
                const SizedBox(height: 4),
                Text(
                  'MATCH ${(clamped * 100).toStringAsFixed(0)}%',
                  style: t.mono(
                    size: 9.5,
                    weight: FontWeight.w700,
                    color: t.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TerminalStatusChip(
            label: rec.availability ? 'AVAIL' : 'BUSY',
            color: rec.availability ? t.lime : t.orange,
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(TerminalThemeContext t, String message) {
    return TerminalPanel(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inbox_outlined, size: 20, color: t.muted),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              message.toUpperCase(),
              style: t.mono(
                size: 10.5,
                weight: FontWeight.w600,
                color: t.muted,
                letterSpacing: 0.6,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Runs allocation optimization for today; results render via state.
  Future<void> _optimize() async {
    final l10n = AppLocalizations.of(context)!;
    final orgState = ref.read(organizationProvider);
    final orgId = orgState.currentOrganization?.id;
    if (orgId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.organizationContextUnavailable)),
      );
      return;
    }
    final now = DateTime.now();
    await ref
        .read(resourceAllocationViewModelProvider.notifier)
        .optimizeAllocation(
          organizationId: orgId,
          date: DateTime(now.year, now.month, now.day).toIso8601String(),
        );
  }

  Future<void> _exportCsv() async {
    final state = ref.read(resourceAllocationViewModelProvider);
    final rows = state.allocations
        .map(
          (a) => [
            a.appointmentId,
            a.workerId,
            a.score.toString(),
            a.cost.toString(),
          ],
        )
        .toList();
    final csv = WorkforceExportHelper.toCsv(const [
      'appointment_id',
      'worker_id',
      'score',
      'cost',
    ], rows);
    final result = await WorkforceExportHelper.saveTextFile(
      filename:
          'resource-allocation-${WorkforceExportHelper.fileTimestamp()}.csv',
      content: csv,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.cancelled
              ? 'Export cancelled'
              : result.saved
              ? 'Allocations exported'
              : 'Export failed',
        ),
      ),
    );
  }
}
