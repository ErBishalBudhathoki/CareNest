import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/onboarding_providers.dart';
import 'admin_onboarding_detail_view.dart';

class AdminOnboardingListView extends ConsumerStatefulWidget {
  const AdminOnboardingListView({super.key});

  @override
  ConsumerState<AdminOnboardingListView> createState() =>
      _AdminOnboardingListViewState();
}

class _AdminOnboardingListViewState
    extends ConsumerState<AdminOnboardingListView> {
  int _filterIndex = 0;

  TerminalThemeContext get t => TerminalTheme.forContext(context);

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () =>
          ref.read(adminOnboardingViewModelProvider.notifier).loadPendingList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(adminOnboardingViewModelProvider);
    final allItems = state.pendingList;

    final inReviewCount = allItems.where(_isInReview).length;
    final completedCount = allItems.where(_isCompleted).length;
    final filteredItems = _applyFilter(allItems);

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: l10n.pendingOnboardings,
        actions: [
          IconButton(
            icon: Icon(Icons.refresh, color: t.onPrimary, size: 22),
            tooltip: 'Refresh',
            onPressed: () => ref
                .read(adminOnboardingViewModelProvider.notifier)
                .loadPendingList(),
          ),
        ],
      ),
      body: state.isLoading && allItems.isEmpty
          ? Center(
              child: TerminalPanel(
                color: t.panel,
                borderColor: t.line,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: t.lime,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'LOADING RECORDS...',
                      style: t.mono(
                        size: 11,
                        weight: FontWeight.w700,
                        color: t.text,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : state.error != null && allItems.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TerminalNoticeBanner(message: state.error!, isError: true),
                  const SizedBox(height: 12),
                  TerminalActionButton(
                    label: 'RETRY',
                    icon: Icons.refresh,
                    onPressed: () => ref
                        .read(adminOnboardingViewModelProvider.notifier)
                        .loadPendingList(),
                  ),
                ],
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (state.error != null && state.error!.isNotEmpty) ...[
                        TerminalNoticeBanner(
                          message: state.error!,
                          isError: true,
                        ),
                        const SizedBox(height: 12),
                      ],
                      // Keep KPI and filter labels distinct from card status
                      // badges ('SUBMITTED' / 'COMPLETED') so test matchers
                      // remain unambiguous.
                      Row(
                        children: [
                          Expanded(
                            child: TerminalKpiTile(
                              label: 'TOTAL',
                              value: '${allItems.length}',
                              accent: t.line,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TerminalKpiTile(
                              label: 'IN REVIEW',
                              value: '$inReviewCount',
                              accent: t.orange,
                              valueColor: t.orange,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TerminalKpiTile(
                              label: 'APPROVED',
                              value: '$completedCount',
                              accent: t.lime,
                              valueColor: t.lime,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TerminalFilterBar(
                        labels: const ['ALL', 'IN REVIEW', 'APPROVED'],
                        selectedIndex: _filterIndex,
                        onSelected: (index) =>
                            setState(() => _filterIndex = index),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: filteredItems.isEmpty
                      ? _buildEmptyState(l10n, hasRecords: allItems.isNotEmpty)
                      : RefreshIndicator(
                          color: t.lime,
                          backgroundColor: t.panel,
                          onRefresh: () => ref
                              .read(adminOnboardingViewModelProvider.notifier)
                              .loadPendingList(),
                          child: ListView.separated(
                            padding: const EdgeInsets.fromLTRB(14, 2, 14, 24),
                            itemCount: filteredItems.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) =>
                                _buildOnboardingCard(
                                  context,
                                  filteredItems[index],
                                ),
                          ),
                        ),
                ),
              ],
            ),
    );
  }

  Widget _buildEmptyState(AppLocalizations l10n, {required bool hasRecords}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: TerminalPanel(
          color: t.panel,
          borderColor: t.line,
          stripeColor: t.line,
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: t.card,
                  border: Border.all(color: t.line, width: 1.5),
                ),
                child: Icon(
                  Icons.assignment_ind_outlined,
                  color: t.muted,
                  size: 22,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                hasRecords
                    ? 'NO MATCHING RECORDS'
                    : l10n.noPendingOnboardings.toUpperCase(),
                textAlign: TextAlign.center,
                style: t.display(
                  size: 15,
                  weight: FontWeight.w800,
                  color: t.text,
                  letterSpacing: 0.4,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                hasRecords
                    ? 'Switch filter to inspect other applicants.'
                    : 'New staff onboarding submissions will appear here.',
                textAlign: TextAlign.center,
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w500,
                  color: t.muted,
                  height: 1.4,
                ),
              ),
              if (hasRecords) ...[
                const SizedBox(height: 14),
                TerminalActionButton(
                  label: 'SHOW ALL',
                  expand: false,
                  height: 36,
                  outlined: true,
                  onPressed: () => setState(() => _filterIndex = 0),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOnboardingCard(BuildContext context, dynamic rawItem) {
    final item = rawItem is Map<String, dynamic>
        ? rawItem
        : Map<String, dynamic>.from(rawItem as Map);
    final user = item['user'] is Map ? (item['user'] as Map) : const {};
    final rawName = '${user['firstName'] ?? ''} ${user['lastName'] ?? ''}'
        .trim();
    final displayName = rawName.isNotEmpty ? rawName : 'Employee';
    final status = item['status']?.toString() ?? 'Unknown';
    final statusColor = _statusColor(status);
    final metaLine = _buildMetaLine(item, user, status);

    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      stripeColor: statusColor,
      padding: EdgeInsets.zero,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            ref
                .read(adminOnboardingViewModelProvider.notifier)
                .selectUser(item);
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const AdminOnboardingDetailView(),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                TerminalMonogramTile(
                  name: displayName,
                  accent: statusColor,
                  size: 42,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.display(
                          size: 15,
                          weight: FontWeight.w800,
                          color: t.text,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        metaLine,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t
                            .mono(
                              size: 10,
                              weight: FontWeight.w600,
                              color: t.muted,
                              letterSpacing: 0.4,
                            )
                            .copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                TerminalStatusChip(
                  label: status.toUpperCase(),
                  color: statusColor,
                  filled: true,
                  fontSize: 9.5,
                ),
                const SizedBox(width: 4),
                Icon(Icons.chevron_right, size: 18, color: t.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<dynamic> _applyFilter(List<dynamic> items) {
    if (_filterIndex == 1) {
      return items.where(_isInReview).toList();
    }
    if (_filterIndex == 2) {
      return items.where(_isCompleted).toList();
    }
    return items;
  }

  bool _isInReview(dynamic item) {
    final status = (item is Map ? item['status'] : null)
        ?.toString()
        .toLowerCase();
    return status == 'submitted' || status == 'review_pending';
  }

  bool _isCompleted(dynamic item) {
    final status = (item is Map ? item['status'] : null)
        ?.toString()
        .toLowerCase();
    return status == 'completed';
  }

  Color _statusColor(String status) {
    final key = status.toLowerCase();
    if (key == 'completed') {
      return t.lime;
    }
    if (key == 'rejected') {
      return t.error;
    }
    if (key == 'submitted' || key == 'review_pending') {
      return t.orange;
    }
    return t.cobalt;
  }

  String _buildMetaLine(Map<String, dynamic> item, Map user, String status) {
    final parts = <String>[];
    final roleCandidate = (user['jobTitle'] ?? user['position'] ?? user['role'])
        ?.toString()
        .trim();
    if (roleCandidate != null &&
        roleCandidate.isNotEmpty &&
        !roleCandidate.contains('@')) {
      parts.add(roleCandidate.replaceAll('_', ' ').toUpperCase());
    } else {
      parts.add('STAFF APPLICANT');
    }

    final currentStep = item['currentStep'];
    if (currentStep is num && currentStep > 0) {
      parts.add('STEP ${currentStep.toInt()}/5');
    } else {
      final key = status.toLowerCase();
      if (key == 'completed') {
        parts.add('VERIFIED');
      } else if (key == 'rejected') {
        parts.add('CHANGES REQ');
      } else if (key == 'submitted' || key == 'review_pending') {
        parts.add('AWAITING REVIEW');
      }
    }

    return parts.join(' • ');
  }
}
