import 'dart:math' as math;

import 'package:carenest/app/core/providers/organization_provider.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/workforce_optimization/models/workforce_models.dart';
import 'package:carenest/app/features/workforce_optimization/utils/workforce_export_helper.dart';
import 'package:carenest/app/features/workforce_optimization/viewmodels/workforce_planning_viewmodel.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class WorkforcePlanningView extends ConsumerStatefulWidget {
  const WorkforcePlanningView({super.key});

  @override
  ConsumerState<WorkforcePlanningView> createState() =>
      _WorkforcePlanningViewState();
}

class _WorkforcePlanningViewState extends ConsumerState<WorkforcePlanningView> {
  static const List<String> _horizons = ['NEXT 30D', '90D', 'FY'];
  static const List<int> _horizonDays = [30, 90, 365];

  int _selectedHorizonIndex = 0;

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
      final days = _horizonDays[_selectedHorizonIndex];
      final now = DateTime.now();
      final startDate = now.toIso8601String();
      final endDate = now.add(Duration(days: days)).toIso8601String();

      ref
          .read(workforcePlanningViewModelProvider.notifier)
          .forecastDemand(
            organizationId: orgId,
            startDate: startDate,
            endDate: endDate,
            horizon: days,
          );

      ref
          .read(workforcePlanningViewModelProvider.notifier)
          .predictTurnover(organizationId: orgId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(workforcePlanningViewModelProvider);

    return Theme(
      data: TerminalTheme.ambient(context),
      child: Scaffold(
        backgroundColor: t.bg,
        appBar: TerminalAppBar(
          title: 'Workforce Plan',
          subtitle: 'AI Demand & Staffing',
          centerTitle: false,
          actions: [
            _buildHeaderTag(t, 'NDIS OPS'),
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
                            labels: _horizons,
                            selectedIndex: _selectedHorizonIndex,
                            onSelected: (index) {
                              if (_selectedHorizonIndex == index) return;
                              setState(() => _selectedHorizonIndex = index);
                              _loadData();
                            },
                          ),
                          const SizedBox(height: 14),
                          _buildKpiRow(t, state),
                          const SizedBox(height: 14),
                          _buildDemandChartPanel(t, state),
                          const SizedBox(height: 18),
                          TerminalSectionBar(
                            title: 'Demand Schedule',
                            trailing:
                                '${state.forecast.take(7).length.toString().padLeft(2, '0')} DAYS',
                          ),
                          const SizedBox(height: 10),
                          _buildDemandSchedule(t, state),
                          const SizedBox(height: 18),
                          TerminalSectionBar(
                            title: 'Skill Gaps',
                            trailing:
                                '${state.skillGaps.length.toString().padLeft(2, '0')} ACTIVE',
                          ),
                          const SizedBox(height: 10),
                          _buildSkillGaps(t, state),
                          const SizedBox(height: 18),
                          TerminalSectionBar(
                            title: 'Turnover Risk',
                            trailing:
                                '${state.turnoverPredictions.length.toString().padLeft(2, '0')} TRACKED',
                          ),
                          const SizedBox(height: 10),
                          _buildTurnoverPredictions(t, state),
                        ],
                      ),
                    ),
                  ),
                  TerminalBottomActionBar(
                    child: Row(
                      children: [
                        Expanded(
                          child: TerminalActionButton(
                            label: l10n.runScenario,
                            icon: Icons.analytics_outlined,
                            uppercase: false,
                            onPressed: _runScenarioAnalysis,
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
              'FORECASTING DEMAND...',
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

  Widget _buildKpiRow(TerminalThemeContext t, WorkforcePlanningState state) {
    final headcount =
        state.optimization?.currentCapacity ??
        (state.forecast.isNotEmpty ? state.forecast.first.predicted : null);
    final totalGap = state.skillGaps.fold<int>(0, (sum, g) => sum + g.gap);
    final accuracy = state.confidence?.accuracy;
    final accuracyText = accuracy != null
        ? '${(accuracy > 1 ? accuracy : accuracy * 100).clamp(0, 100).toStringAsFixed(0)}%'
        : '—';

    return Row(
      children: [
        Expanded(
          child: TerminalKpiTile(
            label: 'Headcount',
            value: headcount != null ? '$headcount' : '—',
            accent: t.cobalt,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TerminalKpiTile(
            label: 'Skill Gap',
            value: totalGap > 0 ? '-$totalGap' : '0',
            accent: totalGap > 0 ? t.orange : t.lime,
            valueColor: totalGap > 0 ? t.orange : t.lime,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TerminalKpiTile(
            label: 'Forecast',
            value: accuracyText,
            accent: t.lime,
            valueColor: t.lime,
          ),
        ),
      ],
    );
  }

  Widget _buildDemandChartPanel(
    TerminalThemeContext t,
    WorkforcePlanningState state,
  ) {
    final bars = state.forecast.take(6).toList();
    final maxUpper = bars.isEmpty
        ? 1
        : bars.fold<int>(
            1,
            (prev, item) =>
                math.max(prev, math.max(item.upper, item.predicted)),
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
                  'DEMAND VS VARIANCE',
                  style: t.display(
                    size: 12.5,
                    color: t.text,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
              _buildLegendDot(t, 'PREDICTED', t.lime),
              const SizedBox(width: 10),
              _buildLegendDot(t, 'SHORTFALL', t.orange),
            ],
          ),
          const SizedBox(height: 16),
          if (bars.isEmpty)
            SizedBox(
              height: 110,
              child: Center(
                child: Text(
                  'NO FORECAST DATA AVAILABLE',
                  style: t.mono(size: 10.5, color: t.muted, letterSpacing: 0.7),
                ),
              ),
            )
          else
            SizedBox(
              height: 150,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < bars.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: _buildDemandBar(t, bars[i], maxUpper, i + 1),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLegendDot(TerminalThemeContext t, String label, Color color) {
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
            color: color,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }

  Widget _buildDemandBar(
    TerminalThemeContext t,
    DemandForecast forecast,
    int maxUpper,
    int index,
  ) {
    final predictedRatio = (forecast.predicted / maxUpper).clamp(0.08, 1.0);
    final shortfall = math.max(0, forecast.upper - forecast.predicted);
    final shortfallRatio = (shortfall / maxUpper).clamp(
      0.0,
      1.0 - predictedRatio,
    );
    const barAreaHeight = 122.0;
    final label = DateFormat('d/M').format(forecast.date);

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        SizedBox(
          height: barAreaHeight,
          width: double.infinity,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (shortfall > 0)
                Container(
                  width: double.infinity,
                  height: math.max(4, barAreaHeight * shortfallRatio),
                  color: t.orange,
                ),
              Container(
                width: double.infinity,
                height: math.max(8, barAreaHeight * predictedRatio),
                color: t.lime,
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label.isEmpty ? 'W$index' : label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: t.mono(size: 9.5, weight: FontWeight.w700, color: t.muted),
        ),
      ],
    );
  }

  Widget _buildDemandSchedule(
    TerminalThemeContext t,
    WorkforcePlanningState state,
  ) {
    if (state.forecast.isEmpty) {
      return _buildEmptyState(t, 'No forecast data available');
    }

    final items = state.forecast.take(7).toList();
    return TerminalPanel(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            _buildForecastItem(t, items[i]),
            if (i != items.length - 1)
              Divider(color: t.line, height: 1, thickness: 1),
          ],
        ],
      ),
    );
  }

  Widget _buildForecastItem(TerminalThemeContext t, DemandForecast forecast) {
    final dateStr = DateFormat('EEE, dd MMM yyyy').format(forecast.date);
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: t.cobalt.withValues(alpha: t.isLight ? 0.14 : 0.16),
              border: Border.all(color: t.cobalt, width: 1.2),
            ),
            child: Icon(
              Icons.calendar_today_outlined,
              size: 17,
              color: t.cobalt,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dateStr.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 11.5,
                    weight: FontWeight.w800,
                    color: t.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'RANGE: ${forecast.lower}–${forecast.upper} STAFF',
                  style: t.mono(
                    size: 9.5,
                    weight: FontWeight.w600,
                    color: t.muted,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${forecast.predicted}',
                style: t
                    .mono(size: 18, weight: FontWeight.w800, color: t.lime)
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
              Text(
                'FTE',
                style: t.mono(size: 9, weight: FontWeight.w700, color: t.muted),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSkillGaps(TerminalThemeContext t, WorkforcePlanningState state) {
    if (state.skillGaps.isEmpty) {
      return _buildEmptyState(t, 'No skill gaps identified');
    }

    final gaps = state.skillGaps.take(5).toList();
    return Column(
      children: [
        for (var i = 0; i < gaps.length; i++) ...[
          _buildSkillGapCard(t, gaps[i]),
          if (i != gaps.length - 1) const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildSkillGapCard(TerminalThemeContext t, SkillGap gap) {
    final isShortfall = gap.gap > 0;
    final accent = isShortfall ? t.orange : t.cobalt;
    final ratio = gap.required > 0
        ? (gap.current / gap.required).clamp(0.0, 1.0)
        : 1.0;

    return TerminalPanel(
      stripeColor: accent,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  gap.skill.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.display(
                    size: 14,
                    weight: FontWeight.w800,
                    color: t.text,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TerminalStatusChip(
                label: isShortfall ? 'SHORTFALL' : 'BALANCED',
                color: accent,
              ),
            ],
          ),
          const SizedBox(height: 8),
          TerminalProgressBar(value: ratio, color: accent),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${gap.current.toString().padLeft(2, '0')} / ${gap.required.toString().padLeft(2, '0')} FTE',
                style: t
                    .mono(size: 10.5, weight: FontWeight.w700, color: t.text)
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
              Text(
                isShortfall ? 'GAP: -${gap.gap}' : '100% STAFFED',
                style: t.mono(
                  size: 10,
                  weight: FontWeight.w800,
                  color: isShortfall ? t.orange : t.lime,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTurnoverPredictions(
    TerminalThemeContext t,
    WorkforcePlanningState state,
  ) {
    if (state.turnoverPredictions.isEmpty) {
      return _buildEmptyState(t, 'No turnover predictions available');
    }

    final predictions = state.turnoverPredictions.take(5).toList();
    return Column(
      children: [
        for (var i = 0; i < predictions.length; i++) ...[
          _buildTurnoverItem(t, predictions[i], i + 1),
          if (i != predictions.length - 1) const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildTurnoverItem(
    TerminalThemeContext t,
    TurnoverPrediction prediction,
    int index,
  ) {
    final risk = prediction.riskScore > 1.0
        ? prediction.riskScore / 100.0
        : prediction.riskScore;
    final clampedRisk = risk.clamp(0.0, 1.0);
    final riskColor = clampedRisk > 0.7
        ? t.error
        : clampedRisk > 0.4
        ? t.orange
        : t.lime;
    final riskLabel = prediction.riskLevel.isNotEmpty
        ? prediction.riskLevel
        : (clampedRisk > 0.7
              ? 'HIGH'
              : clampedRisk > 0.4
              ? 'MEDIUM'
              : 'LOW');
    // TurnoverPrediction model has no name field; never display raw IDs.
    final displayName = 'Support Worker $index';

    return TerminalPanel(
      stripeColor: riskColor,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          TerminalMonogramTile(name: displayName, accent: riskColor, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.display(size: 13.5, color: t.text),
                ),
                const SizedBox(height: 4),
                TerminalProgressBar(
                  value: clampedRisk,
                  color: riskColor,
                  height: 5,
                ),
                const SizedBox(height: 4),
                Text(
                  'RISK ${(clampedRisk * 100).toStringAsFixed(0)}%'
                  '${prediction.factors.isNotEmpty ? ' • ${prediction.factors.first}' : ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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

  /// Compares two staffing scenarios (+2 and +5 staff) and shows the outcome.
  Future<void> _runScenarioAnalysis() async {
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
        .read(workforcePlanningViewModelProvider.notifier)
        .analyzeScenarios(
          organizationId: orgId,
          scenarios: const [
            {
              'name': 'Conservative (+2 staff)',
              'parameters': {'staffIncrease': 2},
            },
            {
              'name': 'Aggressive (+5 staff)',
              'parameters': {'staffIncrease': 5},
            },
          ],
        );
    if (!mounted) return;
    final scenarios = ref.read(workforcePlanningViewModelProvider).scenarios;
    if (scenarios.isEmpty) {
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
          l10n.scenarioComparison.toUpperCase(),
          style: t.display(size: 16, color: t.text),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final s in scenarios) ...[
                TerminalPanel(
                  color: t.card,
                  stripeColor: t.lime,
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.name.toUpperCase(),
                        style: t.mono(
                          size: 11,
                          weight: FontWeight.w800,
                          color: t.text,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Net benefit: ${s.netBenefit.toStringAsFixed(2)}\n'
                        'ROI: ${s.roi.toStringAsFixed(2)}\n'
                        'Feasibility: ${s.feasibility}',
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
                const SizedBox(height: 8),
              ],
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
    final state = ref.read(workforcePlanningViewModelProvider);
    final rows = state.scenarios
        .map(
          (s) => [
            s.name,
            s.projectedRevenue.toString(),
            s.projectedCost.toString(),
            s.netBenefit.toString(),
            s.roi.toString(),
            s.feasibility,
          ],
        )
        .toList();
    final csv = WorkforceExportHelper.toCsv(const [
      'scenario',
      'projected_revenue',
      'projected_cost',
      'net_benefit',
      'roi',
      'feasibility',
    ], rows);
    final result = await WorkforceExportHelper.saveTextFile(
      filename:
          'workforce-scenarios-${WorkforceExportHelper.fileTimestamp()}.csv',
      content: csv,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.cancelled
              ? 'Export cancelled'
              : result.saved
              ? 'Scenarios exported'
              : 'Export failed',
        ),
      ),
    );
  }
}
