import 'dart:math' as math;

import 'package:carenest/app/core/providers/organization_provider.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/workforce_optimization/models/workforce_models.dart';
import 'package:carenest/app/features/workforce_optimization/utils/workforce_export_helper.dart';
import 'package:carenest/app/features/workforce_optimization/viewmodels/business_intelligence_viewmodel.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class BusinessIntelligenceView extends ConsumerStatefulWidget {
  const BusinessIntelligenceView({super.key});

  @override
  ConsumerState<BusinessIntelligenceView> createState() =>
      _BusinessIntelligenceViewState();
}

class _BusinessIntelligenceViewState
    extends ConsumerState<BusinessIntelligenceView> {
  static const List<String> _periodLabels = ['7D', '30D', '90D', 'YTD'];
  static const List<String> _periodKeys = ['week', 'month', 'quarter', 'year'];

  int _selectedPeriodIndex = 1;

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
      final period = _periodKeys[_selectedPeriodIndex];
      ref
          .read(businessIntelligenceViewModelProvider.notifier)
          .getExecutiveDashboard(organizationId: orgId, period: period);

      ref
          .read(businessIntelligenceViewModelProvider.notifier)
          .predictChurn(organizationId: orgId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(businessIntelligenceViewModelProvider);

    return Theme(
      data: TerminalTheme.ambient(context),
      child: Scaffold(
        backgroundColor: t.bg,
        appBar: TerminalAppBar(
          title: 'Business Intel',
          subtitle: 'Executive Telemetry',
          centerTitle: false,
          actions: [
            _buildHeaderTag(t, 'NDIS // BI'),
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
                          TerminalFilterBar(
                            labels: _periodLabels,
                            selectedIndex: _selectedPeriodIndex,
                            onSelected: (index) {
                              if (_selectedPeriodIndex == index) return;
                              setState(() => _selectedPeriodIndex = index);
                              _loadData();
                            },
                          ),
                          const SizedBox(height: 14),
                          _buildKpiRow(t, state),
                          const SizedBox(height: 14),
                          _buildRevenueForecastPanel(t, state),
                          const SizedBox(height: 18),
                          TerminalSectionBar(
                            title: 'Operational Scorecard',
                            trailing:
                                'LIVE // ${_periodLabels[_selectedPeriodIndex]}',
                          ),
                          const SizedBox(height: 10),
                          _buildScorecard(t, state),
                          const SizedBox(height: 18),
                          TerminalSectionBar(
                            title: 'Churn Risk',
                            trailing:
                                '${state.churnPredictions.length.toString().padLeft(2, '0')} CLIENTS',
                          ),
                          const SizedBox(height: 10),
                          _buildChurnPrediction(t, state),
                        ],
                      ),
                    ),
                  ),
                  TerminalBottomActionBar(
                    child: Row(
                      children: [
                        Expanded(
                          child: TerminalActionButton(
                            label: l10n.whatIf,
                            icon: Icons.analytics_outlined,
                            uppercase: false,
                            onPressed: _runWhatIf,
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
              'LOADING EXECUTIVE INTEL...',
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

  Widget _buildKpiRow(TerminalThemeContext t, BusinessIntelligenceState state) {
    final dash = state.dashboard;
    final revenue = dash != null
        ? '\$${(dash.kpis.totalRevenue / 1000).toStringAsFixed(1)}K'
        : '—';
    final utilization = dash != null
        ? '${(_toRatio(dash.operations.utilization) * 100).toStringAsFixed(1)}%'
        : '—';
    final growth = dash?.kpis.growth;
    final growthText = growth != null
        ? '${growth >= 0 ? '+' : ''}${growth.toStringAsFixed(1)}%'
        : '—';
    final growthAccent = (growth ?? 0) >= 0 ? t.cobalt : t.error;

    return Row(
      children: [
        Expanded(
          child: TerminalKpiTile(
            label: 'Revenue',
            value: revenue,
            accent: t.lime,
            valueColor: t.lime,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TerminalKpiTile(
            label: 'Utilisation',
            value: utilization,
            accent: t.line,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TerminalKpiTile(
            label: 'Growth',
            value: growthText,
            accent: growthAccent,
            valueColor: growthAccent,
          ),
        ),
      ],
    );
  }

  Widget _buildRevenueForecastPanel(
    TerminalThemeContext t,
    BusinessIntelligenceState state,
  ) {
    final forecasts = state.revenueForecast.take(6).toList();
    final maxVal = forecasts.isEmpty
        ? 1.0
        : forecasts.fold<double>(
            1.0,
            (prev, f) => math.max(prev, math.max(f.predicted, f.upper)),
          );

    return TerminalPanel(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'REVENUE FORECAST',
                  style: t.display(size: 13, color: t.text, letterSpacing: 0.7),
                ),
              ),
              Text(
                'AUD (\$K)',
                style: t.mono(
                  size: 9.5,
                  weight: FontWeight.w700,
                  color: t.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _buildLegendItem(t, 'PREDICTED', t.lime),
              const SizedBox(width: 12),
              _buildLegendItem(t, 'UPPER BAND', t.cobalt),
            ],
          ),
          const SizedBox(height: 14),
          if (forecasts.isEmpty)
            SizedBox(
              height: 100,
              child: Center(
                child: Text(
                  'NO FORECAST DATA AVAILABLE',
                  style: t.mono(size: 10.5, color: t.muted, letterSpacing: 0.7),
                ),
              ),
            )
          else ...[
            SizedBox(
              height: 132,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < forecasts.length; i++) ...[
                    if (i > 0) const SizedBox(width: 10),
                    Expanded(child: _buildForecastBar(t, forecasts[i], maxVal)),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            Divider(color: t.line, height: 1, thickness: 1),
            const SizedBox(height: 8),
            for (final f in forecasts.take(4))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'PERIOD ${f.period}',
                      style: t.mono(
                        size: 10,
                        weight: FontWeight.w700,
                        color: t.muted,
                      ),
                    ),
                    Text(
                      '\$${(f.predicted / 1000).toStringAsFixed(1)}K '
                      '(\$${(f.lower / 1000).toStringAsFixed(1)}K–\$${(f.upper / 1000).toStringAsFixed(1)}K)',
                      style: t
                          .mono(
                            size: 10,
                            weight: FontWeight.w800,
                            color: t.lime,
                          )
                          .copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                  ],
                ),
              ),
          ],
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

  Widget _buildForecastBar(
    TerminalThemeContext t,
    RevenueForecast forecast,
    double maxVal,
  ) {
    const barArea = 104.0;
    final predH = (forecast.predicted / maxVal * barArea).clamp(6.0, barArea);
    final upperH = (forecast.upper / maxVal * barArea).clamp(6.0, barArea);

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        SizedBox(
          height: barArea,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Container(height: predH, color: t.lime),
              ),
              const SizedBox(width: 2),
              Expanded(
                child: Container(height: upperH, color: t.cobalt),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'P${forecast.period}',
          style: t.mono(size: 9.5, weight: FontWeight.w700, color: t.muted),
        ),
      ],
    );
  }

  Widget _buildScorecard(
    TerminalThemeContext t,
    BusinessIntelligenceState state,
  ) {
    final dash = state.dashboard;
    if (dash == null) {
      return _buildEmptyState(t, 'No KPI data available');
    }

    final rows = [
      _ScorecardRow(
        label: 'Completion Rate',
        ratio: _toRatio(dash.kpis.completionRate),
        target: 0.95,
      ),
      _ScorecardRow(
        label: 'Billable Utilisation',
        ratio: _toRatio(dash.operations.utilization),
        target: 0.85,
      ),
      _ScorecardRow(
        label: 'Client Retention',
        ratio: _toRatio(dash.clients.retention),
        target: 0.90,
      ),
      _ScorecardRow(
        label: 'On-Time Delivery',
        ratio: _toRatio(dash.operations.onTimeRate),
        target: 0.95,
      ),
    ];

    return TerminalPanel(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            _buildScorecardItem(t, rows[i]),
            if (i != rows.length - 1) ...[
              const SizedBox(height: 12),
              Divider(color: t.line, height: 1, thickness: 1),
              const SizedBox(height: 12),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildScorecardItem(TerminalThemeContext t, _ScorecardRow row) {
    final meetsTarget = row.ratio >= row.target;
    final accent = meetsTarget
        ? t.lime
        : row.ratio >= row.target - 0.08
        ? t.cobalt
        : t.orange;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                row.label.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.mono(
                  size: 10.5,
                  weight: FontWeight.w800,
                  color: t.text,
                ),
              ),
            ),
            Text(
              '${(row.ratio * 100).toStringAsFixed(1)}%',
              style: t
                  .mono(size: 11, weight: FontWeight.w800, color: accent)
                  .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
            Text(
              ' / ${(row.target * 100).toStringAsFixed(0)}% TGT',
              style: t.mono(size: 9.5, weight: FontWeight.w600, color: t.muted),
            ),
          ],
        ),
        const SizedBox(height: 6),
        TerminalProgressBar(value: row.ratio, color: accent, height: 7),
      ],
    );
  }

  Widget _buildChurnPrediction(
    TerminalThemeContext t,
    BusinessIntelligenceState state,
  ) {
    if (state.churnPredictions.isEmpty) {
      return _buildEmptyState(t, 'No churn predictions available');
    }

    final items = state.churnPredictions.take(5).toList();
    return Column(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          _buildChurnItem(t, items[i]),
          if (i != items.length - 1) const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildChurnItem(TerminalThemeContext t, ChurnPrediction prediction) {
    final name = prediction.clientName.trim().isNotEmpty
        ? prediction.clientName.trim()
        : 'Client';
    final risk = _toRatio(prediction.churnScore);
    final riskColor = risk > 0.7
        ? t.error
        : risk > 0.4
        ? t.orange
        : t.lime;
    final riskLabel = prediction.churnRisk.isNotEmpty
        ? prediction.churnRisk
        : (risk > 0.7
              ? 'HIGH'
              : risk > 0.4
              ? 'MEDIUM'
              : 'LOW');

    return TerminalPanel(
      stripeColor: riskColor,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          TerminalMonogramTile(name: name, accent: riskColor, size: 40),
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
                TerminalProgressBar(value: risk, color: riskColor, height: 5),
                const SizedBox(height: 4),
                Text(
                  'RISK ${(risk * 100).toStringAsFixed(0)}% • LTV \$${prediction.lifetimeValue.toStringAsFixed(0)}',
                  style: t.mono(
                    size: 9.5,
                    weight: FontWeight.w600,
                    color: t.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TerminalStatusChip(label: riskLabel, color: riskColor),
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

  /// Runs a baseline-growth what-if scenario and shows the outcome.
  Future<void> _runWhatIf() async {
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
        .read(businessIntelligenceViewModelProvider.notifier)
        .analyzeWhatIfScenario(
          organizationId: orgId,
          scenario: const {
            'name': 'Baseline growth (+10% demand, +1 worker)',
            'changes': {
              'appointmentGrowth': 0.1,
              'additionalWorkers': 1,
              'revenueGrowth': 0.1,
            },
          },
        );
    if (!mounted) return;
    final scenario = ref
        .read(businessIntelligenceViewModelProvider)
        .whatIfScenario;
    if (scenario == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.scenarioAnalysisFailed)));
      return;
    }
    final t = TerminalTheme.forContext(context);
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: t.panel,
        shape: Border.all(color: t.lime, width: 1.5),
        title: Text(
          scenario.name.toUpperCase(),
          style: t.display(size: 15.5, color: t.text),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TerminalPanel(
                color: t.card,
                stripeColor: t.lime,
                padding: const EdgeInsets.all(10),
                child: Text(
                  'Decision: ${scenario.recommendation.decision} '
                  '(${scenario.recommendation.confidence} confidence)\n'
                  'Revenue change: ${scenario.impact.revenueChange.toStringAsFixed(2)} '
                  '(${scenario.impact.revenueChangePercent})\n'
                  'Feasibility: ${scenario.feasibility.rating}',
                  style: t.mono(
                    size: 10.5,
                    weight: FontWeight.w600,
                    color: t.text,
                    height: 1.45,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                scenario.recommendation.reasoning,
                style: t.mono(
                  size: 10.5,
                  weight: FontWeight.w500,
                  color: t.muted,
                  height: 1.4,
                ),
              ),
            ],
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
    final state = ref.read(businessIntelligenceViewModelProvider);
    final rows = state.revenueForecast
        .map(
          (f) => [
            f.period.toString(),
            f.predicted.toString(),
            f.lower.toString(),
            f.upper.toString(),
          ],
        )
        .toList();
    final csv = WorkforceExportHelper.toCsv(const [
      'period',
      'predicted',
      'lower',
      'upper',
    ], rows);
    final result = await WorkforceExportHelper.saveTextFile(
      filename: 'revenue-forecast-${WorkforceExportHelper.fileTimestamp()}.csv',
      content: csv,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.cancelled
              ? 'Export cancelled'
              : result.saved
              ? 'Forecast exported'
              : 'Export failed',
        ),
      ),
    );
  }
}

class _ScorecardRow {
  final String label;
  final double ratio;
  final double target;

  const _ScorecardRow({
    required this.label,
    required this.ratio,
    required this.target,
  });
}
