import 'package:carenest/app/features/client_portal/models/client_portal_models.dart';
import 'package:carenest/app/features/client_portal/repositories/client_portal_repository.dart';
import 'package:carenest/app/features/client_portal/viewmodels/client_appointment_viewmodel.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/authed_network_image.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

String _safeEmployeeName(ClientEmployee? employee) {
  if (employee == null) return 'Employee';
  final full = '${employee.firstName} ${employee.lastName}'.trim();
  if (full.isEmpty || full.contains('@')) return 'Employee';
  return full;
}

String _computeDurationLabel(String startTime, String endTime) {
  int? toMinutes(String raw) {
    final parts = raw.trim().split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return h * 60 + m;
  }

  final s = toMinutes(startTime);
  final e = toMinutes(endTime);
  if (s == null || e == null) return '—';
  var diff = e - s;
  if (diff < 0) diff += 24 * 60;
  return '${(diff / 60.0).toStringAsFixed(2)} HRS';
}

class ClientAppointmentDetailView extends ConsumerWidget {
  final String assignmentId;
  final String scheduleId;

  const ClientAppointmentDetailView({
    super.key,
    required this.assignmentId,
    required this.scheduleId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = TerminalTheme.forContext(context);
    final params = AppointmentParams(
      assignmentId: assignmentId,
      scheduleId: scheduleId,
    );
    final appointmentState = ref.watch(clientAppointmentDetailProvider(params));

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: 'Appointment',
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              heightFactor: 1,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: t.bg,
                  border: Border.all(color: t.line, width: 1.5),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(width: 6, height: 6, color: t.lime),
                    const SizedBox(width: 6),
                    Text(
                      'NDIS // LIVE',
                      style: t.mono(
                        size: 10,
                        weight: FontWeight.w800,
                        color: t.lime,
                        letterSpacing: 0.9,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: appointmentState.when(
        data: (appointment) => _buildContent(context, appointment),
        loading: () => const Center(child: BauhausLoadingState()),
        error: (error, stack) => Center(
          child: BauhausErrorState(
            title: 'Error Loading Details',
            message: error.toString(),
            onRetry: () =>
                ref.invalidate(clientAppointmentDetailProvider(params)),
          ),
        ),
      ),
      bottomNavigationBar: appointmentState.maybeWhen(
        data: (appointment) => TerminalBottomActionBar(
          child: _buildActionButtons(context, ref, appointment),
        ),
        orElse: () => null,
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    ClientAppointmentDetail appointment,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(BauhausDesign.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeroHeader(context, appointment),
          const SizedBox(height: 12),
          _buildLocationCard(context, appointment),
          const SizedBox(height: 12),
          _buildServiceCard(context, appointment),
          if (appointment.employee != null) ...[
            const SizedBox(height: 12),
            _buildEmployeeCard(context, appointment.employee!),
          ],
          if (appointment.notes != null &&
              appointment.notes!.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            _buildNotesCard(context, appointment),
          ],
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _buildHeroHeader(
    BuildContext context,
    ClientAppointmentDetail appointment,
  ) {
    final t = TerminalTheme.forContext(context);
    DateTime? date;
    try {
      date = DateTime.parse(appointment.date);
    } catch (_) {}

    final dateLabel = date != null
        ? DateFormat('EEE dd MMM').format(date).toUpperCase()
        : appointment.date.toUpperCase();
    final status = appointment.status.isNotEmpty
        ? appointment.status
        : 'Scheduled';
    final statusColor = _getStatusColor(context, status);
    final durationLabel = _computeDurationLabel(
      appointment.startTime,
      appointment.endTime,
    );
    final headline = appointment.employee != null
        ? _safeEmployeeName(appointment.employee)
        : (appointment.serviceName ?? 'Scheduled Support');

    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      borderWidth: 1.5,
      stripeColor: t.lime,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TerminalStatusChip(
                label: status,
                color: statusColor,
                filled: true,
                fontSize: 10,
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: t.panel,
                  border: Border.all(color: t.lime, width: 1),
                ),
                child: Text(
                  durationLabel,
                  style: t
                      .mono(
                        size: 10,
                        weight: FontWeight.w800,
                        color: t.lime,
                        letterSpacing: 0.7,
                      )
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            headline.toUpperCase(),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: t.display(
              size: 24,
              weight: FontWeight.w900,
              color: t.text,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '$dateLabel • ${appointment.startTime} - ${appointment.endTime}',
            style: t
                .mono(
                  size: 12,
                  weight: FontWeight.w700,
                  color: t.muted,
                  letterSpacing: 0.6,
                )
                .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationCard(
    BuildContext context,
    ClientAppointmentDetail appointment,
  ) {
    final t = TerminalTheme.forContext(context);
    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      borderWidth: 1,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'LOCATION // VISIT ADDRESS',
                  style: t.mono(
                    size: 10.5,
                    weight: FontWeight.w700,
                    color: t.muted,
                    letterSpacing: 0.9,
                  ),
                ),
              ),
              TerminalStatusChip(
                label:
                    appointment.location != null &&
                        appointment.location!.trim().isNotEmpty
                    ? 'SET'
                    : 'HOME',
                color: t.lime,
                filled: false,
                fontSize: 9.5,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Divider(color: t.line, height: 1, thickness: 1),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(Icons.location_on_outlined, color: t.lime, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  appointment.location?.trim().isNotEmpty == true
                      ? appointment.location!
                      : 'Client Home',
                  style: t.display(
                    size: 15,
                    weight: FontWeight.w700,
                    color: t.text,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildServiceCard(
    BuildContext context,
    ClientAppointmentDetail appointment,
  ) {
    final t = TerminalTheme.forContext(context);
    DateTime? parsedDate;
    try {
      parsedDate = DateTime.parse(appointment.date);
    } catch (_) {}
    final formattedDate = parsedDate != null
        ? DateFormat('dd/MM/yyyy').format(parsedDate)
        : appointment.date;
    final durationLabel = _computeDurationLabel(
      appointment.startTime,
      appointment.endTime,
    );

    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      borderWidth: 1,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'SERVICE & SCHEDULE RECORD',
            style: t.mono(
              size: 10.5,
              weight: FontWeight.w700,
              color: t.muted,
              letterSpacing: 0.9,
            ),
          ),
          const SizedBox(height: 10),
          Divider(color: t.line, height: 1, thickness: 1),
          const SizedBox(height: 12),
          Text(
            appointment.serviceName?.trim().isNotEmpty == true
                ? appointment.serviceName!
                : 'Not specified',
            style: t.display(size: 17, weight: FontWeight.w800, color: t.text),
          ),
          if (appointment.services != null &&
              appointment.services!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              appointment.services!.join(' · '),
              style: t.mono(
                size: 11,
                weight: FontWeight.w500,
                color: t.muted,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: t.panel,
              border: Border.all(color: t.line, width: 1),
            ),
            child: IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'DATE',
                            style: t.mono(
                              size: 9.5,
                              weight: FontWeight.w700,
                              color: t.muted,
                              letterSpacing: 0.8,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            formattedDate,
                            style: t
                                .mono(
                                  size: 12.5,
                                  weight: FontWeight.w800,
                                  color: t.text,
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
                  ),
                  Container(width: 1, color: t.line),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'DURATION',
                            style: t.mono(
                              size: 9.5,
                              weight: FontWeight.w700,
                              color: t.muted,
                              letterSpacing: 0.8,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            durationLabel,
                            style: t
                                .mono(
                                  size: 12.5,
                                  weight: FontWeight.w800,
                                  color: t.lime,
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
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmployeeCard(BuildContext context, ClientEmployee employee) {
    final t = TerminalTheme.forContext(context);
    final name = _safeEmployeeName(employee);
    final hasPhoto =
        employee.photo != null && employee.photo!.trim().isNotEmpty;

    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      borderWidth: 1,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          if (hasPhoto)
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: t.panel,
                border: Border.all(color: t.lime, width: 1.5),
              ),
              child: AuthedNetworkImage(
                url: employee.photo!,
                width: 49,
                height: 49,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    TerminalMonogramTile(name: name, accent: t.lime, size: 49),
              ),
            )
          else
            TerminalMonogramTile(name: name, accent: t.lime, size: 52),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.display(
                    size: 16,
                    weight: FontWeight.w800,
                    color: t.text,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  employee.phone?.trim().isNotEmpty == true
                      ? 'Support Worker • ${employee.phone}'
                      : 'Support Worker',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 10.5,
                    weight: FontWeight.w600,
                    color: t.muted,
                  ),
                ),
              ],
            ),
          ),
          if (employee.phone != null && employee.phone!.trim().isNotEmpty) ...[
            const SizedBox(width: 8),
            Material(
              color: t.lime,
              child: InkWell(
                onTap: () => _launchPhone(employee.phone!),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    border: Border.all(color: t.line, width: 1.5),
                  ),
                  child: Tooltip(
                    message: 'Call',
                    child: Icon(
                      Icons.phone,
                      color: terminalInkOn(t.lime),
                      size: 18,
                    ),
                  ),
                ),
              ),
            ),
          ] else ...[
            const SizedBox(width: 8),
            TerminalStatusChip(
              label: 'ASSIGNED',
              color: t.cobalt,
              filled: false,
              fontSize: 9.5,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNotesCard(
    BuildContext context,
    ClientAppointmentDetail appointment,
  ) {
    final t = TerminalTheme.forContext(context);
    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      borderWidth: 1,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'SESSION NOTES',
            style: t.mono(
              size: 10.5,
              weight: FontWeight.w700,
              color: t.muted,
              letterSpacing: 0.9,
            ),
          ),
          const SizedBox(height: 10),
          Divider(color: t.line, height: 1, thickness: 1),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: t.panel,
              border: Border.all(color: t.line, width: 1),
            ),
            child: Text(
              appointment.notes!,
              style: t.mono(
                size: 11.5,
                weight: FontWeight.w500,
                color: t.text,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(
    BuildContext context,
    WidgetRef ref,
    ClientAppointmentDetail appointment,
  ) {
    final t = TerminalTheme.forContext(context);
    return Row(
      children: [
        Expanded(
          child: TerminalActionButton(
            label: 'Report Issue',
            outlined: true,
            borderColor: t.error,
            foreground: t.error,
            onPressed: () =>
                _showRequestDialog(context, ref, 'issue', appointment),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: TerminalActionButton(
            label: 'Request Change',
            background: t.lime,
            foreground: terminalInkOn(t.lime),
            onPressed: () =>
                _showRequestDialog(context, ref, 'change', appointment),
          ),
        ),
      ],
    );
  }

  Future<void> _launchPhone(String phoneNumber) async {
    final Uri launchUri = Uri(scheme: 'tel', path: phoneNumber);
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    }
  }

  Color _getStatusColor(BuildContext context, String status) {
    final t = TerminalTheme.forContext(context);
    switch (status.toLowerCase()) {
      case 'scheduled':
      case 'confirmed':
      case 'en route':
        return t.cobalt;
      case 'pending':
        return t.orange;
      case 'cancelled':
        return t.error;
      case 'completed':
        return t.lime;
      default:
        return t.cobalt;
    }
  }

  void _showRequestDialog(
    BuildContext context,
    WidgetRef ref,
    String type,
    ClientAppointmentDetail appointment,
  ) {
    final t = TerminalTheme.forContext(context);
    final isChange = type == 'change';
    final noteController = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) => BauhausDialog(
        tone: isChange ? BauhausDialogTone.info : BauhausDialogTone.danger,
        icon: isChange ? Icons.edit_calendar : Icons.report_problem_outlined,
        title: Text(isChange ? 'REQUEST CHANGE' : 'REPORT ISSUE'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: t.card,
                border: Border.all(color: t.line, width: 1),
              ),
              child: Text(
                isChange
                    ? 'Describe the changes you need for this appointment.'
                    : 'Describe the issue or concern regarding this appointment.',
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w500,
                  color: t.muted,
                  height: 1.4,
                ),
              ),
            ),
            const SizedBox(height: 12),
            BauhausTextField(
              controller: noteController,
              label: 'DETAILS',
              hintText: 'Enter details...',
              maxLines: 4,
            ),
          ],
        ),
        actions: [
          TerminalActionButton(
            label: 'Cancel',
            outlined: true,
            expand: false,
            height: 40,
            onPressed: () => Navigator.pop(dialogContext),
          ),
          TerminalActionButton(
            label: isChange ? 'Submit Request' : 'Submit Report',
            expand: false,
            height: 40,
            background: isChange ? t.cobalt : t.error,
            foreground: terminalInkOn(isChange ? t.cobalt : t.error),
            onPressed: () async {
              final notes = noteController.text.trim();
              if (notes.isEmpty) return;
              Navigator.pop(dialogContext);
              try {
                await ref
                    .read(clientPortalRepositoryProvider)
                    .requestAppointment({
                      'type': type,
                      'assignmentId': appointment.assignmentId,
                      'scheduleId': appointment.scheduleId,
                      'date': appointment.date,
                      'notes': notes,
                    });
                if (context.mounted) {
                  final snackT = TerminalTheme.forContext(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Request submitted successfully. We will contact you shortly.',
                        style: snackT.mono(
                          size: 12,
                          color: terminalInkOn(snackT.lime),
                        ),
                      ),
                      backgroundColor: snackT.lime,
                      behavior: SnackBarBehavior.floating,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.zero,
                      ),
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  final snackT = TerminalTheme.forContext(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Error: $e',
                        style: snackT.mono(
                          size: 12,
                          color: terminalInkOn(snackT.error),
                        ),
                      ),
                      backgroundColor: snackT.error,
                      behavior: SnackBarBehavior.floating,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.zero,
                      ),
                    ),
                  );
                }
              }
            },
          ),
        ],
      ),
    ).whenComplete(() {
      Future<void>.delayed(
        const Duration(milliseconds: 500),
        noteController.dispose,
      );
    });
  }
}
