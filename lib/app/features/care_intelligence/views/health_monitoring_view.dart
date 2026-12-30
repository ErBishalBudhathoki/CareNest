import 'package:carenest/app/core/providers/app_providers.dart';
import 'package:carenest/app/features/care_intelligence/viewmodels/intelligence_viewmodel.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class HealthMonitoringView extends ConsumerStatefulWidget {
  const HealthMonitoringView({super.key});

  @override
  ConsumerState<HealthMonitoringView> createState() =>
      _HealthMonitoringViewState();
}

class _HealthMonitoringViewState extends ConsumerState<HealthMonitoringView> {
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
          .read(intelligenceViewModelProvider.notifier)
          .analyzeCarePatterns(clientId: clientId, organizationId: orgId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final state = ref.watch(intelligenceViewModelProvider);

    return Theme(
      data: TerminalTheme.ambient(context),
      child: Scaffold(
        backgroundColor: t.bg,
        appBar: TerminalAppBar(
          title: 'HEALTH MONITORING',
          onBack: () => Navigator.maybePop(context),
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
                    'NDIS // VITALS',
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
        body: state.isLoading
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
                      'READING VITAL TELEMETRY...',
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
            : state.error != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: TerminalPanel(
                    stripeColor: t.error,
                    borderColor: t.error,
                    borderWidth: 1.5,
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TerminalStatusChip(
                          label: 'Error',
                          color: t.error,
                          filled: true,
                          showLed: true,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          state.error!,
                          style: t.mono(
                            size: 12,
                            weight: FontWeight.w600,
                            color: t.text,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 16),
                        TerminalActionButton(
                          label: 'RETRY',
                          icon: Icons.refresh_rounded,
                          background: t.error,
                          onPressed: _loadData,
                        ),
                      ],
                    ),
                  ),
                ),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TerminalContextBanner(
                      label: 'VITAL SIGNS & TRENDS',
                      title: 'HEALTH STATUS: OPTIMAL',
                      subtitle:
                          'No significant health deviations detected in the last 7 days. Vital signs remain within average range.',
                      accent: t.lime,
                      trailing: TerminalStatusChip(
                        label: 'OPTIMAL',
                        color: t.lime,
                        showLed: true,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: TerminalKpiTile(
                            label: 'VITALS OK',
                            value: '2/3',
                            accent: t.lime,
                            valueColor: t.lime,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TerminalKpiTile(
                            label: 'ALERTS',
                            value: '01',
                            accent: t.orange,
                            valueColor: t.orange,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TerminalKpiTile(
                            label: 'WINDOW',
                            value: '7 DAYS',
                            accent: t.cobalt,
                            valueColor: t.text,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    TerminalSectionBar(
                      title: 'MONITORED INDICATORS',
                      trailing: '03 ACTIVE',
                      accent: t.lime,
                    ),
                    const SizedBox(height: 10),
                    _buildIndicatorCard(
                      t,
                      title: 'HEART RATE',
                      value: '72 BPM',
                      status: 'Stable',
                      delta: 'WITHIN BASELINE',
                      color: t.cobalt,
                      icon: Icons.favorite_outline,
                      bars: const [0.7, 0.72, 0.68, 0.75, 0.71, 0.69, 0.72],
                    ),
                    const SizedBox(height: 10),
                    _buildIndicatorCard(
                      t,
                      title: 'BLOOD PRESSURE',
                      value: '120/80',
                      status: 'Normal',
                      delta: '+0.0% VS BASE',
                      color: t.lime,
                      icon: Icons.speed,
                      bars: const [0.78, 0.74, 0.80, 0.76, 0.82, 0.79, 0.80],
                    ),
                    const SizedBox(height: 10),
                    _buildIndicatorCard(
                      t,
                      title: 'SLEEP PATTERN',
                      value: '6.5 Hours',
                      status: 'Decreased',
                      delta: 'BELOW 8H TARGET',
                      color: t.orange,
                      icon: Icons.nightlight_outlined,
                      bars: const [0.82, 0.78, 0.74, 0.70, 0.66, 0.64, 0.60],
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildIndicatorCard(
    TerminalThemeContext t, {
    required String title,
    required String value,
    required String status,
    required String delta,
    required Color color,
    required IconData icon,
    required List<double> bars,
  }) {
    final isAlert = status.toLowerCase() == 'decreased';
    return TerminalPanel(
      stripeColor: color,
      borderColor: t.line,
      borderWidth: 1.2,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: t.isLight ? 0.14 : 0.16),
                  border: Border.all(color: color, width: 1.2),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: t.mono(
                        size: 10,
                        weight: FontWeight.w800,
                        color: t.muted,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      style: t
                          .mono(
                            size: 19,
                            weight: FontWeight.w800,
                            color: t.text,
                          )
                          .copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                  ],
                ),
              ),
              TerminalStatusChip(
                label: status,
                color: color,
                filled: isAlert,
                fontSize: 9.5,
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 26,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < bars.length; i++) ...[
                  if (i > 0) const SizedBox(width: 4),
                  Expanded(
                    child: Container(
                      height: (bars[i].clamp(0.15, 1.0)) * 26,
                      color: i == bars.length - 1
                          ? color
                          : color.withValues(alpha: t.isLight ? 0.5 : 0.55),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            delta,
            style: t.mono(
              size: 9.5,
              weight: FontWeight.w700,
              color: isAlert ? color : t.muted,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }
}
