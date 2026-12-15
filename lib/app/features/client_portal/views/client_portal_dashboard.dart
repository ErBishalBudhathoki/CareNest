import 'package:carenest/app/features/client_portal/models/client_portal_models.dart';
import 'package:carenest/app/features/client_portal/repositories/client_portal_repository.dart';
import 'package:carenest/app/features/client_portal/viewmodels/client_invoice_viewmodel.dart';
import 'package:carenest/app/features/client_portal/viewmodels/client_portal_viewmodel.dart';
import 'package:carenest/app/features/price_consent/models/price_consent_state.dart';
import 'package:carenest/app/features/price_consent/viewmodels/price_consent_view_model.dart';
import 'package:carenest/app/features/realtime_portal/models/realtime_portal_models.dart';
import 'package:carenest/app/features/realtime_portal/views/secure_messaging_view.dart';
import 'package:carenest/app/routes/app_pages.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/platform_map_widget.dart';
import 'package:carenest/app/features/client_portal/views/client_service_history_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'client_invoice_detail_view.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';

class ClientPortalDashboard extends StatelessWidget {
  final String? clientId;

  const ClientPortalDashboard({super.key, this.clientId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: ClientPortalDashboardBody(clientId: clientId),
    );
  }
}

class ClientPortalDashboardBody extends ConsumerStatefulWidget {
  final String? clientId;
  final bool showHeroHeader;
  final bool useSafeArea;
  final Widget? footer;
  final FamilyPermissions? viewerPermissions;
  final bool isFamilyViewer;

  const ClientPortalDashboardBody({
    super.key,
    this.clientId,
    this.showHeroHeader = true,
    this.useSafeArea = true,
    this.footer,
    this.viewerPermissions,
    this.isFamilyViewer = false,
  });

  bool get _isViewer => isFamilyViewer || viewerPermissions != null;

  @override
  ConsumerState<ClientPortalDashboardBody> createState() =>
      _ClientPortalDashboardBodyState();
}

