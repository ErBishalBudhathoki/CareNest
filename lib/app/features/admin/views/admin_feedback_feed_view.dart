import 'package:carenest/app/core/providers/app_providers.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

final adminFeedbackFeedProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
      final api = ref.read(apiMethodProvider);
      final response = await api.getFeedbackFeed(limit: 50);
      if (response['success'] == true && response['data'] is List) {
        final rawList = response['data'] as List;
        return rawList
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
      }

      final message = response['message']?.toString().trim();
      throw Exception(
        message?.isNotEmpty == true
            ? message
            : 'Failed to load client feedback',
      );
    });

enum _FeedbackFilter { all, newOnly, flagged }

class AdminFeedbackFeedView extends ConsumerStatefulWidget {
  const AdminFeedbackFeedView({super.key});

  @override
  ConsumerState<AdminFeedbackFeedView> createState() =>
      _AdminFeedbackFeedViewState();
}

class _AdminFeedbackFeedViewState extends ConsumerState<AdminFeedbackFeedView> {
  _FeedbackFilter _filter = _FeedbackFilter.all;
  final Set<String> _sessionReviewedKeys = <String>{};

  String _itemKey(Map<String, dynamic> data, int index) {
    final id = (data['_id'] ?? data['id'] ?? '').toString().trim();
    if (id.isNotEmpty) return id;
    final submitted = (data['submittedAt'] ?? '').toString().trim();
    final service = (data['serviceName'] ?? '').toString().trim();
    return '${submitted}_${service}_$index';
  }

  bool _isReviewed(Map<String, dynamic> data, String key) {
    if (_sessionReviewedKeys.contains(key)) return true;
    if (data['reviewed'] == true) return true;
    final status = (data['status'] ?? '').toString().trim().toLowerCase();
    return status == 'reviewed';
  }

  bool _isFlagged(Map<String, dynamic> data) {
    if (data['flagged'] == true) return true;
    final status = (data['status'] ?? '').toString().trim().toLowerCase();
    if (status == 'flagged') return true;
    return _asInt(data['rating']) <= 2;
  }

