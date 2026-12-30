import 'package:carenest/app/core/providers/app_providers.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/realtime_portal/models/realtime_portal_models.dart';
import 'package:carenest/app/features/realtime_portal/widgets/portal_widgets.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

/// Provider to fetch detailed service confirmation for an appointment.
final serviceConfirmationDetailsProvider = FutureProvider.family
    .autoDispose<ServiceConfirmation?, String>((ref, appointmentId) async {
      final api = ref.read(apiMethodProvider);
      final response = await api.getServiceConfirmation(
        appointmentId: appointmentId,
      );
      if (response['success'] == true && response['data'] != null) {
        return ServiceConfirmation.fromJson(response['data']);
      }
      return null;
    });

/// Shared Dark Kinetic Terminal modal sheet for inspecting digital signatures,
/// ratings, checklists, and incidents on a completed service shift.
///
/// Reused by both `AdminServiceConfirmationsView` and `AppointmentTimelineView`.
Future<void> showVerificationInsightsSheet(
  BuildContext context, {
  required String appointmentId,
  required String workerName,
  required String serviceName,
  required String dateLabel,
  required String timeRange,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
    builder: (_) => _VerificationInsightsSheet(
      appointmentId: appointmentId,
      workerName: workerName,
      serviceName: serviceName,
      dateLabel: dateLabel,
      timeRange: timeRange,
    ),
  );
}

class _VerificationInsightsSheet extends ConsumerWidget {
  final String appointmentId;
  final String workerName;
  final String serviceName;
  final String dateLabel;
  final String timeRange;

  const _VerificationInsightsSheet({
    required this.appointmentId,
    required this.workerName,
    required this.serviceName,
    required this.dateLabel,
    required this.timeRange,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = TerminalTheme.forContext(context);
    final detailState = ref.watch(
      serviceConfirmationDetailsProvider(appointmentId),
    );

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.86,
      ),
      decoration: BoxDecoration(
        color: t.panel,
        border: Border(top: BorderSide(color: t.lime, width: 2)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header strip
          Container(
            padding: const EdgeInsets.fromLTRB(14, 14, 10, 12),
            decoration: BoxDecoration(
              color: t.card,
              border: Border(bottom: BorderSide(color: t.line, width: 1.5)),
            ),
            child: Row(
              children: [
                Container(width: 4, height: 22, color: t.lime),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'VERIFICATION INSIGHTS',
                        style: t.display(
                          size: 16,
                          weight: FontWeight.w800,
                          color: t.text,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        'SHIFT AUDIT // $dateLabel',
                        style: t.mono(
                          size: 9,
                          weight: FontWeight.w700,
                          color: t.muted,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ],
                  ),
                ),
                InkWell(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: t.panel,
                      border: Border.all(color: t.line, width: 1.5),
                    ),
                    child: Icon(Icons.close, size: 18, color: t.text),
                  ),
                ),
              ],
            ),
          ),

