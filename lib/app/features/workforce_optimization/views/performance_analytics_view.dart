import 'package:carenest/app/core/providers/organization_provider.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/workforce_optimization/models/workforce_models.dart';
import 'package:carenest/app/features/workforce_optimization/utils/workforce_export_helper.dart';
import 'package:carenest/app/features/workforce_optimization/viewmodels/performance_analytics_viewmodel.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class PerformanceAnalyticsView extends ConsumerStatefulWidget {
  const PerformanceAnalyticsView({super.key});

  @override
  ConsumerState<PerformanceAnalyticsView> createState() =>
      _PerformanceAnalyticsViewState();
}

class _PerformanceAnalyticsViewState
    extends ConsumerState<PerformanceAnalyticsView> {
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
      final now = DateTime.now();
      final startDate = now
          .subtract(const Duration(days: 30))
          .toIso8601String();
      final endDate = now.toIso8601String();

      ref
          .read(performanceAnalyticsViewModelProvider.notifier)
          .getPerformanceAnalytics(
            organizationId: orgId,
            employeeId: 'all',
            startDate: startDate,
            endDate: endDate,
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(performanceAnalyticsViewModelProvider);

    return Theme(
      data: TerminalTheme.ambient(context),
      child: Scaffold(
        backgroundColor: t.bg,
        appBar: TerminalAppBar(
          title: 'Performance',
          subtitle: 'Analytics Telemetry',
          centerTitle: false,
          actions: [
            _buildHeaderTag(t, 'NDIS // PERF'),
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
                          const SizedBox(height: 14),
                          _buildTrendChartPanel(t, state),
                          const SizedBox(height: 18),
                          TerminalSectionBar(
                            title: 'Top Support Workers',
                            trailing:
                                '${state.analytics.length.toString().padLeft(2, '0')} RANKED',
                          ),
                          const SizedBox(height: 10),
                          _buildLeaderboard(t, state),
                        ],
                      ),
                    ),
                  ),
                  TerminalBottomActionBar(
                    child: Row(
                      children: [
                        Expanded(
                          child: TerminalActionButton(
                            label: l10n.viewReport,
                            icon: Icons.assessment_outlined,
                            uppercase: false,
                            onPressed: _viewReport,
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
              'LOADING PERFORMANCE DATA...',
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

  double _toRatio(double value) =>
      value > 1.0 ? (value / 100.0).clamp(0.0, 1.0) : value.clamp(0.0, 1.0);

  Widget _buildKpiRow(TerminalThemeContext t, PerformanceAnalyticsState state) {
    final items = state.analytics;
    if (items.isEmpty) {
      return Row(
        children: [
          Expanded(
            child: TerminalKpiTile(
              label: 'Punctuality',
              value: '—',
              detail: 'NO DATA',
              accent: t.lime,
              valueColor: t.lime,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TerminalKpiTile(
              label: 'Completion',
              value: '—',
              detail: '0 SHIFTS',
              accent: t.line,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TerminalKpiTile(
              label: 'Rating',
              value: '—',
              detail: 'CLIENT AVG',
              accent: t.cobalt,
              valueColor: t.cobalt,
            ),
          ),
        ],
      );
    }

    final avgPunctuality =
        items
            .map((e) => _toRatio(e.metrics.punctualityScore))
            .fold<double>(0.0, (a, b) => a + b) /
        items.length;
    final avgCompletion =
        items
            .map((e) => _toRatio(e.metrics.completionRate))
            .fold<double>(0.0, (a, b) => a + b) /
        items.length;
    final totalShifts = items.fold<int>(
      0,
      (sum, e) => sum + e.metrics.totalAppointments,
    );
    final avgRating =
        items
            .map((e) => e.metrics.avgRating)
            .fold<double>(0.0, (a, b) => a + b) /
        items.length;

    return Row(
      children: [
        Expanded(
          child: TerminalKpiTile(
            label: 'Punctuality',
            value: '${(avgPunctuality * 100).toStringAsFixed(0)}%',
            detail: '30D AVG',
            accent: t.lime,
            valueColor: t.lime,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TerminalKpiTile(
            label: 'Completion',
            value: '${(avgCompletion * 100).toStringAsFixed(0)}%',
            detail: '$totalShifts SHIFTS',
            accent: t.line,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TerminalKpiTile(
            label: 'Rating',
            value: avgRating.toStringAsFixed(1),
            detail: 'CLIENT AVG',
            accent: t.cobalt,
            valueColor: t.cobalt,
          ),
        ),
      ],
    );
  }

  Widget _buildTrendChartPanel(
    TerminalThemeContext t,
    PerformanceAnalyticsState state,
  ) {
    final chartItems = state.analytics.take(7).toList();

    return TerminalPanel(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'PERFORMANCE TREND',
                  style: t.display(
                    size: 13.5,
                    color: t.text,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              TerminalStatusChip(label: '30D // LIVE', color: t.lime),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _buildLegendItem(t, 'PUNCTUALITY', t.lime),
              const SizedBox(width: 12),
              _buildLegendItem(t, 'COMPLETION', t.cobalt),
            ],
          ),
          const SizedBox(height: 14),
          if (chartItems.isEmpty)
            SizedBox(
              height: 110,
              child: Center(
                child: Text(
                  'NO TREND DATA AVAILABLE',
                  style: t.mono(size: 10.5, color: t.muted, letterSpacing: 0.7),
                ),
              ),
            )
          else
            SizedBox(
              height: 138,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < chartItems.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(child: _buildPairedBar(t, chartItems[i])),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(TerminalThemeContext t, String label, Color color) {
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
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }

  Widget _buildPairedBar(TerminalThemeContext t, PerformanceAnalytics data) {
    final punctuality = _toRatio(data.metrics.punctualityScore);
    final completion = _toRatio(data.metrics.completionRate);
    final initials = _initials(data.employeeName);
    const barHeight = 110.0;

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        SizedBox(
          height: barHeight,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Container(
                  height: (barHeight * punctuality).clamp(6.0, barHeight),
                  color: t.lime,
                ),
              ),
              const SizedBox(width: 2),
              Expanded(
                child: Container(
                  height: (barHeight * completion).clamp(6.0, barHeight),
                  color: t.cobalt,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          initials,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: t.mono(size: 9.5, weight: FontWeight.w700, color: t.muted),
        ),
      ],
    );
  }

  String _initials(String raw) {
    final cleaned = raw.trim();
    if (cleaned.isEmpty) return 'SW';
    final parts = cleaned
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return cleaned.substring(0, cleaned.length >= 2 ? 2 : 1).toUpperCase();
  }

  Widget _buildLeaderboard(
    TerminalThemeContext t,
    PerformanceAnalyticsState state,
  ) {
    if (state.analytics.isEmpty) {
      return TerminalPanel(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inbox_outlined, size: 20, color: t.muted),
            const SizedBox(width: 10),
            Text(
              'NO WORKER ANALYTICS AVAILABLE',
              style: t.mono(size: 10.5, color: t.muted, letterSpacing: 0.6),
            ),
          ],
        ),
      );
    }

    final ranked = List<PerformanceAnalytics>.from(state.analytics)
      ..sort((a, b) => b.score.compareTo(a.score));
    final top = ranked.take(10).toList();

    return Column(
      children: [
        for (var i = 0; i < top.length; i++) ...[
          _buildWorkerRow(t, top[i], i),
          if (i != top.length - 1) const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildWorkerRow(
    TerminalThemeContext t,
    PerformanceAnalytics data,
    int index,
  ) {
    final name = data.employeeName.trim().isNotEmpty
        ? data.employeeName.trim()
        : 'Support Worker';
    final accent = index.isEven ? t.lime : t.cobalt;
    final scoreValue = data.score <= 1.0 ? data.score * 100.0 : data.score;
    final trendDir = data.trends.direction.toUpperCase();

    return TerminalPanel(
      stripeColor: accent,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          TerminalMonogramTile(name: name, accent: accent, size: 42),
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
                const SizedBox(height: 2),
                Text(
                  '${data.comparison.ranking.toUpperCase()} • ${trendDir.isEmpty ? 'STABLE' : trendDir}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 9.5,
                    weight: FontWeight.w600,
                    color: t.muted,
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${data.metrics.totalAppointments} SHIFTS',
                style: t
                    .mono(size: 10, weight: FontWeight.w700, color: t.text)
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
              const SizedBox(height: 2),
              Text(
                '${scoreValue.toStringAsFixed(1)} SCORE',
                style: t
                    .mono(size: 10, weight: FontWeight.w800, color: accent)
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

  Future<void> _viewReport() async {
    final l10n = AppLocalizations.of(context)!;
    final orgState = ref.read(organizationProvider);
    final orgId = orgState.currentOrganization?.id;
    if (orgId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.organizationContextUnavailable)),
      );
      return;
    }
    await ref
        .read(performanceAnalyticsViewModelProvider.notifier)
        .analyzePerformanceTrends(employeeId: 'all', organizationId: orgId);
    if (!mounted) return;
    final trends = ref.read(performanceAnalyticsViewModelProvider).trends;
    final entries = trends?.entries
        .map((e) => '${e.key}: ${e.value}')
        .join('\n');
    final t = TerminalTheme.forContext(context);
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: t.panel,
        shape: Border.all(color: t.lime, width: 1.5),
        title: Text(
          l10n.performanceTrends.toUpperCase(),
          style: t.display(size: 16, color: t.text),
        ),
        content: SingleChildScrollView(
          child: Text(
            (entries == null || entries.isEmpty)
                ? 'No trend data returned.'
                : entries,
            style: t.mono(
              size: 11,
              weight: FontWeight.w500,
              color: t.text,
              height: 1.45,
            ),
          ),
        ),
        actions: [
          TerminalActionButton(
            label: l10n.close,
            expand: false,
            height: 38,
            uppercase: false,
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
        ],
      ),
    );
  }

  Future<void> _exportCsv() async {
    final state = ref.read(performanceAnalyticsViewModelProvider);
    final rows = state.analytics
        .map(
          (a) => [
            a.employeeId,
            a.employeeName,
            a.score.toString(),
            a.metrics.completionRate.toString(),
            a.metrics.avgRating.toString(),
          ],
        )
        .toList();
    final csv = WorkforceExportHelper.toCsv(const [
      'employee_id',
      'name',
      'score',
      'completion_rate',
      'avg_rating',
    ], rows);
    final result = await WorkforceExportHelper.saveTextFile(
      filename:
          'performance-analytics-${WorkforceExportHelper.fileTimestamp()}.csv',
      content: csv,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.cancelled
              ? 'Export cancelled'
              : result.saved
              ? 'Performance report exported'
              : 'Export failed',
        ),
      ),
    );
  }
}