  void _markReviewed(String key) {
    setState(() => _sessionReviewedKeys.add(key));
    if (!mounted) return;
    final t = TerminalTheme.forContext(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Marked reviewed for this session.',
          style: t.mono(size: 11, weight: FontWeight.w700, color: t.onPrimary),
        ),
        backgroundColor: t.lime,
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final feedbackState = ref.watch(adminFeedbackFeedProvider);

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: 'FEEDBACK FEED',
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                border: Border.all(color: t.onPrimary, width: 1.5),
              ),
              alignment: Alignment.center,
              child: Text(
                'NDIS ADMIN',
                style: t.mono(
                  size: 10,
                  weight: FontWeight.w800,
                  color: t.onPrimary,
                  letterSpacing: 0.7,
                ),
              ),
            ),
          ),
          IconButton(
            onPressed: () => ref.invalidate(adminFeedbackFeedProvider),
            icon: Icon(Icons.refresh, color: t.onPrimary, size: 20),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: feedbackState.when(
        loading: () => const Center(child: BauhausLoadingState()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: BauhausErrorState(
              title: 'Unable to Load Feedback',
              message: error.toString(),
              onRetry: () => ref.invalidate(adminFeedbackFeedProvider),
            ),
          ),
        ),
        data: (feedbacks) {
          if (feedbacks.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(14),
                child: BauhausEmptyState(
                  title: 'No Feedback Yet',
                  message: 'Client feedback will appear here once submitted.',
                ),
              ),
            );
          }

          final entries = [
            for (var i = 0; i < feedbacks.length; i++)
              (
                data: feedbacks[i],
                key: _itemKey(feedbacks[i], i),
                reviewed: _isReviewed(feedbacks[i], _itemKey(feedbacks[i], i)),
                flagged: _isFlagged(feedbacks[i]),
              ),
          ];

          final newCount = entries.where((e) => !e.reviewed).length;
          final reviewedCount = entries.where((e) => e.reviewed).length;
          final avgRating =
              entries
                  .map((e) => _asInt(e.data['rating']).clamp(0, 5))
                  .fold<int>(0, (sum, r) => sum + r) /
              entries.length;

          final visible = entries.where((e) {
            switch (_filter) {
              case _FeedbackFilter.all:
                return true;
              case _FeedbackFilter.newOnly:
                return !e.reviewed;
              case _FeedbackFilter.flagged:
                return e.flagged;
            }
          }).toList();

          return RefreshIndicator(
            color: t.lime,
            backgroundColor: t.panel,
            onRefresh: () async {
              ref.invalidate(adminFeedbackFeedProvider);
              await ref.read(adminFeedbackFeedProvider.future);
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
              children: [
                _FeedbackKpiStrip(
                  newCount: newCount,
                  reviewedCount: reviewedCount,
                  avgRating: avgRating,
                ),
                const SizedBox(height: 12),
                TerminalFilterBar(
                  labels: const ['ALL', 'NEW', 'FLAGGED'],
                  selectedIndex: _filter.index,
                  onSelected: (index) {
                    setState(() => _filter = _FeedbackFilter.values[index]);
                  },
                ),
                const SizedBox(height: 14),
                TerminalSectionBar(
                  title: '01 // LATEST FEEDBACK',
                  trailing: '${visible.length} ENTRIES',
                  accent: _filter == _FeedbackFilter.flagged
                      ? t.orange
                      : t.lime,
                ),
                const SizedBox(height: 10),
                if (visible.isEmpty)
                  TerminalPanel(
                    color: t.panel,
                    borderColor: t.line,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 28,
                    ),
                    child: Column(
                      children: [
                        Icon(Icons.filter_list_off, size: 26, color: t.muted),
                        const SizedBox(height: 8),
                        Text(
                          'NO MATCHING FEEDBACK',
                          style: t.display(
                            size: 14,
                            weight: FontWeight.w800,
                            color: t.text,
                            letterSpacing: 0.7,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Try switching filters to view other entries.',
                          textAlign: TextAlign.center,
                          style: t.mono(
                            size: 11,
                            weight: FontWeight.w500,
                            color: t.muted,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  for (var i = 0; i < visible.length; i++) ...[
                    if (i > 0) const SizedBox(height: 12),
                    _FeedbackCard(
                      data: visible[i].data,
                      isReviewed: visible[i].reviewed,
                      isFlagged: visible[i].flagged,
                      onMarkReviewed: visible[i].reviewed
                          ? null
                          : () => _markReviewed(visible[i].key),
                    ),
                  ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _FeedbackKpiStrip extends StatelessWidget {
  final int newCount;
  final int reviewedCount;
  final double avgRating;

  const _FeedbackKpiStrip({
    required this.newCount,
    required this.reviewedCount,
    required this.avgRating,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return Container(
      decoration: BoxDecoration(
        color: t.panel,
        border: Border.all(color: t.line, width: 1.5),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: _KpiCell(
                label: 'NEW',
                value: newCount.toString(),
                valueColor: t.lime,
              ),
            ),
            Container(width: 1, color: t.line),
            Expanded(
              child: _KpiCell(
                label: 'REVIEWED',
                value: reviewedCount.toString(),
                valueColor: t.text,
              ),
            ),
            Container(width: 1, color: t.line),
            Expanded(
              child: _KpiCell(
                label: 'AVG RATING',
                value: avgRating.toStringAsFixed(1),
                valueColor: t.lime,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KpiCell extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _KpiCell({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.mono(
              size: 10,
              weight: FontWeight.w700,
              color: t.muted,
              letterSpacing: 0.7,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t
                .mono(size: 22, weight: FontWeight.w800, color: valueColor)
                .copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                  height: 1.05,
                ),
          ),
        ],
      ),
    );
  }
}

class _FeedbackCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final bool isReviewed;
  final bool isFlagged;
  final VoidCallback? onMarkReviewed;

  const _FeedbackCard({
    required this.data,
    required this.isReviewed,
    required this.isFlagged,
    this.onMarkReviewed,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);

    final serviceRaw = (data['serviceName'] ?? 'CLIENT CARE').toString().trim();
    final serviceName = serviceRaw.isEmpty ? 'CLIENT CARE' : serviceRaw;
    final clientName = _displayPersonName(
      data['clientName'],
      fallback: 'Participant',
    );
    final workerName = _displayPersonName(
      data['workerName'],
      fallback: 'Employee',
    );
    final rating = _asInt(data['rating']).clamp(0, 5);
    final comments = (data['comments'] ?? '').toString().trim();
    final submittedAt = _formatDate(data['submittedAt']);

    final accent = isFlagged
        ? t.orange
        : rating == 3
        ? t.cobalt
        : t.lime;

    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      stripeColor: accent,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TerminalMonogramTile(name: clientName, accent: accent, size: 36),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      clientName.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.display(
                        size: 15,
                        weight: FontWeight.w800,
                        color: t.text,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'WORKER: ${workerName.toUpperCase()}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.mono(
                        size: 9.5,
                        weight: FontWeight.w600,
                        color: t.muted,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: _RatingBlocks(rating: rating, accent: accent),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              TerminalStatusChip(
                label: serviceName,
                color: accent,
                fontSize: 9.5,
              ),
              if (isFlagged)
                TerminalStatusChip(
                  label: 'FLAGGED',
                  color: t.orange,
                  filled: true,
                  fontSize: 9.5,
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            comments.isNotEmpty ? comments : 'No additional comments provided.',
            style: comments.isNotEmpty
                ? t.display(
                    size: 13.5,
                    weight: FontWeight.w600,
                    color: t.text,
                    height: 1.4,
                  )
                : t.mono(
                    size: 11,
                    weight: FontWeight.w500,
                    color: t.muted,
                    height: 1.35,
                  ),
          ),
          const SizedBox(height: 12),
          Divider(color: t.line, height: 1, thickness: 1),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  submittedAt,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t
                      .mono(
                        size: 10.5,
                        weight: FontWeight.w700,
                        color: t.muted,
                        letterSpacing: 0.5,
                      )
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ),
              const SizedBox(width: 10),
              if (isReviewed)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: t.primaryContainer,
                    border: Border.all(color: t.lime, width: 1),
                  ),
                  child: Text(
                    'REVIEWED',
                    style: t.mono(
                      size: 10,
                      weight: FontWeight.w800,
                      color: t.onPrimaryContainer,
                      letterSpacing: 0.7,
                    ),
                  ),
                )
              else
                Material(
                  color: isFlagged ? t.panel : t.lime,
                  child: InkWell(
                    onTap: onMarkReviewed,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: isFlagged ? t.line : t.lime,
                          width: 1,
                        ),
                      ),
                      child: Text(
                        'MARK REVIEWED',
                        style: t.mono(
                          size: 10,
                          weight: FontWeight.w800,
                          color: isFlagged ? t.text : t.onPrimary,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RatingBlocks extends StatelessWidget {
  final int rating;
  final Color accent;

  const _RatingBlocks({required this.rating, required this.accent});

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return Semantics(
      label: '$rating out of 5 rating',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 5; i++) ...[
            if (i > 0) const SizedBox(width: 3),
            Container(width: 9, height: 9, color: i < rating ? accent : t.line),
          ],
        ],
      ),
    );
  }
}

final _objectIdPattern = RegExp(r'^[a-fA-F0-9]{24}$');

String _displayPersonName(dynamic raw, {required String fallback}) {
  final text = (raw ?? '').toString().trim();
  if (text.isEmpty || text.contains('@') || _objectIdPattern.hasMatch(text)) {
    return fallback;
  }
  return text;
}

int _asInt(dynamic value) {
  if (value is int) return value;
  if (value is double) return value.round();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

String _formatDate(dynamic value) {
  final raw = value?.toString();
  if (raw == null || raw.trim().isEmpty) return 'DATE UNKNOWN';
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) return raw.toUpperCase();
  return DateFormat('dd MMM • HH:mm').format(parsed.toLocal()).toUpperCase();
}
