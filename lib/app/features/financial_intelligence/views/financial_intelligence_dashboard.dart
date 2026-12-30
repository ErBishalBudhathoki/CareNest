import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/financial_intelligence/viewmodels/cashflow_viewmodel.dart';
import 'package:carenest/app/features/financial_intelligence/viewmodels/financial_analytics_viewmodel.dart';
import 'package:carenest/app/features/financial_intelligence/viewmodels/revenue_forecasting_viewmodel.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class FinancialIntelligenceDashboard extends ConsumerStatefulWidget {
  const FinancialIntelligenceDashboard({super.key});

  @override
  ConsumerState<FinancialIntelligenceDashboard> createState() =>
      _FinancialIntelligenceDashboardState();
}

class _FinancialIntelligenceDashboardState
    extends ConsumerState<FinancialIntelligenceDashboard> {
  String? _loadedOrgId;
  bool _isFetching = false;

  /// Cross-instance freshness guard: double-pushes and rebuild storms must
  /// not refire the full request sequence. Pull-to-refresh (force) bypasses.
  static final Map<String, DateTime> _lastLoadedByOrg = {};

  List<_PulseMetric> _fallbackPulseMetrics(TerminalThemeContext t) => [
    _PulseMetric(
      title: 'Cash Position',
      value: 'N/A',
      trend: 'Awaiting sync',
      accent: t.lime,
      icon: Icons.account_balance_wallet_rounded,
    ),
    _PulseMetric(
      title: 'Receivables',
      value: 'N/A',
      trend: 'Awaiting sync',
      accent: t.cobalt,
      icon: Icons.receipt_long_rounded,
    ),
    _PulseMetric(
      title: 'Payables',
      value: 'N/A',
      trend: 'Awaiting sync',
      accent: t.orange,
      icon: Icons.request_quote_rounded,
    ),
    _PulseMetric(
      title: 'Gross Margin',
      value: 'N/A',
      trend: 'Awaiting sync',
      accent: t.cobalt,
      icon: Icons.pie_chart_rounded,
    ),
  ];

  List<_FinancialModule> _modules(TerminalThemeContext t) => [
    _FinancialModule(
      title: 'Revenue Forecasting',
      description: 'Model recurring income and risk-adjusted upside.',
      icon: Icons.trending_up_rounded,
      accent: t.cobalt,
    ),
    _FinancialModule(
      title: 'Pricing Lab',
      description: 'Stress-test service rates by demand and region.',
      icon: Icons.tune_rounded,
      accent: t.lime,
    ),
    _FinancialModule(
      title: 'Cashflow Radar',
      description: 'Detect short-term runway pressure and bottlenecks.',
      icon: Icons.radar_rounded,
      accent: t.orange,
    ),
    _FinancialModule(
      title: 'Cost Attribution',
      description: 'Map payroll and ops cost by service line.',
      icon: Icons.account_balance_wallet_rounded,
      accent: t.lime,
    ),
    _FinancialModule(
      title: 'Ledger Hygiene',
      description: 'Flag duplicate charges and missing evidence trails.',
      icon: Icons.fact_check_rounded,
      accent: t.cobalt,
    ),
    _FinancialModule(
      title: 'Debt Exposure',
      description: 'Monitor overdue risk by client and funding source.',
      icon: Icons.warning_amber_rounded,
      accent: t.orange,
    ),
  ];

  List<_RunwayPoint> _fallbackRunwayPoints(TerminalThemeContext t) => [
    _RunwayPoint(label: 'W1', value: 0, accent: t.cobalt),
    _RunwayPoint(label: 'W2', value: 0, accent: t.lime),
    _RunwayPoint(label: 'W3', value: 0, accent: t.cobalt),
    _RunwayPoint(label: 'W4', value: 0, accent: t.lime),
    _RunwayPoint(label: 'W5', value: 0, accent: t.cobalt),
    _RunwayPoint(label: 'W6', value: 0, accent: t.lime),
  ];

  List<_SignalItem> _fallbackSignals(TerminalThemeContext t) => [
    _SignalItem(
      title: 'No active cashflow alerts',
      subtitle: 'Backend did not return alert items for this organization.',
      timeLabel: 'now',
      severity: 'Info',
      accent: t.cobalt,
      icon: Icons.insights_rounded,
    ),
  ];

  List<_ScenarioRow> _fallbackScenarios(TerminalThemeContext t) => [
    _ScenarioRow(
      name: 'Base Plan',
      revenue: 'N/A',
      margin: 'N/A',
      runway: 'N/A',
      confidence: 'N/A',
      accent: t.cobalt,
    ),
    _ScenarioRow(
      name: 'Upside',
      revenue: 'N/A',
      margin: 'N/A',
      runway: 'N/A',
      confidence: 'N/A',
      accent: t.lime,
    ),
    _ScenarioRow(
      name: 'Defensive',
      revenue: 'N/A',
      margin: 'N/A',
      runway: 'N/A',
      confidence: 'N/A',
      accent: t.orange,
    ),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final orgId = ref.read(app_providers.organizationIdProvider);
      if (orgId != null && orgId.isNotEmpty) {
        _loadDashboardData(orgId);
      }
    });
  }

  Future<void> _loadDashboardData(
    String organizationId, {
    bool force = false,
  }) async {
    if (_isFetching && !force) return;
    if (!force && _loadedOrgId == organizationId) return;
    if (!force) {
      final last = _lastLoadedByOrg[organizationId];
      if (last != null &&
          DateTime.now().difference(last) < const Duration(minutes: 1)) {
        _loadedOrgId = organizationId;
        return;
      }
    }

    _loadedOrgId = organizationId;
    _isFetching = true;

    try {
      await Future.wait([
        ref
            .read(financialAnalyticsViewModelProvider.notifier)
            .getDashboard(organizationId: organizationId, period: '30d'),
        ref
            .read(financialAnalyticsViewModelProvider.notifier)
            .getKPIs(organizationId),
        ref
            .read(cashFlowViewModelProvider.notifier)
            .getCurrentPosition(organizationId),
        ref
            .read(cashFlowViewModelProvider.notifier)
            .forecastCashFlow(organizationId: organizationId, horizon: 60),
        ref.read(cashFlowViewModelProvider.notifier).getAlerts(organizationId),
        ref
            .read(revenueForecastingViewModelProvider.notifier)
            .generateScenarios(organizationId: organizationId, horizon: 90),
      ]);
      _lastLoadedByOrg[organizationId] = DateTime.now();
    } finally {
      _isFetching = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final organizationId = ref.watch(app_providers.organizationIdProvider);
    final analyticsState = ref.watch(financialAnalyticsViewModelProvider);
    final cashState = ref.watch(cashFlowViewModelProvider);
    final revenueState = ref.watch(revenueForecastingViewModelProvider);

    if (organizationId != null &&
        organizationId.isNotEmpty &&
        _loadedOrgId != organizationId &&
        !_isFetching) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _loadDashboardData(organizationId);
        }
      });
    }

    final hasAnyData =
        analyticsState.dashboard != null ||
        analyticsState.kpis != null ||
        cashState.position != null ||
        cashState.forecast != null ||
        revenueState.scenarios != null;

    final isLoading =
        (analyticsState.isLoading ||
            cashState.isLoading ||
            revenueState.isLoading) &&
        !hasAnyData;

    return Theme(
      data: TerminalTheme.ambient(context),
      child: Builder(
        builder: (context) {
          final t = TerminalTheme.forContext(context);
          final pulseMetrics = _buildLivePulseMetrics(
            t,
            analyticsState,
            cashState,
          );
          final scenarios = _buildLiveScenarios(
            t,
            analyticsState,
            cashState,
            revenueState,
          );
          final runwayPoints = _buildLiveRunway(t, cashState);
          final signals = _buildLiveSignals(t, cashState);

          final totalCash =
              _readDouble(_dig(cashState.position, ['cash', 'total'])) ??
              _readDouble(
                _dig(analyticsState.dashboard, ['kpis', 'cashFlow', 'value']),
              ) ??
              0;
          final cashChange = _readDouble(
            _dig(analyticsState.dashboard, ['kpis', 'cashFlow', 'change']),
          );
          final grossMargin =
              _readDouble(
                _dig(analyticsState.kpis, ['financial', 'grossMargin']),
              ) ??
              _readDouble(
                _dig(analyticsState.dashboard, ['kpis', 'margin', 'value']),
              );

          final runwayDays = _estimateRunwayDays(cashState);
          final projectedOutflows = _readDouble(
            _dig(cashState.forecast, ['summary', 'projectedOutflows']),
          );
          final horizon =
              _readDouble(_dig(cashState.forecast, ['horizon'])) ?? 60;
          final weeklyBurn = projectedOutflows != null && horizon > 0
              ? (projectedOutflows / horizon) * 7
              : null;

          final receivablesCurrent = _readDouble(
            _dig(cashState.position, ['receivables', 'current']),
          );
          final receivablesTotal = _readDouble(
            _dig(cashState.position, ['receivables', 'total']),
          );
          final collectionRate =
              (receivablesCurrent != null &&
                  receivablesTotal != null &&
                  receivablesTotal > 0)
              ? (receivablesCurrent / receivablesTotal)
              : null;

          final error =
              analyticsState.error ?? cashState.error ?? revenueState.error;

          return Scaffold(
            backgroundColor: t.bg,
            appBar: TerminalAppBar(
              title: 'FINANCIAL INTELLIGENCE',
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
                        'NDIS // FIN',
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
            body: organizationId == null || organizationId.isEmpty
                ? _buildMissingOrganizationState(context)
                : isLoading
                ? const Center(child: BauhausLoadingState())
                : RefreshIndicator(
                    color: t.lime,
                    onRefresh: () =>
                        _loadDashboardData(organizationId, force: true),
                    child: CustomScrollView(
                      slivers: [
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(14, 14, 14, 32),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (error != null) ...[
                                  TerminalNoticeBanner(
                                    label: 'ERROR',
                                    message: error,
                                    isError: true,
                                  ),
                                  const SizedBox(height: 12),
                                ],
                                Row(
                                  children: [
                                    Expanded(
                                      child: TerminalKpiTile(
                                        label: 'NET MARGIN',
                                        value: grossMargin != null
                                            ? _formatPercent(grossMargin)
                                            : 'N/A',
                                        accent: t.lime,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: TerminalKpiTile(
                                        label: 'CASHFLOW',
                                        value: _formatCurrencyShort(totalCash),
                                        accent: t.cobalt,
                                        valueColor: t.lime,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: TerminalKpiTile(
                                        label: 'RUNWAY',
                                        value: runwayDays != null
                                            ? '${runwayDays.toStringAsFixed(0)}d'
                                            : 'N/A',
                                        accent: t.orange,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                _buildTreasuryBoard(
                                  context,
                                  t,
                                  netCashLabel: _formatCurrencyCompact(
                                    totalCash,
                                  ),
                                  varianceLabel: cashChange != null
                                      ? _formatSignedPercent(cashChange)
                                      : 'N/A',
                                  runwayLabel: runwayDays != null
                                      ? '${runwayDays.toStringAsFixed(0)} days'
                                      : 'N/A',
                                  burnLabel: weeklyBurn != null
                                      ? '${_formatCurrencyCompact(weeklyBurn)}/wk'
                                      : 'N/A',
                                  collectionLabel: collectionRate != null
                                      ? _formatPercent(collectionRate)
                                      : 'N/A',
                                  pulseMetrics: pulseMetrics,
                                ),
                                const SizedBox(height: 18),
                                _buildLiquidityLadder(context, t, runwayPoints),
                                const SizedBox(height: 18),
                                _buildScenarioTable(context, t, scenarios),
                                const SizedBox(height: 18),
                                _buildAllocationDesk(context, t),
                                const SizedBox(height: 18),
                                _buildSignalTape(context, t, signals),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
          );
        },
      ),
    );
  }

  Widget _buildMissingOrganizationState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: TerminalPanel(
          child: BauhausEmptyState(
            title: 'Organization Not Available',
            message:
                'Financial intelligence requires an organization context. Please re-login or select an organization.',
            icon: Icons.domain_disabled_rounded,
            actionLabel: 'RELOAD',
            onAction: () {
              final orgId = ref.read(app_providers.organizationIdProvider);
              if (orgId != null && orgId.isNotEmpty) {
                _loadDashboardData(orgId, force: true);
              }
            },
          ),
        ),
      ),
    );
  }

  Widget _buildTreasuryBoard(
    BuildContext context,
    TerminalThemeContext t, {
    required String netCashLabel,
    required String varianceLabel,
    required String runwayLabel,
    required String burnLabel,
    required String collectionLabel,
    required List<_PulseMetric> pulseMetrics,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 980;
        final left = _buildTreasuryMain(
          context,
          t,
          netCashLabel: netCashLabel,
          varianceLabel: varianceLabel,
          runwayLabel: runwayLabel,
          burnLabel: burnLabel,
          collectionLabel: collectionLabel,
        );
        final right = _buildTreasurySidebar(context, t, pulseMetrics);

        if (compact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [left, const SizedBox(height: 10), right],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 6, child: left),
            const SizedBox(width: 12),
            Expanded(flex: 4, child: right),
          ],
        );
      },
    );
  }

  Widget _buildTreasuryMain(
    BuildContext context,
    TerminalThemeContext t, {
    required String netCashLabel,
    required String varianceLabel,
    required String runwayLabel,
    required String burnLabel,
    required String collectionLabel,
  }) {
    return TerminalPanel(
      stripeColor: t.lime,
      borderWidth: 1.5,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TerminalStatusChip(
                label: 'TREASURY BOARD',
                color: t.lime,
                filled: true,
                fontSize: 9,
              ),
              const SizedBox(width: 8),
              TerminalStatusChip(
                label: 'LIVE API',
                color: t.cobalt,
                showLed: true,
                fontSize: 9,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'NET CASH POSITION',
            style: t.mono(
              size: 10,
              weight: FontWeight.w700,
              color: t.muted,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            netCashLabel,
            style: t
                .mono(size: 30, weight: FontWeight.w800, color: t.lime)
                .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
          ),
          const SizedBox(height: 4),
          Text(
            'Cashflow change: $varianceLabel',
            style: t.mono(size: 11.5, weight: FontWeight.w600, color: t.text),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TerminalKpiTile(
                  label: 'Runway',
                  value: runwayLabel,
                  accent: t.cobalt,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TerminalKpiTile(
                  label: 'Burn',
                  value: burnLabel,
                  accent: t.orange,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TerminalKpiTile(
                  label: 'Net Collection',
                  value: collectionLabel,
                  accent: t.lime,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TerminalActionButton(
                  label: 'Refresh Snapshot',
                  icon: Icons.refresh_rounded,
                  background: t.cobalt,
                  height: 40,
                  uppercase: false,
                  onPressed: () {
                    final orgId = ref.read(
                      app_providers.organizationIdProvider,
                    );
                    if (orgId != null && orgId.isNotEmpty) {
                      _loadDashboardData(orgId, force: true);
                    }
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TerminalActionButton(
                  label: 'Load Scenarios',
                  icon: Icons.account_tree_rounded,
                  background: t.lime,
                  height: 40,
                  uppercase: false,
                  onPressed: () {
                    final orgId = ref.read(
                      app_providers.organizationIdProvider,
                    );
                    if (orgId != null && orgId.isNotEmpty) {
                      ref
                          .read(revenueForecastingViewModelProvider.notifier)
                          .generateScenarios(
                            organizationId: orgId,
                            horizon: 90,
                          );
                    }
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTreasurySidebar(
    BuildContext context,
    TerminalThemeContext t,
    List<_PulseMetric> pulseMetrics,
  ) {
    final safe = pulseMetrics.isEmpty ? _fallbackPulseMetrics(t) : pulseMetrics;
    final firstThree = safe.take(3).toList();

    return Column(
      children: [
        for (var i = 0; i < firstThree.length; i++) ...[
          TerminalPanel(
            stripeColor: firstThree[i].accent,
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: firstThree[i].accent.withValues(alpha: 0.14),
                    border: Border.all(color: firstThree[i].accent, width: 1.5),
                  ),
                  child: Icon(
                    firstThree[i].icon,
                    color: firstThree[i].accent,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        firstThree[i].title.toUpperCase(),
                        style: t.mono(
                          size: 9,
                          weight: FontWeight.w700,
                          color: t.muted,
                          letterSpacing: 0.7,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        firstThree[i].value,
                        style: t
                            .mono(
                              size: 16,
                              weight: FontWeight.w800,
                              color: t.text,
                            )
                            .copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                      ),
                      Text(
                        firstThree[i].trend,
                        style: t.mono(
                          size: 9.5,
                          weight: FontWeight.w700,
                          color: firstThree[i].accent,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (i != firstThree.length - 1) const SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _buildLiquidityLadder(
    BuildContext context,
    TerminalThemeContext t,
    List<_RunwayPoint> runwayPoints,
  ) {
    final points = runwayPoints.isEmpty
        ? _fallbackRunwayPoints(t)
        : runwayPoints;
    final maxValue = points.fold<double>(
      0,
      (max, point) => point.value > max ? point.value : max,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TerminalSectionBar(
          title: 'Liquidity Ladder',
          trailing: '6-WK FORECAST',
          subtitle: 'Week-by-week runway level from live cash flow forecasts.',
          accent: t.lime,
        ),
        const SizedBox(height: 10),
        TerminalPanel(
          borderWidth: 1.5,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 132,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var i = 0; i < points.length; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              '${points[i].value.toStringAsFixed(0)}d',
                              style: t.mono(
                                size: 9,
                                weight: FontWeight.w800,
                                color: t.muted,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              height: 86,
                              width: double.infinity,
                              alignment: Alignment.bottomCenter,
                              decoration: BoxDecoration(
                                color: t.panel,
                                border: Border.all(color: t.line, width: 1),
                              ),
                              child: FractionallySizedBox(
                                heightFactor: maxValue == 0
                                    ? 0.04
                                    : (points[i].value / maxValue).clamp(
                                        0.04,
                                        1.0,
                                      ),
                                widthFactor: 1.0,
                                child: Container(color: points[i].accent),
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              points[i].label,
                              style: t.mono(
                                size: 9.5,
                                weight: FontWeight.w800,
                                color: t.text,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: t.panel,
                  border: Border.all(color: t.line, width: 1),
                ),
                child: Text(
                  'Signal: ladder is generated from backend position and forecast data for your organization.',
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w500,
                    color: t.muted,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildScenarioTable(
    BuildContext context,
    TerminalThemeContext t,
    List<_ScenarioRow> scenarios,
  ) {
    final rows = scenarios.isEmpty ? _fallbackScenarios(t) : scenarios;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TerminalSectionBar(
          title: 'Scenario Table',
          subtitle: 'Base, upside, and defensive envelopes from live forecast.',
          trailing: '${rows.length} MODELS',
          accent: t.cobalt,
        ),
        const SizedBox(height: 10),
        TerminalPanel(
          padding: const EdgeInsets.all(10),
          borderWidth: 1.5,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 860;
              if (compact) {
                return Column(
                  children: [
                    for (var i = 0; i < rows.length; i++) ...[
                      _buildScenarioCard(t, rows[i]),
                      if (i != rows.length - 1) const SizedBox(height: 8),
                    ],
                  ],
                );
              }
              return Column(
                children: [
                  _buildScenarioHeader(t),
                  for (var i = 0; i < rows.length; i++) ...[
                    _buildScenarioRow(t, rows[i]),
                    if (i != rows.length - 1)
                      Divider(color: t.line, height: 1, thickness: 1),
                  ],
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildScenarioHeader(TerminalThemeContext t) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: t.panel,
        border: Border.all(color: t.line, width: 1),
      ),
      child: Row(
        children: [
          _buildHeaderCell(t, 'SCENARIO', flex: 3, alignRight: false),
          _buildHeaderCell(t, 'REVENUE', flex: 2),
          _buildHeaderCell(t, 'MARGIN', flex: 2),
          _buildHeaderCell(t, 'RUNWAY', flex: 2),
          _buildHeaderCell(t, 'CONFIDENCE', flex: 2),
        ],
      ),
    );
  }

  Widget _buildHeaderCell(
    TerminalThemeContext t,
    String text, {
    int flex = 1,
    bool alignRight = true,
  }) {
    return Expanded(
      flex: flex,
      child: Text(
        text,
        textAlign: alignRight ? TextAlign.right : TextAlign.left,
        style: t.mono(
          size: 9.5,
          weight: FontWeight.w800,
          color: t.muted,
          letterSpacing: 0.7,
        ),
      ),
    );
  }

  Widget _buildScenarioRow(TerminalThemeContext t, _ScenarioRow row) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Row(
              children: [
                Container(width: 4, height: 26, color: row.accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    row.name,
                    style: t.display(
                      size: 13.5,
                      weight: FontWeight.w800,
                      color: t.text,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              row.revenue,
              textAlign: TextAlign.right,
              style: t.mono(size: 12, weight: FontWeight.w700, color: t.text),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              row.margin,
              textAlign: TextAlign.right,
              style: t.mono(size: 12, weight: FontWeight.w700, color: t.text),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              row.runway,
              textAlign: TextAlign.right,
              style: t.mono(size: 12, weight: FontWeight.w700, color: t.text),
            ),
          ),
          Expanded(
            flex: 2,
            child: Align(
              alignment: Alignment.centerRight,
              child: TerminalStatusChip(
                label: row.confidence,
                color: row.accent,
                fontSize: 9.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScenarioCard(TerminalThemeContext t, _ScenarioRow row) {
    return TerminalPanel(
      stripeColor: row.accent,
      color: t.panel,
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  row.name.toUpperCase(),
                  style: t.display(
                    size: 14,
                    weight: FontWeight.w800,
                    color: t.text,
                  ),
                ),
              ),
              TerminalStatusChip(
                label: row.confidence,
                color: row.accent,
                fontSize: 9.5,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _buildMiniCell(t, 'Revenue', row.revenue)),
              const SizedBox(width: 6),
              Expanded(child: _buildMiniCell(t, 'Margin', row.margin)),
              const SizedBox(width: 6),
              Expanded(child: _buildMiniCell(t, 'Runway', row.runway)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMiniCell(TerminalThemeContext t, String label, String value) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: t.card,
        border: Border.all(color: t.line, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: t.mono(
              size: 8.5,
              weight: FontWeight.w700,
              color: t.muted,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.mono(size: 11.5, weight: FontWeight.w800, color: t.text),
          ),
        ],
      ),
    );
  }

  Widget _buildAllocationDesk(BuildContext context, TerminalThemeContext t) {
    final modules = _modules(t);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TerminalSectionBar(
          title: 'Allocation Desk',
          subtitle:
              'Capital and control programs grouped by finance objective.',
          trailing: '${modules.length} MODULES',
          accent: t.orange,
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final crossAxisCount = constraints.maxWidth >= 900 ? 3 : 2;
            final rows = <Widget>[];
            for (var i = 0; i < modules.length; i += crossAxisCount) {
              if (i > 0) rows.add(const SizedBox(height: 8));
              final slice = modules.skip(i).take(crossAxisCount).toList();
              rows.add(
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var j = 0; j < crossAxisCount; j++) ...[
                        if (j > 0) const SizedBox(width: 8),
                        Expanded(
                          child: j < slice.length
                              ? _buildModuleTile(context, t, slice[j])
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }
            return Column(children: rows);
          },
        ),
      ],
    );
  }

  Widget _buildModuleTile(
    BuildContext context,
    TerminalThemeContext t,
    _FinancialModule module,
  ) {
    return Material(
      color: t.card,
      child: InkWell(
        onTap: () => _showComingSoon(context, t, module.title),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            border: Border.all(color: t.line, width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: module.accent.withValues(alpha: 0.16),
                  border: Border.all(color: module.accent, width: 1.5),
                ),
                child: Icon(module.icon, size: 18, color: module.accent),
              ),
              const SizedBox(height: 10),
              Text(
                module.title.toUpperCase(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: t.display(
                  size: 13,
                  weight: FontWeight.w800,
                  color: t.text,
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                module.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: t.mono(
                  size: 9.5,
                  weight: FontWeight.w500,
                  color: t.muted,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSignalTape(
    BuildContext context,
    TerminalThemeContext t,
    List<_SignalItem> signals,
  ) {
    final entries = signals.isEmpty ? _fallbackSignals(t) : signals;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TerminalSectionBar(
          title: 'Signal Tape',
          subtitle: 'Rolling events from live cashflow and analytics APIs.',
          trailing: '${entries.length} EVENTS',
          accent: t.cobalt,
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var i = 0; i < entries.length; i++) ...[
                _buildTapeCard(t, entries[i]),
                if (i != entries.length - 1) const SizedBox(width: 10),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTapeCard(TerminalThemeContext t, _SignalItem item) {
    return SizedBox(
      width: 290,
      child: TerminalPanel(
        stripeColor: item.accent,
        borderWidth: 1.5,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: item.accent.withValues(alpha: 0.14),
                    border: Border.all(color: item.accent, width: 1.5),
                  ),
                  child: Icon(item.icon, size: 16, color: item.accent),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: t.display(
                      size: 13,
                      weight: FontWeight.w800,
                      color: t.text,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              item.subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: t.mono(
                size: 10.5,
                weight: FontWeight.w500,
                color: t.muted,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Text(
                  item.timeLabel.toUpperCase(),
                  style: t.mono(
                    size: 9.5,
                    weight: FontWeight.w700,
                    color: t.muted,
                  ),
                ),
                const Spacer(),
                TerminalStatusChip(
                  label: item.severity.toUpperCase(),
                  color: item.accent,
                  filled: true,
                  fontSize: 9,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showComingSoon(
    BuildContext context,
    TerminalThemeContext t,
    String moduleTitle,
  ) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '$moduleTitle module is ready for integration.',
          style: t.mono(
            size: 12,
            weight: FontWeight.w700,
            color: terminalInkOn(t.lime),
          ),
        ),
        backgroundColor: t.lime,
      ),
    );
  }

  List<_PulseMetric> _buildLivePulseMetrics(
    TerminalThemeContext t,
    FinancialAnalyticsState analyticsState,
    CashFlowState cashState,
  ) {
    final cashTotal = _readDouble(_dig(cashState.position, ['cash', 'total']));
    final receivables = _readDouble(
      _dig(cashState.position, ['receivables', 'total']),
    );
    final payables = _readDouble(
      _dig(cashState.position, ['payables', 'total']),
    );
    final payablesOverdue = _readDouble(
      _dig(cashState.position, ['payables', 'overdue']),
    );

    final revenueChange = _readDouble(
      _dig(analyticsState.dashboard, ['kpis', 'revenue', 'change']),
    );
    final profitChange = _readDouble(
      _dig(analyticsState.dashboard, ['kpis', 'profit', 'change']),
    );
    final margin =
        _readDouble(_dig(analyticsState.kpis, ['financial', 'grossMargin'])) ??
        _readDouble(
          _dig(analyticsState.dashboard, ['kpis', 'margin', 'value']),
        );
    final marginChange = _readDouble(
      _dig(analyticsState.dashboard, ['kpis', 'margin', 'change']),
    );
    final hasData =
        cashTotal != null ||
        receivables != null ||
        payables != null ||
        margin != null;

    if (!hasData) {
      return _fallbackPulseMetrics(t);
    }

    final payablesTrend =
        (payables != null && payables > 0 && payablesOverdue != null)
        ? '${_formatPercent(payablesOverdue / payables)} overdue'
        : 'N/A';

    return [
      _PulseMetric(
        title: 'Cash Position',
        value: cashTotal != null ? _formatCurrencyCompact(cashTotal) : 'N/A',
        trend: revenueChange != null
            ? _formatSignedPercent(revenueChange)
            : 'N/A',
        accent: t.lime,
        icon: Icons.account_balance_wallet_rounded,
      ),
      _PulseMetric(
        title: 'Receivables',
        value: receivables != null
            ? _formatCurrencyCompact(receivables)
            : 'N/A',
        trend: profitChange != null
            ? _formatSignedPercent(profitChange)
            : 'N/A',
        accent: t.cobalt,
        icon: Icons.receipt_long_rounded,
      ),
      _PulseMetric(
        title: 'Payables',
        value: payables != null ? _formatCurrencyCompact(payables) : 'N/A',
        trend: payablesTrend,
        accent: t.orange,
        icon: Icons.request_quote_rounded,
      ),
      _PulseMetric(
        title: 'Gross Margin',
        value: margin != null ? _formatPercent(margin) : 'N/A',
        trend: marginChange != null
            ? _formatSignedPercent(marginChange)
            : 'N/A',
        accent: t.cobalt,
        icon: Icons.pie_chart_rounded,
      ),
    ];
  }

  List<_ScenarioRow> _buildLiveScenarios(
    TerminalThemeContext t,
    FinancialAnalyticsState analyticsState,
    CashFlowState cashState,
    RevenueForecastingState revenueState,
  ) {
    final baseRevenue =
        _readDouble(
          _dig(analyticsState.dashboard, ['kpis', 'revenue', 'value']),
        ) ??
        _readDouble(_dig(analyticsState.kpis, ['financial', 'revenue']));
    final baseMargin =
        _readDouble(_dig(analyticsState.kpis, ['financial', 'grossMargin'])) ??
        _readDouble(
          _dig(analyticsState.dashboard, ['kpis', 'margin', 'value']),
        );
    final baseRunway = _estimateRunwayDays(cashState);

    final scenarios = _asMap(revenueState.scenarios);
    if (scenarios == null || scenarios.isEmpty) {
      if (baseRevenue != null) {
        return [
          _ScenarioRow(
            name: 'Base Plan',
            revenue: _formatCurrencyCompact(baseRevenue),
            margin: baseMargin != null ? _formatPercent(baseMargin) : 'N/A',
            runway: baseRunway != null
                ? '${baseRunway.toStringAsFixed(0)}d'
                : 'N/A',
            confidence: 'N/A',
            accent: t.cobalt,
          ),
          _ScenarioRow(
            name: 'Upside',
            revenue: _formatCurrencyCompact(baseRevenue * 1.1),
            margin: baseMargin != null
                ? _formatPercent((baseMargin * 1.05).toDouble())
                : 'N/A',
            runway: baseRunway != null
                ? '${(baseRunway * 1.08).clamp(1, 999).toStringAsFixed(0)}d'
                : 'N/A',
            confidence: 'N/A',
            accent: t.lime,
          ),
          _ScenarioRow(
            name: 'Defensive',
            revenue: _formatCurrencyCompact(baseRevenue * 0.9),
            margin: baseMargin != null
                ? _formatPercent((baseMargin * 0.93).toDouble())
                : 'N/A',
            runway: baseRunway != null
                ? '${(baseRunway * 0.88).clamp(1, 999).toStringAsFixed(0)}d'
                : 'N/A',
            confidence: 'N/A',
            accent: t.orange,
          ),
        ];
      }
      return _fallbackScenarios(t);
    }

    _ScenarioRow mapScenario(String key, String label, Color accent) {
      final data = _asMap(scenarios[key]);
      final revenue = _readDouble(_dig(data, ['totalRevenue']));
      final growth = _readDouble(_dig(data, ['growth'])) ?? 0;
      final probability = _readDouble(_dig(data, ['probability']));

      final scenarioMargin = baseMargin != null
          ? _formatPercent(baseMargin * (1 + (growth * 0.3)))
          : 'N/A';
      final scenarioRunway = baseRunway != null
          ? '${(baseRunway * (1 + (growth * 0.6))).clamp(1, 999).toStringAsFixed(0)}d'
          : 'N/A';

      return _ScenarioRow(
        name: label,
        revenue: revenue != null ? _formatCurrencyCompact(revenue) : 'N/A',
        margin: scenarioMargin,
        runway: scenarioRunway,
        confidence: probability != null ? _formatPercent(probability) : 'N/A',
        accent: accent,
      );
    }

    return [
      mapScenario('mostLikely', 'Base Plan', t.cobalt),
      mapScenario('bestCase', 'Upside', t.lime),
      mapScenario('worstCase', 'Defensive', t.orange),
    ];
  }

  List<_RunwayPoint> _buildLiveRunway(
    TerminalThemeContext t,
    CashFlowState cashState,
  ) {
    final forecast = _asMap(cashState.forecast);
    if (forecast == null) {
      final estimated = _estimateRunwayDays(cashState);
      return estimated != null
          ? _buildDerivedRunwayPoints(t, estimated)
          : _fallbackRunwayPoints(t);
    }

    final horizon = (_readDouble(_dig(forecast, ['horizon'])) ?? 60).toInt();
    final projectedOutflows = _readDouble(
      _dig(forecast, ['summary', 'projectedOutflows']),
    );
    final dailyOutflow = (projectedOutflows != null && horizon > 0)
        ? projectedOutflows / horizon
        : null;

    final daily = _asList(_dig(forecast, ['dailyForecast']));
    if (daily.isEmpty || dailyOutflow == null || dailyOutflow <= 0) {
      final estimated = _estimateRunwayDays(cashState);
      return estimated != null
          ? _buildDerivedRunwayPoints(t, estimated)
          : _fallbackRunwayPoints(t);
    }

    final accents = [t.cobalt, t.lime, t.cobalt, t.lime, t.cobalt, t.lime];
    final points = <_RunwayPoint>[];
    for (var i = 0; i < 6; i++) {
      final idx = (((daily.length - 1) * (i + 1)) / 6).round().clamp(
        0,
        daily.length - 1,
      );
      final item = _asMap(daily[idx]);
      final closingBalance = _readDouble(_dig(item, ['closingBalance'])) ?? 0;
      final runwayDays = (closingBalance / dailyOutflow)
          .clamp(0, 999)
          .toDouble();

      points.add(
        _RunwayPoint(label: 'W${i + 1}', value: runwayDays, accent: accents[i]),
      );
    }

    return points;
  }

  List<_RunwayPoint> _buildDerivedRunwayPoints(
    TerminalThemeContext t,
    double baseDays,
  ) {
    final safeBase = baseDays.clamp(1, 999).toDouble();
    final adjustments = [1.0, 0.96, 0.92, 0.88, 0.84, 0.8];
    final accents = [t.cobalt, t.lime, t.cobalt, t.lime, t.cobalt, t.lime];

    return List.generate(6, (index) {
      final days = (safeBase * adjustments[index]).clamp(1, 999).toDouble();
      return _RunwayPoint(
        label: 'W${index + 1}',
        value: days,
        accent: accents[index],
      );
    });
  }

  List<_SignalItem> _buildLiveSignals(
    TerminalThemeContext t,
    CashFlowState cashState,
  ) {
    final alerts = _asList(cashState.alerts);
    if (alerts.isEmpty) return _fallbackSignals(t);

    final mapped = alerts.take(4).map((entry) {
      final alert = _asMap(entry) ?? const <String, dynamic>{};
      final type = (alert['type'] ?? 'alert').toString();
      final severity = (alert['severity'] ?? 'info').toString();
      final message = (alert['message'] ?? type).toString();
      final action = (alert['action'] ?? 'Review in operations console.')
          .toString();
      final timeLabel = _formatDateLabel(alert['dueDate']) ?? 'recent';

      return _SignalItem(
        title: message,
        subtitle: action,
        timeLabel: timeLabel,
        severity: severity,
        accent: _severityColor(t, severity),
        icon: _signalIcon(type),
      );
    }).toList();

    return mapped.isEmpty ? _fallbackSignals(t) : mapped;
  }

  double? _estimateRunwayDays(CashFlowState cashState) {
    final cashTotal = _readDouble(_dig(cashState.position, ['cash', 'total']));
    final projectedOutflows = _readDouble(
      _dig(cashState.forecast, ['summary', 'projectedOutflows']),
    );
    final horizon = _readDouble(_dig(cashState.forecast, ['horizon'])) ?? 60;

    if (cashTotal == null ||
        projectedOutflows == null ||
        projectedOutflows <= 0) {
      return null;
    }

    final dailyOutflow = projectedOutflows / horizon;
    if (dailyOutflow <= 0) return null;
    return cashTotal / dailyOutflow;
  }

  dynamic _dig(dynamic data, List<Object> path) {
    dynamic current = data;
    for (final key in path) {
      if (current is Map && current.containsKey(key)) {
        current = current[key];
      } else if (current is List &&
          key is int &&
          key >= 0 &&
          key < current.length) {
        current = current[key];
      } else {
        return null;
      }
    }
    return current;
  }

  Map<String, dynamic>? _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return null;
  }

  List<dynamic> _asList(dynamic value) {
    if (value is List) return value;
    return const [];
  }

  double? _readDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    if (value is String) {
      final cleaned = value.replaceAll(RegExp(r'[^0-9.-]'), '');
      return double.tryParse(cleaned);
    }
    return null;
  }

  String _formatCurrencyCompact(double value) {
    final abs = value.abs();
    final sign = value < 0 ? '-' : '';
    if (abs >= 1000000) {
      return '${sign}AUD ${(abs / 1000000).toStringAsFixed(2)}M';
    }
    if (abs >= 1000) {
      return '${sign}AUD ${(abs / 1000).toStringAsFixed(1)}K';
    }
    return '${sign}AUD ${abs.toStringAsFixed(0)}';
  }

  String _formatCurrencyShort(double value) {
    final abs = value.abs();
    final sign = value < 0 ? '-' : '';
    if (abs >= 1000000) {
      return '$sign\$${(abs / 1000000).toStringAsFixed(1)}M';
    }
    if (abs >= 1000) {
      return '$sign\$${(abs / 1000).toStringAsFixed(0)}K';
    }
    return '$sign\$${abs.toStringAsFixed(0)}';
  }

  String _formatPercent(double value) {
    final normalized = value.abs() <= 1 ? value * 100 : value;
    return '${normalized.toStringAsFixed(1)}%';
  }

  String _formatSignedPercent(double value) {
    final normalized = value.abs() <= 1 ? value * 100 : value;
    final sign = normalized >= 0 ? '+' : '';
    return '$sign${normalized.toStringAsFixed(1)}%';
  }

  String? _formatDateLabel(dynamic value) {
    if (value == null) return null;
    DateTime? dt;
    if (value is String) {
      dt = DateTime.tryParse(value);
    }
    if (dt == null) return null;

    final now = DateTime.now();
    final diff = dt.difference(now).inHours;
    if (diff.abs() < 24) {
      final hours = diff.abs();
      return diff >= 0 ? 'in ${hours}h' : '${hours}h ago';
    }

    final days = dt.difference(now).inDays;
    if (days >= 0) return 'in ${days}d';
    return '${days.abs()}d ago';
  }

  Color _severityColor(TerminalThemeContext t, String severity) {
    switch (severity.toLowerCase()) {
      case 'high':
      case 'critical':
        return t.error;
      case 'medium':
      case 'watch':
        return t.orange;
      case 'low':
      case 'stable':
      case 'resolved':
        return t.lime;
      default:
        return t.cobalt;
    }
  }

  IconData _signalIcon(String type) {
    switch (type.toLowerCase()) {
      case 'low_cash':
        return Icons.account_balance_wallet_rounded;
      case 'overdue_receivables':
        return Icons.warning_amber_rounded;
      case 'concentration_risk':
        return Icons.pie_chart_rounded;
      default:
        return Icons.insights_rounded;
    }
  }
}

class _ScenarioRow {
  final String name;
  final String revenue;
  final String margin;
  final String runway;
  final String confidence;
  final Color accent;

  const _ScenarioRow({
    required this.name,
    required this.revenue,
    required this.margin,
    required this.runway,
    required this.confidence,
    required this.accent,
  });
}

class _PulseMetric {
  final String title;
  final String value;
  final String trend;
  final Color accent;
  final IconData icon;

  const _PulseMetric({
    required this.title,
    required this.value,
    required this.trend,
    required this.accent,
    required this.icon,
  });
}

class _FinancialModule {
  final String title;
  final String description;
  final IconData icon;
  final Color accent;

  const _FinancialModule({
    required this.title,
    required this.description,
    required this.icon,
    required this.accent,
  });
}

class _RunwayPoint {
  final String label;
  final double value;
  final Color accent;

  const _RunwayPoint({
    required this.label,
    required this.value,
    required this.accent,
  });
}

class _SignalItem {
  final String title;
  final String subtitle;
  final String timeLabel;
  final String severity;
  final Color accent;
  final IconData icon;

  const _SignalItem({
    required this.title,
    required this.subtitle,
    required this.timeLabel,
    required this.severity,
    required this.accent,
    required this.icon,
  });
}
