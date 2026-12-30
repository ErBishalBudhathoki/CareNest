import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:flutter/material.dart';
import '../../../shared/constants/bauhaus_design.dart';
import '../models/trip_model.dart';

import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

class TripListItem extends StatelessWidget {
  final Trip trip;
  final String? clientName;

  const TripListItem({super.key, required this.trip, this.clientName});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: BauhausDesign.space3),
      child: BauhausCard(
        child: Row(
          children: [
            // Status Chip
            _buildStatusChip(context),
            const SizedBox(width: BauhausDesign.space4),

            // Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _getClientName(),
                    style: TerminalTheme.textTheme(context).titleMedium
                        ?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                  ),
                  const SizedBox(height: BauhausDesign.space1),
                  Text(
                    trip.date.toString().split(' ')[0], // Or use DateFormat
                    style: TerminalTheme.textTheme(context).bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),

            // Distance Badge
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: BauhausDesign.space3,
                vertical: BauhausDesign.space1,
              ),
              decoration: BoxDecoration(
                color: Theme.of(
                  context,
                ).colorScheme.outline.withValues(alpha: 0.1),
                border: Border.all(
                  color: Theme.of(context).colorScheme.outline,
                  width: 1,
                ),
              ),
              child: Text(
                '${trip.distance.toStringAsFixed(1)} km',
                style: TerminalTheme.textTheme(context).labelLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getClientName() {
    if (trip.tripType == 'WITH_CLIENT') {
      return clientName ?? 'Client Trip';
    } else if (trip.tripType == 'BETWEEN_CLIENTS') {
      return 'Between Clients';
    } else {
      return 'Commute';
    }
  }

  Widget _buildStatusChip(BuildContext context) {
    BauhausChipVariant variant = BauhausChipVariant.neutral;
    if (trip.status == 'APPROVED') variant = BauhausChipVariant.success;
    if (trip.status == 'REJECTED') variant = BauhausChipVariant.error;
    if (trip.status == 'PENDING') variant = BauhausChipVariant.warning;

    // Use a small icon or initial instead of full chip to save space if needed?
    // Or just a small dot?
    // Let's use a small dot/icon styled container for compact list item

    Color color = Theme.of(context).colorScheme.onSurfaceVariant;
    IconData icon = Icons.help_outline;

    switch (variant) {
      case BauhausChipVariant.success:
        color = TerminalTheme.primaryFor(context);
        icon = Icons.check;
        break;
      case BauhausChipVariant.error:
        color = TerminalTheme.errorFor(context);
        icon = Icons.close;
        break;
      case BauhausChipVariant.warning:
        color = TerminalTheme.tertiaryFor(context);
        icon = Icons.access_time;
        break;
      default:
        color = Theme.of(context).colorScheme.onSurfaceVariant;
        break;
    }

    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        border: Border.all(color: color, width: 1.5),
      ),
      child: Icon(
        icon,
        size: 16,
        color: Theme.of(context).colorScheme.onSurface,
      ),
    );
  }
}
