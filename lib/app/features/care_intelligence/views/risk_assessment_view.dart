import 'package:carenest/app/core/providers/app_providers.dart';
import 'package:carenest/app/features/care_intelligence/models/care_intelligence_models.dart';
import 'package:carenest/app/features/care_intelligence/viewmodels/risk_prediction_viewmodel.dart';
import 'package:carenest/app/features/care_intelligence/views/care_plan_builder_view.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class RiskAssessmentView extends ConsumerStatefulWidget {
  const RiskAssessmentView({super.key});

  @override
  ConsumerState<RiskAssessmentView> createState() => _RiskAssessmentViewState();
}

class _RiskAssessmentViewState extends ConsumerState<RiskAssessmentView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  void _loadData() {
    final orgId = ref.read(organizationIdProvider);
    // Note: For now, we're using a placeholder clientId if not available
    // In a real app, this would come from a client selector or route arguments
    const clientId = 'placeholder_client_id';

    if (orgId != null) {
      ref
          .read(riskPredictionViewModelProvider.notifier)
          .predictAllRisks(clientId: clientId, organizationId: orgId);
      ref
          .read(riskPredictionViewModelProvider.notifier)
          .predictFallsRisk(clientId: clientId, organizationId: orgId);
    }
  }

  Color _levelColor(TerminalThemeContext t, String level) {
    switch (level.trim().toUpperCase()) {
      case 'HIGH':
      case 'CRITICAL':
        return t.error;
      case 'MEDIUM':
      case 'MODERATE':
        return t.orange;
      default:
        return t.lime;
    }
  }

  List<_RiskEntry> _buildEntries(
    TerminalThemeContext t,
    RiskPredictionState state,
  ) {
    final assessment = state.assessment;
    if (assessment != null) {
      return [
        _RiskEntry(
          category: 'FALLS',
          title: 'FALLS RISK',
          subtitle: 'Score ${assessment.fallsRisk.score}/100',
          level: assessment.fallsRisk.level,
          score: assessment.fallsRisk.score,
          icon: Icons.warning_amber_outlined,
        ),
        _RiskEntry(
          category: 'BEHAVIOR',
          title: 'BEHAVIOR ESCALATION',
          subtitle: 'Score ${assessment.behaviorRisk.score}/100',
          level: assessment.behaviorRisk.level,
          score: assessment.behaviorRisk.score,
          icon: Icons.psychology_alt,
        ),
        _RiskEntry(
          category: 'MEDICATION',
          title: 'MEDICATION ADHERENCE',
          subtitle: 'Score ${assessment.medicationRisk.score}/100',
          level: assessment.medicationRisk.level,
          score: assessment.medicationRisk.score,
          icon: Icons.medication,
        ),
        _RiskEntry(
          category: 'HEALTH',
          title: 'HEALTH STABILITY',
          subtitle: 'Score ${assessment.healthRisk.score}/100',
          level: assessment.healthRisk.level,
          score: assessment.healthRisk.score,
          icon: Icons.monitor_heart_outlined,
        ),
        _RiskEntry(
          category: 'SOCIAL',
          title: 'SOCIAL ISOLATION',
          subtitle: 'Score ${assessment.socialRisk.score}/100',
          level: assessment.socialRisk.level,
          score: assessment.socialRisk.score,
          icon: Icons.groups_outlined,
        ),
        _RiskEntry(
          category: 'FINANCIAL',
          title: 'FINANCIAL RISK',
          subtitle: 'Score ${assessment.financialRisk.score}/100',
          level: assessment.financialRisk.level,
          score: assessment.financialRisk.score,
          icon: Icons.account_balance_wallet_outlined,
        ),
      ];
    }

    return [
      _RiskEntry(
        category: 'BEHAVIOR',
        title: 'BEHAVIOR ESCALATION',
        subtitle: 'No imminent escalation predicted',
        level: 'LOW',
        score: 25,
        icon: Icons.psychology_alt,
      ),
      _RiskEntry(
        category: 'MEDICATION',
        title: 'MEDICATION ADHERENCE',
        subtitle: '95% adherence rate - Low risk',
        level: 'LOW',
        score: 18,
        icon: Icons.medication,
      ),
    ];
  }

  /// Counts items per 3x3 cell: row 0 = HI likelihood, row 2 = LOW likelihood;
  /// col 0 = LOW impact, col 2 = HI impact.
  List<List<int>> _matrixCounts(
    RiskPredictionState state,
    List<_RiskEntry> entries,
  ) {
    final counts = List.generate(3, (_) => List.filled(3, 0));
    final all = [...entries];
    if (state.fallsRisk != null && state.assessment == null) {
      all.add(
        _RiskEntry(
          category: 'FALLS',
          title: 'FALLS RISK',
          subtitle: '',
          level: state.fallsRisk!.riskLevel,
          score: state.fallsRisk!.riskScore,
          icon: Icons.warning_amber_outlined,
        ),
      );
    }

    for (final entry in all) {
      final level = entry.level.trim().toUpperCase();
      final col = level == 'HIGH' || level == 'CRITICAL'
          ? 2
          : (level == 'MEDIUM' || level == 'MODERATE' ? 1 : 0);
      final row = entry.score >= 67 ? 0 : (entry.score >= 34 ? 1 : 2);
      counts[row][col]++;
    }
    return counts;
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(riskPredictionViewModelProvider);

    return Theme(
      data: TerminalTheme.ambient(context),
      child: Builder(
        builder: (context) {
          final t = TerminalTheme.forContext(context);
          final score = state.assessment?.overallRisk ?? 35;
          final level = state.assessment?.fallsRisk.level ?? 'Low';
          final riskColor = _levelColor(t, level);
          final entries = _buildEntries(t, state);
          final highCount = entries
              .where((e) => e.level.toUpperCase() == 'HIGH')
              .length;
          final medCount = entries
              .where((e) => e.level.toUpperCase() == 'MEDIUM')
              .length;
          final lowCount = entries.length - highCount - medCount;
          final matrix = _matrixCounts(state, entries);

          return Scaffold(
            backgroundColor: t.bg,
            appBar: TerminalAppBar(
              title: 'RISK ASSESSMENT',
              subtitle: 'NDIS // RISK',
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: t.onPrimary.withValues(alpha: 0.7),
                          width: 1.5,
                        ),
                      ),
                      child: Text(
                        'NDIS // RISK',
                        style: t.mono(
                          size: 9.5,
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
            body: state.isLoading
                ? _buildLoadingState(t)
                : state.error != null
                ? _buildErrorState(t, state.error!)
                : RefreshIndicator(
                    color: t.lime,
                    backgroundColor: t.panel,
                    onRefresh: () async => _loadData(),
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: TerminalKpiTile(
                                  label: 'HIGH',
                                  value: highCount.toString().padLeft(2, '0'),
                                  accent: t.error,
                                  valueColor: highCount > 0 ? t.error : t.text,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TerminalKpiTile(
                                  label: 'MEDIUM',
                                  value: medCount.toString().padLeft(2, '0'),
                                  accent: t.orange,
                                  valueColor: medCount > 0 ? t.orange : t.text,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TerminalKpiTile(
                                  label: 'LOW',
                                  value: lowCount.toString().padLeft(2, '0'),
                                  accent: t.lime,
                                  valueColor: t.lime,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          TerminalSectionBar(
                            title: 'OVERALL RISK STATUS',
                            trailing: state.assessment?.nextAssessment,
                            accent: riskColor,
                          ),
                          const SizedBox(height: 10),
                          _buildOverallRiskCard(t, score, level, riskColor),
                          const SizedBox(height: 20),
                          TerminalSectionBar(
                            title: 'RISK MATRIX // 3X3',
                            trailing: 'LIKELIHOOD VS IMPACT',
                            accent: t.orange,
                          ),
                          const SizedBox(height: 10),
                          _buildRiskMatrix(t, matrix),
                          const SizedBox(height: 20),
                          TerminalSectionBar(
                            title: 'SPECIFIC RISK FACTORS',
                            trailing:
                                '${(entries.length + (state.fallsRisk != null ? 1 : 0)).toString().padLeft(2, '0')} ENTRIES',
                            accent: t.cobalt,
                          ),
                          const SizedBox(height: 10),
                          if (state.fallsRisk != null)
                            _buildFallsRiskCard(t, state.fallsRisk!),
                          ...entries.map(
                            (entry) => _buildRiskRegisterCard(t, entry),
                          ),
                          if (state.assessment != null &&
                              state.assessment!.recommendations.isNotEmpty) ...[
                            const SizedBox(height: 20),
                            TerminalSectionBar(
                              title: 'MITIGATION ACTIONS',
                              trailing:
                                  '${state.assessment!.recommendations.length} ITEMS',
                              accent: t.lime,
                            ),
                            const SizedBox(height: 10),
                            ...state.assessment!.recommendations.map(
                              (rec) => _buildRecommendationCard(t, rec),
                            ),
                          ],
                        ],
                      ),
                    ),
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
                'EVALUATING RISK MATRIX...',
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

  Widget _buildOverallRiskCard(
    TerminalThemeContext t,
    int score,
    String level,
    Color riskColor,
  ) {
    return TerminalPanel(
      stripeColor: riskColor,
      borderWidth: 1.5,
      child: Row(
        children: [
          Container(
            width: 74,
            height: 74,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: riskColor.withValues(alpha: t.isLight ? 0.12 : 0.14),
              border: Border.all(color: riskColor, width: 2.5),
            ),
            child: Text(
              '$score',
              style: t
                  .mono(size: 26, weight: FontWeight.w800, color: riskColor)
                  .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TerminalStatusChip(
                  label: '${level.toUpperCase()} RISK LEVEL',
                  color: riskColor,
                  showLed: true,
                  fontSize: 9.5,
                ),
                const SizedBox(height: 8),
                Text(
                  'Based on recent incident patterns and health indicators.',
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w500,
                    color: t.muted,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 8),
                TerminalProgressBar(
                  value: (score / 100).clamp(0.0, 1.0),
                  color: riskColor,
                  height: 6,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRiskMatrix(TerminalThemeContext t, List<List<int>> counts) {
    const rowLabels = ['HI', 'MED', 'LOW'];
    const colLabels = ['LOW', 'MED', 'HI'];

    Color cellColor(int row, int col) {
      final severity = (2 - row) + col; // 0..4
      if (severity >= 3) return t.error;
      if (severity == 2) return t.orange;
      return t.lime;
    }

    return TerminalPanel(
      padding: const EdgeInsets.all(12),
      borderWidth: 1.5,
      child: Column(
        children: [
          for (var r = 0; r < 3; r++)
            Padding(
              padding: EdgeInsets.only(bottom: r < 2 ? 6 : 0),
              child: Row(
                children: [
                  SizedBox(
                    width: 34,
                    child: Text(
                      rowLabels[r],
                      style: t.mono(
                        size: 9.5,
                        weight: FontWeight.w700,
                        color: t.muted,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ),
                  for (var c = 0; c < 3; c++) ...[
                    if (c > 0) const SizedBox(width: 6),
                    Expanded(
                      child: Container(
                        height: 46,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: cellColor(
                            r,
                            c,
                          ).withValues(alpha: t.isLight ? 0.14 : 0.16),
                          border: Border.all(
                            color: cellColor(r, c),
                            width: 1.5,
                          ),
                        ),
                        child: Text(
                          counts[r][c].toString().padLeft(2, '0'),
                          style: t
                              .mono(
                                size: 17,
                                weight: FontWeight.w800,
                                color: cellColor(r, c),
                              )
                              .copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 8),
          Row(
            children: [
              const SizedBox(width: 34),
              for (var c = 0; c < 3; c++) ...[
                if (c > 0) const SizedBox(width: 6),
                Expanded(
                  child: Center(
                    child: Text(
                      colLabels[c],
                      style: t.mono(
                        size: 9.5,
                        weight: FontWeight.w700,
                        color: t.muted,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFallsRiskCard(
    TerminalThemeContext t,
    FallsRiskAssessment fallsRisk,
  ) {
    final accent = _levelColor(t, fallsRisk.riskLevel);
    return TerminalPanel(
      margin: const EdgeInsets.only(bottom: 12),
      stripeColor: accent,
      borderWidth: 1.5,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TerminalStatusChip(
                label: 'FALLS',
                color: accent,
                filled: true,
                fontSize: 9,
              ),
              const Spacer(),
              TerminalStatusChip(
                label: '${fallsRisk.riskLevel} // ${fallsRisk.riskScore}',
                color: accent,
                showLed: true,
                fontSize: 9,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'FALLS RISK',
            style: t.display(size: 16, weight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            'High risk detected due to recent medication changes and mobility patterns.',
            style: t.mono(
              size: 11.5,
              weight: FontWeight.w500,
              color: t.text,
              height: 1.35,
            ),
          ),
          if (fallsRisk.preventionStrategies.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'MITIGATION // ${fallsRisk.preventionStrategies.first}',
              style: t.mono(
                size: 10,
                weight: FontWeight.w600,
                color: t.muted,
                height: 1.35,
              ),
            ),
          ],
          const SizedBox(height: 12),
          TerminalActionButton(
            label: 'VIEW MITIGATION PLAN',
            icon: Icons.arrow_forward,
            background: t.orange,
            borderColor: t.orange,
            foreground: terminalInkOn(t.orange),
            height: 40,
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const CarePlanBuilderView(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildRiskRegisterCard(TerminalThemeContext t, _RiskEntry entry) {
    final accent = entry.category == 'MEDICATION' && entry.level == 'LOW'
        ? t.cobalt
        : _levelColor(t, entry.level);

    return TerminalPanel(
      margin: const EdgeInsets.only(bottom: 10),
      stripeColor: accent,
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: t.isLight ? 0.12 : 0.14),
              border: Border.all(color: accent, width: 1.5),
            ),
            child: Icon(entry.icon, color: accent, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    TerminalStatusChip(
                      label: entry.category,
                      color: accent,
                      fontSize: 8.5,
                    ),
                    const Spacer(),
                    TerminalStatusChip(
                      label: entry.level,
                      color: accent,
                      showLed: true,
                      fontSize: 8.5,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  entry.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.display(size: 14, weight: FontWeight.w800),
                ),
                const SizedBox(height: 3),
                Text(
                  entry.subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 10.5,
                    weight: FontWeight.w500,
                    color: t.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Icon(Icons.chevron_right, color: t.muted, size: 20),
        ],
      ),
    );
  }

  Widget _buildRecommendationCard(
    TerminalThemeContext t,
    RiskRecommendation rec,
  ) {
    final accent = _levelColor(t, rec.priority);
    return TerminalPanel(
      margin: const EdgeInsets.only(bottom: 10),
      stripeColor: accent,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TerminalStatusChip(
                label: rec.priority,
                color: accent,
                filled: true,
                fontSize: 9,
              ),
              const Spacer(),
              Text(
                rec.timeline.toUpperCase(),
                style: t.mono(
                  size: 9.5,
                  weight: FontWeight.w700,
                  color: t.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            rec.recommendation,
            style: t.mono(
              size: 11,
              weight: FontWeight.w500,
              color: t.text,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _RiskEntry {
  const _RiskEntry({
    required this.category,
    required this.title,
    required this.subtitle,
    required this.level,
    required this.score,
    required this.icon,
  });

  final String category;
  final String title;
  final String subtitle;
  final String level;
  final int score;
  final IconData icon;
}
