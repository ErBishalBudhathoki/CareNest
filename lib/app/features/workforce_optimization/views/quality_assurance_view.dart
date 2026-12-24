import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/features/workforce_optimization/viewmodels/quality_assurance_viewmodel.dart';
import 'package:carenest/app/core/providers/organization_provider.dart';
import 'package:carenest/app/features/workforce_optimization/utils/workforce_export_helper.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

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
    final state = ref.watch(qualityAssuranceViewModelProvider);

    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text(
          'Quality Assurance',
          style: TerminalTheme.textTheme(context).titleLarge?.copyWith(
            color: Theme.of(context).colorScheme.onPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        centerTitle: true,
        backgroundColor: TerminalTheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        elevation: 0,
        shape: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.onSurface,
            width: 2,
          ),
        ),
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: Theme.of(context).colorScheme.onPrimary,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: Icon(
              Icons.refresh,
              color: Theme.of(context).colorScheme.onPrimary,
            ),
            onPressed: _loadData,
          ),
        ],
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : state.error != null
          ? _buildError(state.error!)
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(),
                  const SizedBox(height: 24),
                  _buildQualityScore(state),
                  const SizedBox(height: 24),
                  _buildComplianceStatus(state),
                  const SizedBox(height: 24),
                  _buildRiskAssessment(state),
                  const SizedBox(height: 24),
                  _buildActionButtons(),
                ],
              ),
            ),
    );
  }

  Widget _buildError(String error) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 64, color: TerminalTheme.error),
          const SizedBox(height: 16),
          Text(
            'Error loading data',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            error,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: Theme.of(context)
                  .colorScheme
                  .onSurfaceVariant, // Theme.of(context).colorScheme.onSurfaceVariant
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            TerminalTheme.warning,
            TerminalTheme.warning.withValues(alpha: 0.8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: TerminalTheme.warning.withValues(alpha: 0.3),
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: Theme.of(
                context,
              ).colorScheme.surface.withValues(alpha: 0.2),
            ),
            child: Icon(
              Icons.verified_outlined,
              color: Theme.of(context).colorScheme.surface,
              size: 32,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Quality Control',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.surface,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Automated quality checks',
                  style: TextStyle(
                    fontSize: 14,
                    color: Theme.of(context).colorScheme.surface,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQualityScore(QualityAssuranceState state) {
    final score = state.qualityScore?.overallScore ?? 0.0;
    final scorePercent = (score * 100).toStringAsFixed(0);
    final scoreColor = score >= 0.8
        ? TerminalTheme.success
        : score >= 0.6
        ? TerminalTheme.warning
        : TerminalTheme.error;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quality Score',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            boxShadow: [
              BoxShadow(
                color: BauhausDesign.shadowColor,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  border: Border.all(color: scoreColor, width: 8),
                  color: scoreColor.withValues(alpha: 0.1),
                ),
                child: Center(
                  child: Text(
                    scorePercent,
                    style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.w700,
                      color: scoreColor,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                score >= 0.8
                    ? 'Excellent'
                    : score >= 0.6
                    ? 'Good'
                    : 'Needs Improvement',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: scoreColor,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildComplianceStatus(QualityAssuranceState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Compliance Status',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 16),
        if (state.complianceChecks.isEmpty)
          _buildEmptyState('No compliance data available')
        else
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              boxShadow: [
                BoxShadow(
                  color: BauhausDesign.shadowColor,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: state.complianceChecks.take(5).map((result) {
                return _buildComplianceItem(result);
              }).toList(),
            ),
          ),
      ],
    );
  }

  Widget _buildComplianceItem(dynamic result) {
    final isCompliant = result.isCompliant ?? false;
    final color = isCompliant ? TerminalTheme.success : TerminalTheme.error;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.outline,
            width: 2,
          ), // TerminalTheme.neutral
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.1)),
            child: Icon(
              isCompliant ? Icons.check_circle : Icons.cancel,
              color: color,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  result.checkName ?? 'Unknown',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isCompliant ? 'Compliant' : 'Non-compliant',
                  style: TextStyle(fontSize: 12, color: color),
                ),
              ],
            ),
          ),
          Icon(
            isCompliant ? Icons.check : Icons.warning,
            color: color,
            size: 20,
          ),
        ],
      ),
    );
  }

  Widget _buildRiskAssessment(QualityAssuranceState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Risk Assessment',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 16),
        if (state.riskAssessments.isEmpty)
          _buildEmptyState('No risk data available')
        else
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              boxShadow: [
                BoxShadow(
                  color: BauhausDesign.shadowColor,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                _buildRiskMetric(
                  'Overall Risk',
                  '${(state.riskAssessments.first.riskScore * 100).toStringAsFixed(0)}%',
                  state.riskAssessments.first.riskScore,
                ),
                const Divider(height: 32),
                _buildRiskMetric(
                  'Risk Level',
                  state.riskAssessments.first.riskLevel,
                  state.riskAssessments.first.riskScore,
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildRiskMetric(String label, String value, double risk) {
    final color = risk > 0.7
        ? TerminalTheme.error
        : risk > 0.4
        ? TerminalTheme.warning
        : TerminalTheme.success;

    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 16,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(String message) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border.all(
          color: Theme.of(context).colorScheme.outline,
          width: 2,
        ), // TerminalTheme.neutral
      ),
      child: Center(
        child: Column(
          children: [
            Icon(
              Icons.inbox_outlined,
              size: 48,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ), // Theme.of(context).colorScheme.onSurfaceVariant
            const SizedBox(height: 12),
            Text(
              message,
              style: TextStyle(
                fontSize: 14,
                color: Theme.of(context)
                    .colorScheme
                    .onSurfaceVariant, // Theme.of(context).colorScheme.onSurfaceVariant
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () {
              final orgState = ref.read(organizationProvider);
              final orgId = orgState.currentOrganization?.id;
              if (orgId == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      AppLocalizations.of(
                        context,
                      )!.organizationContextUnavailable,
                    ),
                  ),
                );
                return;
              }
              ref
                  .read(qualityAssuranceViewModelProvider.notifier)
                  .performComplianceCheck(organizationId: orgId);
            },
            icon: const Icon(Icons.fact_check),
            label: Text(AppLocalizations.of(context)!.runAudit),
            style: ElevatedButton.styleFrom(
              backgroundColor: TerminalTheme.neutral,
              foregroundColor: Theme.of(context).colorScheme.surface,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => _exportCsv(),
            icon: const Icon(Icons.download),
            label: Text(AppLocalizations.of(context)!.export),
            style: OutlinedButton.styleFrom(
              foregroundColor: TerminalTheme.neutral,
              padding: const EdgeInsets.symmetric(vertical: 16),
              side: const BorderSide(color: TerminalTheme.neutral),
              shape: RoundedRectangleBorder(),
            ),
          ),
        ),
      ],
    );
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
          result.cancelled ? 'Export cancelled' : result.saved ? 'Quality report exported' : 'Export failed',
        ),
      ),
    );
  }
}
