import 'package:carenest/app/core/providers/app_providers.dart';
import 'package:carenest/app/features/client_portal/models/client_portal_models.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/realtime_portal/utils/client_identity.dart';
import 'package:carenest/app/features/realtime_portal/widgets/portal_widgets.dart';
import 'package:carenest/app/features/realtime_portal/widgets/verification_insights_sheet.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class TimelineAppointment {
  final String id;
  final String title;
  final String subtitle;
  final String time;
  final String status;
  final bool isActive;
  final String details;

  TimelineAppointment({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.time,
    required this.status,
    required this.isActive,
    required this.details,
  });
}

/// Dynamic provider that loads and merges active appointments and completed
/// history for the chronological timeline.
final timelineAppointmentsProvider = FutureProvider.family
    .autoDispose<List<TimelineAppointment>, String>((ref, clientId) async {
      final api = ref.read(apiMethodProvider);
      final List<TimelineAppointment> list = [];

      // 1. Today's active appointments from client portal dashboard data
      try {
        final dashboardResponse = await api.getClientDashboard(
          clientId: clientId,
        );
        if (dashboardResponse['success'] == true &&
            dashboardResponse['data'] != null) {
          final rawAppointments =
              dashboardResponse['data']['todayAppointments'] as List?;
          if (rawAppointments != null) {
            for (final item in rawAppointments) {
              final apt = TodayAppointment.fromJson(
                Map<String, dynamic>.from(item),
              );
              list.add(
                TimelineAppointment(
                  id: apt.appointmentId,
                  title: apt.serviceName,
                  subtitle: 'Worker: ${apt.workerName}',
                  time: '${apt.startTime} - ${apt.endTime}',
                  status: apt.status.toUpperCase(),
                  isActive: true,
                  details: apt.eta != null
                      ? 'ETA: ${apt.eta}'
                      : 'Active Service Shift',
                ),
              );
            }
          }
        }
      } catch (e) {
        debugPrint('Error loading active appointments: $e');
      }

      // 2. Past completed appointments from service history data
      try {
        final historyResponse = await api.getServiceHistory(clientId: clientId);
        if (historyResponse['success'] == true &&
            historyResponse['data'] is List) {
          final rawHistory = historyResponse['data'] as List;
          for (final item in rawHistory) {
            final service = ServiceHistory.fromJson(
              Map<String, dynamic>.from(item),
            );
            list.add(
              TimelineAppointment(
                id: service.serviceId,
                title: service.serviceName,
                subtitle: 'Worker: ${service.workerName}',
                time:
                    '${service.date} • ${service.startTime} - ${service.endTime}',
                status: 'COMPLETED',
                isActive: false,
                details:
                    service.feedback != null && service.feedback!.isNotEmpty
                    ? '"${service.feedback}"'
                    : 'Service completed successfully',
              ),
            );
          }
        }
      } catch (e) {
        debugPrint('Error loading completed appointments: $e');
      }

      return list;
    });

class AppointmentTimelineView extends ConsumerStatefulWidget {
  final String? clientId;
  final String? clientName;
  final String? clientEmail;

  const AppointmentTimelineView({
    super.key,
    this.clientId,
    this.clientName,
    this.clientEmail,
  });

  @override
  ConsumerState<AppointmentTimelineView> createState() =>
      _AppointmentTimelineViewState();
}

