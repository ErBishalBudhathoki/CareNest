import 'package:carenest/app/core/providers/organization_provider.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/workforce_optimization/models/workforce_models.dart';
import 'package:carenest/app/features/workforce_optimization/utils/workforce_export_helper.dart';
import 'package:carenest/app/features/workforce_optimization/viewmodels/quality_assurance_viewmodel.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class QualityAssuranceView extends ConsumerStatefulWidget {
  const QualityAssuranceView({super.key});

  @override
  ConsumerState<QualityAssuranceView> createState() =>
      _QualityAssuranceViewState();
}

class _QualityAssuranceViewState extends ConsumerState<QualityAssuranceView> {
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
          .read(qualityAssuranceViewModelProvider.notifier)
          .scoreServiceQuality(organizationId: orgId, appointmentId: 'all');
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(qualityAssuranceViewModelProvider);
    final orgName = ref.watch(organizationProvider).currentOrganization?.name;

    return Theme(
      data: TerminalTheme.ambient(context),
      child: Scaffold(
        backgroundColor: t.bg,
        appBar: TerminalAppBar(
          title: 'Quality Assurance',
          subtitle: 'NDIS Practice Standards',
          centerTitle: false,
          actions: [
            _buildHeaderTag(t, 'NDIS // QA'),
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
                          _buildStatusStrip(t, orgName, state),
                          const SizedBox(height: 14),
                          _buildKpiRow(t, state),
                          if (state.qualityScore != null) ...[
                            const SizedBox(height: 18),
                            TerminalSectionBar(
                              title: 'Audit Domains',
                              trailing: 'GRADE ${state.qualityScore!.grade}',
                            ),
                            const SizedBox(height: 10),
                            _buildQualityDomains(t, state.qualityScore!),
                          ],
                          const SizedBox(height: 18),
                          TerminalSectionBar(
                            title: 'Compliance Checks',
                            trailing:
                                '${state.complianceChecks.length.toString().padLeft(2, '0')} MODULES',
                          ),
                          const SizedBox(height: 10),
                          _buildComplianceStatus(t, state),
                          const SizedBox(height: 18),
                          TerminalSectionBar(
                            title: 'Risk Assessment',
                            trailing:
                                '${state.riskAssessments.length.toString().padLeft(2, '0')} SCORED',
                          ),
                          const SizedBox(height: 10),
                          _buildRiskAssessment(t, state),
                        ],
                      ),
                    ),
                  ),
                  TerminalBottomActionBar(
                    child: Row(
                      children: [
                        Expanded(
                          child: TerminalActionButton(
                            label: l10n.runAudit,
                            icon: Icons.fact_check_outlined,
                            uppercase: false,
                            onPressed: _runAudit,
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
              'RUNNING QUALITY TELEMETRY...',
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

  Widget _buildStatusStrip(
    TerminalThemeContext t,
    String? orgName,
    QualityAssuranceState state,
  ) {
    final label = (orgName != null && orgName.trim().isNotEmpty)
        ? orgName.trim().toUpperCase()
        : 'CARENEST SUPPORT SERVICES';

    return TerminalPanel(
      borderColor: t.lime,
      borderWidth: 1.5,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.mono(
                size: 10,
                weight: FontWeight.w800,
                color: t.lime,
                letterSpacing: 0.7,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(width: 6, height: 6, color: t.lime),
          const SizedBox(width: 6),
          Text(
            'LIVE // NDIS',
            style: t.mono(
              size: 10,
              weight: FontWeight.w800,
              color: t.lime,
              letterSpacing: 0.7,
            ),
          ),
        ],
      ),
    );
  }

  double _toRatio(double value) =>
      value > 1.0 ? (value / 100.0).clamp(0.0, 1.0) : value.clamp(0.0, 1.0);

  Widget _buildKpiRow(TerminalThemeContext t, QualityAssuranceState state) {
    final score = state.qualityScore?.overallScore;
    final scoreText = score != null
        ? '${(_toRatio(score) * 100).toStringAsFixed(0)}%'
        : '—';
    final scoreAccent = score == null
        ? t.line
        : (_toRatio(score) >= 0.8
              ? t.lime
              : _toRatio(score) >= 0.6
              ? t.orange
              : t.error);

    final issuesCount =
        (state.qualityScore?.issues.length ?? 0) +
        state.complianceChecks.where((c) => !c.compliant).length;
    final totalChecks = state.complianceChecks.length;
    final passedChecks = state.complianceChecks
        .where((c) => c.compliant)
        .length;

    return Row(
      children: [
        Expanded(
          child: TerminalKpiTile(
            label: 'Audit Score',
            value: scoreText,
            accent: scoreAccent,
            valueColor: score == null ? t.text : scoreAccent,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TerminalKpiTile(
            label: 'Open Actions',
            value: issuesCount.toString().padLeft(2, '0'),
            accent: issuesCount > 0 ? t.orange : t.lime,
            valueColor: issuesCount > 0 ? t.orange : t.lime,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TerminalKpiTile(
            label: 'Passed',
            value: totalChecks > 0 ? '$passedChecks/$totalChecks' : '—',
            accent: t.lime,
          ),
        ),
      ],
    );
  }

  Widget _buildQualityDomains(TerminalThemeContext t, QualityScore score) {
    final domains = [
      _QualityDomain('Punctuality', _toRatio(score.factors.punctuality)),
      _QualityDomain('Completion', _toRatio(score.factors.completion)),
      _QualityDomain(
        'Client Satisfaction',
        _toRatio(score.factors.clientSatisfaction),
      ),
      _QualityDomain('Documentation', _toRatio(score.factors.documentation)),
      _QualityDomain('Compliance', _toRatio(score.factors.compliance)),
    ];

    return Column(
      children: [
        for (var i = 0; i < domains.length; i++) ...[
          _buildDomainCard(t, domains[i]),
          if (i != domains.length - 1) const SizedBox(height: 10),
        ],
        if (score.issues.isNotEmpty) ...[
          const SizedBox(height: 12),
          TerminalNoticeBanner(
            isError: false,
            label: '${score.issues.length} FLAGS',
            message: score.issues.map((e) => e.message).join(' • '),
          ),
        ],
      ],
    );
  }

  Widget _buildDomainCard(TerminalThemeContext t, _QualityDomain domain) {
    final passed = domain.ratio >= 0.8;
    final accent = passed ? t.lime : t.orange;
    final pct = (domain.ratio * 100).toStringAsFixed(0);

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
                  domain.title.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.display(
                    size: 13.5,
                    color: t.text,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TerminalStatusChip(
                label: passed ? 'PASS' : 'ACTION REQ',
                color: accent,
              ),
            ],
          ),
          const SizedBox(height: 8),
          TerminalProgressBar(value: domain.ratio, color: accent),
          const SizedBox(height: 6),
          Text(
            '$pct% SCORE • ${passed ? 'MEETS NDIS STANDARD' : 'REVIEW REQUIRED'}',
            style: t.mono(
              size: 9.5,
              weight: FontWeight.w600,
              color: t.muted,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildComplianceStatus(
    TerminalThemeContext t,
    QualityAssuranceState state,
  ) {
    if (state.complianceChecks.isEmpty) {
      return _buildEmptyState(t, 'No compliance data available');
    }

    final checks = state.complianceChecks.take(6).toList();
    return Column(
      children: [
        for (var i = 0; i < checks.length; i++) ...[
          _buildComplianceItem(t, checks[i], i + 1),
          if (i != checks.length - 1) const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildComplianceItem(
    TerminalThemeContext t,
    ComplianceCheck result,
    int index,
  ) {
    final isCompliant = result.compliant;
    final accent = isCompliant ? t.lime : t.orange;
    final passedCount = result.checks.values.where((v) => v.passed).length;
    final totalCount = result.checks.length;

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
                  'AUDIT CHECK #${index.toString().padLeft(2, '0')}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.display(size: 13.5, color: t.text),
                ),
              ),
              TerminalStatusChip(
                label: isCompliant ? 'PASS' : 'ACTION REQ',
                color: accent,
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (totalCount > 0) ...[
            TerminalProgressBar(
              value: (passedCount / totalCount).clamp(0.0, 1.0),
              color: accent,
            ),
            const SizedBox(height: 6),
          ],
          Text(
            totalCount > 0
                ? '$passedCount/$totalCount CRITERIA • RISK ${result.riskLevel.toUpperCase()}'
                : 'RISK LEVEL: ${result.riskLevel.toUpperCase()}',
            style: t.mono(size: 9.5, weight: FontWeight.w600, color: t.muted),
          ),
          if (result.violations.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              result.violations
                  .map((v) => '${v.check}: ${v.reason}')
                  .join(' • '),
              style: t.mono(
                size: 9.5,
                weight: FontWeight.w600,
                color: t.orange,
                height: 1.35,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRiskAssessment(
    TerminalThemeContext t,
    QualityAssuranceState state,
  ) {
    if (state.riskAssessments.isEmpty) {
      return _buildEmptyState(t, 'No risk data available');
    }

    final risk = state.riskAssessments.first;
    final ratio = _toRatio(risk.riskScore);
    final accent = ratio > 0.7
        ? t.error
        : ratio > 0.4
        ? t.orange
        : t.lime;

    return TerminalPanel(
      stripeColor: accent,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'OVERALL RISK SCORE',
                      style: t.mono(
                        size: 9.5,
                        weight: FontWeight.w700,
                        color: t.muted,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${(ratio * 100).toStringAsFixed(0)}%',
                      style: t
                          .mono(
                            size: 24,
                            weight: FontWeight.w800,
                            color: accent,
                          )
                          .copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                  ],
                ),
              ),
              TerminalStatusChip(
                label: risk.riskLevel.toUpperCase(),
                color: accent,
                filled: true,
              ),
            ],
          ),
          const SizedBox(height: 10),
          TerminalProgressBar(value: ratio, color: accent),
          if (risk.mitigations.isNotEmpty) ...[
            const SizedBox(height: 10),
            Divider(color: t.line, height: 1, thickness: 1),
            const SizedBox(height: 8),
            for (final mitigation in risk.mitigations.take(3))
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Container(width: 5, height: 5, color: accent),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        mitigation,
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

  void _runAudit() {
    final orgState = ref.read(organizationProvider);
    final orgId = orgState.currentOrganization?.id;
    if (orgId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)!.organizationContextUnavailable,
          ),
        ),
      );
      return;
    }
    ref
        .read(qualityAssuranceViewModelProvider.notifier)
        .performComplianceCheck(organizationId: orgId);
  }

  Future<void> _exportCsv() async {
    final state = ref.read(qualityAssuranceViewModelProvider);
    final rows = <List<String>>[];
    final score = state.qualityScore;
    if (score != null) {
      rows.add([
        'quality_score',
        score.appointmentId,
        score.overallScore.toString(),
        score.grade,
      ]);
    }
    for (final check in state.complianceChecks) {
      rows.add([
        'compliance',
        check.appointmentId,
        check.compliant.toString(),
        check.riskLevel,
      ]);
    }
    for (final risk in state.riskAssessments) {
      rows.add([
        'risk',
        risk.appointmentId,
        risk.riskScore.toString(),
        risk.riskLevel,
      ]);
    }
    final csv = WorkforceExportHelper.toCsv(const [
      'section',
      'reference',
      'value',
      'detail',
    ], rows);
    final result = await WorkforceExportHelper.saveTextFile(
      filename:
          'quality-assurance-${WorkforceExportHelper.fileTimestamp()}.csv',
      content: csv,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.cancelled
              ? 'Export cancelled'
              : result.saved
              ? 'Quality report exported'
              : 'Export failed',
        ),
      ),
    );
  }
}

class _QualityDomain {
  final String title;
  final double ratio;

  const _QualityDomain(this.title, this.ratio);
}
