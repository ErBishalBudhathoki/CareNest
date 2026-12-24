import 'package:carenest/app/core/providers/app_providers.dart';
import 'package:carenest/app/features/client_portal/models/client_portal_models.dart';
import 'package:carenest/app/features/realtime_portal/views/admin_service_confirmations_view.dart';
import 'package:carenest/app/features/realtime_portal/utils/client_identity.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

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

/// Dynamic provider that loads and merges active appointments and completed history for the timeline
final timelineAppointmentsProvider = FutureProvider.family
    .autoDispose<List<TimelineAppointment>, String>((ref, clientId) async {
      final api = ref.read(apiMethodProvider);
      final List<TimelineAppointment> list = [];

      // 1. Get today's active appointments from client portal dashboard data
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

      // 2. Get past completed appointments from service history data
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
                    ? 'Feedback quote: "${service.feedback}"'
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

class AppointmentTimelineView extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final args =
        ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    final resolvedClientId =
        clientId ?? args?['clientId'] as String? ?? 'client_123';
    final resolvedClientName =
        clientName ?? args?['clientName'] as String? ?? 'Client';
    final resolvedClientEmail =
        clientEmail ?? args?['clientEmail'] as String?;

    final timelineState = ref.watch(
      timelineAppointmentsProvider(resolvedClientId),
    );
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        backgroundColor: TerminalTheme.primary, // Standardized: Bauhaus primary
        elevation: 0,
        centerTitle: true,
        shape: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.onSurface,
            width: 2,
          ),
        ),
        title: Text(
          'CLIENT APPOINTMENT TIMELINE',
          style: GoogleFonts.oswald(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: Theme.of(context).colorScheme.onPrimary,
            letterSpacing: 1.1,
          ),
        ),
        foregroundColor: Theme.of(
          context,
        ).colorScheme.onPrimary, // Standardized
        systemOverlayStyle: SystemUiOverlayStyle.light,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: Theme.of(context).colorScheme.onPrimary,
            size: 24,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            onPressed: () =>
                ref.invalidate(timelineAppointmentsProvider(resolvedClientId)),
            icon: Icon(
              Icons.refresh,
              color: Theme.of(context).colorScheme.onPrimary,
            ),
            tooltip: 'Refresh Timeline',
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Client context strip
          _buildClientContextStrip(
            context,
            ref,
            resolvedClientName,
            resolvedClientId,
            resolvedClientEmail,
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

                return ListView.separated(
                  padding: const EdgeInsets.all(BauhausDesign.space5),
                  itemCount: appointments.length + 1,
                  separatorBuilder: (_, _) =>
                      SizedBox(height: BauhausDesign.space4),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return const BauhausSectionHeader(
                        title: 'CHRONOLOGICAL TIMELINE LEDGER',
                        subtitle:
                            'Visual history of scheduled, ongoing, and completed service interactions.',
                      );
                    }

                    final appointment = appointments[index - 1];
                    return _buildTimelineNode(
                      context,
                      ref,
                      appointment,
                      index == appointments.length,
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildClientContextStrip(
    BuildContext context,
    WidgetRef ref,
    String resolvedClientName,
    String resolvedClientId,
    String? resolvedClientEmail,
  ) {
    final clientIdentifier = resolveClientIdentifier(
      ref,
      clientId: resolvedClientId,
      clientEmail: resolvedClientEmail,
      fallbackName: resolvedClientName,
    );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(BauhausDesign.space4),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.outline,
            width: BauhausDesign.borderThick,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ACTIVE CLIENT',
            style: TerminalTheme.neoMonoStyle(
              context,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 4),
          Text(
            resolvedClientName,
            style: GoogleFonts.oswald(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: TerminalTheme.primary,
              letterSpacing: 0.5,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Client: $clientIdentifier',
            style: GoogleFonts.shareTechMono(
              fontSize: 11,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineNode(
    BuildContext context,
    WidgetRef ref,
    TimelineAppointment apt,
    bool isLast,
  ) {
    final color = apt.isActive
        ? (apt.status == 'COMPLETED'
              ? TerminalTheme.success
              : BauhausDesign.primaryBlue)
        : Theme.of(context).colorScheme.outline;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Vertical timeline line and dot
          Column(
            children: [
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: color,
                  border: Border.all(
                    color: Theme.of(context).colorScheme.outline,
                    width: 2,
                  ),
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2.5,
                    color: Theme.of(context).colorScheme.outline,
                  ),
                ),
            ],
          ),
          SizedBox(width: BauhausDesign.space4),

          // Timeline node content card
          Expanded(
            child: Container(
              margin: const EdgeInsets.only(bottom: BauhausDesign.space4),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                border: Border.all(
                  color: Theme.of(context).colorScheme.outline,
                  width: 2,
                ),
                boxShadow: const [BauhausDesign.shadowHardSm],
              ),
              child: Padding(
                padding: const EdgeInsets.all(BauhausDesign.space4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          apt.time,
                          style: GoogleFonts.shareTechMono(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.12),
                            border: Border.all(color: color, width: 1.5),
                          ),
                          child: Text(
                            apt.status,
                            style: TerminalTheme.neoMonoStyle(
                              context,
                              color: color,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: BauhausDesign.space2),
                    Text(
                      apt.title.toUpperCase(),
                      style: GoogleFonts.oswald(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Theme.of(context).colorScheme.onSurface,
                        letterSpacing: 0.5,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      apt.subtitle,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    SizedBox(height: BauhausDesign.space2),
                    Text(
                      apt.details,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (apt.status == 'COMPLETED') ...[
                      SizedBox(height: BauhausDesign.space4),
                      Row(
                        children: [
                          Expanded(
                            child: BauhausActionButton(
                              onPressed: () => _inspectServiceConfirmation(
                                context,
                                ref,
                                apt,
                              ),
                              text: 'VIEW AUDIT DETAILS',
                              icon: Icons.assignment_turned_in_outlined,
                              variant: BauhausActionVariant.primary,
                              isSmall: true,
                            ),
                          ),
                        ],
                      ),
                    ],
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
    WidgetRef ref,
    TimelineAppointment apt,
  ) {
    // Instantiate a fallback ServiceHistory wrapper for _AdminServiceHistoryCard compatibility
    final serviceHist = ServiceHistory(
      serviceId: apt.id,
      workerName: apt.subtitle.replaceAll('Worker: ', ''),
      serviceName: apt.title,
      date: apt.time.split(' • ').first,
      startTime: apt.time.split(' • ').last.split(' - ').first,
      endTime: apt.time.split(' • ').last.split(' - ').last,
      rating: 5,
    );

    // Reuse the exact verification bottom sheet defined in AdminServiceConfirmationsView!
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(BauhausDesign.radiusLg),
        ),
      ),
      builder: (context) => Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        child: Consumer(
          builder: (context, ref, _) {
            final detailState = ref.watch(
              serviceConfirmationDetailsProvider(apt.id),
            );

            return detailState.when(
              loading: () => SizedBox(
                height: 300,
                child: Center(child: BauhausLoadingState()),
              ),
              error: (error, _) => SizedBox(
                height: 300,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(BauhausDesign.space6),
                    child: Text(
                      'No submission record found: $error',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: BauhausDesign.fontMd,
                        fontWeight: FontWeight.w800,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
              data: (confirmation) {
                if (confirmation == null) {
                  return SizedBox(
                    height: 300,
                    child: Center(
                      child: Text(
                        'Detailed confirmation data is pending client submission.',
                        style: GoogleFonts.inter(
                          fontSize: BauhausDesign.fontMd,
                          fontWeight: FontWeight.w800,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  );
                }

                return SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Drag handle
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          margin: const EdgeInsets.symmetric(
                            vertical: BauhausDesign.space3,
                          ),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.outline,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          BauhausDesign.space5,
                          0,
                          BauhausDesign.space5,
                          BauhausDesign.space4,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'VERIFICATION INSIGHTS',
                              style: GoogleFonts.oswald(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: TerminalTheme.primary,
                                letterSpacing: 1.1,
                              ),
                            ),
                            IconButton(
                              icon: Icon(
                                Icons.close_rounded,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                              onPressed: () => Navigator.pop(context),
                            ),
                          ],
                        ),
                      ),
                      Divider(
                        color: Theme.of(context).colorScheme.outline,
                        height: 1.5,
                        thickness: 1.5,
                      ),

                      Padding(
                        padding: const EdgeInsets.all(BauhausDesign.space5),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: RichText(
                                text: TextSpan(
                                  style: GoogleFonts.inter(
                                    fontSize: 14,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurface,
                                  ),
                                  children: [
                                    TextSpan(
                                      text: 'Worker: ',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                    TextSpan(
                                      text: serviceHist.workerName,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: RichText(
                                text: TextSpan(
                                  style: GoogleFonts.inter(
                                    fontSize: 14,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurface,
                                  ),
                                  children: [
                                    TextSpan(
                                      text: 'Service: ',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                    TextSpan(
                                      text: serviceHist.serviceName,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: RichText(
                                text: TextSpan(
                                  style: GoogleFonts.inter(
                                    fontSize: 14,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurface,
                                  ),
                                  children: [
                                    TextSpan(
                                      text: 'Date/Time: ',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                    TextSpan(
                                      text:
                                          '${serviceHist.date} • ${serviceHist.startTime} - ${serviceHist.endTime}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            SizedBox(height: BauhausDesign.space4),

                            // Rating Section
                            Text(
                              'CLIENT RATING',
                              style: TerminalTheme.neoMonoStyle(
                                context,
                                fontWeight: FontWeight.w800,
                                fontSize: 11,
                              ),
                            ),
                            SizedBox(height: BauhausDesign.space2),
                            Container(
                              padding: const EdgeInsets.all(
                                BauhausDesign.space4,
                              ),
                              decoration: BauhausDesign.cardDecorationFor(
                                context,
                              ),
                              width: double.infinity,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: List.generate(
                                      5,
                                      (index) => Icon(
                                        index < (confirmation.rating ?? 0)
                                            ? Icons.star
                                            : Icons.star_border,
                                        size: 28,
                                        color: TerminalTheme.accent,
                                      ),
                                    ),
                                  ),
                                  if (confirmation.feedback != null &&
                                      confirmation.feedback!.isNotEmpty) ...[
                                    SizedBox(height: BauhausDesign.space3),
                                    Text(
                                      '"${confirmation.feedback}"',
                                      style: GoogleFonts.inter(
                                        fontSize: BauhausDesign.fontMd,
                                        fontStyle: FontStyle.italic,
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onSurface,
                                        height: 1.4,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            SizedBox(height: BauhausDesign.space5),

                            // Checklist Section
                            Text(
                              'COMPLETED TASK CHECKLIST',
                              style: TerminalTheme.neoMonoStyle(
                                context,
                                fontWeight: FontWeight.w800,
                                fontSize: 11,
                              ),
                            ),
                            SizedBox(height: BauhausDesign.space2),
                            if (confirmation.checklist == null ||
                                confirmation.checklist!.isEmpty)
                              Text(
                                'No tasks configured for this shift.',
                                style: GoogleFonts.inter(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                              )
                            else
                              Container(
                                decoration: BoxDecoration(
                                  color: Theme.of(context).colorScheme.surface,
                                  border: Border.all(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.outline,
                                    width: 2,
                                  ),
                                ),
                                child: ListView.separated(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: confirmation.checklist!.length,
                                  separatorBuilder: (_, _) => Divider(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.outline,
                                    height: 1,
                                  ),
                                  itemBuilder: (context, idx) {
                                    final item = confirmation.checklist![idx];
                                    final completed = item.completed ?? false;
                                    return ListTile(
                                      leading: Icon(
                                        completed
                                            ? Icons.check_box_outlined
                                            : Icons.check_box_outline_blank,
                                        color: completed
                                            ? TerminalTheme.success
                                            : Theme.of(
                                                context,
                                              ).colorScheme.onSurfaceVariant,
                                      ),
                                      title: Text(
                                        item.item,
                                        style: GoogleFonts.inter(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 14,
                                          decoration: completed
                                              ? TextDecoration.lineThrough
                                              : null,
                                          color: completed
                                              ? Theme.of(
                                                  context,
                                                ).colorScheme.onSurfaceVariant
                                              : Theme.of(
                                                  context,
                                                ).colorScheme.onSurface,
                                        ),
                                      ),
                                      trailing: item.required
                                          ? Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 6,
                                                    vertical: 2,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: BauhausDesign.primaryBlue
                                                    .withValues(alpha: 0.1),
                                                border: Border.all(
                                                  color:
                                                      BauhausDesign.primaryBlue,
                                                  width: 1,
                                                ),
                                              ),
                                              child: Text(
                                                'REQ',
                                                style:
                                                    GoogleFonts.shareTechMono(
                                                      fontSize: 9,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color: BauhausDesign
                                                          .primaryBlue,
                                                    ),
                                              ),
                                            )
                                          : null,
                                    );
                                  },
                                ),
                              ),
                            SizedBox(height: BauhausDesign.space5),

                            // Signature Section
                            Text(
                              'DIGITAL SIGNATURE VERIFICATION',
                              style: TerminalTheme.neoMonoStyle(
                                context,
                                fontWeight: FontWeight.w800,
                                fontSize: 11,
                              ),
                            ),
                            SizedBox(height: BauhausDesign.space2),
                            Container(
                              padding: const EdgeInsets.all(
                                BauhausDesign.space4,
                              ),
                              decoration: BauhausDesign.cardDecorationFor(
                                context,
                              ),
                              width: double.infinity,
                              height: 120,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.draw_rounded,
                                    size: 36,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurface,
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    'ELECTRONIC SIGNATURE SECURED',
                                    style: GoogleFonts.shareTechMono(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: TerminalTheme.success,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Signature ID: ${confirmation.signatureId} • Secured: ${DateFormat('dd/MM/yyyy HH:mm').format(confirmation.timestamp)}',
                                    style: GoogleFonts.shareTechMono(
                                      fontSize: 9,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: BauhausDesign.space5),

                            // Incidents Section (if any)
                            if (confirmation.incidents != null &&
                                confirmation.incidents!.isNotEmpty) ...[
                              Text(
                                'SHIFTS ALERTS / INCIDENTS',
                                style: TerminalTheme.neoMonoStyle(
                                  context,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11,
                                  color: TerminalTheme.warning,
                                ),
                              ),
                              SizedBox(height: BauhausDesign.space2),
                              ...confirmation.incidents!.map(
                                (incident) => Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.all(
                                    BauhausDesign.space4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: TerminalTheme.warning.withValues(
                                      alpha: 0.1,
                                    ),
                                    border: Border.all(
                                      color: TerminalTheme.warning,
                                      width: 2,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.warning_amber_rounded,
                                            color: TerminalTheme.warning,
                                          ),
                                          SizedBox(width: 8),
                                          Text(
                                            '${incident.category.toUpperCase()} (${incident.severity.toUpperCase()})',
                                            style: GoogleFonts.shareTechMono(
                                              fontWeight: FontWeight.w800,
                                              color: TerminalTheme.warning,
                                            ),
                                          ),
                                        ],
                                      ),
                                      SizedBox(height: 4),
                                      Text(
                                        incident.description,
                                        style: GoogleFonts.inter(
                                          fontSize: 13,
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.onSurface,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      SizedBox(
                        height:
                            MediaQuery.of(context).padding.bottom +
                            BauhausDesign.space5,
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
