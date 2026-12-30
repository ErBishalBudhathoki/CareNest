import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

class ComplianceAutomationDashboard extends StatelessWidget {
  final String? organizationId;

  const ComplianceAutomationDashboard({super.key, this.organizationId});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _ComplianceAutomationDashboardBody(organizationId: organizationId),
    );
  }
}

class _ComplianceAutomationDashboardBody extends StatefulWidget {
  final String? organizationId;

  const _ComplianceAutomationDashboardBody({this.organizationId});

  @override
  State<_ComplianceAutomationDashboardBody> createState() =>
      _ComplianceAutomationDashboardBodyState();
}

class _ComplianceAutomationDashboardBodyState
    extends State<_ComplianceAutomationDashboardBody> {
  final bool _isLoading = false;

  // Mock data
  final int _complianceScore = 87;
  final String _riskLevel = 'low';
  final int _expiringDocs = 3;
  final int _criticalIssues = 0;

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final scoreColor = _getScoreColor(t, _complianceScore);
    final riskColor = _getRiskColor(t, _riskLevel);

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: 'Compliance auto',
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: InkWell(
              onTap: _viewExpiringDocuments,
              child: SizedBox(
                width: 36,
                height: 36,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Icon(
                      Icons.notifications_outlined,
                      size: 22,
                      color: t.onPrimary,
                    ),
                    if (_expiringDocs > 0)
                      Positioned(
                        top: 4,
                        right: 4,
                        child: Container(
                          width: 14,
                          height: 14,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: t.orange,
                            border: Border.all(color: t.line, width: 1),
                          ),
                          child: Text(
                            '$_expiringDocs',
                            style: t.mono(
                              size: 8.5,
                              weight: FontWeight.w800,
                              color: terminalInkOn(t.orange),
                              height: 1.0,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: t.lime))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TerminalKpiTile(
                          label: 'Compliant',
                          value: '$_complianceScore%',
                          accent: scoreColor,
                          valueColor: scoreColor,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TerminalKpiTile(
                          label: 'Expiring',
                          value: '$_expiringDocs',
                          accent: t.orange,
                          valueColor: t.orange,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TerminalKpiTile(
                          label: 'Critical',
                          value: '$_criticalIssues',
                          accent: _criticalIssues > 0 ? t.error : t.line,
                          valueColor: _criticalIssues > 0 ? t.error : t.text,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TerminalContextBanner(
                    label: 'Automated audit engine',
                    title: 'Risk level: ${_riskLevel.toUpperCase()}',
                    subtitle:
                        'NDIS worker screening, renewals, and compliance monitoring',
                    accent: riskColor,
                    trailing: TerminalStatusChip(
                      label: _riskLevel,
                      color: riskColor,
                      showLed: true,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const TerminalSectionBar(
                    title: 'Compliance tools',
                    trailing: '4 MODULES',
                  ),
                  const SizedBox(height: 12),
                  _buildRuleCard(
                    title: 'Run Compliance Scan',
                    tag: 'ON DEMAND',
                    description: 'Scan all workers for compliance issues',
                    footer: 'TARGET: ALL ACTIVE WORKERS',
                    icon: Icons.scanner_outlined,
                    color: t.lime,
                    onTap: _runComplianceScan,
                  ),
                  const SizedBox(height: 10),
                  _buildRuleCard(
                    title: 'Expiring Documents',
                    tag: '$_expiringDocs EXPIRING',
                    description: 'View documents expiring soon',
                    footer: 'WINDOW: 30D PRIOR TO EXPIRY',
                    icon: Icons.warning_amber_outlined,
                    color: t.orange,
                    onTap: _viewExpiringDocuments,
                  ),
                  const SizedBox(height: 10),
                  _buildRuleCard(
                    title: 'Generate Report',
                    tag: 'AUDIT PDF',
                    description: 'Create compliance audit report',
                    footer: 'FORMAT: NDIS AUDIT PACK',
                    icon: Icons.description_outlined,
                    color: t.cobalt,
                    onTap: _generateReport,
                  ),
                  const SizedBox(height: 10),
                  _buildRuleCard(
                    title: 'View Trends',
                    tag: 'ANALYTICS',
                    description: 'Analyze compliance trends over time',
                    footer: 'METRIC: HISTORICAL SCORE',
                    icon: Icons.trending_up_outlined,
                    color: t.lime,
                    onTap: _viewTrends,
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildRuleCard({
    required String title,
    required String tag,
    required String description,
    required String footer,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    final t = TerminalTheme.forContext(context);

    return Material(
      color: t.card,
      child: InkWell(
        onTap: onTap,
        child: TerminalPanel(
          color: Colors.transparent,
          borderColor: t.line,
          stripeColor: color,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.display(
                            size: 15,
                            weight: FontWeight.w800,
                            color: t.text,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TerminalStatusChip(
                          label: tag,
                          color: color,
                          filled: true,
                          fontSize: 9.5,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: t.isLight ? 0.14 : 0.16),
                      border: Border.all(color: color, width: 1.5),
                    ),
                    child: Icon(icon, color: color, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                description,
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w500,
                  color: t.muted,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 10),
              Divider(color: t.line, height: 1, thickness: 1),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      footer,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.mono(
                        size: 9.5,
                        weight: FontWeight.w700,
                        color: t.muted,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ),
                  Icon(Icons.arrow_forward, size: 16, color: t.text),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getScoreColor(TerminalThemeContext t, int score) {
    if (score >= 85) return t.lime;
    if (score >= 70) return t.orange;
    return t.error;
  }

  Color _getRiskColor(TerminalThemeContext t, String risk) {
    switch (risk.toLowerCase()) {
      case 'low':
        return t.lime;
      case 'medium':
        return t.orange;
      case 'high':
      case 'critical':
        return t.error;
      default:
        return t.muted;
    }
  }

  void _runComplianceScan() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context)!.runningComplianceScan),
      ),
    );
  }

  void _viewExpiringDocuments() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context)!.loadingExpiringDocuments),
      ),
    );
  }

  void _generateReport() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context)!.generatingComplianceReport),
      ),
    );
  }

  void _viewTrends() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context)!.loadingComplianceTrends),
      ),
    );
  }
}
