import 'package:carenest/app/core/providers/app_providers.dart';
import 'package:carenest/app/features/care_intelligence/viewmodels/intelligence_viewmodel.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class OutcomeTrackingView extends ConsumerStatefulWidget {
  const OutcomeTrackingView({super.key});

  @override
  ConsumerState<OutcomeTrackingView> createState() =>
      _OutcomeTrackingViewState();
}

class _OutcomeTrackingViewState extends ConsumerState<OutcomeTrackingView> {
  static const List<String> _filters = ['ALL', 'ON TRACK', 'AT RISK', 'MET'];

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
    const clientId = 'placeholder_client_id';

    if (orgId != null) {
      ref
          .read(intelligenceViewModelProvider.notifier)
          .predictCareNeeds(clientId: clientId, organizationId: orgId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(intelligenceViewModelProvider);

    return Theme(
      data: TerminalTheme.ambient(context),
      child: Builder(
        builder: (context) {
          final t = TerminalTheme.forContext(context);

          final milestones = [
            _MilestoneEntry(
              title: 'MOBILITY IMPROVEMENT',
              progress: 0.75,
              status: 'On Track',
              filterBucket: 1,
              color: t.lime,
              note: 'Steady progression across scheduled mobility supports.',
            ),
            _MilestoneEntry(
              title: 'SOCIAL ENGAGEMENT',
              progress: 0.40,
              status: 'Action Needed',
              filterBucket: 2,
              color: t.orange,
              note:
                  'Additional community participation needed to hit quarterly target.',
            ),
            _MilestoneEntry(
              title: 'INDEPENDENT LIVING',
              progress: 0.90,
              status: 'Exceeding',
              filterBucket: 3,
              color: t.cobalt,
              note: 'Goal performance is tracking ahead of plan review.',
            ),
          ];

          final filtered = _selectedFilter == 0
              ? milestones
              : milestones
                    .where((m) => m.filterBucket == _selectedFilter)
                    .toList();

          final goalProgress = state.patterns?.goalProgress;
          final overallProgress = goalProgress != null
              ? (goalProgress.averageProgress > 1
                    ? goalProgress.averageProgress / 100
                    : goalProgress.averageProgress)
              : 0.68;
          final overallPercent = (overallProgress.clamp(0.0, 1.0) * 100)
              .round();

          return Scaffold(
            backgroundColor: t.bg,
            appBar: TerminalAppBar(
              title: 'OUTCOME INSIGHTS',
              subtitle: 'NDIS // GOALS',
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
                        'NDIS // GOALS',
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
                          TerminalContextBanner(
                            label: 'OUTCOME PROGRESS',
                            title: 'OVERALL PROGRESS: $overallPercent%',
                            subtitle:
                                'User is showing consistent improvement in physical mobility but may require more social intervention to meet quarterly goals.',
                            trailingTag: 'CYCLE // ACTIVE',
                            accent: t.lime,
                            footer: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                TerminalProgressBar(
                                  value: overallProgress,
                                  color: t.lime,
                                  height: 8,
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _buildMiniCount(
                                        t,
                                        label: 'ON TRACK',
                                        value:
                                            goalProgress?.onTrack ??
                                            milestones
                                                .where(
                                                  (m) => m.filterBucket == 1,
                                                )
                                                .length,
                                        color: t.lime,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: _buildMiniCount(
                                        t,
                                        label: 'AT RISK',
                                        value:
                                            goalProgress?.needsAttention ??
                                            milestones
                                                .where(
                                                  (m) => m.filterBucket == 2,
                                                )
                                                .length,
                                        color: t.orange,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: _buildMiniCount(
                                        t,
                                        label: 'MET',
                                        value:
                                            goalProgress?.achieved ??
                                            milestones
                                                .where(
                                                  (m) => m.filterBucket == 3,
                                                )
                                                .length,
                                        color: t.cobalt,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          TerminalFilterBar(
                            labels: _filters,
                            selectedIndex: _selectedFilter,
                            onSelected: (index) {
                              setState(() => _selectedFilter = index);
                            },
                          ),
                          const SizedBox(height: 20),
                          TerminalSectionBar(
                            title: 'KEY MILESTONES',
                            trailing:
                                '${filtered.length.toString().padLeft(2, '0')} TRACKED',
                            accent: t.lime,
                          ),
                          const SizedBox(height: 10),
                          ...filtered.map((m) => _buildMilestoneCard(t, m)),
                          if (state.report?.outcomePredictions != null) ...[
                            const SizedBox(height: 20),
                            TerminalSectionBar(
                              title: 'FORECAST TELEMETRY',
                              accent: t.cobalt,
                            ),
                            const SizedBox(height: 10),
                            _buildPredictionsCard(t, state),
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
                'COMPUTING OUTCOME SIGNALS...',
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

  Widget _buildMiniCount(
    TerminalThemeContext t, {
    required String label,
    required int value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: t.panel,
        border: Border.all(color: t.line, width: 1),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.mono(
                size: 8.5,
                weight: FontWeight.w700,
                color: t.muted,
                letterSpacing: 0.5,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Text(
            value.toString().padLeft(2, '0'),
            style: t.mono(size: 11, weight: FontWeight.w800, color: color),
          ),
        ],
      ),
    );
  }

  Widget _buildMilestoneCard(TerminalThemeContext t, _MilestoneEntry item) {
    final pct = (item.progress * 100).toInt();

    return TerminalPanel(
      margin: const EdgeInsets.only(bottom: 12),
      stripeColor: item.color,
      borderWidth: 1.5,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  item.title,
                  style: t.display(
                    size: 15,
                    weight: FontWeight.w800,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TerminalStatusChip(
                label: item.status,
                color: item.color,
                fontSize: 9,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'MILESTONE PROGRESS',
                style: t.mono(
                  size: 9.5,
                  weight: FontWeight.w700,
                  color: t.muted,
                  letterSpacing: 0.7,
                ),
              ),
              Text(
                '$pct%',
                style: t
                    .mono(size: 11, weight: FontWeight.w800, color: item.color)
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          TerminalProgressBar(
            value: item.progress,
            color: item.color,
            height: 7,
          ),
          const SizedBox(height: 8),
          Text(
            '$pct% completed — ${item.note}',
            style: t.mono(
              size: 10.5,
              weight: FontWeight.w500,
              color: t.muted,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPredictionsCard(
    TerminalThemeContext t,
    IntelligenceState state,
  ) {
    final predictions = state.report!.outcomePredictions;
    final goalProb = (predictions.goalAchievement.probability * 100).round();
    final healthProb = (predictions.healthStability.probability * 100).round();

    return TerminalPanel(
      stripeColor: t.cobalt,
      child: Row(
        children: [
          Expanded(
            child: TerminalKpiTile(
              label: 'GOAL PROB',
              value: '$goalProb%',
              detail: predictions.goalAchievement.timeline,
              accent: t.lime,
              valueColor: t.lime,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TerminalKpiTile(
              label: 'STABILITY',
              value: '$healthProb%',
              detail: predictions.serviceUtilization.predictedChange,
              accent: t.cobalt,
              valueColor: t.cobalt,
            ),
          ),
        ],
      ),
    );
  }
}

class _MilestoneEntry {
  const _MilestoneEntry({
    required this.title,
    required this.progress,
    required this.status,
    required this.filterBucket,
    required this.color,
    required this.note,
  });

  final String title;
  final double progress;
  final String status;
  final int filterBucket;
  final Color color;
  final String note;
}