class _ClientPortalDashboardBodyState
    extends ConsumerState<ClientPortalDashboardBody> {
  bool _perm(bool Function(FamilyPermissions p) check) {
    if (!widget._isViewer) return true;
    final perms = widget.viewerPermissions;
    if (perms == null) return false;
    return check(perms);
  }

  static const List<String> _timePatterns = <String>[
    'HH:mm:ss',
    'H:mm:ss',
    'HH:mm',
    'H:mm',
    'hh:mm a',
    'h:mm a',
    'hh:mm:ss a',
    'h:mm:ss a',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.clientId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref
            .read(clientPortalViewModelProvider.notifier)
            .loadDashboard(widget.clientId!);
        // Only load service history when viewer has viewServiceHistory permission
        // (non-family viewers always have access)
        if (_perm((p) => p.viewServiceHistory)) {
          ref
              .read(clientPortalViewModelProvider.notifier)
              .loadServiceHistory(widget.clientId!, silent: true);
        }
      });
    }
  }

  DateTime? _parseTodayTime(String? rawTime) {
    final raw = (rawTime ?? '').trim();
    if (raw.isEmpty) return null;

    final direct = DateTime.tryParse(raw);
    if (direct != null) return direct.toLocal();

    final now = DateTime.now();
    for (final pattern in _timePatterns) {
      try {
        final parsed = DateFormat(pattern).parseStrict(raw);
        return DateTime(
          now.year,
          now.month,
          now.day,
          parsed.hour,
          parsed.minute,
          parsed.second,
        );
      } catch (_) {}
    }

    final normalizedUpper = raw.toUpperCase();
    if (RegExp(r'^\d{1,2}:\d{2}\s*[AP]M$').hasMatch(normalizedUpper)) {
      try {
        final parsed = DateFormat(
          'h:mm a',
        ).parseStrict(normalizedUpper.replaceAll(RegExp(r'\s+'), ' '));
        return DateTime(
          now.year,
          now.month,
          now.day,
          parsed.hour,
          parsed.minute,
          parsed.second,
        );
      } catch (_) {}
    }

    return null;
  }

  bool _isWithinShiftWindow(TodayAppointment appointment) {
    final startAt = _parseTodayTime(appointment.startTime);
    final parsedEndAt = _parseTodayTime(appointment.endTime);
    if (startAt == null || parsedEndAt == null) return false;

    final endAt = parsedEndAt.isAfter(startAt)
        ? parsedEndAt
        : parsedEndAt.add(const Duration(days: 1));
    final now = DateTime.now();
    final chatStart = startAt.subtract(const Duration(hours: 2));
    final chatEnd = endAt.add(const Duration(hours: 2));

    return !now.isBefore(chatStart) && !now.isAfter(chatEnd);
  }

  DateTime? _resolveFeedbackEndAt(TodayAppointment appointment) {
    final startAt = _parseTodayTime(appointment.startTime);
    final parsedEndAt = _parseTodayTime(appointment.endTime);
    if (startAt == null || parsedEndAt == null) return null;
    return parsedEndAt.isAfter(startAt)
        ? parsedEndAt
        : parsedEndAt.add(const Duration(days: 1));
  }

  TodayAppointment? _getPrimaryAppointment(
    List<TodayAppointment> appointments,
  ) {
    if (appointments.isEmpty) return null;

    for (final appt in appointments) {
      if (_isWithinShiftWindow(appt)) return appt;
    }

    return appointments.first;
  }

  TodayAppointment? _getFeedbackEligibleAppointment(
    List<TodayAppointment> appointments,
  ) {
    if (appointments.isEmpty) return null;

    final now = DateTime.now();
    for (final appt in appointments) {
      final endAt = _resolveFeedbackEndAt(appt);
      if (endAt != null && now.isAfter(endAt)) {
        return appt;
      }
      if (appt.status.toLowerCase() == 'completed') {
        return appt;
      }
    }

    return null;
  }

  void _showActionSnackBar(
    BuildContext context,
    String message,
    bool isSuccess,
  ) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isSuccess
            ? BauhausDesign.success
            : BauhausDesign.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BauhausDesign.radiusSm),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(clientPortalViewModelProvider);

    final todayAppointments =
        state.dashboard?.todayAppointments ?? <TodayAppointment>[];
    final upcomingAppointments =
        state.dashboard?.upcomingAppointments ?? <UpcomingAppointment>[];
    final invoicesState = ref.watch(clientInvoicesProvider);
    final serviceHistory = state.serviceHistory;

    final content = state.isLoading
        ? const Center(child: BauhausLoadingState())
        : state.error != null && state.dashboard == null
        ? Center(
            child: BauhausErrorState(
              title: 'Error Loading Dashboard',
              message: state.error!,
              onRetry: () {
                if (widget.clientId != null) {
                  ref
                      .read(clientPortalViewModelProvider.notifier)
                      .loadDashboard(widget.clientId!);
                }
              },
            ),
          )
        : RefreshIndicator(
            color: BauhausDesign.primary,
            backgroundColor: Theme.of(context).colorScheme.surface,
            onRefresh: () async {
              if (widget.clientId != null) {
                await ref
                    .read(clientPortalViewModelProvider.notifier)
                    .loadDashboard(widget.clientId!);
                if (_perm((p) => p.viewServiceHistory)) {
                  await ref
                      .read(clientPortalViewModelProvider.notifier)
                      .loadServiceHistory(widget.clientId!, silent: true);
                }
              }
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(BauhausDesign.space4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (widget.showHeroHeader) ...[
                    _buildHeader(context),
                    const SizedBox(height: BauhausDesign.space6),
                  ],
                  // NDIA: participants must agree to price changes. Renders
                  // nothing when the participant has nothing in scope.
                  const _PriceChangesSection(),
                  const _SilAgreementsSection(),
                  const _SilQuotesSection(),
                  if (_perm((p) => p.manageFamily))
                    _buildFamilyAccessSection(context),
                  if (_perm((p) => p.manageFamily))
                    const SizedBox(height: BauhausDesign.space6),
                  if (_perm((p) => p.viewAppointments))
                    _buildTodayAppointmentsSection(context, todayAppointments),
                  if (_perm((p) => p.viewAppointments))
                    const SizedBox(height: BauhausDesign.space6),
                  if (_perm((p) => p.viewLocation))
                    _buildWorkerLocationSection(
                      context,
                      todayAppointments,
                      state,
                    ),
                  if (_perm((p) => p.viewLocation))
                    const SizedBox(height: BauhausDesign.space6),
                  if (_perm((p) => p.viewMessages))
                    _buildMessagingSection(context, todayAppointments),
                  if (_perm((p) => p.viewMessages))
                    const SizedBox(height: BauhausDesign.space6),
                  if (_perm((p) => p.approveServices))
                    _buildFeedbackSection(context, todayAppointments),
                  if (_perm((p) => p.approveServices))
                    const SizedBox(height: BauhausDesign.space6),
                  if (_perm((p) => p.viewInvoices))
                    _buildInvoicesSection(context, invoicesState),
                  if (_perm((p) => p.viewInvoices))
                    const SizedBox(height: BauhausDesign.space6),
                  if (_perm((p) => p.viewAppointments))
                    _buildUpcomingAppointmentsSection(
                      context,
                      upcomingAppointments,
                    ),
                  if (_perm((p) => p.viewAppointments))
                    const SizedBox(height: BauhausDesign.space6),
                  if (_perm((p) => p.viewServiceHistory))
                    _buildServiceHistorySection(context, serviceHistory),
                  if (widget.footer != null) ...[
                    const SizedBox(height: BauhausDesign.space6),
                    widget.footer!,
                  ],
                ],
              ),
            ),
          );

    if (!widget.useSafeArea) {
      return content;
    }

    return SafeArea(child: content);
  }

  Widget _buildFamilyAccessSection(BuildContext context) {
    final hasClientContext =
        widget.clientId != null && widget.clientId!.trim().isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const BauhausSectionHeader(
          title: 'FAMILY ACCESS',
          subtitle: 'Control what approved family members can see and do',
        ),
        const SizedBox(height: BauhausDesign.space3),
        BauhausCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(BauhausDesign.space3),
                    decoration: BoxDecoration(
                      color: BauhausDesign.warning.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(
                        BauhausDesign.radiusSm,
                      ),
                      border: Border.all(
                        color: BauhausDesign.warning.withValues(alpha: 0.35),
                      ),
                    ),
                    child: const Icon(
                      Icons.family_restroom_outlined,
                      size: 24,
                      color: BauhausDesign.warning,
                    ),
                  ),
                  const SizedBox(width: BauhausDesign.space3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Share visibility without losing control',
                          style: BauhausDesign.getTextTheme(
                            context,
                          ).headlineMedium,
                        ),
                        const SizedBox(height: BauhausDesign.space1),
                        Text(
                          'Invite family members, manage permissions, and decide who can view appointments, messages, location, and service approvals.',
                          style: BauhausDesign.getTextTheme(context).bodyMedium
                              ?.copyWith(
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: BauhausDesign.space4),
              Wrap(
                spacing: BauhausDesign.space2,
                runSpacing: BauhausDesign.space2,
                children: [
                  _buildFamilyFeatureChip(context, 'Appointments'),
                  _buildFamilyFeatureChip(context, 'Messages'),
                  _buildFamilyFeatureChip(context, 'Location'),
                  _buildFamilyFeatureChip(context, 'Approvals'),
                ],
              ),
              const SizedBox(height: BauhausDesign.space4),
              BauhausActionButton(
                onPressed: hasClientContext
                    ? () {
                        Navigator.of(context).pushNamed(
                          Routes.familyManagement,
                          arguments: {'clientId': widget.clientId},
                        );
                      }
                    : null,
                text: hasClientContext
                    ? 'MANAGE FAMILY ACCESS'
                    : 'CLIENT REQUIRED',
                icon: hasClientContext
                    ? Icons.arrow_forward
                    : Icons.info_outline,
                variant: BauhausActionVariant.warning,
                isFullWidth: true,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFamilyFeatureChip(BuildContext context, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: BauhausDesign.space3,
        vertical: BauhausDesign.space2,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(BauhausDesign.radiusFull),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline,
          width: 1.2,
        ),
      ),
      child: Text(
        label,
        style: BauhausDesign.getTextTheme(context).labelMedium?.copyWith(
          color: Theme.of(context).colorScheme.onSurface,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(BauhausDesign.space4),
      decoration: BoxDecoration(
        color: BauhausDesign.primary,
        borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline,
          width: 2,
        ),
        boxShadow: const [BauhausDesign.shadowHard],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(BauhausDesign.space3),
            decoration: BoxDecoration(
              color: Theme.of(
                context,
              ).colorScheme.onPrimary.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(BauhausDesign.radiusSm),
            ),
            child: Icon(
              Icons.dashboard_outlined,
              color: Theme.of(context).colorScheme.onPrimary,
              size: 24,
            ),
          ),
          const SizedBox(width: BauhausDesign.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CLIENT PORTAL',
                  style: GoogleFonts.oswald(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onPrimary,
                    letterSpacing: 1,
                  ),
                ),
                Text(
                  'Real-time updates for your assigned services',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: Theme.of(
                      context,
                    ).colorScheme.onPrimary.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTodayAppointmentsSection(
    BuildContext context,
    List<TodayAppointment> appointments,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BauhausSectionHeader(
          title: 'TODAY\'S APPOINTMENTS',
          subtitle: appointments.isEmpty
              ? 'No appointments scheduled'
              : '${appointments.length} appointment(s)',
        ),
        const SizedBox(height: BauhausDesign.space3),
        if (appointments.isEmpty)
          BauhausCard(
            child: SizedBox(
              width: double.infinity,
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(BauhausDesign.space4),
                    decoration: BoxDecoration(
                      color: Theme.of(
                        context,
                      ).colorScheme.outline.withValues(alpha: 0.1),
                    ),
                    child: Icon(
                      Icons.event_busy_outlined,
                      size: 40,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: BauhausDesign.space3),
                  Text(
                    'No Appointments Today',
                    style: BauhausDesign.getTextTheme(context).headlineMedium,
                  ),
                  const SizedBox(height: BauhausDesign.space1),
                  Text(
                    'Newly assigned shifts will appear automatically.',
                    style: BauhausDesign.getTextTheme(context).bodyMedium
                        ?.copyWith(
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                  ),
                ],
              ),
            ),
          )
        else
          ...appointments.map((appt) => _buildAppointmentCard(context, appt)),
      ],
    );
  }

  Widget _buildAppointmentCard(
    BuildContext context,
    TodayAppointment appointment,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: BauhausDesign.space3),
      child: BauhausCard(
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(BauhausDesign.space3),
              decoration: BoxDecoration(
                color: BauhausDesign.success.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(BauhausDesign.radiusSm),
                border: Border.all(
                  color: BauhausDesign.success.withValues(alpha: 0.3),
                ),
              ),
              child: Icon(
                Icons.access_time,
                color: BauhausDesign.success,
                size: 24,
              ),
            ),
            const SizedBox(width: BauhausDesign.space4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    appointment.startTime,
                    style: GoogleFonts.oswald(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  Text(
                    '${appointment.workerName} - ${appointment.serviceName}',
                    style: BauhausDesign.getTextTheme(context).bodyMedium
                        ?.copyWith(
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: BauhausDesign.space1),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: BauhausDesign.space2,
                      vertical: BauhausDesign.space1,
                    ),
                    decoration: BoxDecoration(
                      color: appointment.status.toLowerCase() == 'completed'
                          ? Theme.of(context).colorScheme.inverseSurface
                          : Theme.of(context).colorScheme.secondary,
                      borderRadius: BorderRadius.circular(
                        BauhausDesign.radiusXs,
                      ),
                    ),
                    child: Text(
                      appointment.status.toUpperCase(),
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: appointment.status.toLowerCase() == 'completed'
                            ? Theme.of(context).colorScheme.onInverseSurface
                            : Theme.of(context).colorScheme.onSecondary,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWorkerLocationSection(
    BuildContext context,
    List<TodayAppointment> appointments,
    ClientPortalState state,
  ) {
    final trackAppointment = _getPrimaryAppointment(appointments);
    final hasAppointment = trackAppointment != null;
    final hasVisibleLocation = state.workerLocation != null;
    final statusMessage = (state.error ?? '').trim();

    String helperText;
    if (!hasAppointment) {
      helperText =
          'Location insights become available when a shift is assigned.';
    } else if (hasVisibleLocation) {
      helperText =
          'Live insights are active. Location visibility follows worker geofence settings.';
    } else if (statusMessage.isNotEmpty) {
      helperText = statusMessage;
    } else {
      helperText =
          'Insights unlock when the worker enters your approved geofence region.';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BauhausSectionHeader(
          title: 'WORKER LOCATION',
          subtitle:
              'Visible when location sharing is enabled and worker is in geofence range',
        ),
        const SizedBox(height: BauhausDesign.space3),
        BauhausCard(
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(BauhausDesign.space4),
                decoration: BoxDecoration(
                  color: BauhausDesign.secondary.withValues(alpha: 0.1),
                  border: Border.all(
                    color: BauhausDesign.secondary.withValues(alpha: 0.3),
                  ),
                ),
                child: Icon(
                  Icons.location_on_outlined,
                  size: 40,
                  color: BauhausDesign.secondary,
                ),
              ),
              const SizedBox(height: BauhausDesign.space4),
              Text(
                hasAppointment ? 'Track Your Worker' : 'No Active Appointments',
                style: BauhausDesign.getTextTheme(context).headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: BauhausDesign.space2),
              Text(
                helperText,
                style: BauhausDesign.getTextTheme(context).bodyMedium?.copyWith(
                  color:
                      hasAppointment &&
                          !hasVisibleLocation &&
                          statusMessage.isNotEmpty
                      ? BauhausDesign.error
                      : Theme.of(context).colorScheme.onSurface,
                ),
                textAlign: TextAlign.center,
              ),
              if (state.workerLocation case final location?) ...[
                const SizedBox(height: BauhausDesign.space4),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(BauhausDesign.space3),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(BauhausDesign.radiusSm),
                    border: Border.all(
                      color: Theme.of(
                        context,
                      ).colorScheme.outline.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Last Visible Location',
                        style: BauhausDesign.getTextTheme(
                          context,
                        ).labelLarge?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: BauhausDesign.space2),
                      Text(
                        '${location.workerName} • ETA: ${location.eta ?? 'N/A'}',
                        style: BauhausDesign.getTextTheme(context).bodyMedium,
                      ),
                      const SizedBox(height: BauhausDesign.space1),
                      Text(
                        'Lat: ${location.latitude.toStringAsFixed(6)}, '
                        'Lng: ${location.longitude.toStringAsFixed(6)}',
                        style: BauhausDesign.getTextTheme(context).bodySmall
                            ?.copyWith(
                              color: Theme.of(context).colorScheme.onSurface,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      if (location.distanceRemaining != null)
                        Text(
                          'Distance: ${location.distanceRemaining!.toStringAsFixed(2)} km',
                          style: BauhausDesign.getTextTheme(context).bodySmall
                              ?.copyWith(
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                        ),
                      const SizedBox(height: BauhausDesign.space1),
                      Text(
                        'Updated: ${location.lastUpdated ?? location.timestamp}',
                        style: BauhausDesign.getTextTheme(context).bodySmall
                            ?.copyWith(
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: BauhausDesign.space3),
                SizedBox(
                  height: 220,
                  width: double.infinity,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(BauhausDesign.radiusSm),
                    child: PlatformMapWidget(
                      center: LatLng(location.latitude, location.longitude),
                      zoom: 16,
                      showMyLocation: false,
                      startMarker: LatLng(
                        location.latitude,
                        location.longitude,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: BauhausDesign.space4),
              BauhausActionButton(
                onPressed: hasAppointment
                    ? () async {
                        await ref
                            .read(clientPortalViewModelProvider.notifier)
                            .getWorkerLocation(trackAppointment.appointmentId);

                        if (!context.mounted) return;
                        final updatedState = ref.read(
                          clientPortalViewModelProvider,
                        );
                        final location = updatedState.workerLocation;

                        if (location != null) {
                          _showActionSnackBar(
                            context,
                            'Location visible for ${location.workerName}.',
                            true,
                          );
                        } else {
                          _showActionSnackBar(
                            context,
                            updatedState.error ??
                                'Location is hidden until worker enters your geofence region.',
                            false,
                          );
                        }
                      }
                    : null,
                text: 'VIEW LOCATION',
                icon: Icons.my_location,
                variant: BauhausActionVariant.secondary,
                isFullWidth: true,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMessagingSection(
    BuildContext context,
    List<TodayAppointment> appointments,
  ) {
    final appointment = _getPrimaryAppointment(appointments);
    final chatEnabled = appointment != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BauhausSectionHeader(
          title: 'MESSAGING',
          subtitle: 'Secure chat with your assigned worker',
        ),
        const SizedBox(height: BauhausDesign.space3),
        BauhausCard(
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(BauhausDesign.space4),
                decoration: BoxDecoration(
                  color: BauhausDesign.warning.withValues(alpha: 0.1),
                  border: Border.all(
                    color: BauhausDesign.warning.withValues(alpha: 0.3),
                  ),
                ),
                child: Icon(
                  Icons.message_outlined,
                  size: 40,
                  color: BauhausDesign.warning,
                ),
              ),
              const SizedBox(height: BauhausDesign.space4),
              Text(
                'Secure Shift Messaging',
                style: BauhausDesign.getTextTheme(context).headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: BauhausDesign.space2),
              Text(
                appointment != null
                    ? 'Connected to ${appointment.workerName} for today\'s scheduled service.'
                    : 'No assigned shift available for secure messaging.',
                style: BauhausDesign.getTextTheme(context).bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: BauhausDesign.space4),
              BauhausActionButton(
                onPressed: chatEnabled
                    ? () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => SecureMessagingView(
                              userId: widget.clientId,
                              userType: 'client',
                              preferredConversationId:
                                  'conv-${appointment.appointmentId}',
                            ),
                          ),
                        );
                      }
                    : null,
                text: 'OPEN CHAT',
                icon: Icons.send,
                variant: BauhausActionVariant.warning,
                isFullWidth: true,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFeedbackSection(
    BuildContext context,
    List<TodayAppointment> appointments,
  ) {
    final feedbackAppointment = _getFeedbackEligibleAppointment(appointments);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BauhausSectionHeader(
          title: 'SERVICE FEEDBACK',
          subtitle: 'Optional feedback after service completion',
        ),
        const SizedBox(height: BauhausDesign.space3),
        BauhausCard(
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(BauhausDesign.space4),
                decoration: BoxDecoration(
                  color: BauhausDesign.accent.withValues(alpha: 0.1),
                  border: Border.all(
                    color: BauhausDesign.accent.withValues(alpha: 0.3),
                  ),
                ),
                child: Icon(
                  Icons.star_outline,
                  size: 40,
                  color: BauhausDesign.accent,
                ),
              ),
              const SizedBox(height: BauhausDesign.space4),
              Text(
                'Share Your Experience',
                style: BauhausDesign.getTextTheme(context).headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: BauhausDesign.space2),
              Text(
                feedbackAppointment != null
                    ? 'Rate your completed service with ${feedbackAppointment.workerName}.'
                    : 'Feedback unlocks after a shift has finished.',
                style: BauhausDesign.getTextTheme(context).bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: BauhausDesign.space4),
              BauhausActionButton(
                onPressed: () =>
                    _handleFeedbackTap(context, feedbackAppointment),
                text: 'SUBMIT FEEDBACK',
                icon: Icons.rate_review,
                variant: BauhausActionVariant.primary,
                isFullWidth: true,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInvoicesSection(
    BuildContext context,
    AsyncValue<List<ClientInvoice>> invoicesState,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const BauhausSectionHeader(
          title: 'INVOICES',
          subtitle: 'Latest invoice updates and payment status',
        ),
        const SizedBox(height: BauhausDesign.space3),
        invoicesState.when(
          loading: () => const BauhausCard(
            child: Center(child: BauhausLoadingState(showMessage: false)),
          ),
          error: (error, _) => BauhausCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Unable to load invoices.',
                  style: BauhausDesign.getTextTheme(
                    context,
                  ).bodyMedium?.copyWith(color: BauhausDesign.error),
                ),
                const SizedBox(height: BauhausDesign.space3),
                BauhausActionButton(
                  onPressed: () => ref.invalidate(clientInvoicesProvider),
                  text: 'RETRY',
                ),
              ],
            ),
          ),
          data: (invoices) {
            if (invoices.isEmpty) {
              return BauhausCard(
                child: SizedBox(
                  width: double.infinity,
                  child: Text(
                    'No invoices available yet.',
                    style: BauhausDesign.getTextTheme(context).bodyMedium,
                  ),
                ),
              );
            }

            return Column(
              children: invoices.take(3).map((invoice) {
                final status = invoice.displayStatus;
                final total = (invoice.financialSummary['totalAmount'] ?? 0)
                    .toString();

                return Padding(
                  padding: const EdgeInsets.only(bottom: BauhausDesign.space3),
                  child: BauhausCard(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              ClientInvoiceDetailView(invoiceId: invoice.id),
                        ),
                      );
                    },
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(BauhausDesign.space3),
                          decoration: BoxDecoration(
                            color: BauhausDesign.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(
                              BauhausDesign.radiusSm,
                            ),
                            border: Border.all(
                              color: BauhausDesign.primary.withValues(
                                alpha: 0.3,
                              ),
                            ),
                          ),
                          child: const Icon(
                            Icons.receipt_long_outlined,
                            size: 22,
                            color: BauhausDesign.primary,
                          ),
                        ),
                        const SizedBox(width: BauhausDesign.space3),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                invoice.invoiceNumber,
                                style: BauhausDesign.getTextTheme(context)
                                    .labelLarge
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: BauhausDesign.space1),
                              Text(
                                'Total: $total',
                                style: BauhausDesign.getTextTheme(context)
                                    .bodySmall
                                    ?.copyWith(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurface,
                                    ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: BauhausDesign.space2,
                            vertical: BauhausDesign.space1,
                          ),
                          decoration: BoxDecoration(
                            color: BauhausDesign.secondary,
                            borderRadius: BorderRadius.circular(
                              BauhausDesign.radiusXs,
                            ),
                          ),
                          child: Text(
                            status.toUpperCase(),
                            style: BauhausDesign.getTextTheme(context)
                                .labelSmall
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSecondary,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }

  Widget _buildUpcomingAppointmentsSection(
    BuildContext context,
    List<UpcomingAppointment> appointments,
  ) {
    if (appointments.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BauhausSectionHeader(
          title: 'UPCOMING APPOINTMENTS',
          subtitle: '${appointments.length} scheduled',
        ),
        const SizedBox(height: BauhausDesign.space3),
        ...appointments
            .take(3)
            .map((appt) => _buildUpcomingAppointmentCard(context, appt)),
      ],
    );
  }

  Widget _buildUpcomingAppointmentCard(
    BuildContext context,
    UpcomingAppointment appointment,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: BauhausDesign.space3),
      child: BauhausCard(
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(BauhausDesign.space3),
              decoration: BoxDecoration(
                color: BauhausDesign.secondary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(BauhausDesign.radiusSm),
                border: Border.all(
                  color: BauhausDesign.secondary.withValues(alpha: 0.3),
                ),
              ),
              child: Icon(
                Icons.calendar_today_outlined,
                color: BauhausDesign.secondary,
                size: 20,
              ),
            ),
            const SizedBox(width: BauhausDesign.space3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    appointment.date,
                    style: BauhausDesign.getTextTheme(
                      context,
                    ).labelLarge?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    '${appointment.workerName} - ${appointment.serviceName}',
                    style: BauhausDesign.getTextTheme(context).bodySmall
                        ?.copyWith(
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: Theme.of(context).colorScheme.onSurface,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildServiceHistorySection(
    BuildContext context,
    List<ServiceHistory> history,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const BauhausSectionHeader(
          title: 'SERVICE HISTORY',
          subtitle: 'Completed services and feedback',
        ),
        const SizedBox(height: BauhausDesign.space3),
        if (history.isEmpty)
          BauhausCard(
            child: SizedBox(
              width: double.infinity,
              child: Text(
                'No completed services yet.',
                style: BauhausDesign.getTextTheme(context).bodyMedium,
              ),
            ),
          )
        else
          Column(
            children: history.take(5).map((service) {
              final rating = service.rating;
              final hasFeedback =
                  rating > 0 || (service.feedback ?? '').trim().isNotEmpty;
              final buttonLabel = hasFeedback
                  ? 'UPDATE FEEDBACK'
                  : 'SUBMIT FEEDBACK';

              return Padding(
                padding: const EdgeInsets.only(bottom: BauhausDesign.space3),
                child: BauhausCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        service.serviceName,
                        style: BauhausDesign.getTextTheme(
                          context,
                        ).labelLarge?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: BauhausDesign.space1),
                      Text(
                        '${service.date} • ${service.startTime} - ${service.endTime}',
                        style: BauhausDesign.getTextTheme(context).bodySmall
                            ?.copyWith(
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                      ),
                      const SizedBox(height: BauhausDesign.space1),
                      Text(
                        'Worker: ${service.workerName}',
                        style: BauhausDesign.getTextTheme(context).bodySmall
                            ?.copyWith(
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                      ),
                      const SizedBox(height: BauhausDesign.space2),
                      if (rating > 0)
                        Row(
                          children: List.generate(
                            5,
                            (index) => Icon(
                              index < rating ? Icons.star : Icons.star_border,
                              size: 16,
                              color: BauhausDesign.accent,
                            ),
                          ),
                        ),
                      if ((service.feedback ?? '').trim().isNotEmpty) ...[
                        const SizedBox(height: BauhausDesign.space2),
                        Text(
                          service.feedback!,
                          style: BauhausDesign.getTextTheme(context).bodyMedium,
                        ),
                      ],
                      const SizedBox(height: BauhausDesign.space3),
                      BauhausActionButton(
                        onPressed: () =>
                            _showServiceHistoryFeedbackDialog(context, service),
                        text: buttonLabel,
                        icon: Icons.rate_review,
                        variant: BauhausActionVariant.primary,
                        isFullWidth: true,
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        if (history.isNotEmpty && widget.clientId != null)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        ClientServiceHistoryView(clientId: widget.clientId!),
                  ),
                );
              },
              icon: const Icon(Icons.arrow_forward),
              label: Text(AppLocalizations.of(context)!.viewAllHistory),
            ),
          ),
      ],
    );
  }

  void _showServiceHistoryFeedbackDialog(
    BuildContext context,
    ServiceHistory service,
  ) {
    if (widget.clientId == null || widget.clientId!.isEmpty) {
      _showActionSnackBar(
        context,
        'Unable to submit feedback: missing client context.',
        false,
      );
      return;
    }

    Navigator.pushNamed(
      context,
      Routes.serviceConfirmation,
      arguments: {
        'appointmentId': service.serviceId,
        'clientId': widget.clientId,
        'workerId': 'worker_123',
        'workerName': service.workerName,
        'serviceName': service.serviceName,
      },
    );
  }

  void _handleFeedbackTap(BuildContext context, TodayAppointment? appointment) {
    if (widget.clientId == null || widget.clientId!.isEmpty) {
      _showActionSnackBar(
        context,
        'Unable to submit feedback: missing client context.',
        false,
      );
      return;
    }

    if (appointment == null) {
      _showActionSnackBar(
        context,
        'Feedback is available after a service is completed.',
        false,
      );
      return;
    }

    Navigator.pushNamed(
      context,
      Routes.serviceConfirmation,
      arguments: {
        'appointmentId': appointment.appointmentId,
        'clientId': widget.clientId,
        'workerId': 'worker_123',
        'workerName': appointment.workerName,
        'serviceName': appointment.serviceName,
      },
    );
  }
}

/// NDIA participant consent: price changes in scope for this participant.
/// Shows pending campaigns with Agree/Decline; renders nothing when the
/// participant has nothing in scope (no noise for unaffected clients).
class _PriceChangesSection extends ConsumerWidget {
  const _PriceChangesSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final state = ref.watch(clientPriceConsentViewModelProvider);
    if (state.isLoading && state.myChanges.isEmpty) {
      return const SizedBox.shrink();
    }
    if (state.myChanges.isEmpty) return const SizedBox.shrink();

    final pending = state.myChanges.where((c) => c.needsResponse).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BauhausSectionHeader(title: l10n.priceConsentsSectionTitle),
        const SizedBox(height: BauhausDesign.space2),
        if (pending.isNotEmpty)
          BauhausCard(
            backgroundColor: cs.errorContainer,
            borderColor: cs.onErrorContainer,
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: BauhausDesign.space2),
            child: Row(
              children: [
                Icon(Icons.priority_high_rounded, color: cs.onErrorContainer),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.priceConsentsSectionPending(pending.length),
                    style: TextStyle(
                      color: cs.onErrorContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ...state.myChanges.map(
          (change) => Padding(
            padding: const EdgeInsets.only(bottom: BauhausDesign.space2),
            child: _PriceChangeConsentCard(change: change),
          ),
        ),
        if (pending.isEmpty)
          BauhausCard(
            child: Text(
              l10n.priceConsentsSectionAllDone,
              style: BauhausDesign.getTextTheme(
                context,
              ).bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
          ),
        const SizedBox(height: BauhausDesign.space6),
      ],
    );
  }
}

class _PriceChangeConsentCard extends ConsumerWidget {
  final MyPriceChange change;
  const _PriceChangeConsentCard({required this.change});

  Future<void> _respond(
    BuildContext context,
    WidgetRef ref,
    bool consent,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          consent ? l10n.priceConsentsAgree : l10n.priceConsentsDecline,
        ),
        content: Text(
          consent
              ? l10n.priceConsentsConfirmAgree
              : l10n.priceConsentsConfirmDecline,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          BauhausActionButton(
            text: consent ? l10n.priceConsentsAgree : l10n.priceConsentsDecline,
            variant: consent
                ? BauhausActionVariant.primary
                : BauhausActionVariant.danger,
            isSmall: true,
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final error = await ref
        .read(clientPriceConsentViewModelProvider.notifier)
        .respond(change.id, consent);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error ?? l10n.priceConsentsResponded)),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final state = ref.watch(clientPriceConsentViewModelProvider);
    final answered = change.myConsent?.status;
    final (chipLabel, chipVariant) = switch (answered) {
      'consented' => (l10n.priceConsentsAgreed, BauhausChipVariant.success),
      'declined' => (l10n.priceConsentsDeclined, BauhausChipVariant.error),
      'no_response' => (
        l10n.priceConsentsNoResponse,
        BauhausChipVariant.neutral,
      ),
      _ => (l10n.priceConsentsPending, BauhausChipVariant.warning),
    };
    return BauhausCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              BauhausChip(
                label: chipLabel,
                variant: chipVariant,
                size: BauhausChipSize.small,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  change.title,
                  style: BauhausDesign.getTextTheme(context).titleSmall
                      ?.copyWith(
                        color: cs.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${l10n.priceConsentsEffective}: '
            '${change.effectiveDate != null ? DateFormat.yMMMd().format(change.effectiveDate!.toLocal()) : '—'}',
            style: BauhausDesign.neoMonoStyle(
              context,
              color: cs.onSurfaceVariant,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            change.description,
            style: BauhausDesign.getTextTheme(
              context,
            ).bodySmall?.copyWith(color: cs.onSurfaceVariant),
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
          ),
          if (change.needsResponse) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: BauhausActionButton(
                    text: l10n.priceConsentsAgree,
                    variant: BauhausActionVariant.primary,
                    isSmall: true,
                    isLoading: state.isMutating,
                    onPressed: state.isMutating
                        ? null
                        : () => _respond(context, ref, true),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: BauhausActionButton(
                    text: l10n.priceConsentsDecline,
                    isOutlined: true,
                    isSmall: true,
                    isLoading: state.isMutating,
                    onPressed: state.isMutating
                        ? null
                        : () => _respond(context, ref, false),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Client self-signing: SIL quotes awaiting the participant's signature
// ---------------------------------------------------------------------------

class _SilAgreementsSection extends ConsumerStatefulWidget {
  const _SilAgreementsSection();

  @override
  ConsumerState<_SilAgreementsSection> createState() =>
      _SilAgreementsSectionState();
}

class _SilAgreementsSectionState extends ConsumerState<_SilAgreementsSection> {
  List<Map<String, dynamic>> _agreements = const [];
  bool _loading = true;
  final Set<String> _expanded = <String>{};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final agreements = await ref
        .read(clientPortalRepositoryProvider)
        .getSilAgreements();
    if (mounted) {
      setState(() {
        _agreements = agreements;
        _loading = false;
      });
    }
  }

  bool _signable(Map<String, dynamic> agreement) =>
      agreement['status']?.toString() == 'pending_signature';

  Future<void> _sign(Map<String, dynamic> agreement) async {
    final l10n = AppLocalizations.of(context)!;
    final nameCtrl = TextEditingController();
    var role = 'participant';
    var typedSignature = '';
    var consent = false;

    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setState) => AlertDialog(
          title: Text(l10n.silAgreementSignTitle),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${agreement['agreementNumber'] ?? ''}',
                  style: Theme.of(dialogContext).textTheme.bodySmall?.copyWith(
                    color: Theme.of(dialogContext).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(labelText: l10n.silSignatoryName),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: role,
                  decoration: InputDecoration(labelText: l10n.silSignatoryRole),
                  items: const ['participant', 'guardian', 'nominee']
                      .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                      .toList(),
                  onChanged: (v) => setState(() => role = v ?? 'participant'),
                ),
                const SizedBox(height: 12),
                TextField(
                  decoration: InputDecoration(
                    labelText: l10n.silTypedSignature,
                  ),
                  onChanged: (v) => typedSignature = v,
                ),
                CheckboxListTile(
                  value: consent,
                  onChanged: (v) => setState(() => consent = v ?? false),
                  title: Text(l10n.silSignConsent),
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: consent && nameCtrl.text.trim().isNotEmpty
                  ? () => Navigator.of(dialogContext).pop(true)
                  : null,
              child: Text(l10n.silSignQuote),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;

    final done = await ref
        .read(clientPortalRepositoryProvider)
        .signSilAgreement(agreement['id'] as String, {
          'signedBy': nameCtrl.text.trim(),
          'signatoryRole': role,
          'signatureData': typedSignature,
        });
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          done ? l10n.silAgreementSignDone : l10n.silAgreementSignFailed,
        ),
      ),
    );
    if (done) _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    if (_loading || _agreements.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BauhausSectionHeader(title: l10n.silAgreementsSectionTitle),
        const SizedBox(height: BauhausDesign.space2),
        for (final agreement in _agreements)
          BauhausCard(
            margin: const EdgeInsets.only(bottom: BauhausDesign.space2),
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${agreement['agreementNumber'] ?? ''} · '
                        '${agreement['status'] ?? ''}',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (_signable(agreement))
                      FilledButton(
                        onPressed: () => _sign(agreement),
                        child: Text(l10n.silSignQuote),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${l10n.silAgreementTerm}: '
                  '${(agreement['effectiveFrom'] ?? '').toString().split('T').first}'
                  '${agreement['effectiveTo'] == null ? '' : ' → ${agreement['effectiveTo'].toString().split('T').first}'}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (agreement['calculation'] is Map)
                  Builder(
                    builder: (context) {
                      final calc = Map<String, dynamic>.from(
                        agreement['calculation'],
                      );
                      final totals = calc['totals'] is Map
                          ? Map<String, dynamic>.from(calc['totals'])
                          : const <String, dynamic>{};
                      final lines = (calc['lines'] as List?) ?? const [];
                      final ph = (calc['phOccurrences'] as List?) ?? const [];
                      final expanded = _expanded.contains(agreement['id']);
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          Text(
                            '${l10n.silAgreementWeeklyTotal}: '
                            '\$${(totals['weeklyAmount'] as num?)?.toStringAsFixed(2) ?? '0.00'} · '
                            '${l10n.silAgreementPeriodTotal}: '
                            '\$${(totals['periodAmount'] as num?)?.toStringAsFixed(2) ?? '0.00'}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          Text(
                            '${l10n.silAgreementWeeks}: '
                            '${(totals['periodWeeks'] as num?)?.toStringAsFixed(2) ?? '0.00'} · '
                            '${l10n.silAgreementYears}: '
                            '${(totals['years'] as num?)?.toStringAsFixed(2) ?? '0.00'} · '
                            '${l10n.silAgreementGstFree}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 4),
                          if (lines.isNotEmpty)
                            TextButton(
                              onPressed: () => setState(() {
                                if (expanded) {
                                  _expanded.remove(agreement['id']);
                                } else {
                                  _expanded.add(agreement['id'] as String);
                                }
                              }),
                              child: Text(l10n.silAgreementView),
                            ),
                          if (expanded) ...[
                            for (final raw in lines)
                              if (raw is Map)
                                Text(
                                  '${raw['supportNumber']} · '
                                  '${(raw['hoursPerWeek'] as num?)?.toStringAsFixed(1) ?? '0'}h/wk · '
                                  '\$${(raw['periodAmount'] as num?)?.toStringAsFixed(2) ?? '0.00'}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                            if (ph.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                '${l10n.silAgreementPhNote} (${ph.length})',
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                              for (final raw in ph)
                                if (raw is Map)
                                  Text(
                                    '${raw['date']} · ${raw['supportNumber']} → '
                                    '${raw['phSupportNumber']} '
                                    '(\$${(raw['phUnitPrice'] as num?)?.toStringAsFixed(2) ?? '0.00'})',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                            ],
                          ],
                        ],
                      );
                    },
                  ),
                const SizedBox(height: 4),
                for (final raw
                    in ((agreement['sections'] as List?) ?? const []))
                  if (raw is Map && (raw['title'] ?? '').toString().isNotEmpty)
                    ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      childrenPadding: EdgeInsets.zero,
                      title: Text(
                        '${raw['title']}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            '${raw['body'] ?? ''}',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                          ),
                        ),
                        const SizedBox(height: BauhausDesign.space2),
                      ],
                    ),
                if ((agreement['signedBy'] ?? '').toString().isNotEmpty)
                  Text(
                    l10n.silQuoteSignedBy(agreement['signedBy'].toString()),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _SilQuotesSection extends ConsumerStatefulWidget {
  const _SilQuotesSection();

  @override
  ConsumerState<_SilQuotesSection> createState() => _SilQuotesSectionState();
}

class _SilQuotesSectionState extends ConsumerState<_SilQuotesSection> {
  List<Map<String, dynamic>> _quotes = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final quotes = await ref
        .read(clientPortalRepositoryProvider)
        .getSilQuotes();
    if (mounted) {
      setState(() {
        _quotes = quotes;
        _loading = false;
      });
    }
  }

  bool _signable(Map<String, dynamic> quote) {
    final status = quote['status']?.toString() ?? '';
    return status == 'sent' || status == 'pending_signature';
  }

  Future<void> _sign(Map<String, dynamic> quote) async {
    final l10n = AppLocalizations.of(context)!;
    final nameCtrl = TextEditingController();
    var role = 'participant';
    var typedSignature = '';
    var consent = false;

    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setState) => AlertDialog(
          title: Text(l10n.silSignQuoteTitle),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final raw in ((quote['lines'] as List?) ?? const []))
                  if (raw is Map)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '${raw['supportNumber']} · '
                        '${raw['supportName'] ?? ''} · '
                        '${raw['hoursPerWeek']}h/wk',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(labelText: l10n.silSignatoryName),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: role,
                  decoration: InputDecoration(labelText: l10n.silSignatoryRole),
                  items: const ['participant', 'guardian', 'nominee']
                      .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                      .toList(),
                  onChanged: (v) => setState(() => role = v ?? 'participant'),
                ),
                const SizedBox(height: 12),
                TextField(
                  decoration: InputDecoration(
                    labelText: l10n.silTypedSignature,
                  ),
                  onChanged: (v) => typedSignature = v,
                ),
                CheckboxListTile(
                  value: consent,
                  onChanged: (v) => setState(() => consent = v ?? false),
                  title: Text(l10n.silSignConsent),
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: consent && nameCtrl.text.trim().isNotEmpty
                  ? () => Navigator.of(dialogContext).pop(true)
                  : null,
              child: Text(l10n.silSignQuote),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;

    final done = await ref
        .read(clientPortalRepositoryProvider)
        .signSilQuote(quote['id'] as String, {
          'signedBy': nameCtrl.text.trim(),
          'signatoryRole': role,
          'signatureData': typedSignature,
        });
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(done ? l10n.silSignDone : l10n.silSignFailed)),
    );
    if (done) _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    if (_loading || _quotes.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BauhausSectionHeader(title: l10n.silQuotesSectionTitle),
        const SizedBox(height: BauhausDesign.space2),
        for (final quote in _quotes)
          BauhausCard(
            margin: const EdgeInsets.only(bottom: BauhausDesign.space2),
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${quote['status']}',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (_signable(quote))
                      FilledButton(
                        onPressed: () => _sign(quote),
                        child: Text(l10n.silSignQuote),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                for (final raw in ((quote['lines'] as List?) ?? const []))
                  if (raw is Map)
                    Text(
                      '${raw['supportNumber']} · '
                      '${raw['supportName'] ?? ''} · '
                      '${raw['hoursPerWeek']}h/wk',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                if ((quote['signedBy'] ?? '').toString().isNotEmpty)
                  Text(
                    l10n.silQuoteSignedBy(quote['signedBy'].toString()),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
