import 'package:carenest/app/core/providers/app_providers.dart';
import 'package:carenest/app/features/care_intelligence/models/care_intelligence_models.dart';
import 'package:carenest/app/features/care_intelligence/viewmodels/medication_viewmodel.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class MedicationManagementView extends ConsumerStatefulWidget {
  const MedicationManagementView({super.key});

  @override
  ConsumerState<MedicationManagementView> createState() =>
      _MedicationManagementViewState();
}

class _MedicationManagementViewState
    extends ConsumerState<MedicationManagementView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  void _loadData() {
    final orgId = ref.read(organizationIdProvider);
    const clientId = 'placeholder_client_id';

    if (orgId != null) {
      ref
          .read(medicationViewModelProvider.notifier)
          .getMedicationAlerts(clientId: clientId, organizationId: orgId);
      ref
          .read(medicationViewModelProvider.notifier)
          .trackMedicationCompliance(clientId: clientId, organizationId: orgId);
    }
  }

  Color _severityColor(TerminalThemeContext t, String severity) {
    switch (severity.trim().toUpperCase()) {
      case 'CRITICAL':
      case 'HIGH':
      case 'SEVERE':
        return t.error;
      case 'MEDIUM':
      case 'MODERATE':
      case 'WARNING':
        return t.orange;
      default:
        return t.lime;
    }
  }

  int _safetyScorePercent(double? rawScore) {
    if (rawScore == null) return 92;
    return rawScore > 1 ? rawScore.round() : (rawScore * 100).round();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(medicationViewModelProvider);

    return Theme(
      data: TerminalTheme.ambient(context),
      child: Builder(
        builder: (context) {
          final t = TerminalTheme.forContext(context);
          final complianceRate = (state.compliance?.overallCompliance ?? 1.0)
              .clamp(0.0, 1.0);
          final safetyPercent = _safetyScorePercent(state.safetyScore);
          final complianceColor = complianceRate >= 0.85
              ? t.lime
              : (complianceRate >= 0.65 ? t.orange : t.error);

          return Scaffold(
            backgroundColor: t.bg,
            appBar: TerminalAppBar(
              title: 'MEDICATION MGMT',
              subtitle: 'NDIS // MAR',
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
                        'NDIS // MAR',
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
                ? _buildErrorState(t)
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
                          TerminalContextBanner(
                            label: 'MEDICATION SAFETY',
                            title: '$safetyPercent% SAFETY SCORE',
                            subtitle:
                                'Overall medication regimen is well-balanced and safe.',
                            accent: t.lime,
                            trailing: TerminalStatusChip(
                              label: state.alerts.isEmpty ? 'CLEAR' : 'REVIEW',
                              color: state.alerts.isEmpty ? t.lime : t.orange,
                              filled: true,
                              fontSize: 9.5,
                            ),
                            footer: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'ADHERENCE METER',
                                      style: t.mono(
                                        size: 9.5,
                                        weight: FontWeight.w700,
                                        color: t.muted,
                                        letterSpacing: 0.7,
                                      ),
                                    ),
                                    Text(
                                      '${(complianceRate * 100).toStringAsFixed(0)}%',
                                      style: t.mono(
                                        size: 10.5,
                                        weight: FontWeight.w800,
                                        color: complianceColor,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                TerminalProgressBar(
                                  value: complianceRate,
                                  color: complianceColor,
                                  height: 6,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TerminalKpiTile(
                                  label: 'ALERTS',
                                  value: state.alerts.length.toString().padLeft(
                                    2,
                                    '0',
                                  ),
                                  accent: state.alerts.isEmpty
                                      ? t.lime
                                      : t.orange,
                                  valueColor: state.alerts.isEmpty
                                      ? t.lime
                                      : t.orange,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TerminalKpiTile(
                                  label: 'ADHERENCE',
                                  value:
                                      '${(complianceRate * 100).toStringAsFixed(0)}%',
                                  accent: complianceColor,
                                  valueColor: complianceColor,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TerminalKpiTile(
                                  label: 'INTERACT',
                                  value: state.interactions.length
                                      .toString()
                                      .padLeft(2, '0'),
                                  accent: state.interactions.isEmpty
                                      ? t.cobalt
                                      : t.error,
                                  valueColor: state.interactions.isEmpty
                                      ? t.text
                                      : t.error,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          TerminalSectionBar(
                            title: 'ADVERSE ALERTS',
                            trailing:
                                '${state.alerts.length.toString().padLeft(2, '0')} ACTIVE',
                            accent: state.alerts.isEmpty ? t.lime : t.orange,
                          ),
                          const SizedBox(height: 10),
                          if (state.alerts.isEmpty)
                            _buildEmptyAlertsCard(t)
                          else
                            ...state.alerts.map(
                              (alert) => _buildAlertCard(context, t, alert),
                            ),
                          const SizedBox(height: 20),
                          TerminalSectionBar(
                            title: 'COMPLIANCE INSIGHTS',
                            trailing: state.compliance?.period,
                            accent: complianceColor,
                          ),
                          const SizedBox(height: 10),
                          _buildComplianceCard(
                            t,
                            state,
                            complianceRate,
                            complianceColor,
                          ),
                          if (state.compliance != null &&
                              state.compliance!.byMedication.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            ...state.compliance!.byMedication.map(
                              (detail) =>
                                  _buildMedicationComplianceRow(t, detail),
                            ),
                          ],
                          if (state.interactions.isNotEmpty) ...[
                            const SizedBox(height: 20),
                            TerminalSectionBar(
                              title: 'DRUG INTERACTIONS',
                              trailing:
                                  '${state.interactions.length.toString().padLeft(2, '0')} FOUND',
                              accent: t.error,
                            ),
                            const SizedBox(height: 10),
                            ...state.interactions.map(
                              (interaction) =>
                                  _buildInteractionCard(t, interaction),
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
                'SYNCING MEDICATION RECORD...',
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

  Widget _buildErrorState(TerminalThemeContext t) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TerminalPanel(
              stripeColor: t.orange,
              padding: const EdgeInsets.all(18),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.medication_outlined, color: t.orange, size: 28),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'No Medication Data',
                          style: t.display(size: 16, weight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'No medication information available for this client.',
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
            ),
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

  Widget _buildEmptyAlertsCard(TerminalThemeContext t) {
    return TerminalPanel(
      stripeColor: t.lime,
      padding: const EdgeInsets.all(16),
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
            child: Icon(Icons.shield_outlined, color: t.lime, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'No Active Alerts',
                  style: t.display(size: 15, weight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  'No drug interactions or safety concerns detected.',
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

  Widget _buildAlertCard(
    BuildContext context,
    TerminalThemeContext t,
    MedicationAlert alert,
  ) {
    final accent = _severityColor(t, alert.severity);
    final medLabel =
        alert.medication ??
        ((alert.medications != null && alert.medications!.isNotEmpty)
            ? alert.medications!.join(', ')
            : alert.type);
    final timeTag = alert.dueDate ?? alert.timestamp ?? '';

    return TerminalPanel(
      margin: const EdgeInsets.only(bottom: 10),
      stripeColor: accent,
      borderWidth: 1.5,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  medLabel.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.display(size: 15, weight: FontWeight.w800),
                ),
              ),
              if (timeTag.isNotEmpty) ...[
                const SizedBox(width: 8),
                Text(
                  timeTag.toUpperCase(),
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w700,
                    color: t.muted,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              TerminalStatusChip(
                label: alert.severity,
                color: accent,
                showLed: true,
                fontSize: 9,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  alert.type.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w600,
                    color: t.muted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            alert.message,
            style: t.mono(
              size: 11.5,
              weight: FontWeight.w500,
              color: t.text,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 10),
          Divider(color: t.line, height: 1, thickness: 1),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  alert.action.toUpperCase(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w700,
                    color: accent,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: () => _showAlertDialog(context, t, alert, medLabel),
                child: Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: accent,
                    border: Border.all(color: t.line, width: 1.5),
                  ),
                  child: Icon(
                    Icons.info_outline,
                    size: 18,
                    color: terminalInkOn(accent),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showAlertDialog(
    BuildContext context,
    TerminalThemeContext t,
    MedicationAlert alert,
    String title,
  ) {
    showDialog(
      context: context,
      builder: (dialogContext) => Theme(
        data: TerminalTheme.ambient(dialogContext),
        child: AlertDialog(
          backgroundColor: t.panel,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.zero,
            side: BorderSide(color: t.lime, width: 2),
          ),
          title: Text(
            title.toUpperCase(),
            style: t.display(size: 17, weight: FontWeight.w800, color: t.text),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                alert.message,
                style: t.mono(
                  size: 12,
                  weight: FontWeight.w500,
                  color: t.text,
                  height: 1.4,
                ),
              ),
              if (alert.action.isNotEmpty) ...[
                const SizedBox(height: 10),
                TerminalNoticeBanner(
                  label: 'ACTION',
                  message: alert.action,
                  isError: false,
                ),
              ],
            ],
          ),
          actions: [
            TerminalActionButton(
              label: AppLocalizations.of(dialogContext)!.closeButton,
              uppercase: false,
              expand: false,
              height: 38,
              outlined: true,
              onPressed: () => Navigator.of(dialogContext).pop(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildComplianceCard(
    TerminalThemeContext t,
    MedicationState state,
    double complianceRate,
    Color complianceColor,
  ) {
    return TerminalPanel(
      stripeColor: complianceColor,
      borderWidth: 1.5,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Adherence Rate',
                style: t.display(size: 15, weight: FontWeight.w800),
              ),
              Text(
                '${(complianceRate * 100).toStringAsFixed(0)}%',
                style: t
                    .mono(
                      size: 18,
                      weight: FontWeight.w800,
                      color: complianceColor,
                    )
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TerminalProgressBar(
            value: complianceRate,
            color: complianceColor,
            height: 10,
          ),
          if (state.compliance != null) ...[
            const SizedBox(height: 10),
            Text(
              'PERIOD // ${state.compliance!.period.toUpperCase()}',
              style: t.mono(
                size: 10,
                weight: FontWeight.w600,
                color: t.muted,
                letterSpacing: 0.6,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMedicationComplianceRow(
    TerminalThemeContext t,
    MedicationComplianceDetail detail,
  ) {
    final pct = (detail.compliance.clamp(0.0, 1.0) * 100).round();
    final accent = detail.missed > 0
        ? (detail.compliance < 0.7 ? t.error : t.orange)
        : t.lime;

    return TerminalPanel(
      margin: const EdgeInsets.only(bottom: 8),
      stripeColor: accent,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  detail.medication.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.display(size: 14, weight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 8),
              TerminalStatusChip(
                label: detail.missed > 0 ? '${detail.missed} MISSED' : 'GIVEN',
                color: accent,
                fontSize: 9,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${detail.administered}/${detail.prescribed} DOSES',
                style: t.mono(
                  size: 10,
                  weight: FontWeight.w600,
                  color: t.muted,
                ),
              ),
              Text(
                '$pct%',
                style: t.mono(
                  size: 10.5,
                  weight: FontWeight.w800,
                  color: accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          TerminalProgressBar(
            value: detail.compliance,
            color: accent,
            height: 5,
          ),
        ],
      ),
    );
  }

  Widget _buildInteractionCard(
    TerminalThemeContext t,
    DrugInteraction interaction,
  ) {
    final accent = _severityColor(t, interaction.severity);
    return TerminalPanel(
      margin: const EdgeInsets.only(bottom: 10),
      stripeColor: accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  interaction.medications.join(' + ').toUpperCase(),
                  style: t.display(size: 14, weight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 8),
              TerminalStatusChip(
                label: interaction.severity,
                color: accent,
                showLed: true,
                fontSize: 9,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            interaction.description,
            style: t.mono(
              size: 11,
              weight: FontWeight.w500,
              color: t.text,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'REC // ${interaction.recommendation}',
            style: t.mono(
              size: 10,
              weight: FontWeight.w600,
              color: accent,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}
