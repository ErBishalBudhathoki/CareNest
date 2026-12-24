import 'package:carenest/app/features/client_portal/models/client_portal_models.dart';
import 'package:carenest/app/features/client_portal/repositories/client_portal_repository.dart';
import 'package:carenest/app/features/client_portal/viewmodels/client_appointment_viewmodel.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

InputDecoration _activeInputDecoration(BuildContext context, String hint) {
  final colorScheme = Theme.of(context).colorScheme;
  return InputDecoration(
    filled: true,
    fillColor: colorScheme.surfaceContainer,
    hintText: hint,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.zero,
      borderSide: BorderSide(color: colorScheme.outline, width: 2),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.zero,
      borderSide: BorderSide(color: colorScheme.outline, width: 2),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.zero,
      borderSide: BorderSide(color: colorScheme.primary, width: 2),
    ),
  );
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
    final params = AppointmentParams(
      assignmentId: assignmentId,
      scheduleId: scheduleId,
    );
    final appointmentState = ref.watch(clientAppointmentDetailProvider(params));

    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text(
          'APPOINTMENT DETAILS',
          style: TerminalTheme.textTheme(context).titleLarge?.copyWith(
            color: Theme.of(context).colorScheme.onPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        centerTitle: true,
        backgroundColor: TerminalTheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.onSurface,
            width: 2,
          ),
        ),
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: Theme.of(context).colorScheme.onPrimary,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: appointmentState.when(
        data: (appointment) => _buildContent(context, ref, appointment),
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
    );
  }

  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    ClientAppointmentDetail appointment,
  ) {
    return Stack(
      children: [
        SingleChildScrollView(
          padding: const EdgeInsets.all(BauhausDesign.space4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDateHeader(context, appointment),
              const SizedBox(height: BauhausDesign.space4),
              if (appointment.employee != null) ...[
                _buildEmployeeCard(context, appointment.employee!),
                const SizedBox(height: BauhausDesign.space4),
              ],
              _buildServiceCard(context, appointment),
              const SizedBox(height: BauhausDesign.space4),
              _buildLocationCard(context, appointment),
              const SizedBox(height: BauhausDesign.space4),
              _buildNotesCard(context, appointment),
              const SizedBox(height: 100),
            ],
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: _buildActionButtons(context, ref, appointment),
        ),
      ],
    );
  }

  Widget _buildDateHeader(
    BuildContext context,
    ClientAppointmentDetail appointment,
  ) {
    DateTime? date;
    try {
      date = DateTime.parse(appointment.date);
    } catch (_) {}

    final dayName = date != null ? DateFormat('EEEE').format(date) : '';
    final formattedDate = date != null
        ? DateFormat('dd/MM/yyyy').format(date)
        : appointment.date;
    final status = appointment.status.isNotEmpty
        ? appointment.status
        : 'Scheduled';
    final colorScheme = Theme.of(context).colorScheme;
    final statusColor = _getStatusColor(context, status);
    final statusForeground = statusColor == colorScheme.error
        ? colorScheme.onError
        : statusColor == colorScheme.secondary
        ? colorScheme.onSecondary
        : statusColor == colorScheme.primary
        ? colorScheme.onPrimary
        : colorScheme.onInverseSurface;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(BauhausDesign.space4),
      decoration: BoxDecoration(
        color: colorScheme.secondary,
        borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline,
          width: 2,
        ),
        boxShadow: const [BauhausDesign.shadowHard],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(BauhausDesign.space4),
            decoration: BoxDecoration(
              color: colorScheme.onSecondary.withValues(alpha: 0.2),
            ),
            child: Icon(
              Icons.calendar_today,
              size: 40,
              color: colorScheme.onSecondary,
            ),
          ),
          const SizedBox(height: BauhausDesign.space4),
          Text(
            dayName.toUpperCase(),
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: colorScheme.onSecondary.withValues(alpha: 0.8),
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: BauhausDesign.space1),
          Text(
            formattedDate,
            style: GoogleFonts.oswald(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: colorScheme.onSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: BauhausDesign.space3),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: BauhausDesign.space4,
              vertical: BauhausDesign.space2,
            ),
            decoration: BoxDecoration(
              color: colorScheme.surface,
              borderRadius: BorderRadius.circular(BauhausDesign.radiusSm),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.access_time, color: colorScheme.secondary, size: 18),
                const SizedBox(width: BauhausDesign.space2),
                Text(
                  '${appointment.startTime} - ${appointment.endTime}',
                  style: GoogleFonts.oswald(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.secondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: BauhausDesign.space3),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: BauhausDesign.space2,
              vertical: BauhausDesign.space1,
            ),
            decoration: BoxDecoration(
              color: statusColor,
              borderRadius: BorderRadius.circular(BauhausDesign.radiusXs),
            ),
            child: Text(
              status.toUpperCase(),
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: statusForeground,
                letterSpacing: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmployeeCard(BuildContext context, ClientEmployee employee) {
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
                  Icons.person_outline,
                  color: TerminalTheme.primary,
                  size: 18,
                ),
              ),
              const SizedBox(width: BauhausDesign.space3),
              Text(
                'SUPPORT WORKER',
                style: TerminalTheme.textTheme(context).labelLarge?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: BauhausDesign.space4),
          Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  border: Border.all(
                    color: Theme.of(context).colorScheme.outline,
                    width: 2,
                  ),
                  image: employee.photo != null
                      ? DecorationImage(
                          image: NetworkImage(employee.photo!),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: employee.photo == null
                    ? Icon(
                        Icons.person,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        size: 30,
                      )
                    : null,
              ),
              const SizedBox(width: BauhausDesign.space4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${employee.firstName} ${employee.lastName}',
                      style: TerminalTheme.textTheme(
                        context,
                      ).titleMedium?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    if (employee.phone != null) ...[
                      const SizedBox(height: BauhausDesign.space1),
                      Row(
                        children: [
                          Icon(
                            Icons.phone_outlined,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                            size: 14,
                          ),
                          const SizedBox(width: BauhausDesign.space1),
                          Text(
                            employee.phone!,
                            style: TerminalTheme.textTheme(context)
                                .bodyMedium
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (employee.phone != null)
                BauhausIconButton(
                  onPressed: () => _launchPhone(employee.phone!),
                  icon: Icons.phone,
                  variant: BauhausActionVariant.primary,
                  tooltip: 'Call',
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
    return BauhausCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(BauhausDesign.space2),
                decoration: BoxDecoration(
                  color: TerminalTheme.warning.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(BauhausDesign.radiusSm),
                  border: Border.all(
                    color: TerminalTheme.warning.withValues(alpha: 0.3),
                  ),
                ),
                child: Icon(
                  Icons.medical_services_outlined,
                  color: TerminalTheme.warning,
                  size: 18,
                ),
              ),
              const SizedBox(width: BauhausDesign.space3),
              Text(
                'SERVICE DETAILS',
                style: TerminalTheme.textTheme(context).labelLarge?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: BauhausDesign.space4),
          _buildDetailRow(
            context,
            'Service Type',
            appointment.serviceName ?? 'Not specified',
            Icons.category_outlined,
          ),
          if (appointment.services != null &&
              appointment.services!.isNotEmpty) ...[
            const SizedBox(height: BauhausDesign.space3),
            _buildDetailRow(
              context,
              'Services',
              appointment.services!.join(', '),
              Icons.list_alt,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLocationCard(
    BuildContext context,
    ClientAppointmentDetail appointment,
  ) {
    return BauhausCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(BauhausDesign.space2),
                decoration: BoxDecoration(
                  color: TerminalTheme.secondary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(BauhausDesign.radiusSm),
                  border: Border.all(
                    color: TerminalTheme.secondary.withValues(alpha: 0.3),
                  ),
                ),
                child: Icon(
                  Icons.location_on_outlined,
                  color: TerminalTheme.secondary,
                  size: 18,
                ),
              ),
              const SizedBox(width: BauhausDesign.space3),
              Text(
                'LOCATION',
                style: TerminalTheme.textTheme(context).labelLarge?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: BauhausDesign.space4),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(BauhausDesign.space4),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(BauhausDesign.radiusSm),
              border: Border.all(
                color: Theme.of(
                  context,
                ).colorScheme.outline.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.home_outlined,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  size: 20,
                ),
                const SizedBox(width: BauhausDesign.space3),
                Expanded(
                  child: Text(
                    appointment.location ?? 'Client Home',
                    style: TerminalTheme.textTheme(
                      context,
                    ).bodyMedium?.copyWith(fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotesCard(
    BuildContext context,
    ClientAppointmentDetail appointment,
  ) {
    if (appointment.notes == null || appointment.notes!.isEmpty) {
      return const SizedBox.shrink();
    }

    return BauhausCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(BauhausDesign.space2),
                decoration: BoxDecoration(
                  color: Theme.of(
                    context,
                  ).colorScheme.outline.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(BauhausDesign.radiusSm),
                  border: Border.all(
                    color: Theme.of(
                      context,
                    ).colorScheme.outline.withValues(alpha: 0.3),
                  ),
                ),
                child: Icon(
                  Icons.notes_outlined,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  size: 18,
                ),
              ),
              const SizedBox(width: BauhausDesign.space3),
              Text(
                'NOTES',
                style: TerminalTheme.textTheme(context).labelLarge?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: BauhausDesign.space4),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(BauhausDesign.space4),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(BauhausDesign.radiusSm),
              border: Border.all(
                color: Theme.of(
                  context,
                ).colorScheme.outline.withValues(alpha: 0.3),
              ),
            ),
            child: Text(
              appointment.notes!,
              style: TerminalTheme.textTheme(context).bodyMedium,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(
    BuildContext context,
    String label,
    String value,
    IconData icon,
  ) {
    return Row(
      children: [
        Icon(
          icon,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          size: 18,
        ),
        const SizedBox(width: BauhausDesign.space3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TerminalTheme.textTheme(context).labelSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              Text(
                value,
                style: TerminalTheme.textTheme(
                  context,
                ).bodyMedium?.copyWith(fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons(
    BuildContext context,
    WidgetRef ref,
    ClientAppointmentDetail appointment,
  ) {
    return Container(
      padding: const EdgeInsets.all(BauhausDesign.space4),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          top: BorderSide(
            color: Theme.of(context).colorScheme.outline,
            width: 2,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).colorScheme.shadow.withValues(alpha: 0.1),
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            BauhausActionButton(
              text: 'Request Change',
              icon: Icons.edit_calendar,
              isFullWidth: true,
              variant: BauhausActionVariant.secondary,
              onPressed: () =>
                  _showRequestDialog(context, ref, 'change', appointment),
            ),
            const SizedBox(height: BauhausDesign.space3),
            BauhausActionButton(
              text: 'Report Issue',
              icon: Icons.report_problem_outlined,
              isFullWidth: true,
              variant: BauhausActionVariant.ghost,
              textColor: TerminalTheme.error,
              onPressed: () =>
                  _showRequestDialog(context, ref, 'issue', appointment),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _launchPhone(String phoneNumber) async {
    final Uri launchUri = Uri(scheme: 'tel', path: phoneNumber);
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    }
  }

  Color _getStatusColor(BuildContext context, String status) {
    switch (status.toLowerCase()) {
      case 'scheduled':
      case 'confirmed':
        return TerminalTheme.success;
      case 'pending':
        return TerminalTheme.warning;
      case 'cancelled':
        return TerminalTheme.error;
      case 'completed':
        return TerminalTheme.secondary;
      default:
        return Theme.of(context).colorScheme.inverseSurface;
    }
  }

  void _showRequestDialog(
    BuildContext context,
    WidgetRef ref,
    String type,
    ClientAppointmentDetail appointment,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final noteController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
          side: BorderSide(color: colorScheme.outline, width: 2),
        ),
        title: Row(
          children: [
            Icon(
              type == 'change'
                  ? Icons.edit_calendar
                  : Icons.report_problem_outlined,
              color: type == 'change'
                  ? TerminalTheme.secondary
                  : TerminalTheme.error,
            ),
            const SizedBox(width: BauhausDesign.space2),
            Text(
              type == 'change' ? 'Request Change' : 'Report Issue',
              style: GoogleFonts.oswald(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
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
              child: Text(
                type == 'change'
                    ? 'Describe the changes you need for this appointment.'
                    : 'Describe the issue or concern regarding this appointment.',
                style: TerminalTheme.textTheme(context).bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: BauhausDesign.space4),
            TextField(
              controller: noteController,
              decoration: _activeInputDecoration(context, 'Enter details...'),
              maxLines: 4,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'CANCEL',
              style: TextStyle(color: Theme.of(context).colorScheme.outline),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: type == 'change'
                  ? TerminalTheme.secondary
                  : TerminalTheme.error,
              foregroundColor: type == 'change'
                  ? colorScheme.onSecondary
                  : colorScheme.onError,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(BauhausDesign.radiusSm),
              ),
            ),
            onPressed: () async {
              if (noteController.text.isEmpty) return;
              Navigator.pop(context);
              try {
                await ref
                    .read(clientPortalRepositoryProvider)
                    .requestAppointment({
                      'type': type,
                      'assignmentId': appointment.assignmentId,
                      'scheduleId': appointment.scheduleId,
                      'date': appointment.date,
                      'notes': noteController.text,
                    });
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text(
                        'Request submitted successfully. We will contact you shortly.',
                      ),
                      backgroundColor: TerminalTheme.success,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          BauhausDesign.radiusSm,
                        ),
                      ),
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error: $e'),
                      backgroundColor: TerminalTheme.error,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              }
            },
            child: Text(type == 'change' ? 'SUBMIT REQUEST' : 'SUBMIT REPORT'),
          ),
        ],
      ),
    );
  }
}
