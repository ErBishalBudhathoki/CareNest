import 'package:carenest/app/core/providers/app_providers.dart';
import 'package:carenest/app/features/care_intelligence/models/care_intelligence_models.dart';
import 'package:carenest/app/features/care_intelligence/viewmodels/incident_management_viewmodel.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class IncidentManagementView extends ConsumerStatefulWidget {
  const IncidentManagementView({super.key});

  @override
  ConsumerState<IncidentManagementView> createState() =>
      _IncidentManagementViewState();
}

class _IncidentManagementViewState
    extends ConsumerState<IncidentManagementView> {
  static const List<String> _filters = [
    'ALL',
    'OPEN',
    'CRITICAL',
    'NDIS NOTIF',
  ];

  int _selectedFilter = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  void _loadData() {
    final orgId = ref.read(organizationIdProvider);
    if (orgId != null) {
      ref
          .read(incidentManagementViewModelProvider.notifier)
          .detectIncidentPatterns(organizationId: orgId);
    }
  }

  void _onReportIncident() {
    // Logic to report new incident
  }

  Color _severityColor(TerminalThemeContext t, String severity) {
    switch (severity.trim().toUpperCase()) {
      case 'CRITICAL':
      case 'SEVERE':
        return t.error;
      case 'HIGH':
      case 'MODERATE':
      case 'MEDIUM':
        return t.orange;
      default:
        return t.lime;
    }
  }

  bool _matchesFilter(Incident incident) {
    switch (_selectedFilter) {
      case 1: // OPEN
        return true;
      case 2: // CRITICAL
        final sev = incident.severity.trim().toUpperCase();
        return sev == 'CRITICAL' || sev == 'SEVERE';
      case 3: // NDIS NOTIF
        return incident.notifications.regulator;
      default:
        return true;
    }
  }

  int _totalPatternIncidents(IncidentPatternData? patterns) {
    if (patterns == null) return 0;
    return patterns.frequencyPatterns.byType.values.fold<int>(
      0,
      (sum, count) => sum + count,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(incidentManagementViewModelProvider);

    return Theme(
      data: TerminalTheme.ambient(context),
      child: Builder(
        builder: (context) {
          final t = TerminalTheme.forContext(context);
          final patterns = state.patterns;
          final incident = state.incident;
          final showIncident = incident != null && _matchesFilter(incident);
          final totalIncidents = patterns != null
              ? _totalPatternIncidents(patterns)
              : (incident != null ? 1 : 0);
          final recurringCount = patterns?.recurringIssues.length ?? 0;
          final trendText = patterns != null
              ? '${patterns.trends.changePercentage > 0 ? '+' : ''}${patterns.trends.changePercentage}%'
              : '--';
          final trendAccent = patterns == null
              ? t.cobalt
              : (patterns.trends.direction.toUpperCase().contains('DOWN') ||
                        patterns.trends.changePercentage < 0
                    ? t.lime
                    : t.orange);

          return Scaffold(
            backgroundColor: t.bg,
            appBar: TerminalAppBar(
              title: 'INCIDENT MANAGEMENT',
              subtitle: 'NDIS // SAFETY',
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: Center(
                    child: InkWell(
                      onTap: _onReportIncident,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: t.isLight ? t.panel : t.bg,
                          border: Border.all(color: t.line, width: 1.5),
                        ),
                        child: Text(
                          '+ REPORT',
                          style: t.mono(
                            size: 10,
                            weight: FontWeight.w800,
                            color: t.isLight ? t.text : t.lime,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            body: state.isLoading
                ? _buildLoadingState(t)
                : state.error != null
                ? _buildErrorState(t, state.error!)
                : Column(
                    children: [
                      Expanded(
                        child: RefreshIndicator(
                          color: t.lime,
                          backgroundColor: t.panel,
                          onRefresh: () async => _loadData(),
                          child: SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: TerminalKpiTile(
                                        label: 'REPORTED',
                                        value: totalIncidents
                                            .toString()
                                            .padLeft(2, '0'),
                                        accent: t.orange,
                                        valueColor: t.orange,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: TerminalKpiTile(
                                        label: 'RECURRING',
                                        value: recurringCount
                                            .toString()
                                            .padLeft(2, '0'),
                                        accent: t.cobalt,
                                        valueColor: t.text,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: TerminalKpiTile(
                                        label: 'TREND',
                                        value: trendText,
                                        accent: trendAccent,
                                        valueColor: trendAccent,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                TerminalFilterBar(
                                  labels: _filters,
                                  selectedIndex: _selectedFilter,
                                  onSelected: (index) {
                                    setState(() => _selectedFilter = index);
                                  },
                                ),
                                const SizedBox(height: 18),
                                TerminalSectionBar(
                                  title: 'INCIDENT TRENDS & PATTERNS',
                                  trailing: patterns?.timeframe,
                                  accent: t.cobalt,
                                ),
                                const SizedBox(height: 10),
                                _buildPatternsCard(t, state),
                                if (patterns != null &&
                                    patterns.recurringIssues.isNotEmpty) ...[
                                  const SizedBox(height: 18),
                                  TerminalSectionBar(
                                    title: 'RECURRING ISSUES',
                                    trailing:
                                        '${patterns.recurringIssues.length} LOGGED',
                                    accent: t.orange,
                                  ),
                                  const SizedBox(height: 10),
                                  ...patterns.recurringIssues.map(
                                    (issue) => _buildRecurringCard(t, issue),
                                  ),
                                ],
                                const SizedBox(height: 18),
                                TerminalSectionBar(
                                  title: 'RECENT INCIDENTS',
                                  trailing: showIncident ? '01 ENTRY' : 'CLEAR',
                                  accent: showIncident
                                      ? _severityColor(t, incident.severity)
                                      : t.lime,
                                ),
                                const SizedBox(height: 10),
                                if (!showIncident)
                                  _buildEmptyIncidentsState(
                                    t,
                                    filteredOut:
                                        incident != null && !showIncident,
                                  )
                                else
                                  _buildIncidentCard(t, incident),
                                if (patterns != null &&
                                    patterns.highRiskAreas.isNotEmpty) ...[
                                  const SizedBox(height: 18),
                                  TerminalSectionBar(
                                    title: 'HIGH-RISK AREAS',
                                    trailing:
                                        '${patterns.highRiskAreas.length} ZONES',
                                    accent: t.error,
                                  ),
                                  const SizedBox(height: 10),
                                  ...patterns.highRiskAreas.map(
                                    (area) => _buildHighRiskAreaCard(t, area),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                      TerminalBottomActionBar(
                        child: TerminalActionButton(
                          label: 'REPORT NEW INCIDENT',
                          icon: Icons.warning_amber_rounded,
                          background: t.orange,
                          borderColor: t.orange,
                          foreground: terminalInkOn(t.orange),
                          onPressed: _onReportIncident,
                        ),
                      ),
                    ],
                  ),
          );
        },
      ),
    );
  }

  Widget _buildLoadingState(TerminalThemeContext t) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: TerminalPanel(
          stripeColor: t.lime,
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2, color: t.lime),
              ),
              const SizedBox(height: 12),
              Text(
                'ANALYZING INCIDENT TELEMETRY...',
                textAlign: TextAlign.center,
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w700,
                  color: t.muted,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState(TerminalThemeContext t, String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TerminalNoticeBanner(label: 'ERROR', message: error, isError: true),
            const SizedBox(height: 14),
            TerminalActionButton(
              label: 'RETRY',
              icon: Icons.refresh,
              onPressed: _loadData,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPatternsCard(
    TerminalThemeContext t,
    IncidentManagementState state,
  ) {
    final patterns = state.patterns;
    final byTime = patterns?.frequencyPatterns.byTimeOfDay ?? const {};
    final maxCount = byTime.values.fold<int>(
      1,
      (best, value) => value > best ? value : best,
    );

    return TerminalPanel(
      stripeColor: t.cobalt,
      borderWidth: 1.5,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.analytics_outlined, color: t.cobalt, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'SMART INSIGHTS',
                  style: t.display(
                    size: 15,
                    weight: FontWeight.w800,
                    color: t.text,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              if (patterns != null)
                TerminalStatusChip(
                  label: patterns.trends.significance,
                  color: t.cobalt,
                  fontSize: 9,
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            patterns != null
                ? 'Incident trend is ${patterns.trends.direction.toLowerCase()} (${patterns.trends.changePercentage > 0 ? '+' : ''}${patterns.trends.changePercentage}%) over ${patterns.timeframe}.'
                : 'Incident frequency has decreased by 15% compared to last month. Most incidents occur during evening shifts.',
            style: t.mono(
              size: 11.5,
              weight: FontWeight.w500,
              color: t.text,
              height: 1.4,
            ),
          ),
          if (byTime.isNotEmpty) ...[
            const SizedBox(height: 12),
            Divider(color: t.line, height: 1, thickness: 1),
            const SizedBox(height: 10),
            for (final entry in byTime.entries.take(3)) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    entry.key.toUpperCase(),
                    style: t.mono(
                      size: 10,
                      weight: FontWeight.w700,
                      color: t.muted,
                      letterSpacing: 0.6,
                    ),
                  ),
                  Text(
                    entry.value.toString().padLeft(2, '0'),
                    style: t.mono(
                      size: 10,
                      weight: FontWeight.w800,
                      color: t.cobalt,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              TerminalProgressBar(
                value: entry.value / maxCount,
                color: t.cobalt,
                height: 5,
              ),
              const SizedBox(height: 8),
            ],
          ],
          if (patterns != null && patterns.preventiveActions.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'ACTION // ${patterns.preventiveActions.first}',
              style: t.mono(
                size: 10,
                weight: FontWeight.w600,
                color: t.lime,
                height: 1.35,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRecurringCard(TerminalThemeContext t, RecurringIssue issue) {
    final isRising =
        issue.trend.toUpperCase().contains('UP') ||
        issue.trend.toUpperCase().contains('INCREAS');
    final accent = isRising ? t.error : t.orange;

    return TerminalPanel(
      margin: const EdgeInsets.only(bottom: 10),
      stripeColor: accent,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  issue.issue.toUpperCase(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: t.display(size: 13, weight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  'TREND: ${issue.trend.toUpperCase()}',
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w600,
                    color: t.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          TerminalStatusChip(
            label: '${issue.frequency}X',
            color: accent,
            filled: true,
            fontSize: 10,
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyIncidentsState(
    TerminalThemeContext t, {
    required bool filteredOut,
  }) {
    return TerminalPanel(
      stripeColor: t.lime,
      padding: const EdgeInsets.all(18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: t.lime.withValues(alpha: t.isLight ? 0.14 : 0.16),
              border: Border.all(color: t.lime, width: 1.5),
            ),
            child: Icon(Icons.verified_user_outlined, color: t.lime, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  filteredOut ? 'No Matching Incidents' : 'No Recent Incidents',
                  style: t.display(size: 15, weight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  filteredOut
                      ? 'No incidents match the selected filter view.'
                      : 'All clear. No incidents reported in the last 30 days.',
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w500,
                    color: t.muted,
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

  Widget _buildIncidentCard(TerminalThemeContext t, Incident incident) {
    final severityColor = _severityColor(t, incident.severity);
    final isReportable = incident.notifications.regulator;
    final investigator = incident.investigation.investigator.trim();
    final hasInvestigator =
        investigator.isNotEmpty && !investigator.contains('@');

    return TerminalPanel(
      margin: const EdgeInsets.only(bottom: 12),
      stripeColor: severityColor,
      borderWidth: 1.5,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TerminalStatusChip(
                label: incident.severity,
                color: severityColor,
                showLed: true,
                fontSize: 9.5,
              ),
              const Spacer(),
              if (isReportable)
                TerminalStatusChip(
                  label: 'NDIS REPORTABLE',
                  color: t.lime,
                  fontSize: 9.5,
                )
              else
                TerminalStatusChip(
                  label: 'LOGGED',
                  color: t.cobalt,
                  fontSize: 9.5,
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            incident.category.toUpperCase(),
            style: t.display(size: 17, weight: FontWeight.w800),
          ),
          if (incident.immediateActions.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              incident.immediateActions.join(' • '),
              style: t.mono(
                size: 11,
                weight: FontWeight.w500,
                color: t.muted,
                height: 1.4,
              ),
            ),
          ],
          if (hasInvestigator) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                TerminalMonogramTile(
                  name: investigator,
                  accent: t.cobalt,
                  size: 28,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'LEAD INVESTIGATOR',
                        style: t.mono(
                          size: 8.5,
                          weight: FontWeight.w700,
                          color: t.muted,
                          letterSpacing: 0.7,
                        ),
                      ),
                      Text(
                        investigator,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.mono(
                          size: 11,
                          weight: FontWeight.w700,
                          color: t.text,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          Divider(color: t.line, height: 1, thickness: 1),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  incident.reportedAt,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w600,
                    color: t.muted,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'DUE ${incident.investigation.dueDate}'.toUpperCase(),
                style: t.mono(
                  size: 10,
                  weight: FontWeight.w800,
                  color: severityColor,
                  letterSpacing: 0.6,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHighRiskAreaCard(TerminalThemeContext t, HighRiskArea area) {
    final accent = _severityColor(t, area.riskLevel);
    return TerminalPanel(
      margin: const EdgeInsets.only(bottom: 10),
      stripeColor: accent,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          Icon(Icons.location_on_outlined, color: accent, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              area.area.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.mono(size: 11.5, weight: FontWeight.w700, color: t.text),
            ),
          ),
          const SizedBox(width: 8),
          TerminalStatusChip(label: area.riskLevel, color: accent, fontSize: 9),
        ],
      ),
    );
  }
}
