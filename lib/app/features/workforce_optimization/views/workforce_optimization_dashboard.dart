import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/workforce_optimization/viewmodels/business_intelligence_viewmodel.dart';
import 'package:carenest/app/features/workforce_optimization/viewmodels/quality_assurance_viewmodel.dart';
import 'package:carenest/app/features/workforce_optimization/viewmodels/resource_allocation_viewmodel.dart';
import 'package:carenest/app/features/workforce_optimization/viewmodels/workforce_planning_viewmodel.dart';
import 'package:carenest/app/routes/app_pages.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class WorkforceOptimizationDashboard extends ConsumerStatefulWidget {
  const WorkforceOptimizationDashboard({super.key});

  @override
  ConsumerState<WorkforceOptimizationDashboard> createState() =>
      _WorkforceOptimizationDashboardState();
}

class _WorkforceOptimizationDashboardState
    extends ConsumerState<WorkforceOptimizationDashboard> {
  String? _loadedOrgId;
  bool _isFetching = false;

  static const List<_CoverageDay> _fallbackCoverage = [
    _CoverageDay(day: 'MON', morning: 0.82, afternoon: 0.88, evening: 0.74),
    _CoverageDay(day: 'TUE', morning: 0.85, afternoon: 0.91, evening: 0.77),
    _CoverageDay(day: 'WED', morning: 0.88, afternoon: 0.94, evening: 0.80),
    _CoverageDay(day: 'THU', morning: 0.90, afternoon: 0.95, evening: 0.82),
    _CoverageDay(day: 'FRI', morning: 0.87, afternoon: 0.90, evening: 0.78),
    _CoverageDay(day: 'SAT', morning: 0.72, afternoon: 0.79, evening: 0.67),
    _CoverageDay(day: 'SUN', morning: 0.69, afternoon: 0.76, evening: 0.63),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final orgId = ref.read(app_providers.organizationIdProvider);
      if (orgId != null && orgId.isNotEmpty) {
        _initializeDashboard(orgId);
      }
    });
  }

  Future<void> _initializeDashboard(
    String organizationId, {
    bool force = false,
  }) async {
    if (_isFetching && !force) return;
    if (!force && _loadedOrgId == organizationId) return;

    _isFetching = true;
    _loadedOrgId = organizationId;

    final endDate = DateTime.now();
    final startDate = endDate.subtract(const Duration(days: 30));
    final start = _dateOnly(startDate);
    final end = _dateOnly(endDate);

    try {
      await Future.wait([
        ref
            .read(businessIntelligenceViewModelProvider.notifier)
            .getExecutiveDashboard(
              organizationId: organizationId,
              period: 'month',
            ),
        ref
            .read(workforcePlanningViewModelProvider.notifier)
            .predictTurnover(organizationId: organizationId),
        ref
            .read(resourceAllocationViewModelProvider.notifier)
            .analyzeWorkloadBalance(
              organizationId: organizationId,
              startDate: start,
              endDate: end,
            ),
        ref
            .read(qualityAssuranceViewModelProvider.notifier)
            .detectIncidentPatterns(
              organizationId: organizationId,
              startDate: start,
              endDate: end,
            ),
      ]);
    } finally {
      _isFetching = false;
      if (mounted) {
        setState(() {});
      }
    }
  }

  String _dateOnly(DateTime date) => date.toIso8601String().split('T').first;

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final organizationId = ref.watch(app_providers.organizationIdProvider);
    final businessState = ref.watch(businessIntelligenceViewModelProvider);
    final planningState = ref.watch(workforcePlanningViewModelProvider);
    final allocationState = ref.watch(resourceAllocationViewModelProvider);
    final qualityState = ref.watch(qualityAssuranceViewModelProvider);

    if (organizationId != null &&
        organizationId.isNotEmpty &&
        _loadedOrgId != organizationId &&
        !_isFetching) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _initializeDashboard(organizationId);
        }
      });
    }

    final hasAnyData =
        businessState.dashboard != null ||
        planningState.turnoverPredictions.isNotEmpty ||
        allocationState.workloadAnalysis.isNotEmpty ||
        qualityState.incidentPattern != null;
    final isLoading =
        (businessState.isLoading ||
            planningState.isLoading ||
            allocationState.isLoading ||
            qualityState.isLoading) &&
        !hasAnyData;

    final error =
        businessState.error ??
        planningState.error ??
        allocationState.error ??
        qualityState.error;

    final summary = _buildLiveSummary(
      t: t,
      businessState: businessState,
      planningState: planningState,
      allocationState: allocationState,
      qualityState: qualityState,
    );
    final commandMetrics = _buildLiveCommandMetrics(
      t: t,
      businessState: businessState,
      planningState: planningState,
      qualityState: qualityState,
    );
    final coverage = _buildLiveCoverage(allocationState);
    final logs = _buildLiveLogs(
      t: t,
      businessState: businessState,
      planningState: planningState,
      allocationState: allocationState,
      qualityState: qualityState,
    );
    final modules = _buildModules(t);

    return Theme(
      data: TerminalTheme.ambient(context),
      child: Scaffold(
        backgroundColor: t.bg,
        appBar: TerminalAppBar(
          title: 'Workforce Ops',
          subtitle: 'Optimization Command',
          centerTitle: false,
          actions: [
            _buildHeaderTag(t, 'NDIS // OPS'),
            if (organizationId != null && organizationId.isNotEmpty)
              IconButton(
                icon: Icon(Icons.refresh, color: t.onPrimary, size: 20),
                tooltip: 'Refresh',
                onPressed: () =>
                    _initializeDashboard(organizationId, force: true),
              ),
          ],
        ),
        body: organizationId == null || organizationId.isEmpty
            ? _buildMissingOrganizationState(t)
            : isLoading
            ? _buildLoadingState(t)
            : RefreshIndicator(
                color: t.lime,
                backgroundColor: t.panel,
                onRefresh: () =>
                    _initializeDashboard(organizationId, force: true),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
                  children: [
                    if (error != null) ...[
                      TerminalNoticeBanner(message: error, isError: true),
                      const SizedBox(height: 14),
                    ],
                    _buildTopKpiRow(t, summary),
                    const SizedBox(height: 14),
                    _buildOperationsBanner(t, summary),
                    const SizedBox(height: 18),
                    const TerminalSectionBar(
                      title: 'Optimization Modules',
                      trailing: '06 ACTIVE',
                    ),
                    const SizedBox(height: 10),
                    _buildModulesGrid(t, modules),
                    const SizedBox(height: 18),
                    const TerminalSectionBar(
                      title: 'Command Strip',
                      trailing: 'TELEMETRY',
                    ),
                    const SizedBox(height: 10),
                    _buildCommandGrid(t, commandMetrics),
                    const SizedBox(height: 18),
                    const TerminalSectionBar(
                      title: 'Coverage Heatmap',
                      trailing: '7D MATRIX',
                    ),
                    const SizedBox(height: 10),
                    _buildCoverageHeatmap(t, coverage),
                    const SizedBox(height: 18),
                    TerminalSectionBar(
                      title: 'Execution Ledger',
                      trailing:
                          '${logs.length.toString().padLeft(2, '0')} LOGS',
                    ),
                    const SizedBox(height: 10),
                    _buildExecutionLedger(t, logs),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildHeaderTag(TerminalThemeContext t, String label) {
    return Center(
      child: Container(
        margin: const EdgeInsets.only(right: 6),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          border: Border.all(color: t.onPrimary, width: 1.2),
        ),
        child: Text(
          label,
          style: t.mono(
            size: 9.5,
            weight: FontWeight.w800,
            color: t.onPrimary,
            letterSpacing: 0.7,
          ),
        ),
      ),
    );
  }

  Widget _buildTopKpiRow(TerminalThemeContext t, _WorkforceSummary summary) {
    return Row(
      children: [
        Expanded(
          child: TerminalKpiTile(
            label: 'Efficiency',
            value: summary.efficiencyValue,
            accent: summary.efficiencyAccent,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TerminalKpiTile(
            label: 'Overloaded',
            value: summary.overloadedValue,
            accent: summary.overloadedAccent,
            valueColor: summary.overloadedAccent,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TerminalKpiTile(
            label: 'Coverage',
            value: summary.coverageValue,
            accent: t.lime,
            valueColor: t.lime,
          ),
        ),
      ],
    );
  }

  Widget _buildOperationsBanner(
    TerminalThemeContext t,
    _WorkforceSummary summary,
  ) {
    return TerminalContextBanner(
      label: 'OPS COMMAND // ${summary.periodLabel}',
      title: '${summary.primaryMetricValue} ${summary.primaryMetricLabel}',
      subtitle: summary.primaryDetail,
      trailing: TerminalStatusChip(
        label: summary.periodLabel,
        color: t.lime,
        showLed: true,
      ),
      footer: Row(
        children: [
          Expanded(
            child: TerminalActionButton(
              label: 'Plan Workforce',
              icon: Icons.calendar_month_outlined,
              height: 38,
              onPressed: () =>
                  Navigator.pushNamed(context, Routes.workforcePlanning),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TerminalActionButton(
              label: 'Allocate',
              icon: Icons.route_outlined,
              height: 38,
              outlined: true,
              borderColor: t.line,
              foreground: t.text,
              onPressed: () =>
                  Navigator.pushNamed(context, Routes.resourceAllocation),
            ),
          ),
        ],
      ),
    );
  }

  List<_WorkforceModule> _buildModules(TerminalThemeContext t) => [
    _WorkforceModule(
      title: 'BI',
      subtitle: 'Executive Intel',
      icon: Icons.bar_chart_sharp,
      accent: t.lime,
      route: Routes.businessIntelligence,
    ),
    _WorkforceModule(
      title: 'Performance',
      subtitle: 'Worker Trends',
      icon: Icons.trending_up_sharp,
      accent: t.cobalt,
      route: Routes.performanceAnalytics,
    ),
    _WorkforceModule(
      title: 'QA',
      subtitle: 'Compliance & Risk',
      icon: Icons.fact_check_outlined,
      accent: t.lime,
      route: Routes.qualityAssurance,
    ),
    _WorkforceModule(
      title: 'Reports',
      subtitle: 'Export Builder',
      icon: Icons.description_outlined,
      accent: t.orange,
      route: Routes.reportBuilder,
    ),
    _WorkforceModule(
      title: 'Allocation',
      subtitle: 'Capacity Balance',
      icon: Icons.assignment_ind_outlined,
      accent: t.cobalt,
      route: Routes.resourceAllocation,
    ),
    _WorkforceModule(
      title: 'Planning',
      subtitle: 'Demand Forecast',
      icon: Icons.date_range_outlined,
      accent: t.lime,
      route: Routes.workforcePlanning,
    ),
  ];

  Widget _buildModulesGrid(
    TerminalThemeContext t,
    List<_WorkforceModule> modules,
  ) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: modules.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.32,
      ),
      itemBuilder: (context, index) => _buildModuleTile(t, modules[index]),
    );
  }

  Widget _buildModuleTile(TerminalThemeContext t, _WorkforceModule module) {
    return Material(
      color: t.card,
      child: InkWell(
        onTap: () => Navigator.pushNamed(context, module.route),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            border: Border.all(color: t.line, width: 1.2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: module.accent.withValues(
                        alpha: t.isLight ? 0.14 : 0.16,
                      ),
                      border: Border.all(color: module.accent, width: 1.5),
                    ),
                    child: Icon(module.icon, size: 20, color: module.accent),
                  ),
                  Icon(Icons.arrow_forward_sharp, size: 16, color: t.muted),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    module.title.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.display(
                      size: 15,
                      weight: FontWeight.w800,
                      color: t.text,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    module.subtitle.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.mono(
                      size: 9.5,
                      weight: FontWeight.w600,
                      color: t.muted,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCommandGrid(
    TerminalThemeContext t,
    List<_CommandMetric> metrics,
  ) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: metrics.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 1.75,
      ),
      itemBuilder: (context, index) {
        final metric = metrics[index];
        return TerminalKpiTile(
          label: metric.label,
          value: metric.value,
          detail: metric.delta,
          accent: metric.accent,
          icon: metric.icon,
        );
      },
    );
  }

  Widget _buildCoverageHeatmap(
    TerminalThemeContext t,
    List<_CoverageDay> coverage,
  ) {
    return TerminalPanel(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Row(
            children: [
              const SizedBox(width: 44),
              Expanded(child: _buildHeatHeader(t, 'AM', t.cobalt)),
              const SizedBox(width: 6),
              Expanded(child: _buildHeatHeader(t, 'PM', t.lime)),
              const SizedBox(width: 6),
              Expanded(child: _buildHeatHeader(t, 'EVE', t.orange)),
            ],
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < coverage.length; i++) ...[
            _buildHeatRow(t, coverage[i]),
            if (i != coverage.length - 1) const SizedBox(height: 6),
          ],
        ],
      ),
    );
  }

  Widget _buildHeatHeader(TerminalThemeContext t, String label, Color accent) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 4),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: t.isLight ? 0.14 : 0.16),
        border: Border.all(color: accent, width: 1),
      ),
      child: Text(
        label,
        style: t.mono(
          size: 9.5,
          weight: FontWeight.w800,
          color: accent,
          letterSpacing: 0.7,
        ),
      ),
    );
  }

  Widget _buildHeatRow(TerminalThemeContext t, _CoverageDay day) {
    return Row(
      children: [
        SizedBox(
          width: 44,
          child: Text(
            day.day,
            style: t.mono(
              size: 10.5,
              weight: FontWeight.w800,
              color: t.text,
              letterSpacing: 0.5,
            ),
          ),
        ),
        Expanded(child: _buildHeatCell(t, day.morning, t.cobalt)),
        const SizedBox(width: 6),
        Expanded(child: _buildHeatCell(t, day.afternoon, t.lime)),
        const SizedBox(width: 6),
        Expanded(child: _buildHeatCell(t, day.evening, t.orange)),
      ],
    );
  }

  Widget _buildHeatCell(TerminalThemeContext t, double value, Color accent) {
    final pct = (value.clamp(0.0, 1.0) * 100).round();
    final fillAlpha = t.isLight
        ? 0.14 + (value.clamp(0.0, 1.0) * 0.65)
        : 0.18 + (value.clamp(0.0, 1.0) * 0.62);
    final fill = Color.alphaBlend(accent.withValues(alpha: fillAlpha), t.panel);
    final fg = terminalInkOn(fill);

    return Container(
      height: 30,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fill,
        border: Border.all(color: t.line, width: 1),
      ),
      child: Text(
        '$pct%',
        style: t
            .mono(size: 10.5, weight: FontWeight.w800, color: fg)
            .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
      ),
    );
  }

  Widget _buildExecutionLedger(
    TerminalThemeContext t,
    List<_ExecutionLog> logs,
  ) {
    return TerminalPanel(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < logs.length; i++) ...[
            _buildLedgerRow(t, logs[i]),
            if (i != logs.length - 1)
              Divider(color: t.line, height: 1, thickness: 1),
          ],
        ],
      ),
    );
  }

  Widget _buildLedgerRow(TerminalThemeContext t, _ExecutionLog log) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 6, height: 6, color: log.accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  log.area.toUpperCase(),
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w800,
                    color: t.text,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              TerminalStatusChip(label: log.status, color: log.accent),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            log.event,
            style: t.mono(
              size: 10.5,
              weight: FontWeight.w500,
              color: t.muted,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            log.timestamp.toUpperCase(),
            style: t.mono(
              size: 9,
              weight: FontWeight.w700,
              color: t.muted,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState(TerminalThemeContext t) {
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
              'LOADING WORKFORCE TELEMETRY...',
              style: t.mono(size: 10.5, color: t.muted, letterSpacing: 0.8),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMissingOrganizationState(TerminalThemeContext t) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: TerminalPanel(
          stripeColor: t.orange,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.business_outlined, size: 22, color: t.orange),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'ORGANIZATION REQUIRED',
                      style: t.display(size: 15, color: t.text),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Set an active organization context to load Workforce Optimization telemetry.',
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w500,
                  color: t.muted,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  _WorkforceSummary _buildLiveSummary({
    required TerminalThemeContext t,
    required BusinessIntelligenceState businessState,
    required WorkforcePlanningState planningState,
    required ResourceAllocationState allocationState,
    required QualityAssuranceState qualityState,
  }) {
    final dashboard = businessState.dashboard;
    final totalAppointments = dashboard?.kpis.totalAppointments ?? 0;
    final completedAppointments = dashboard?.kpis.completedAppointments ?? 0;
    final completionRate = dashboard?.kpis.completionRate ?? 0;
    final utilization =
        dashboard?.workforce.utilization ??
        dashboard?.operations.utilization ??
        0;
    final efficiency = dashboard?.operations.efficiency ?? 0;

    final overloadedWorkers = allocationState.workloadAnalysis
        .where((item) => item.utilization > 0.9)
        .length;

    final underutilizedWorkers = allocationState.workloadAnalysis
        .where((item) => item.utilization < 0.5)
        .length;

    final highRiskTurnover = planningState.turnoverPredictions
        .where((item) => item.riskLevel.toLowerCase() == 'high')
        .length;

    final incidentCount = qualityState.incidentPattern?.totalIncidents ?? 0;

    return _WorkforceSummary(
      periodLabel: dashboard != null ? dashboard.period.toUpperCase() : 'LIVE',
      primaryMetricLabel: 'COMPLETED',
      primaryMetricValue: completedAppointments > 0
          ? '$completedAppointments'
          : '—',
      primaryDetail: dashboard != null
          ? 'Completion ${_ratioPercent(completionRate)} across $totalAppointments appointments • Utilization ${_ratioPercent(utilization)} • $underutilizedWorkers underutilized'
          : 'Live operational metrics populate once the BI feed responds for this organization.',
      overloadedValue: '$overloadedWorkers',
      overloadedAccent: overloadedWorkers > 0 ? t.orange : t.lime,
      coverageValue: dashboard != null ? _ratioPercent(completionRate) : '—',
      efficiencyValue: dashboard != null ? _ratioPercent(efficiency) : '—',
      efficiencyAccent: efficiency >= 0.85
          ? t.lime
          : (incidentCount > 0 || highRiskTurnover > 0 ? t.orange : t.cobalt),
    );
  }

  List<_CommandMetric> _buildLiveCommandMetrics({
    required TerminalThemeContext t,
    required BusinessIntelligenceState businessState,
    required WorkforcePlanningState planningState,
    required QualityAssuranceState qualityState,
  }) {
    final dashboard = businessState.dashboard;
    if (dashboard == null &&
        planningState.turnoverPredictions.isEmpty &&
        qualityState.incidentPattern == null) {
      return [
        _CommandMetric(
          label: 'Schedule Fill',
          value: '96.2%',
          delta: '+1.8%',
          accent: t.lime,
          icon: Icons.event_available_outlined,
        ),
        _CommandMetric(
          label: 'Utilization',
          value: '89.0%',
          delta: '+2.4%',
          accent: t.cobalt,
          icon: Icons.timelapse_outlined,
        ),
        _CommandMetric(
          label: 'OT Hours',
          value: '62h',
          delta: '-11h',
          accent: t.orange,
          icon: Icons.access_time_outlined,
        ),
        _CommandMetric(
          label: 'QA Pass',
          value: '94.7%',
          delta: '+0.9%',
          accent: t.lime,
          icon: Icons.fact_check_outlined,
        ),
      ];
    }

    final completionRate = dashboard?.kpis.completionRate ?? 0;
    final utilization =
        dashboard?.workforce.utilization ??
        dashboard?.operations.utilization ??
        0;
    final highTurnover = planningState.turnoverPredictions
        .where((item) => item.riskLevel.toLowerCase() == 'high')
        .length;
    final totalTurnoverTracked = planningState.turnoverPredictions.length;
    final incidentCount = qualityState.incidentPattern?.totalIncidents ?? 0;
    final recurringCount =
        qualityState.incidentPattern?.recurringIssues.length ?? 0;

    return [
      _CommandMetric(
        label: 'Schedule Fill',
        value: _ratioPercent(completionRate),
        delta: _trendDelta(dashboard?.trends['appointments']),
        accent: completionRate >= 0.9 ? t.lime : t.orange,
        icon: Icons.event_available_outlined,
      ),
      _CommandMetric(
        label: 'Utilization',
        value: _ratioPercent(utilization),
        delta: _trendDelta(dashboard?.trends['revenue']),
        accent: utilization >= 0.7 ? t.cobalt : t.orange,
        icon: Icons.timelapse_outlined,
      ),
      _CommandMetric(
        label: 'Turnover Risk',
        value: '$highTurnover high',
        delta: '$totalTurnoverTracked tracked',
        accent: highTurnover > 0 ? t.error : t.lime,
        icon: Icons.person_search_outlined,
      ),
      _CommandMetric(
        label: 'QA Signals',
        value: '$incidentCount',
        delta: '$recurringCount recurring',
        accent: incidentCount > 0 ? t.orange : t.lime,
        icon: Icons.fact_check_outlined,
      ),
    ];
  }

  List<_CoverageDay> _buildLiveCoverage(
    ResourceAllocationState allocationState,
  ) {
    if (allocationState.workloadAnalysis.isEmpty) {
      return _fallbackCoverage;
    }

    final workloads = allocationState.workloadAnalysis;
    final avgUtilization =
        (workloads
            .map((item) => item.utilization.clamp(0.0, 1.0))
            .fold<double>(0.0, (sum, value) => sum + value)) /
        workloads.length;

    const dayNames = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];
    const factors = [0.94, 0.98, 1.00, 1.02, 0.97, 0.84, 0.80];

    return List<_CoverageDay>.generate(dayNames.length, (index) {
      final base = (avgUtilization * factors[index]).clamp(0.0, 1.0);
      return _CoverageDay(
        day: dayNames[index],
        morning: (base * 0.96).clamp(0.0, 1.0),
        afternoon: (base * 1.03).clamp(0.0, 1.0),
        evening: (base * 0.88).clamp(0.0, 1.0),
      );
    });
  }

  List<_ExecutionLog> _buildLiveLogs({
    required TerminalThemeContext t,
    required BusinessIntelligenceState businessState,
    required WorkforcePlanningState planningState,
    required ResourceAllocationState allocationState,
    required QualityAssuranceState qualityState,
  }) {
    final liveLogs = <_ExecutionLog>[];
    final dashboard = businessState.dashboard;

    if (dashboard != null) {
      liveLogs.add(
        _ExecutionLog(
          area: 'Operations',
          event:
              'Completion ${_ratioPercent(dashboard.kpis.completionRate)} across ${dashboard.kpis.totalAppointments} appointments.',
          timestamp: _relativeTime(dashboard.generatedAt),
          status: dashboard.kpis.completionRate >= 0.9 ? 'Stable' : 'Watch',
          accent: dashboard.kpis.completionRate >= 0.9 ? t.lime : t.orange,
        ),
      );
    }

    if (planningState.turnoverPredictions.isNotEmpty) {
      final highRisk = planningState.turnoverPredictions
          .where((item) => item.riskLevel.toLowerCase() == 'high')
          .length;
      liveLogs.add(
        _ExecutionLog(
          area: 'Retention',
          event:
              '$highRisk high-turnover signals detected across ${planningState.turnoverPredictions.length} staff predictions.',
          timestamp: 'today',
          status: highRisk > 0 ? 'Action' : 'Stable',
          accent: highRisk > 0 ? t.orange : t.lime,
        ),
      );
    }

    if (qualityState.incidentPattern != null) {
      final pattern = qualityState.incidentPattern!;
      liveLogs.add(
        _ExecutionLog(
          area: 'Quality',
          event:
              '${pattern.totalIncidents} incident signals and ${pattern.recurringIssues.length} recurring issue groups identified.',
          timestamp: 'today',
          status: pattern.totalIncidents > 0 ? 'Watch' : 'Clear',
          accent: pattern.totalIncidents > 0 ? t.orange : t.lime,
        ),
      );
    }

    if (allocationState.workloadAnalysis.isNotEmpty) {
      final overloaded = allocationState.workloadAnalysis
          .where((item) => item.utilization > 0.9)
          .length;
      final underutilized = allocationState.workloadAnalysis
          .where((item) => item.utilization < 0.5)
          .length;
      liveLogs.add(
        _ExecutionLog(
          area: 'Routing',
          event:
              '$overloaded overloaded and $underutilized underutilized workers in latest balance analysis.',
          timestamp: 'today',
          status: overloaded > 0 ? 'Watch' : 'Gain',
          accent: overloaded > 0 ? t.orange : t.cobalt,
        ),
      );
    }

    if (liveLogs.isNotEmpty) return liveLogs.take(6).toList();

    return [
      _ExecutionLog(
        area: 'North Region',
        event: 'Night shift gap closed after reassignment',
        timestamp: '1h ago',
        status: 'Resolved',
        accent: t.lime,
      ),
      _ExecutionLog(
        area: 'Training',
        event: 'Certification expiry warning for 3 workers',
        timestamp: '3h ago',
        status: 'Watch',
        accent: t.orange,
      ),
      _ExecutionLog(
        area: 'Routing',
        event: 'Travel time reduced by 12% in eastern cluster',
        timestamp: '8h ago',
        status: 'Gain',
        accent: t.cobalt,
      ),
      _ExecutionLog(
        area: 'Quality',
        event: 'Callback queue above threshold for repeat issue group',
        timestamp: '1d ago',
        status: 'Action',
        accent: t.error,
      ),
    ];
  }

  String _ratioPercent(double ratio) {
    final safe = ratio.isFinite ? ratio : 0.0;
    final normalized = safe > 1.0 ? safe : safe * 100.0;
    return '${normalized.clamp(0.0, 100.0).toStringAsFixed(1)}%';
  }

  String _trendDelta(dynamic trend) {
    if (trend == null) return 'No trend';
    final direction = (trend.direction as String?)?.toLowerCase() ?? 'stable';
    final change = (trend.change as num?)?.toDouble() ?? 0;
    if (direction == 'up') return '+${change.toStringAsFixed(1)}%';
    if (direction == 'down') return '-${change.toStringAsFixed(1)}%';
    return '${change.toStringAsFixed(1)}%';
  }

  String _relativeTime(DateTime timestamp) {
    final diff = DateTime.now().difference(timestamp);
    if (diff.inMinutes < 1) return 'now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}

class _WorkforceModule {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final String route;

  const _WorkforceModule({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.route,
  });
}

class _CommandMetric {
  final String label;
  final String value;
  final String delta;
  final Color accent;
  final IconData icon;

  const _CommandMetric({
    required this.label,
    required this.value,
    required this.delta,
    required this.accent,
    required this.icon,
  });
}

class _CoverageDay {
  final String day;
  final double morning;
  final double afternoon;
  final double evening;

  const _CoverageDay({
    required this.day,
    required this.morning,
    required this.afternoon,
    required this.evening,
  });
}

class _ExecutionLog {
  final String area;
  final String event;
  final String timestamp;
  final String status;
  final Color accent;

  const _ExecutionLog({
    required this.area,
    required this.event,
    required this.timestamp,
    required this.status,
    required this.accent,
  });
}

class _WorkforceSummary {
  final String periodLabel;
  final String primaryMetricLabel;
  final String primaryMetricValue;
  final String primaryDetail;
  final String overloadedValue;
  final Color overloadedAccent;
  final String coverageValue;
  final String efficiencyValue;
  final Color efficiencyAccent;

  const _WorkforceSummary({
    required this.periodLabel,
    required this.primaryMetricLabel,
    required this.primaryMetricValue,
    required this.primaryDetail,
    required this.overloadedValue,
    required this.overloadedAccent,
    required this.coverageValue,
    required this.efficiencyValue,
    required this.efficiencyAccent,
  });
}
