import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/care_intelligence/viewmodels/intelligence_viewmodel.dart';
import 'package:carenest/app/features/care_intelligence/viewmodels/medication_viewmodel.dart';
import 'package:carenest/app/features/care_intelligence/viewmodels/risk_prediction_viewmodel.dart';
import 'package:carenest/app/features/client/providers/client_provider.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/routes/app_pages.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class CareIntelligenceDashboard extends ConsumerStatefulWidget {
  const CareIntelligenceDashboard({super.key});

  @override
  ConsumerState<CareIntelligenceDashboard> createState() =>
      _CareIntelligenceDashboardState();
}

class _CareIntelligenceDashboardState
    extends ConsumerState<CareIntelligenceDashboard> {
  String? _loadedOrgId;
  String? _activeClientId;
  String? _activeClientName;
  bool _isFetching = false;

  static const List<_CareModule> _modules = [
    _CareModule(
      code: '01',
      title: 'Risk Assessment',
      shortTitle: 'Risks',
      description: 'Dynamic safety & decline signals.',
      icon: Icons.warning_amber_rounded,
      tone: _AccentTone.error,
      route: Routes.riskAssessment,
    ),
    _CareModule(
      code: '02',
      title: 'Care Plan Builder',
      shortTitle: 'Care Plans',
      description: 'Measurable daily interventions.',
      icon: Icons.assignment_turned_in_rounded,
      tone: _AccentTone.cobalt,
      route: Routes.carePlanBuilder,
    ),
    _CareModule(
      code: '03',
      title: 'Incident Management',
      shortTitle: 'Incidents',
      description: 'Capture, classify & resolve.',
      icon: Icons.report_problem_rounded,
      tone: _AccentTone.orange,
      route: Routes.incidentManagement,
    ),
    _CareModule(
      code: '04',
      title: 'Medication Management',
      shortTitle: 'Medications',
      description: 'Adherence & conflict checks.',
      icon: Icons.medication_rounded,
      tone: _AccentTone.lime,
      route: Routes.medicationManagement,
    ),
    _CareModule(
      code: '05',
      title: 'Behavior Support',
      shortTitle: 'Behavior',
      description: 'Patterns & BSP strategies.',
      icon: Icons.psychology_alt_rounded,
      tone: _AccentTone.cobalt,
      route: Routes.behaviorSupport,
    ),
    _CareModule(
      code: '06',
      title: 'Health Monitoring',
      shortTitle: 'Health',
      description: 'Vitals & trend changes.',
      icon: Icons.monitor_heart_rounded,
      tone: _AccentTone.lime,
      route: Routes.healthMonitoring,
    ),
    _CareModule(
      code: '07',
      title: 'Outcome Insights',
      shortTitle: 'Outcomes',
      description: 'Measure progress against goals and recovery milestones.',
      icon: Icons.track_changes_rounded,
      tone: _AccentTone.lime,
      route: Routes.outcomeTracking,
    ),
  ];

  static const List<_JourneyStep> _journeySteps = [
    _JourneyStep(
      code: '01',
      title: 'Detect',
      detail: 'Risk and behavior patterns',
      icon: Icons.visibility_rounded,
      tone: _AccentTone.error,
    ),
    _JourneyStep(
      code: '02',
      title: 'Plan',
      detail: 'Adaptive support protocol',
      icon: Icons.edit_note_rounded,
      tone: _AccentTone.cobalt,
    ),
    _JourneyStep(
      code: '03',
      title: 'Deliver',
      detail: 'Coordinated care execution',
      icon: Icons.local_hospital_rounded,
      tone: _AccentTone.lime,
    ),
    _JourneyStep(
      code: '04',
      title: 'Validate',
      detail: 'Outcome and adherence checks',
      icon: Icons.task_alt_rounded,
      tone: _AccentTone.orange,
    ),
  ];

  static const List<_RiskSignal> _fallbackRiskSignals = [
    _RiskSignal(
      title: 'Falls Exposure',
      score: 0,
      trend: 'Awaiting risk feed',
      tone: _AccentTone.lime,
    ),
    _RiskSignal(
      title: 'Medication Conflict',
      score: 0,
      trend: 'Awaiting risk feed',
      tone: _AccentTone.orange,
    ),
    _RiskSignal(
      title: 'Plan Drift',
      score: 0,
      trend: 'Awaiting risk feed',
      tone: _AccentTone.cobalt,
    ),
    _RiskSignal(
      title: 'Incident Recurrence',
      score: 0,
      trend: 'Awaiting risk feed',
      tone: _AccentTone.lime,
    ),
  ];

  static const List<_CareAlert> _fallbackAlerts = [
    _CareAlert(
      title: 'No active care alerts',
      subtitle: 'Backend returned no current alert records.',
      timestamp: 'now',
      severity: 'Info',
      tone: _AccentTone.cobalt,
      icon: Icons.insights_rounded,
    ),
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
    if (!force && _loadedOrgId == organizationId && _activeClientId != null) {
      return;
    }

    _isFetching = true;
    _loadedOrgId = organizationId;

    try {
      await ref
          .read(clientProvider.notifier)
          .fetchClientsByOrganization(organizationId);

      final clients = ref
          .read(clientProvider)
          .clients
          .where((client) => client.id != null && client.id!.isNotEmpty)
          .toList();

      if (clients.isEmpty) {
        _activeClientId = null;
        _activeClientName = null;
        return;
      }

      final selectedClient = clients.firstWhere(
        (client) => client.id == _activeClientId,
        orElse: () => clients.first,
      );

      final clientId = selectedClient.id!;
      _activeClientId = clientId;
      _activeClientName = selectedClient.displayName;

      await Future.wait([
        ref
            .read(intelligenceViewModelProvider.notifier)
            .generateIntelligenceReport(
              clientId: clientId,
              organizationId: organizationId,
            ),
        ref
            .read(riskPredictionViewModelProvider.notifier)
            .predictAllRisks(
              clientId: clientId,
              organizationId: organizationId,
            ),
        ref
            .read(medicationViewModelProvider.notifier)
            .getMedicationAlerts(
              clientId: clientId,
              organizationId: organizationId,
            ),
      ]);
    } finally {
      _isFetching = false;
      if (mounted) {
        setState(() {});
      }
    }
  }

  Color _resolveTone(TerminalThemeContext t, _AccentTone tone) {
    switch (tone) {
      case _AccentTone.lime:
        return t.lime;
      case _AccentTone.cobalt:
        return t.cobalt;
      case _AccentTone.orange:
        return t.orange;
      case _AccentTone.error:
        return t.error;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final organizationId = ref.watch(app_providers.organizationIdProvider);
    final clientState = ref.watch(clientProvider);
    final intelligenceState = ref.watch(intelligenceViewModelProvider);
    final riskState = ref.watch(riskPredictionViewModelProvider);
    final medicationState = ref.watch(medicationViewModelProvider);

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

    final liveRiskSignals = _buildLiveRiskSignals(riskState);
    final liveAlerts = _buildLiveAlerts(intelligenceState, medicationState);
    final summary = _buildLiveSummary(
      clientState: clientState,
      intelligenceState: intelligenceState,
      riskState: riskState,
      medicationState: medicationState,
      alerts: liveAlerts,
    );

    final hasAnyData =
        intelligenceState.report != null ||
        riskState.assessment != null ||
        medicationState.alerts.isNotEmpty;

    final isLoading =
        (clientState.isLoading ||
            intelligenceState.isLoading ||
            riskState.isLoading ||
            medicationState.isLoading) &&
        !hasAnyData;

    final error =
        intelligenceState.error ??
        riskState.error ??
        medicationState.error ??
        clientState.error;

    return Theme(
      data: TerminalTheme.ambient(context),
      child: Scaffold(
        backgroundColor: t.bg,
        appBar: TerminalAppBar(
          title: 'CARE INTELLIGENCE',
          onBack: () => Navigator.pop(context),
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
                    'NDIS // V4',
                    style: t.mono(
                      size: 10,
                      weight: FontWeight.w800,
                      color: t.onPrimary,
                      letterSpacing: 0.7,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        body: organizationId == null || organizationId.isEmpty
            ? _buildMissingOrganizationState(t)
            : _activeClientId == null && !clientState.isLoading
            ? _buildMissingClientState(t)
            : isLoading
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: t.lime,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'SYNCING LIVE TELEMETRY...',
                      style: t.mono(
                        size: 10,
                        weight: FontWeight.w700,
                        color: t.muted,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              )
            : RefreshIndicator(
                color: t.lime,
                backgroundColor: t.panel,
                onRefresh: () async {
                  if (organizationId.isNotEmpty) {
                    await _initializeDashboard(organizationId, force: true);
                  }
                },
                child: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (error != null) ...[
                              TerminalNoticeBanner(
                                message: error,
                                isError: true,
                              ),
                              const SizedBox(height: 14),
                            ],
                            _buildCommandHeader(t, summary),
                            const SizedBox(height: 12),
                            _buildKpiRow(t, summary, medicationState),
                            const SizedBox(height: 12),
                            _buildTriageStrip(t, summary),
                            const SizedBox(height: 24),
                            _buildModuleGrid(t),
                            const SizedBox(height: 24),
                            _buildJourneyBand(t),
                            const SizedBox(height: 24),
                            _buildRiskMatrix(t, liveRiskSignals),
                            const SizedBox(height: 24),
                            _buildAlertTimeline(t, liveAlerts),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildCommandHeader(TerminalThemeContext t, _CareSummary summary) {
    return TerminalContextBanner(
      label: summary.activeClientLabel ?? 'LIVE TELEMETRY',
      title: 'CLINICAL COMMAND',
      subtitle: summary.coverageDetail,
      accent: t.lime,
      trailing: TerminalStatusChip(
        label: 'LIVE SHIFT',
        color: t.lime,
        showLed: true,
      ),
      footer: Row(
        children: [
          _buildMiniStat(t, 'CLIENTS', summary.monitoredClients, t.lime),
          const SizedBox(width: 12),
          _buildMiniStat(t, 'PLANS DUE', summary.plansDue, t.orange),
          const SizedBox(width: 12),
          _buildMiniStat(t, 'STABLE', summary.stableCases, t.cobalt),
          const SizedBox(width: 12),
          _buildMiniStat(t, 'ESCALATIONS', summary.escalations, t.error),
        ],
      ),
    );
  }

  Widget _buildMiniStat(
    TerminalThemeContext t,
    String label,
    String value,
    Color accent,
  ) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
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
            style: t
                .mono(size: 14, weight: FontWeight.w800, color: accent)
                .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ],
      ),
    );
  }

  Widget _buildKpiRow(
    TerminalThemeContext t,
    _CareSummary summary,
    MedicationState medicationState,
  ) {
    final alertCount = medicationState.alerts.length;
    return Row(
      children: [
        Expanded(
          child: TerminalKpiTile(
            label: 'CARE SCORE',
            value: summary.stableCases,
            detail: summary.outcomeMomentumValue != 'N/A'
                ? 'GOAL ${summary.outcomeMomentumValue}'
                : 'AWAITING',
            accent: t.lime,
            valueColor: t.lime,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TerminalKpiTile(
            label: 'OPEN RISKS',
            value: summary.escalations,
            detail: summary.escalations == '0' ? 'CLEAR' : 'HIGH',
            accent: t.orange,
            valueColor: summary.escalations == '0' ? t.text : t.orange,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TerminalKpiTile(
            label: 'MED ALERTS',
            value: '$alertCount',
            detail: alertCount > 0 ? 'REVIEW' : 'NOMINAL',
            accent: t.cobalt,
            valueColor: t.text,
          ),
        ),
      ],
    );
  }

  Widget _buildTriageStrip(TerminalThemeContext t, _CareSummary summary) {
    return Column(
      children: [
        _buildTriageRow(
          t,
          title: 'Immediate Review',
          value: summary.immediateReviewValue,
          detail: summary.immediateReviewDetail,
          icon: Icons.priority_high_rounded,
          accent: t.error,
        ),
        const SizedBox(height: 8),
        _buildTriageRow(
          t,
          title: 'Medication Watch',
          value: summary.medicationWatchValue,
          detail: summary.medicationWatchDetail,
          icon: Icons.medication_rounded,
          accent: t.orange,
        ),
        const SizedBox(height: 8),
        _buildTriageRow(
          t,
          title: 'Outcome Momentum',
          value: summary.outcomeMomentumValue,
          detail: summary.outcomeMomentumDetail,
          icon: Icons.trending_up_rounded,
          accent: t.lime,
        ),
      ],
    );
  }

  Widget _buildTriageRow(
    TerminalThemeContext t, {
    required String title,
    required String value,
    required String detail,
    required IconData icon,
    required Color accent,
  }) {
    return TerminalPanel(
      stripeColor: accent,
      borderColor: t.line,
      borderWidth: 1,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: t.isLight ? 0.14 : 0.16),
              border: Border.all(color: accent, width: 1),
            ),
            child: Icon(icon, size: 16, color: accent),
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
                        title.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.mono(
                          size: 9.5,
                          weight: FontWeight.w800,
                          color: t.muted,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      value.toUpperCase(),
                      style: t.mono(
                        size: 11,
                        weight: FontWeight.w800,
                        color: accent,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  detail,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 10.5,
                    weight: FontWeight.w500,
                    color: t.text,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModuleGrid(TerminalThemeContext t) {
    final gridModules = _modules.take(6).toList();
    final fullWidthModule = _modules.last;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TerminalSectionBar(
          title: 'INTELLIGENCE MODULES',
          trailing: '${_modules.length.toString().padLeft(2, '0')} ACTIVE',
          accent: t.lime,
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final twoColWidth = (constraints.maxWidth - 8) / 2;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final module in gridModules)
                  SizedBox(
                    width: twoColWidth,
                    child: _buildModuleTile(t, module),
                  ),
                SizedBox(
                  width: constraints.maxWidth,
                  child: _buildModuleBannerTile(t, fullWidthModule),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildModuleTile(TerminalThemeContext t, _CareModule module) {
    final accent = _resolveTone(t, module.tone);
    return Material(
      color: t.card,
      child: InkWell(
        onTap: () => Navigator.pushNamed(context, module.route),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            border: Border.all(color: t.line, width: 1.2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: t.isLight ? 0.14 : 0.16),
                      border: Border.all(color: accent, width: 1.2),
                    ),
                    child: Icon(module.icon, size: 18, color: accent),
                  ),
                  Text(
                    module.code,
                    style: t.mono(
                      size: 10,
                      weight: FontWeight.w700,
                      color: t.muted,
                      letterSpacing: 0.7,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                module.shortTitle.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.display(
                  size: 13.5,
                  weight: FontWeight.w800,
                  color: t.text,
                  letterSpacing: 0.4,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                module.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: t.mono(
                  size: 9.5,
                  weight: FontWeight.w500,
                  color: t.muted,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModuleBannerTile(TerminalThemeContext t, _CareModule module) {
    final accent = _resolveTone(t, module.tone);
    return Material(
      color: t.card,
      child: InkWell(
        onTap: () => Navigator.pushNamed(context, module.route),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            border: Border.all(color: t.line, width: 1.2),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: t.isLight ? 0.14 : 0.16),
                  border: Border.all(color: accent, width: 1.2),
                ),
                child: Icon(module.icon, size: 18, color: accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      module.title.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.display(
                        size: 14,
                        weight: FontWeight.w800,
                        color: t.text,
                        letterSpacing: 0.4,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      module.description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.mono(
                        size: 10,
                        weight: FontWeight.w500,
                        color: t.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                module.code,
                style: t.mono(
                  size: 10,
                  weight: FontWeight.w700,
                  color: t.muted,
                ),
              ),
              const SizedBox(width: 6),
              Icon(Icons.arrow_forward_rounded, size: 16, color: accent),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildJourneyBand(TerminalThemeContext t) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TerminalSectionBar(
          title: 'Care Journey Band',
          subtitle:
              'Operational path from early signal detection to verified outcomes.',
          accent: t.cobalt,
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final twoColWidth = (constraints.maxWidth - 8) / 2;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final step in _journeySteps)
                  SizedBox(
                    width: constraints.maxWidth >= 780
                        ? (constraints.maxWidth - 24) / 4
                        : twoColWidth,
                    child: _buildJourneyCard(t, step),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildJourneyCard(TerminalThemeContext t, _JourneyStep step) {
    final accent = _resolveTone(t, step.tone);
    return Container(
      decoration: BoxDecoration(
        color: t.card,
        border: Border.all(color: t.line, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(height: 3, width: double.infinity, color: accent),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Icon(step.icon, size: 16, color: accent),
                    Text(
                      step.code,
                      style: t.mono(
                        size: 9.5,
                        weight: FontWeight.w800,
                        color: t.muted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  step.title.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.display(
                    size: 13,
                    weight: FontWeight.w800,
                    color: t.text,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  step.detail,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 9.5,
                    weight: FontWeight.w500,
                    color: t.muted,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRiskMatrix(
    TerminalThemeContext t,
    List<_RiskSignal> riskSignals,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TerminalSectionBar(
          title: 'Risk Matrix',
          subtitle:
              'Current exposure by category with short-term movement signals.',
          accent: t.orange,
        ),
        const SizedBox(height: 10),
        Column(
          children: [
            for (var i = 0; i < riskSignals.length; i++) ...[
              _buildRiskRow(t, riskSignals[i]),
              if (i != riskSignals.length - 1) const SizedBox(height: 8),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildRiskRow(TerminalThemeContext t, _RiskSignal signal) {
    final accent = _resolveTone(t, signal.tone);
    final fill = signal.score.clamp(0, 100) / 100;

    return TerminalPanel(
      stripeColor: accent,
      borderColor: t.line,
      borderWidth: 1,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  signal.title.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.display(
                    size: 13,
                    weight: FontWeight.w800,
                    color: t.text,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${signal.score.toInt()} / 100',
                style: t
                    .mono(size: 11, weight: FontWeight.w800, color: accent)
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TerminalProgressBar(value: fill, color: accent, height: 8),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              signal.trend.toUpperCase(),
              style: t.mono(
                size: 9.5,
                weight: FontWeight.w700,
                color: t.muted,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAlertTimeline(TerminalThemeContext t, List<_CareAlert> alerts) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TerminalSectionBar(
          title: 'Alert Timeline',
          subtitle:
              'Sequenced escalation and progress events from live operations.',
          trailing: '${alerts.length.toString().padLeft(2, '0')} ITEMS',
          accent: t.error,
        ),
        const SizedBox(height: 10),
        Column(
          children: [
            for (var i = 0; i < alerts.length; i++)
              _buildTimelineRow(
                t,
                alerts[i],
                showConnector: i != alerts.length - 1,
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildTimelineRow(
    TerminalThemeContext t,
    _CareAlert alert, {
    required bool showConnector,
  }) {
    final accent = _resolveTone(t, alert.tone);
    return Padding(
      padding: EdgeInsets.only(bottom: showConnector ? 8 : 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 18,
            child: Column(
              children: [
                const SizedBox(height: 14),
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: accent,
                    border: Border.all(color: t.line, width: 1),
                  ),
                ),
                if (showConnector)
                  Container(width: 2, height: 64, color: t.line),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TerminalPanel(
              stripeColor: accent,
              borderColor: t.line,
              borderWidth: 1,
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: t.isLight ? 0.14 : 0.16),
                      border: Border.all(color: accent, width: 1),
                    ),
                    child: Icon(alert.icon, size: 16, color: accent),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          alert.title,
                          style: t.display(
                            size: 13,
                            weight: FontWeight.w800,
                            color: t.text,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          alert.subtitle,
                          style: t.mono(
                            size: 10.5,
                            weight: FontWeight.w500,
                            color: t.muted,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            TerminalStatusChip(
                              label: alert.severity,
                              color: accent,
                              filled: _isHighSeverity(alert.severity),
                              fontSize: 9,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              alert.timestamp.toUpperCase(),
                              style: t.mono(
                                size: 9.5,
                                weight: FontWeight.w700,
                                color: t.muted,
                              ),
                            ),
                          ],
                        ),
                      ],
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

  Widget _buildMissingOrganizationState(TerminalThemeContext t) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: TerminalPanel(
          stripeColor: t.orange,
          borderColor: t.line,
          borderWidth: 1.5,
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: t.orange.withValues(alpha: t.isLight ? 0.14 : 0.16),
                  border: Border.all(color: t.orange, width: 1.5),
                ),
                child: Icon(Icons.business_rounded, size: 24, color: t.orange),
              ),
              const SizedBox(height: 14),
              Text(
                'Organization not available',
                textAlign: TextAlign.center,
                style: t.display(
                  size: 16,
                  weight: FontWeight.w800,
                  color: t.text,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Set organization context to load Care Intelligence data.',
                textAlign: TextAlign.center,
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

  Widget _buildMissingClientState(TerminalThemeContext t) {
    final organizationId = ref.read(app_providers.organizationIdProvider);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: TerminalPanel(
          stripeColor: t.cobalt,
          borderColor: t.line,
          borderWidth: 1.5,
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: t.cobalt.withValues(alpha: t.isLight ? 0.14 : 0.16),
                  border: Border.all(color: t.cobalt, width: 1.5),
                ),
                child: Icon(
                  Icons.people_alt_outlined,
                  size: 24,
                  color: t.cobalt,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'No clients available',
                textAlign: TextAlign.center,
                style: t.display(
                  size: 16,
                  weight: FontWeight.w800,
                  color: t.text,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Care Intelligence requires at least one client profile in this organization.',
                textAlign: TextAlign.center,
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w500,
                  color: t.muted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              TerminalActionButton(
                label: 'Refresh',
                uppercase: false,
                icon: Icons.refresh_rounded,
                onPressed: () {
                  if (organizationId != null && organizationId.isNotEmpty) {
                    _initializeDashboard(organizationId, force: true);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  _CareSummary _buildLiveSummary({
    required ClientState clientState,
    required IntelligenceState intelligenceState,
    required RiskPredictionState riskState,
    required MedicationState medicationState,
    required List<_CareAlert> alerts,
  }) {
    final report = intelligenceState.report;
    final assessment = riskState.assessment;

    final highAlertCount = alerts
        .where((alert) => _isHighSeverity(alert.severity))
        .length;

    final plansDue =
        report?.nextActions
            .where((action) => _isDueSoon(action.deadline, days: 14))
            .length ??
        0;

    final stableCases = assessment != null
        ? (100 - assessment.overallRisk).clamp(0, 100).toInt()
        : null;

    final goalProbability =
        report?.outcomePredictions.goalAchievement.probability;
    final healthConfidence =
        report?.outcomePredictions.healthStability.confidence;

    return _CareSummary(
      activeClientLabel: _activeClientName != null
          ? 'CLIENT · ${_activeClientName!.toUpperCase()}'
          : null,
      monitoredClients: clientState.clients.isNotEmpty
          ? '${clientState.clients.length}'
          : 'N/A',
      coverageDetail: report != null
          ? 'Intelligence score ${report.intelligenceScore} with ${report.riskSummary.trendDirection} risk trajectory.'
          : 'Coverage syncs once intelligence and risk feeds are available for the selected client.',
      plansDue: '$plansDue',
      stableCases: stableCases != null ? '$stableCases%' : 'N/A',
      escalations: '$highAlertCount',
      immediateReviewValue: '$highAlertCount clients',
      immediateReviewDetail: highAlertCount > 0
          ? 'Escalation queue requires supervisor decision.'
          : 'No high-severity care escalations are currently active.',
      medicationWatchValue: '${medicationState.alerts.length} alerts',
      medicationWatchDetail: medicationState.alerts.isNotEmpty
          ? 'Potential timing or interaction conflicts identified.'
          : 'No medication alerts returned for this client.',
      outcomeMomentumValue: goalProbability != null
          ? '${(goalProbability * 100).toStringAsFixed(0)}%'
          : 'N/A',
      outcomeMomentumDetail: healthConfidence != null
          ? 'Prediction confidence ${(healthConfidence * 100).toStringAsFixed(0)}% for this cycle.'
          : 'Outcome momentum appears once intelligence prediction data loads.',
    );
  }

  List<_RiskSignal> _buildLiveRiskSignals(RiskPredictionState riskState) {
    final assessment = riskState.assessment;
    if (assessment == null) return _fallbackRiskSignals;

    final trendLabel = _buildTrendLabel(
      direction: assessment.trends.direction,
      changePercentage: assessment.trends.changePercentage,
    );

    return [
      _RiskSignal(
        title: 'Falls Exposure',
        score: assessment.fallsRisk.score.toDouble(),
        trend: '${assessment.fallsRisk.level} · $trendLabel',
        tone: _riskTone(assessment.fallsRisk.score.toDouble()),
      ),
      _RiskSignal(
        title: 'Medication Conflict',
        score: assessment.medicationRisk.score.toDouble(),
        trend: '${assessment.medicationRisk.level} · $trendLabel',
        tone: _riskTone(assessment.medicationRisk.score.toDouble()),
      ),
      _RiskSignal(
        title: 'Plan Drift',
        score: assessment.healthRisk.score.toDouble(),
        trend: '${assessment.healthRisk.level} · $trendLabel',
        tone: _riskTone(assessment.healthRisk.score.toDouble()),
      ),
      _RiskSignal(
        title: 'Incident Recurrence',
        score: assessment.behaviorRisk.score.toDouble(),
        trend: '${assessment.behaviorRisk.level} · $trendLabel',
        tone: _riskTone(assessment.behaviorRisk.score.toDouble()),
      ),
    ];
  }

  List<_CareAlert> _buildLiveAlerts(
    IntelligenceState intelligenceState,
    MedicationState medicationState,
  ) {
    final liveAlerts = <_CareAlert>[];

    final report = intelligenceState.report;
    if (report != null) {
      for (final alert in report.alerts) {
        liveAlerts.add(
          _CareAlert(
            title: '${alert.type}: ${alert.message}',
            subtitle: alert.action,
            timestamp: _formatTimestamp(report.generatedAt),
            severity: alert.severity,
            tone: _severityTone(alert.severity),
            icon: _alertIcon(type: alert.type, severity: alert.severity),
          ),
        );
      }
    }

    for (final alert in medicationState.alerts) {
      liveAlerts.add(
        _CareAlert(
          title: 'Medication: ${alert.message}',
          subtitle: alert.action,
          timestamp: _formatTimestamp(alert.dueDate ?? alert.timestamp),
          severity: alert.severity,
          tone: _severityTone(alert.severity),
          icon: _alertIcon(type: alert.type, severity: alert.severity),
        ),
      );
    }

    if (liveAlerts.isEmpty) return _fallbackAlerts;
    return liveAlerts.take(6).toList();
  }

  bool _isDueSoon(String value, {int days = 14}) {
    final dueDate = DateTime.tryParse(value);
    if (dueDate == null) return false;
    final now = DateTime.now();
    return dueDate.isAfter(now) &&
        dueDate.isBefore(now.add(Duration(days: days)));
  }

  bool _isHighSeverity(String severity) {
    final normalized = severity.toLowerCase();
    return normalized.contains('critical') ||
        normalized.contains('high') ||
        normalized.contains('serious');
  }

  String _buildTrendLabel({
    required String direction,
    required int changePercentage,
  }) {
    final sign = changePercentage >= 0 ? '+' : '';
    return '$direction $sign$changePercentage%';
  }

  _AccentTone _riskTone(double score) {
    if (score >= 70) return _AccentTone.error;
    if (score >= 40) return _AccentTone.orange;
    return _AccentTone.lime;
  }

  _AccentTone _severityTone(String severity) {
    final normalized = severity.toLowerCase();
    if (normalized.contains('critical') || normalized.contains('high')) {
      return _AccentTone.error;
    }
    if (normalized.contains('watch') || normalized.contains('medium')) {
      return _AccentTone.orange;
    }
    if (normalized.contains('progress') || normalized.contains('stable')) {
      return _AccentTone.lime;
    }
    return _AccentTone.cobalt;
  }

  IconData _alertIcon({required String type, required String severity}) {
    final typeText = type.toLowerCase();
    final severityText = severity.toLowerCase();

    if (typeText.contains('fall')) return Icons.report_gmailerrorred_rounded;
    if (typeText.contains('medication') || typeText.contains('dose')) {
      return Icons.medication_outlined;
    }
    if (typeText.contains('behavior')) return Icons.psychology_alt_rounded;
    if (severityText.contains('critical') || severityText.contains('high')) {
      return Icons.priority_high_rounded;
    }
    return Icons.insights_rounded;
  }

  String _formatTimestamp(String? value) {
    if (value == null || value.isEmpty) return 'recent';
    final timestamp = DateTime.tryParse(value);
    if (timestamp == null) return 'recent';

    final diff = DateTime.now().difference(timestamp);
    if (diff.inMinutes < 1) return 'now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}

enum _AccentTone { lime, cobalt, orange, error }

class _CareModule {
  final String code;
  final String title;
  final String shortTitle;
  final String description;
  final IconData icon;
  final _AccentTone tone;
  final String route;

  const _CareModule({
    required this.code,
    required this.title,
    required this.shortTitle,
    required this.description,
    required this.icon,
    required this.tone,
    required this.route,
  });
}

class _JourneyStep {
  final String code;
  final String title;
  final String detail;
  final IconData icon;
  final _AccentTone tone;

  const _JourneyStep({
    required this.code,
    required this.title,
    required this.detail,
    required this.icon,
    required this.tone,
  });
}

class _RiskSignal {
  final String title;
  final double score;
  final String trend;
  final _AccentTone tone;

  const _RiskSignal({
    required this.title,
    required this.score,
    required this.trend,
    required this.tone,
  });
}

class _CareAlert {
  final String title;
  final String subtitle;
  final String timestamp;
  final String severity;
  final _AccentTone tone;
  final IconData icon;

  const _CareAlert({
    required this.title,
    required this.subtitle,
    required this.timestamp,
    required this.severity,
    required this.tone,
    required this.icon,
  });
}

class _CareSummary {
  final String? activeClientLabel;
  final String monitoredClients;
  final String coverageDetail;
  final String plansDue;
  final String stableCases;
  final String escalations;
  final String immediateReviewValue;
  final String immediateReviewDetail;
  final String medicationWatchValue;
  final String medicationWatchDetail;
  final String outcomeMomentumValue;
  final String outcomeMomentumDetail;

  const _CareSummary({
    this.activeClientLabel,
    required this.monitoredClients,
    required this.coverageDetail,
    required this.plansDue,
    required this.stableCases,
    required this.escalations,
    required this.immediateReviewValue,
    required this.immediateReviewDetail,
    required this.medicationWatchValue,
    required this.medicationWatchDetail,
    required this.outcomeMomentumValue,
    required this.outcomeMomentumDetail,
  });
}