class _AppointmentTimelineViewState
    extends ConsumerState<AppointmentTimelineView> {
  // 0 = ALL, 1 = ACTIVE, 2 = COMPLETED
  int _filterIndex = 0;

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final args =
        ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    final resolvedClientId =
        widget.clientId ?? args?['clientId'] as String? ?? 'client_123';
    final resolvedClientName =
        widget.clientName ?? args?['clientName'] as String? ?? 'Client';
    final resolvedClientEmail =
        widget.clientEmail ?? args?['clientEmail'] as String?;

    final timelineState = ref.watch(
      timelineAppointmentsProvider(resolvedClientId),
    );
    final clientIdentifier = resolveClientIdentifier(
      ref,
      clientId: resolvedClientId,
      clientEmail: resolvedClientEmail,
      fallbackName: resolvedClientName,
    );

    return Scaffold(
      backgroundColor: t.bg,
      appBar: PortalAppBar(
        title: 'Appointment Timeline',
        actions: [
          IconButton(
            onPressed: () =>
                ref.invalidate(timelineAppointmentsProvider(resolvedClientId)),
            icon: Icon(Icons.refresh_rounded, color: t.onPrimary),
            tooltip: 'Refresh Timeline',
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
              title: resolvedClientName,
              subtitle: clientIdentifier,
              trailingTag: 'NDIS PLAN',
            ),
          ),
          Expanded(
            child: timelineState.when(
              loading: () => const Center(child: BauhausLoadingState()),
              error: (err, _) => Center(
                child: BauhausErrorState(
                  title: 'Timeline Error',
                  message: err.toString(),
                  onRetry: () => ref.invalidate(
                    timelineAppointmentsProvider(resolvedClientId),
                  ),
                ),
              ),
              data: (appointments) {
                if (appointments.isEmpty) {
                  return const Center(
                    child: BauhausEmptyState(
                      title: 'Timeline Empty',
                      message:
                          'No appointments (active or completed) exist for this client.',
                      icon: Icons.timeline_rounded,
                    ),
                  );
                }

                final activeCount = appointments
                    .where((a) => a.isActive && a.status != 'COMPLETED')
                    .length;
                final completedCount = appointments
                    .where((a) => a.status == 'COMPLETED')
                    .length;

                final filtered = appointments.where((apt) {
                  if (_filterIndex == 1) {
                    return apt.isActive && apt.status != 'COMPLETED';
                  }
                  if (_filterIndex == 2) return apt.status == 'COMPLETED';
                  return true;
                }).toList();

                return RefreshIndicator(
                  color: t.lime,
                  backgroundColor: t.panel,
                  onRefresh: () async {
                    ref.invalidate(
                      timelineAppointmentsProvider(resolvedClientId),
                    );
                    await ref.read(
                      timelineAppointmentsProvider(resolvedClientId).future,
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
                              label: 'Active',
                              value: activeCount.toString(),
                              accent: t.cobalt,
                              valueColor: t.cobalt,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: PortalKpiTile(
                              label: 'Completed',
                              value: completedCount.toString(),
                              accent: t.lime,
                              valueColor: t.lime,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: PortalKpiTile(
                              label: 'Total',
                              value: appointments.length.toString(),
                              accent: t.line,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      PortalFilterChipBar(
                        labels: const ['ALL', 'ACTIVE', 'COMPLETED'],
                        selectedIndex: _filterIndex,
                        onSelected: (idx) => setState(() => _filterIndex = idx),
                      ),
                      const SizedBox(height: 16),
                      PortalSectionBar(
                        title: 'Chronological Ledger',
                        trailing: '${filtered.length} SHIFTS',
                        accent: t.cobalt,
                      ),
                      const SizedBox(height: 12),
                      if (filtered.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: t.card,
                            border: Border.all(color: t.line, width: 1),
                          ),
                          child: Text(
                            'No shifts match this filter.',
                            textAlign: TextAlign.center,
                            style: t.mono(size: 11, color: t.muted),
                          ),
                        )
                      else
                        for (var i = 0; i < filtered.length; i++)
                          _buildTimelineNode(
                            t,
                            filtered[i],
                            isLast: i == filtered.length - 1,
                          ),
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

  Color _statusAccent(TerminalThemeContext t, TimelineAppointment apt) {
    final status = apt.status.toUpperCase();
    if (status == 'COMPLETED') return t.lime;
    if (status == 'SCHEDULED' || status == 'PENDING') return t.orange;
    return apt.isActive ? t.cobalt : t.muted;
  }

  Widget _buildTimelineNode(
    TerminalThemeContext t,
    TimelineAppointment apt, {
    required bool isLast,
  }) {
    final accent = _statusAccent(t, apt);
    final isCompleted = apt.status == 'COMPLETED';

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Vertical spine + square status node
          SizedBox(
            width: 18,
            child: Column(
              children: [
                const SizedBox(height: 14),
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: accent,
                    border: Border.all(color: t.bg, width: 1),
                  ),
                ),
                if (!isLast)
                  Expanded(child: Container(width: 2, color: t.line)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              margin: const EdgeInsets.only(bottom: 12),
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
                              children: [
                                Expanded(
                                  child: Text(
                                    apt.time,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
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
                                const SizedBox(width: 8),
                                PortalStatusChip(
                                  label: apt.status,
                                  color: accent,
                                  filled: true,
                                  fontSize: 9,
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              apt.title.toUpperCase(),
                              style: t.display(
                                size: 15,
                                weight: FontWeight.w800,
                                color: t.text,
                                letterSpacing: 0.3,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              apt.subtitle,
                              style: t.mono(
                                size: 11,
                                weight: FontWeight.w600,
                                color: t.muted,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Divider(color: t.line, height: 1),
                            const SizedBox(height: 8),
                            Text(
                              apt.details,
                              style: t.display(
                                size: 12,
                                weight: FontWeight.w500,
                                color: t.text,
                                fontStyle:
                                    isCompleted && apt.details.startsWith('"')
                                    ? FontStyle.italic
                                    : FontStyle.normal,
                              ),
                            ),
                            if (isCompleted) ...[
                              const SizedBox(height: 12),
                              PortalButton(
                                label: 'VIEW AUDIT DETAILS →',
                                height: 40,
                                background: t.lime,
                                onPressed: () =>
                                    _inspectServiceConfirmation(context, apt),
                              ),
                            ],
                          ],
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
    );
  }

  void _inspectServiceConfirmation(
    BuildContext context,
    TimelineAppointment apt,
  ) {
    final parts = apt.time.split(' • ');
    final dateLabel = parts.first.trim();
    final timeRange = parts.length > 1 ? parts.last.trim() : apt.time;
    final workerName = apt.subtitle.replaceFirst('Worker: ', '').trim();

    showVerificationInsightsSheet(
      context,
      appointmentId: apt.id,
      workerName: workerName.isNotEmpty ? workerName : 'Worker',
      serviceName: apt.title,
      dateLabel: dateLabel,
      timeRange: timeRange,
    );
  }
}
