import 'package:flutter/material.dart';
import 'package:carenest/app/features/analytics/theme/bauhaus_theme.dart';
import 'package:carenest/app/features/schedule/models/shift_model.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

class WorkerShiftCard extends StatelessWidget {
  final ShiftModel shift;

  const WorkerShiftCard({super.key, required this.shift});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BauhausTheme.blockDecorationFor(context).copyWith(
        border: Border.all(
          color: Theme.of(context).colorScheme.outline,
          width: 2,
        ),
      ),
      child: Column(
        children: [
          // Header: Date & Time (Blue Background)
          Container(
            padding: const EdgeInsets.all(12),
            color: BauhausTheme.blue,
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _formatDate(shift.startTime),
                  style: BauhausTheme.labelStyle.copyWith(
                    color: BauhausTheme.white,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${_formatTime(shift.startTime)} - ${_formatTime(shift.endTime)}',
                      style: BauhausTheme.subHeaderStyle.copyWith(
                        color: BauhausTheme.white,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: const BoxDecoration(
                        color: BauhausTheme.white,
                      ),
                      child: Text(
                        shift.status.value.toUpperCase(),
                        style: BauhausTheme.labelStyle.copyWith(
                          color: BauhausTheme.textDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Body: Client & Location
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.person,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      shift.clientName ?? 'Unknown Client',
                      style: BauhausTheme.subHeaderStyle,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(
                      Icons.location_on,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Location details unavailable', // Location string parsing needed if complex
                        style: BauhausTheme.bodyStyle,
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
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: TerminalTheme.primary,
                      border: Border.all(
                        color: Theme.of(context).colorScheme.onSurface,
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.warning_amber_rounded,
                              size: 16,
                              color: TerminalTheme.textDark,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'IRREGULAR SIL / CRISIS STAFFING',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: TerminalTheme.textDark,
                              ),
                            ),
                          ],
                        ),
                        if (shift.crisisJustificationNotes != null &&
                            shift.crisisJustificationNotes!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            shift.crisisJustificationNotes!,
                            style: TextStyle(
                              fontSize: 11,
                              color: TerminalTheme.textDark,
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

  String _formatTime(DateTime dt) {
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  String _formatDate(DateTime dt) {
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }
}
