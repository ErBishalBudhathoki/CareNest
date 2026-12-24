import 'package:carenest/app/core/providers/app_providers.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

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

class AdminFeedbackFeedView extends ConsumerWidget {
  const AdminFeedbackFeedView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final feedbackState = ref.watch(adminFeedbackFeedProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(
          'Client Feedback',
          style: TerminalTheme.textTheme(context).titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: Theme.of(context).colorScheme.onPrimary,
            letterSpacing: 1.1,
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
        actions: [
          IconButton(
            onPressed: () => ref.invalidate(adminFeedbackFeedProvider),
            icon: Icon(
              Icons.refresh,
              color: Theme.of(context).colorScheme.onPrimary,
            ),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: feedbackState.when(
        loading: () => const Center(child: BauhausLoadingState()),
        error: (error, _) => Center(
          child: BauhausErrorState(
            title: 'Unable to Load Feedback',
            message: error.toString(),
            onRetry: () => ref.invalidate(adminFeedbackFeedProvider),
          ),
        ),
        data: (feedbacks) {
          if (feedbacks.isEmpty) {
            return const Center(
              child: BauhausEmptyState(
                title: 'No Feedback Yet',
                message: 'Client feedback will appear here once submitted.',
              ),
            );
          }

          return RefreshIndicator(
            color: TerminalTheme.primary,
            backgroundColor: Theme.of(context).colorScheme.surface,
            onRefresh: () async {
              ref.invalidate(adminFeedbackFeedProvider);
              await ref.read(adminFeedbackFeedProvider.future);
            },
            child: ListView.separated(
              padding: const EdgeInsets.all(BauhausDesign.space4),
              itemCount: feedbacks.length + 1,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: BauhausDesign.space4),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return const BauhausSectionHeader(
                    title: 'LATEST FEEDBACK',
                    subtitle: 'Service ratings and client comments',
                  );
                }

                final feedback = feedbacks[index - 1];
                return _FeedbackCard(data: feedback);
              },
            ),
          );
        },
      ),
    );
  }
}

class _FeedbackCard extends StatelessWidget {
  final Map<String, dynamic> data;

  const _FeedbackCard({required this.data});

  @override
  Widget build(BuildContext context) {
    final serviceName = (data['serviceName'] ?? 'Service').toString();
    final workerName = (data['workerName'] ?? 'Unknown Worker').toString();
    final clientName = (data['clientName'] ?? 'Client').toString();
    final rating = _asInt(data['rating']);
    final comments = (data['comments'] ?? '').toString().trim();
    final submittedAt = _formatDate(data['submittedAt']);

    return BauhausCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(BauhausDesign.space2),
                decoration: BoxDecoration(
                  color: TerminalTheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(BauhausDesign.radiusSm),
                  border: Border.all(
                    color: TerminalTheme.primary.withValues(alpha: 0.3),
                  ),
                ),
                child: Icon(
                  Icons.rate_review_outlined,
                  color: TerminalTheme.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: BauhausDesign.space3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      serviceName,
                      style: TerminalTheme.textTheme(
                        context,
                      ).labelLarge?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: BauhausDesign.space1),
                    Text(
                      'Client: $clientName',
                      style: TerminalTheme.textTheme(context).bodySmall
                          ?.copyWith(
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
              _RatingPill(rating: rating),
            ],
          ),
          const SizedBox(height: BauhausDesign.space3),
          Text(
            'Worker: $workerName',
            style: TerminalTheme.textTheme(context).bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: BauhausDesign.space2),
          if (comments.isNotEmpty)
            Text(
              comments,
              style: TerminalTheme.textTheme(context).bodyMedium,
            )
          else
            Text(
              'No additional comments provided.',
              style: TerminalTheme.textTheme(context).bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          const SizedBox(height: BauhausDesign.space3),
          Text(
            submittedAt,
            style: TerminalTheme.textTheme(context).labelSmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _RatingPill extends StatelessWidget {
  final int rating;

  const _RatingPill({required this.rating});

  @override
  Widget build(BuildContext context) {
    final safeRating = rating.clamp(0, 5);
    final color = safeRating >= 4
        ? TerminalTheme.success
        : safeRating >= 3
        ? TerminalTheme.warning
        : TerminalTheme.error;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: BauhausDesign.space2,
        vertical: BauhausDesign.space1,
      ),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(BauhausDesign.radiusXs),
      ),
      child: Row(
        children: [
          Icon(
            Icons.star,
            size: 14,
            color: Theme.of(context).colorScheme.surface,
          ),
          const SizedBox(width: BauhausDesign.space1),
          Text(
            safeRating.toString(),
            style: TerminalTheme.textTheme(context).labelSmall?.copyWith(
              color: Theme.of(context).colorScheme.surface,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

int _asInt(dynamic value) {
  if (value is int) return value;
  if (value is double) return value.round();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

String _formatDate(dynamic value) {
  final raw = value?.toString();
  if (raw == null || raw.trim().isEmpty) return 'Submitted date unknown';
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) return raw;
  return DateFormat('dd/MM/yyyy, h:mm a').format(parsed.toLocal());
}