          Flexible(
            child: detailState.when(
              loading: () => const SizedBox(
                height: 240,
                child: Center(child: BauhausLoadingState()),
              ),
              error: (error, _) => SizedBox(
                height: 240,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: PortalNoticeBanner(
                      message: 'No submission record found: $error',
                    ),
                  ),
                ),
              ),
              data: (confirmation) {
                if (confirmation == null) {
                  return SizedBox(
                    height: 220,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          'Detailed confirmation data is pending client submission.',
                          textAlign: TextAlign.center,
                          style: t.mono(
                            size: 12,
                            weight: FontWeight.w600,
                            color: t.muted,
                          ),
                        ),
                      ),
                    ),
                  );
                }

                return SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    14,
                    14,
                    14,
                    20 + MediaQuery.of(context).padding.bottom,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Shift metadata block
                      Container(
                        decoration: BoxDecoration(
                          color: t.card,
                          border: Border.all(color: t.line, width: 1),
                        ),
                        child: Column(
                          children: [
                            _MetaRow(label: 'SERVICE', value: serviceName),
                            Divider(color: t.line, height: 1),
                            _MetaRow(label: 'WORKER', value: workerName),
                            Divider(color: t.line, height: 1),
                            _MetaRow(
                              label: 'WINDOW',
                              value: '$dateLabel • $timeRange',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Rating strip
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'SHIFT QUALITY',
                              style: t.mono(
                                size: 10,
                                weight: FontWeight.w700,
                                color: t.muted,
                                letterSpacing: 0.9,
                              ),
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: List.generate(
                              5,
                              (index) => Padding(
                                padding: const EdgeInsets.only(left: 2),
                                child: Icon(
                                  index < (confirmation.rating ?? 0)
                                      ? Icons.star
                                      : Icons.star_border,
                                  size: 20,
                                  color: index < (confirmation.rating ?? 0)
                                      ? t.orange
                                      : t.muted,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (confirmation.feedback != null &&
                          confirmation.feedback!.trim().isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: t.card,
                            border: Border.all(color: t.line, width: 1),
                          ),
                          child: Text(
                            '"${confirmation.feedback!.trim()}"',
                            style: t.display(
                              size: 13,
                              weight: FontWeight.w500,
                              color: t.text,
                              fontStyle: FontStyle.italic,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),

                      // Checklist
                      const PortalSectionBar(title: 'Task Checklist'),
                      const SizedBox(height: 8),
                      if (confirmation.checklist == null ||
                          confirmation.checklist!.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: t.card,
                            border: Border.all(color: t.line, width: 1),
                          ),
                          child: Text(
                            'No tasks configured for this shift.',
                            style: t.mono(size: 11, color: t.muted),
                          ),
                        )
                      else
                        Container(
                          decoration: BoxDecoration(
                            color: t.card,
                            border: Border.all(color: t.line, width: 1),
                          ),
                          child: Column(
                            children: [
                              for (
                                var i = 0;
                                i < confirmation.checklist!.length;
                                i++
                              ) ...[
                                if (i > 0) Divider(color: t.line, height: 1),
                                _ChecklistAuditRow(
                                  item: confirmation.checklist![i],
                                ),
                              ],
                            ],
                          ),
                        ),
                      const SizedBox(height: 16),

                      // Electronic signature secured block
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: t.primaryContainer,
                          border: Border.all(color: t.lime, width: 1.5),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.verified_user_outlined,
                              size: 20,
                              color: t.isLight ? t.onPrimaryContainer : t.lime,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'SIGNATURE SECURED',
                                    style: t.mono(
                                      size: 11,
                                      weight: FontWeight.w800,
                                      color: t.isLight
                                          ? t.onPrimaryContainer
                                          : t.lime,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    DateFormat(
                                      'dd MMM yyyy • HH:mm',
                                    ).format(confirmation.timestamp.toLocal()),
                                    style: t.mono(
                                      size: 10,
                                      weight: FontWeight.w600,
                                      color: t.isLight
                                          ? t.onPrimaryContainer
                                          : t.text,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              confirmation.signatureId.length > 10
                                  ? 'SIG-${confirmation.signatureId.substring(confirmation.signatureId.length - 6).toUpperCase()}'
                                  : confirmation.signatureId.toUpperCase(),
                              style: t.mono(
                                size: 10,
                                weight: FontWeight.w700,
                                color: t.isLight
                                    ? t.onPrimaryContainer
                                    : t.text,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Incidents (if any)
                      if (confirmation.incidents != null &&
                          confirmation.incidents!.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        PortalSectionBar(
                          title: 'Shift Alerts / Incidents',
                          trailing: '${confirmation.incidents!.length}',
                          accent: t.orange,
                        ),
                        const SizedBox(height: 8),
                        for (final incident in confirmation.incidents!) ...[
                          Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: t.orange.withValues(
                                alpha: t.isLight ? 0.1 : 0.12,
                              ),
                              border: Border.all(color: t.orange, width: 1.5),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.warning_amber_rounded,
                                      size: 16,
                                      color: t.orange,
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        '${incident.category.toUpperCase()} (${incident.severity.toUpperCase()})',
                                        style: t.mono(
                                          size: 11,
                                          weight: FontWeight.w800,
                                          color: t.orange,
                                          letterSpacing: 0.6,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  incident.description,
                                  style: t.display(
                                    size: 13,
                                    weight: FontWeight.w500,
                                    color: t.text,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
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

class _MetaRow extends StatelessWidget {
  final String label;
  final String value;

  const _MetaRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      child: Row(
        children: [
          SizedBox(
            width: 78,
            child: Text(
              label,
              style: t.mono(
                size: 10,
                weight: FontWeight.w700,
                color: t.muted,
                letterSpacing: 0.7,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.mono(size: 11, weight: FontWeight.w700, color: t.text),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChecklistAuditRow extends StatelessWidget {
  final ChecklistItem item;

  const _ChecklistAuditRow({required this.item});

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final completed = item.completed ?? false;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 20,
            height: 20,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: completed ? t.lime : Colors.transparent,
              border: Border.all(
                color: completed ? t.lime : t.line,
                width: 1.5,
              ),
            ),
            child: completed
                ? Icon(Icons.check, size: 14, color: t.onPrimary)
                : null,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              item.item,
              style: t.display(
                size: 13,
                weight: FontWeight.w600,
                color: completed ? t.muted : t.text,
                decoration: completed ? TextDecoration.lineThrough : null,
              ),
            ),
          ),
          if (item.required) ...[
            const SizedBox(width: 8),
            PortalStatusChip(
              label: 'REQ',
              color: t.orange,
              fontSize: 9,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            ),
          ],
        ],
      ),
    );
  }
}
