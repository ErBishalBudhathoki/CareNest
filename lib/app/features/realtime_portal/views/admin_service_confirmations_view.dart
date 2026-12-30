import 'package:carenest/app/core/providers/app_providers.dart';
import 'package:carenest/app/features/client_portal/models/client_portal_models.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/realtime_portal/utils/client_identity.dart';
import 'package:carenest/app/features/realtime_portal/widgets/portal_widgets.dart';
import 'package:carenest/app/features/realtime_portal/widgets/verification_insights_sheet.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

export 'package:carenest/app/features/realtime_portal/widgets/verification_insights_sheet.dart'
    show serviceConfirmationDetailsProvider;

/// Provider to fetch completed service history for a client.
final adminClientServiceHistoryProvider = FutureProvider.family
    .autoDispose<List<ServiceHistory>, String>((ref, clientId) async {
      final api = ref.read(apiMethodProvider);
      final response = await api.getServiceHistory(clientId: clientId);
      if (response['success'] == true && response['data'] is List) {
        final rawList = response['data'] as List;
        return rawList.map((item) => ServiceHistory.fromJson(item)).toList();
      }
      return [];
    });

class AdminServiceConfirmationsView extends ConsumerWidget {
  final String clientId;
  final String clientName;
  final String? clientEmail;

  const AdminServiceConfirmationsView({
    super.key,
    required this.clientId,
    required this.clientName,
    this.clientEmail,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = TerminalTheme.forContext(context);
    final historyState = ref.watch(adminClientServiceHistoryProvider(clientId));
    final clientIdentifier = resolveClientIdentifier(
      ref,
      clientId: clientId,
      clientEmail: clientEmail,
      fallbackName: clientName,
    );

    return Scaffold(
      backgroundColor: t.bg,
      appBar: PortalAppBar(
        title: 'Confirmation Ledger',
        actions: [
          IconButton(
            onPressed: () =>
                ref.invalidate(adminClientServiceHistoryProvider(clientId)),
            icon: Icon(Icons.refresh_rounded, color: t.onPrimary),
            tooltip: 'Refresh Ledger',
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
            child: PortalContextStrip(
              label: 'Active Client',
              title: clientName,
              subtitle: clientIdentifier,
              trailingTag: 'NDIS PLAN',
            ),
          ),
          Expanded(
            child: historyState.when(
              loading: () => const Center(child: BauhausLoadingState()),
              error: (error, _) => Center(
                child: BauhausErrorState(
                  title: 'Unable to Load Ledger',
                  message: error.toString(),
                  onRetry: () => ref.invalidate(
                    adminClientServiceHistoryProvider(clientId),
                  ),
                ),
              ),
              data: (history) {
                if (history.isEmpty) {
                  return const Center(
                    child: BauhausEmptyState(
                      title: 'No Completed Shifts Yet',
                      message:
                          'Confirmations will appear here once the client submits feedback for a completed shift.',
                    ),
                  );
                }

                final verifiedCount = history.where((s) => s.rating > 0).length;
                final pendingCount = history.length - verifiedCount;
                final rated = history.where((s) => s.rating > 0).toList();
                final avgRating = rated.isEmpty
                    ? '—'
                    : (rated.fold<int>(0, (sum, s) => sum + s.rating) /
                              rated.length)
                          .toStringAsFixed(1);

                return RefreshIndicator(
                  color: t.lime,
                  backgroundColor: t.panel,
                  onRefresh: () async {
                    ref.invalidate(adminClientServiceHistoryProvider(clientId));
                    await ref.read(
                      adminClientServiceHistoryProvider(clientId).future,
                    );
                  },
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: PortalKpiTile(
                              label: 'Total',
                              value: history.length.toString(),
                              accent: t.line,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: PortalKpiTile(
                              label: 'Verified',
                              value: verifiedCount.toString(),
                              accent: t.lime,
                              valueColor: t.lime,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: PortalKpiTile(
                              label: 'Pending',
                              value: pendingCount.toString(),
                              accent: pendingCount > 0 ? t.orange : t.line,
                              valueColor: pendingCount > 0 ? t.orange : t.text,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: PortalKpiTile(
                              label: 'Rating',
                              value: avgRating,
                              accent: t.lime,
                              valueColor: t.lime,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      PortalSectionBar(
                        title: 'Completed Shifts & Verifications',
                        accent: t.lime,
                      ),
                      const SizedBox(height: 10),
                      for (final service in history) ...[
                        _AdminServiceHistoryCard(service: service),
                        const SizedBox(height: 10),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminServiceHistoryCard extends StatelessWidget {
  final ServiceHistory service;

  const _AdminServiceHistoryCard({required this.service});

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final hasVerification = service.rating > 0;
    final accent = hasVerification ? t.lime : t.orange;

    return Container(
      decoration: BoxDecoration(
        color: t.card,
        border: Border.all(color: t.line, width: 1),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 4, color: accent),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: t.panel,
                            border: Border.all(color: t.line, width: 1),
                          ),
                          child: Text(
                            service.date.toUpperCase(),
                            style: t
                                .mono(
                                  size: 10,
                                  weight: FontWeight.w700,
                                  color: t.text,
                                )
                                .copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                          ),
                        ),
                        PortalStatusChip(
                          label: hasVerification
                              ? 'VERIFIED'
                              : 'PENDING CLIENT',
                          color: accent,
                          fontSize: 9,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      service.serviceName.toUpperCase(),
                      style: t.display(
                        size: 15,
                        weight: FontWeight.w800,
                        color: t.text,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${service.startTime} - ${service.endTime} • Worker: ${service.workerName}',
                      style: t.mono(
                        size: 10,
                        weight: FontWeight.w600,
                        color: t.muted,
                      ),
                    ),
                    if (hasVerification ||
                        (service.feedback != null &&
                            service.feedback!.trim().isNotEmpty)) ...[
                      const SizedBox(height: 10),
                      Divider(color: t.line, height: 1),
                      const SizedBox(height: 8),
                    ],
                    if (hasVerification) ...[
                      Row(
                        children: List.generate(
                          5,
                          (index) => Padding(
                            padding: const EdgeInsets.only(right: 2),
                            child: Icon(
                              index < service.rating
                                  ? Icons.star
                                  : Icons.star_border,
                              size: 16,
                              color: index < service.rating
                                  ? t.orange
                                  : t.muted,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                    ],
                    if (service.feedback != null &&
                        service.feedback!.trim().isNotEmpty)
                      Text(
                        '"${service.feedback!.trim()}"',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: t.display(
                          size: 12,
                          weight: FontWeight.w500,
                          color: t.text,
                          fontStyle: FontStyle.italic,
                          height: 1.35,
                        ),
                      ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: PortalButton(
                        label: hasVerification
                            ? 'INSPECT VERIFICATION'
                            : 'VIEW DETAILS',
                        height: 40,
                        background: hasVerification ? t.lime : null,
                        outlined: !hasVerification,
                        borderColor: hasVerification ? t.lime : t.line,
                        foreground: hasVerification ? t.onPrimary : t.text,
                        onPressed: () => showVerificationInsightsSheet(
                          context,
                          appointmentId: service.serviceId,
                          workerName: service.workerName,
                          serviceName: service.serviceName,
                          dateLabel: service.date,
                          timeRange:
                              '${service.startTime} - ${service.endTime}',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
