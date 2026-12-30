import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/schedule/models/shift_model.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:flutter/material.dart';

class WorkerShiftCard extends StatelessWidget {
  final ShiftModel shift;

  const WorkerShiftCard({super.key, required this.shift});

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final statusAccent = _statusColor(t, shift.status);
    final stripeAccent = shift.isIrregularSil ? t.orange : statusAccent;
    final rawClientName = (shift.clientName ?? '').trim();
    final clientName = rawClientName.isNotEmpty
        ? rawClientName
        : 'Unknown Client';
    final hours = shift.durationHours;
    final hoursTag = hours > 0 ? '${hours.toStringAsFixed(1)}H' : null;
    final fillChip =
        shift.status == ShiftStatus.approved ||
        shift.status == ShiftStatus.pending;

    return TerminalPanel(
      color: t.card,
      borderColor: shift.isIrregularSil ? t.orange : t.line,
      borderWidth: 1.5,
      stripeColor: stripeAccent,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: t.panel,
              border: Border(bottom: BorderSide(color: t.line, width: 1)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${_formatDate(shift.startTime)}  •  ${_formatTime(shift.startTime)} - ${_formatTime(shift.endTime)}'
                        .toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t
                        .mono(
                          size: 10.5,
                          weight: FontWeight.w700,
                          color: t.text,
                          letterSpacing: 0.5,
                        )
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ),
                if (hoursTag != null) ...[
                  const SizedBox(width: 8),
                  Text(
                    hoursTag,
                    style: t
                        .mono(
                          size: 10,
                          weight: FontWeight.w700,
                          color: t.muted,
                          letterSpacing: 0.5,
                        )
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ],
                const SizedBox(width: 8),
                TerminalStatusChip(
                  label: shift.status.value.toUpperCase(),
                  color: statusAccent,
                  filled: fillChip,
                  fontSize: 9.5,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    TerminalMonogramTile(
                      name: clientName,
                      accent: statusAccent,
                      size: 38,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            clientName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.display(
                              size: 16,
                              weight: FontWeight.w800,
                              color: t.text,
                              letterSpacing: 0.2,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              Icon(Icons.location_on, color: t.muted, size: 13),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  'Location details unavailable',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: t.mono(
                                    size: 10.5,
                                    weight: FontWeight.w500,
                                    color: t.muted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                // Milestone 4.3: Support worker indicator for irregular SIL / crisis shift
                if (shift.isIrregularSil) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: t.orange.withValues(
                        alpha: t.isLight ? 0.14 : 0.16,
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
                                'IRREGULAR SIL / CRISIS STAFFING',
                                style: t.mono(
                                  size: 10.5,
                                  weight: FontWeight.w800,
                                  color: t.orange,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (shift.crisisJustificationNotes != null &&
                            shift.crisisJustificationNotes!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            shift.crisisJustificationNotes!,
                            style: t.mono(
                              size: 10.5,
                              weight: FontWeight.w500,
                              color: t.text,
                              height: 1.35,
                            ),
                          ),
                        ],
                        if (shift.incidentReportReference != null &&
                            shift.incidentReportReference!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            'REF // ${shift.incidentReportReference!}',
                            style: t.mono(
                              size: 9.5,
                              weight: FontWeight.w700,
                              color: t.muted,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _statusColor(TerminalThemeContext t, ShiftStatus status) {
    switch (status) {
      case ShiftStatus.approved:
        return t.lime;
      case ShiftStatus.completed:
        return t.cobalt;
      case ShiftStatus.cancelled:
        return t.error;
      case ShiftStatus.pending:
        return t.orange;
    }
  }

  String _formatTime(DateTime dt) {
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  String _formatDate(DateTime dt) {
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }
}
