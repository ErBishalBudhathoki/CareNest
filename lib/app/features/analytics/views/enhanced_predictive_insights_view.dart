import 'package:carenest/app/features/analytics/models/analytics_models.dart';
import 'package:carenest/app/features/analytics/viewmodels/predictive_insights_viewmodel.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class EnhancedPredictiveInsightsView extends ConsumerStatefulWidget {
  const EnhancedPredictiveInsightsView({super.key});

  @override
  ConsumerState<EnhancedPredictiveInsightsView> createState() =>
      _EnhancedPredictiveInsightsViewState();
}

class _EnhancedPredictiveInsightsViewState
    extends ConsumerState<EnhancedPredictiveInsightsView>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  String _safeWorkerName(String raw) {
    final cleaned = raw.trim();
    if (cleaned.isEmpty || cleaned.contains('@')) return 'Employee';
    return cleaned;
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
  Widget build(BuildContext context) {
    final state = ref.watch(predictiveInsightsViewModelProvider);

    return Theme(
      data: TerminalTheme.ambient(context),
      child: Builder(
        builder: (context) {
          final t = TerminalTheme.forContext(context);
          final highRiskCount = state.churnPredictions
              .where((p) => p.riskLevel.toLowerCase() == 'high')
              .length;
          final totalRevenueForecast = state.revenueForecast.isNotEmpty
              ? state.revenueForecast.last.predictedRevenue
              : null;
          final totalSignals =
              state.revenueForecast.length +
              state.churnPredictions.length +
              state.demandForecast.length +
              (state.complianceRisk?.issues.length ?? 0);

          return Scaffold(
            backgroundColor: t.bg,
            appBar: TerminalAppBar(
              title: 'Predictive Insights',
              actions: [
                IconButton(
                  icon: Icon(Icons.refresh, color: t.onPrimary),
                  tooltip: 'Refresh predictions',
                  onPressed: () => ref
                      .read(predictiveInsightsViewModelProvider.notifier)
                      .fetchAllPredictions(),
                ),
              ],
            ),
            body: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                  child: Column(
                    children: [
                      TerminalContextBanner(
                        label: 'MODEL // ACTIVE',
                        title: 'NDIS TELEMETRY ENGINE',
                        trailingTag: '$totalSignals SIGNALS',
                        accent: t.lime,
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TerminalKpiTile(
                              label: 'CHURN RISK',
                              value: '$highRiskCount',
                              detail:
                                  '${state.churnPredictions.length} TRACKED',
                              accent: t.orange,
                              valueColor: highRiskCount > 0 ? t.orange : t.text,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TerminalKpiTile(
                              label: 'DEMAND',
                              value: '${state.demandForecast.length}',
                              detail: 'DAYS AHEAD',
                              accent: t.cobalt,
                              valueColor: t.cobalt,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TerminalKpiTile(
                              label: 'FORECAST',
                              value: totalRevenueForecast == null
                                  ? 'N/A'
                                  : _formatCompactCurrency(
                                      totalRevenueForecast,
                                    ),
                              detail: '${state.revenueForecast.length} PERIODS',
                              accent: t.lime,
                              valueColor: t.lime,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Container(
                  decoration: BoxDecoration(
                    color: t.panel,
                    border: Border(
                      top: BorderSide(color: t.line, width: 1),
                      bottom: BorderSide(color: t.line, width: 2),
                    ),
                  ),
                  child: TabBar(
                    controller: _tabController,
                    isScrollable: false,
                    indicatorSize: TabBarIndicatorSize.tab,
                    indicator: BoxDecoration(color: t.lime),
                    dividerColor: Colors.transparent,
                    labelColor: t.onPrimary,
                    unselectedLabelColor: t.muted,
                    labelStyle: t.mono(
                      size: 10.5,
                      weight: FontWeight.w800,
                      letterSpacing: 0.6,
                    ),
                    unselectedLabelStyle: t.mono(
                      size: 10.5,
                      weight: FontWeight.w700,
                      letterSpacing: 0.6,
                    ),
                    tabs: const [
                      Tab(text: 'REVENUE'),
                      Tab(text: 'CHURN'),
                      Tab(text: 'DEMAND'),
                      Tab(text: 'COMPLIANCE'),
                    ],
                  ),
                ),
                Expanded(
                  child: state.isLoading
                      ? const BauhausLoadingState(
                          message: 'Generating predictions...',
                        )
                      : state.error != null
                      ? BauhausErrorState(
                          description: state.error!,
                          onRetry: () => ref
                              .read(
                                predictiveInsightsViewModelProvider.notifier,
                              )
                              .fetchAllPredictions(),
                        )
                      : TabBarView(
                          controller: _tabController,
                          children: [
                            _buildRevenueForecastTab(context, state),
                            _buildChurnPredictionTab(context, state),
                            _buildDemandForecastTab(context, state),
                            _buildComplianceRiskTab(context, state),
                          ],
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildRevenueForecastTab(
    BuildContext context,
    PredictiveInsightsState state,
  ) {
    final t = TerminalTheme.forContext(context);
    if (state.revenueForecast.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: TerminalPanel(
            child: Text(
              AppLocalizations.of(context)!.noRevenueForecastAvailable,
              textAlign: TextAlign.center,
              style: t.mono(size: 12, weight: FontWeight.w600, color: t.muted),
            ),
          ),
        ),
      );
    }

    final firstMetric = state.revenueForecast.first;
    final lastMetric = state.revenueForecast.last;
    final isUp = lastMetric.predictedRevenue > firstMetric.predictedRevenue;
    final trendColor = isUp ? t.lime : t.orange;
    final trendIcon = isUp ? Icons.trending_up : Icons.trending_down;
    final growthRate = firstMetric.predictedRevenue > 0
        ? (lastMetric.predictedRevenue - firstMetric.predictedRevenue) /
              firstMetric.predictedRevenue
        : 0.0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TerminalPanel(
            stripeColor: trendColor,
            borderWidth: 1.5,
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: trendColor.withValues(alpha: 0.14),
                    border: Border.all(color: trendColor, width: 1.5),
                  ),
                  child: Icon(trendIcon, color: trendColor, size: 26),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'REVENUE TREND',
                        style: t.mono(
                          size: 9.5,
                          weight: FontWeight.w700,
                          color: t.muted,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isUp ? 'Growing' : 'Declining',
                        style: t.display(
                          size: 22,
                          weight: FontWeight.w800,
                          color: trendColor,
                        ),
                      ),
                    ],
                  ),
                ),
                if (growthRate != 0)
                  TerminalStatusChip(
                    label: '${(growthRate * 100).abs().toStringAsFixed(1)}%',
                    color: trendColor,
                    filled: true,
                    fontSize: 12,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          TerminalSectionBar(
            title: 'FORECAST',
            trailing: '${state.revenueForecast.length} PERIODS',
            accent: t.lime,
          ),
          const SizedBox(height: 10),
          ...state.revenueForecast.map((item) {
            final date = DateTime.tryParse(item.date);
            final dateStr = date != null
                ? DateFormat('MMM yyyy').format(date)
                : item.date;
            final confColor = _getConfidenceColor(t, item.confidence);

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TerminalPanel(
                stripeColor: confColor,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          dateStr.toUpperCase(),
                          style: t.display(
                            size: 14,
                            weight: FontWeight.w800,
                            color: t.text,
                          ),
                        ),
                        Text(
                          '\$${item.predictedRevenue.toStringAsFixed(2)}',
                          style: t
                              .mono(
                                size: 16,
                                weight: FontWeight.w800,
                                color: t.lime,
                              )
                              .copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'CONFIDENCE',
                          style: t.mono(
                            size: 9.5,
                            weight: FontWeight.w700,
                            color: t.muted,
                            letterSpacing: 0.7,
                          ),
                        ),
                        TerminalStatusChip(
                          label:
                              '${(item.confidence * 100).toStringAsFixed(0)}%',
                          color: confColor,
                          fontSize: 10,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TerminalProgressBar(
                      value: item.confidence,
                      color: confColor,
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildChurnPredictionTab(
    BuildContext context,
    PredictiveInsightsState state,
  ) {
    final t = TerminalTheme.forContext(context);
    if (state.churnPredictions.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: TerminalPanel(
            stripeColor: t.lime,
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check_circle, size: 48, color: t.lime),
                const SizedBox(height: 12),
                Text(
                  'No High-Risk Workers',
                  style: t.display(
                    size: 18,
                    weight: FontWeight.w800,
                    color: t.text,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'All workers have low churn risk',
                  style: t.mono(
                    size: 12,
                    weight: FontWeight.w500,
                    color: t.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final sortedPredictions = List<ChurnPrediction>.from(state.churnPredictions)
      ..sort((a, b) => b.churnScore.compareTo(a.churnScore));
    final highRiskCount = sortedPredictions
        .where((p) => p.riskLevel.toLowerCase() == 'high')
        .length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TerminalPanel(
            stripeColor: t.orange,
            borderWidth: 1.5,
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: t.orange.withValues(alpha: 0.14),
                    border: Border.all(color: t.orange, width: 1.5),
                  ),
                  child: Icon(Icons.warning_amber, color: t.orange, size: 26),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'AT-RISK WORKERS',
                        style: t.mono(
                          size: 9.5,
                          weight: FontWeight.w700,
                          color: t.muted,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$highRiskCount High Risk',
                        style: t.display(
                          size: 22,
                          weight: FontWeight.w800,
                          color: t.orange,
                        ),
                      ),
                    ],
                  ),
                ),
                TerminalStatusChip(
                  label: '${sortedPredictions.length} TOTAL',
                  color: t.orange,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          TerminalSectionBar(
            title: 'WORKER CHURN PREDICTIONS',
            trailing: 'SORTED BY SCORE',
            accent: t.orange,
          ),
          const SizedBox(height: 10),
          ...sortedPredictions.asMap().entries.map((entry) {
            final idx = entry.key;
            final prediction = entry.value;
            final riskColor = _getRiskColor(t, prediction.riskLevel);
            final displayName = _safeWorkerName(prediction.workerName);

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TerminalPanel(
                stripeColor: riskColor,
                borderWidth: 1.5,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'CHURN / RETENTION ALERT',
                          style: t.mono(
                            size: 9,
                            weight: FontWeight.w800,
                            color: riskColor,
                            letterSpacing: 0.8,
                          ),
                        ),
                        Text(
                          'PRIORITY ${(idx + 1).toString().padLeft(2, '0')}',
                          style: t.mono(
                            size: 9,
                            weight: FontWeight.w700,
                            color: t.muted,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        TerminalMonogramTile(
                          name: displayName,
                          accent: riskColor,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                displayName.toUpperCase(),
                                style: t.display(
                                  size: 16,
                                  weight: FontWeight.w800,
                                  color: t.text,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'RISK LEVEL: ${prediction.riskLevel.toUpperCase()}',
                                style: t.mono(
                                  size: 9.5,
                                  weight: FontWeight.w700,
                                  color: t.muted,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ],
                          ),
                        ),
                        TerminalStatusChip(
                          label: '${prediction.churnScore.toStringAsFixed(0)}%',
                          color: riskColor,
                          filled: true,
                          fontSize: 12,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${prediction.churnScore.toStringAsFixed(0)}% PROBABILITY',
                          style: t.mono(
                            size: 9.5,
                            weight: FontWeight.w800,
                            color: riskColor,
                            letterSpacing: 0.6,
                          ),
                        ),
                        Text(
                          '${prediction.riskLevel.toUpperCase()} RISK',
                          style: t.mono(
                            size: 9.5,
                            weight: FontWeight.w700,
                            color: t.muted,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    TerminalProgressBar(
                      value: (prediction.churnScore / 100).clamp(0.0, 1.0),
                      color: riskColor,
                    ),
                    if (prediction.factors.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: t.panel,
                          border: Border.all(color: t.line, width: 1),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'RISK FACTORS',
                              style: t.mono(
                                size: 9.5,
                                weight: FontWeight.w800,
                                color: t.text,
                                letterSpacing: 0.7,
                              ),
                            ),
                            const SizedBox(height: 4),
                            ...prediction.factors
                                .take(3)
                                .map(
                                  (factor) => Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            top: 5,
                                          ),
                                          child: Container(
                                            width: 5,
                                            height: 5,
                                            color: riskColor,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            factor.description,
                                            style: t.mono(
                                              size: 11,
                                              weight: FontWeight.w500,
                                              color: t.text,
                                              height: 1.35,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                          ],
                        ),
                      ),
                    ],
                    if (prediction.recommendations.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: t.cobalt.withValues(alpha: 0.12),
                          border: Border.all(color: t.cobalt, width: 1),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.lightbulb_outline,
                              size: 15,
                              color: t.cobalt,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                prediction.recommendations.first,
                                style: t.mono(
                                  size: 11,
                                  weight: FontWeight.w600,
                                  color: t.text,
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildDemandForecastTab(
    BuildContext context,
    PredictiveInsightsState state,
  ) {
    final t = TerminalTheme.forContext(context);
    if (state.demandForecast.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: TerminalPanel(
            child: Text(
              AppLocalizations.of(context)!.noDemandForecastAvailable,
              textAlign: TextAlign.center,
              style: t.mono(size: 12, weight: FontWeight.w600, color: t.muted),
            ),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TerminalSectionBar(
            title: 'DEMAND FORECAST',
            trailing: '${state.demandForecast.length} DAYS',
            accent: t.cobalt,
          ),
          const SizedBox(height: 10),
          ...state.demandForecast.map((forecast) {
            final dateStr = DateFormat('EEE, dd/MM').format(forecast.date);

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TerminalPanel(
                stripeColor: t.cobalt,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final badge = TerminalStatusChip(
                          label:
                              '${forecast.predictedAppointments.toStringAsFixed(0)} appointments',
                          color: t.lime,
                          filled: true,
                          fontSize: 11,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                        );

                        if (constraints.maxWidth < 460) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                dateStr.toUpperCase(),
                                style: t.display(
                                  size: 15,
                                  weight: FontWeight.w800,
                                  color: t.text,
                                ),
                              ),
                              const SizedBox(height: 8),
                              badge,
                            ],
                          );
                        }

                        return Row(
                          children: [
                            Expanded(
                              child: Text(
                                dateStr.toUpperCase(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.display(
                                  size: 15,
                                  weight: FontWeight.w800,
                                  color: t.text,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            badge,
                          ],
                        );
                      },
                    ),
                    if (forecast.peakHours.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Peak Hours: ${forecast.peakHours.map((h) => '$h:00').join(', ')}',
                        style: t.mono(
                          size: 11,
                          weight: FontWeight.w600,
                          color: t.muted,
                        ),
                      ),
                    ],
                    if (forecast.capacityRecommendation.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: t.cobalt.withValues(alpha: 0.12),
                          border: Border.all(color: t.cobalt, width: 1),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.info_outline, size: 15, color: t.cobalt),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                forecast.capacityRecommendation,
                                style: t.mono(
                                  size: 11,
                                  weight: FontWeight.w500,
                                  color: t.text,
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildComplianceRiskTab(
    BuildContext context,
    PredictiveInsightsState state,
  ) {
    final t = TerminalTheme.forContext(context);
    final risk = state.complianceRisk;

    if (risk == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: TerminalPanel(
            child: Text(
              AppLocalizations.of(context)!.noComplianceDataAvailable,
              textAlign: TextAlign.center,
              style: t.mono(size: 12, weight: FontWeight.w600, color: t.muted),
            ),
          ),
        ),
      );
    }

    final riskColor = _getRiskColor(t, risk.riskLevel);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TerminalPanel(
            stripeColor: riskColor,
            borderWidth: 1.5,
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: riskColor.withValues(alpha: 0.14),
                        border: Border.all(color: riskColor, width: 1.5),
                      ),
                      child: Icon(
                        risk.riskLevel.toLowerCase() == 'low'
                            ? Icons.check_circle
                            : Icons.warning_amber,
                        color: riskColor,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'COMPLIANCE SCORE',
                            style: t.mono(
                              size: 9.5,
                              weight: FontWeight.w700,
                              color: t.muted,
                              letterSpacing: 0.8,
                            ),
                          ),
                          Text(
                            '${risk.overallScore.toStringAsFixed(0)}%',
                            style: t
                                .mono(
                                  size: 30,
                                  weight: FontWeight.w800,
                                  color: riskColor,
                                )
                                .copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                          ),
                        ],
                      ),
                    ),
                    TerminalStatusChip(
                      label: risk.riskLevel.toUpperCase(),
                      color: riskColor,
                      filled: true,
                      fontSize: 11,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TerminalProgressBar(
                  value: (risk.overallScore / 100).clamp(0.0, 1.0),
                  color: riskColor,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TerminalKpiTile(
                        label: 'Issues',
                        value: risk.issues.length.toString(),
                        accent: t.orange,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TerminalKpiTile(
                        label: 'At-Risk Workers',
                        value: risk.workerRisks.length.toString(),
                        accent: t.cobalt,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TerminalKpiTile(
                        label: 'Next Audit',
                        value: DateFormat('dd/MM').format(risk.nextAudit),
                        accent: t.lime,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (risk.issues.isNotEmpty) ...[
            const SizedBox(height: 16),
            TerminalSectionBar(
              title: 'COMPLIANCE ISSUES',
              trailing: '${risk.issues.length} OPEN',
              accent: t.error,
            ),
            const SizedBox(height: 10),
            ...risk.issues.map((issue) {
              final severityColor = _getSeverityColor(t, issue.severity);

              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: TerminalPanel(
                  stripeColor: severityColor,
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: severityColor.withValues(alpha: 0.14),
                          border: Border.all(color: severityColor, width: 1.5),
                        ),
                        child: Text(
                          issue.count.toString(),
                          style: t
                              .mono(
                                size: 17,
                                weight: FontWeight.w800,
                                color: severityColor,
                              )
                              .copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              issue.description,
                              style: t.display(
                                size: 13.5,
                                weight: FontWeight.w700,
                                color: t.text,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              issue.type.toUpperCase(),
                              style: t.mono(
                                size: 9.5,
                                weight: FontWeight.w700,
                                color: t.muted,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      TerminalStatusChip(
                        label: issue.severity.toUpperCase(),
                        color: severityColor,
                        filled: true,
                        fontSize: 9.5,
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Color _getConfidenceColor(TerminalThemeContext t, double confidence) {
    if (confidence >= 0.8) return t.lime;
    if (confidence >= 0.6) return t.cobalt;
    return t.orange;
  }

  Color _getRiskColor(TerminalThemeContext t, String riskLevel) {
    switch (riskLevel.toLowerCase()) {
      case 'high':
        return t.error;
      case 'medium':
        return t.orange;
      default:
        return t.lime;
    }
  }

  Color _getSeverityColor(TerminalThemeContext t, String severity) {
    switch (severity.toLowerCase()) {
      case 'critical':
        return t.error;
      case 'high':
        return t.orange;
      case 'medium':
        return t.cobalt;
      default:
        return t.lime;
    }
  }
}
