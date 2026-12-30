import 'package:carenest/app/core/providers/app_providers.dart';
import 'package:carenest/app/features/care_intelligence/viewmodels/behavior_support_viewmodel.dart';
import 'package:carenest/app/features/care_intelligence/views/incident_management_view.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class BehaviorSupportView extends ConsumerStatefulWidget {
  const BehaviorSupportView({super.key});

  @override
  ConsumerState<BehaviorSupportView> createState() =>
      _BehaviorSupportViewState();
}

class _BehaviorSupportViewState extends ConsumerState<BehaviorSupportView> {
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
          .read(behaviorSupportViewModelProvider.notifier)
          .analyzeBehaviorPatterns(clientId: clientId, organizationId: orgId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final state = ref.watch(behaviorSupportViewModelProvider);
    final rawPatterns = state.behaviorAnalysis?['patterns'];
    final patterns = rawPatterns is List ? rawPatterns : const [];
    final hasPatterns = patterns.isNotEmpty;

    return Theme(
      data: TerminalTheme.ambient(context),
      child: Scaffold(
        backgroundColor: t.bg,
        appBar: TerminalAppBar(
          title: 'BEHAVIOR SUPPORT',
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
                    'NDIS-BSP',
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
                      'ANALYZING BEHAVIORAL SIGNALS...',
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
            : Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TerminalContextBanner(
                            label: 'NDIS BEHAVIORAL INTELLIGENCE',
                            title: 'BEHAVIORAL INSIGHTS',
                            subtitle:
                                'Pattern detection and proactive intervention guidance.',
                            accent: t.lime,
                            trailing: TerminalStatusChip(
                              label: 'LIVE SYNC',
                              color: t.lime,
                              showLed: true,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: TerminalKpiTile(
                                  label: 'PATTERNS',
                                  value: patterns.length.toString().padLeft(
                                    2,
                                    '0',
                                  ),
                                  accent: t.cobalt,
                                  valueColor: t.text,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TerminalKpiTile(
                                  label: 'INSIGHTS',
                                  value: '01',
                                  accent: t.lime,
                                  valueColor: t.lime,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TerminalKpiTile(
                                  label: 'ALERTS',
                                  value: hasPatterns ? '01' : '00',
                                  accent: hasPatterns ? t.orange : t.line,
                                  valueColor: hasPatterns ? t.orange : t.muted,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 22),
                          TerminalSectionBar(
                            title: 'BEHAVIORAL INSIGHTS',
                            trailing: 'AI RECOMMENDATION',
                            accent: t.orange,
                          ),
                          const SizedBox(height: 10),
                          _buildInsightsCard(t),
                          const SizedBox(height: 22),
                          TerminalSectionBar(
                            title: 'RECENT PATTERNS',
                            trailing:
                                '${patterns.length.toString().padLeft(2, '0')} DETECTED',
                            accent: t.cobalt,
                          ),
                          const SizedBox(height: 10),
                          if (hasPatterns)
                            _buildPatternsList(t, patterns)
                          else
                            _buildEmptyPatternsPanel(t),
                        ],
                      ),
                    ),
                  ),
                  TerminalBottomActionBar(
                    child: TerminalActionButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                const IncidentManagementView(),
                          ),
                        );
                      },
                      label: 'LOG NEW BEHAVIOR',
                      icon: Icons.add_rounded,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildInsightsCard(TerminalThemeContext t) {
    return TerminalPanel(
      stripeColor: t.orange,
      borderColor: t.line,
      borderWidth: 1.5,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: t.orange.withValues(alpha: t.isLight ? 0.14 : 0.16),
                  border: Border.all(color: t.orange, width: 1.5),
                ),
                child: Icon(Icons.lightbulb_outline, color: t.orange, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'AI RECOMMENDATION',
                  style: t.display(
                    size: 14,
                    weight: FontWeight.w800,
                    color: t.text,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              TerminalStatusChip(
                label: 'PROACTIVE',
                color: t.orange,
                filled: true,
                fontSize: 9,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(color: t.line, height: 1, thickness: 1),
          const SizedBox(height: 12),
          Text(
            'Escalations typically occur on Tuesdays between 2 PM and 4 PM. Suggest proactive engagement during these times.',
            style: t.mono(
              size: 11.5,
              weight: FontWeight.w500,
              color: t.text,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPatternsList(TerminalThemeContext t, dynamic patterns) {
    return TerminalPanel(
      stripeColor: t.error,
      borderColor: t.line,
      borderWidth: 1.5,
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: t.error.withValues(alpha: t.isLight ? 0.14 : 0.16),
              border: Border.all(color: t.error, width: 1.5),
            ),
            child: Icon(Icons.warning_amber_outlined, color: t.error, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Anxiety Trigger',
                        style: t.display(
                          size: 15,
                          weight: FontWeight.w800,
                          color: t.text,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TerminalStatusChip(
                      label: 'TRIGGER',
                      color: t.error,
                      filled: true,
                      fontSize: 9,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  AppLocalizations.of(context)!.identifiedThreeTimesThisWeek,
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
          const SizedBox(width: 8),
          Icon(Icons.chevron_right, color: t.muted, size: 20),
        ],
      ),
    );
  }

  Widget _buildEmptyPatternsPanel(TerminalThemeContext t) {
    return TerminalPanel(
      stripeColor: t.line,
      borderColor: t.line,
      borderWidth: 1,
      padding: const EdgeInsets.all(18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: t.panel,
              border: Border.all(color: t.line, width: 1.5),
            ),
            child: Icon(Icons.psychology_outlined, color: t.muted, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'No Patterns Detected',
                  style: t.display(
                    size: 14,
                    weight: FontWeight.w800,
                    color: t.text,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'No behavioral triggers or escalations identified recently.',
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
        ],
      ),
    );
  }
}
