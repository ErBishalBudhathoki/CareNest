import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/bauhaus_switch.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../shared/constants/bauhaus_design.dart';
import '../viewmodels/mileage_view_model.dart';
import '../widgets/manual_entry_form.dart';
import '../widgets/tracker_card.dart';
import '../widgets/trip_list_item.dart';

import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

class _MileageTrackerViewBody extends ConsumerWidget {
  const _MileageTrackerViewBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(mileageViewModelProvider);
    final notifier = ref.read(mileageViewModelProvider.notifier);
    final textTheme = TerminalTheme.textTheme(context);

    // Show error snackbar if error exists
    ref.listen<String?>(mileageViewModelProvider.select((s) => s.error), (
      _,
      error,
    ) {
      if (error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error,
              style: textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onError,
              ),
            ),
            backgroundColor: TerminalTheme.errorFor(context),
          ),
        );
      }
    });

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(
          'MILEAGE TRACKER',
          style: textTheme.titleLarge?.copyWith(
            color: Theme.of(context).colorScheme.onPrimary,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.5,
          ),
        ),
        centerTitle: true,
        backgroundColor: TerminalTheme.primaryFor(context),
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        elevation: 0,
        shape: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.onSurface,
            width: 2,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(BauhausDesign.space4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Stitch hero: total mileage telemetry with reimbursement readout.
            Builder(
              builder: (context) {
                final t = TerminalTheme.forContext(context);
                final totalKm = state.recentTrips.fold<double>(
                  0,
                  (sum, trip) => sum + trip.distance,
                );
                final reimbursement = totalKm * 0.99;
                return Container(
                  decoration: BoxDecoration(
                    color: t.card,
                    border: Border.all(color: t.line, width: 2),
                    boxShadow: [
                      BoxShadow(color: t.line, offset: const Offset(4, 4)),
                    ],
                  ),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'TOTAL MILEAGE',
                        style: t.mono(
                          size: 11,
                          color: t.muted,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${totalKm.toStringAsFixed(1)} KM',
                        style: t
                            .mono(size: 32, color: t.lime)
                            .copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                              height: 1.0,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'REIMBURSEMENT \$${reimbursement.toStringAsFixed(2)} • ${state.recentTrips.length} TRIPS • \$0.99/KM',
                        style: t.mono(
                          size: 11,
                          color: t.muted,
                          letterSpacing: 0.8,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: BauhausDesign.space6),

            // 1. Tracker Card
            TrackerCard(
              isTracking: state.isTracking,
              trackingStartTime: state.trackingStartTime,
              onToggle: () => _handleToggle(context, state, notifier),
            ),

            const SizedBox(height: BauhausDesign.space6),

            // 2. Manual Entry Form
            ManualEntryForm(state: state, notifier: notifier),

            const SizedBox(height: BauhausDesign.space6),

            // 3. Recent Trips Header
            BauhausSectionHeader(title: 'RECENT TRIPS'),

            const SizedBox(height: BauhausDesign.space4),

            // 4. Trip List
            if (state.recentTrips.isEmpty)
              BauhausEmptyState(
                title: 'No Trips Yet',
                message: 'Start insights or add a manual entry.',
                icon: Icons.directions_car,
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: state.recentTrips.length,
                itemBuilder: (context, index) {
                  final trip = state.recentTrips[index];
                  String? clientName;
                  if (trip.tripType == 'WITH_CLIENT' && trip.clientId != null) {
                    final clientMap = state.assignableClients.firstWhere(
                      (c) => c['id'] == trip.clientId,
                      orElse: () => <String, String>{},
                    );
                    clientName = clientMap['name'];
                  }
                  return TripListItem(trip: trip, clientName: clientName);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleToggle(
    BuildContext context,
    MileageViewState state,
    MileageViewModel notifier,
  ) async {
    if (state.isTracking) {
      // Stop tracking -> Confirm End Trip
      final distance = await notifier.stopTracking();
      if (context.mounted) {
        _showEndTripDialog(context, state, notifier, distance);
      }
    } else {
      // Start tracking
      await notifier.startTracking();
    }
  }

  void _showEndTripDialog(
    BuildContext context,
    MileageViewState state,
    MileageViewModel notifier,
    double distance,
  ) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => _EndTripDialog(
        distance: distance,
        clients: state.assignableClients,
        onSubmit: (withClient, clientId) async {
          final success = await notifier.submitTrip(
            withClient: withClient,
            clientId: clientId,
          );
          if (context.mounted) {
            if (success) {
              Navigator.pop(context);
              final queuedOffline = notifier.lastTripQueuedOffline;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    queuedOffline
                        ? 'Trip saved offline — it will sync when you are back online'
                        : 'Trip saved successfully!',
                    style: TerminalTheme.textTheme(context).bodyMedium
                        ?.copyWith(
                          color: Theme.of(context).colorScheme.onSecondary,
                        ),
                  ),
                  backgroundColor: queuedOffline
                      ? TerminalTheme.tertiaryFor(context)
                      : TerminalTheme.primaryFor(context),
                ),
              );
            }
          }
        },
      ),
    );
  }
}

class _EndTripDialog extends StatefulWidget {
  final double distance;
  final List<Map<String, String>> clients;
  final Function(bool, String?) onSubmit;

  const _EndTripDialog({
    required this.distance,
    required this.clients,
    required this.onSubmit,
  });

  @override
  State<_EndTripDialog> createState() => _EndTripDialogState();
}

class _EndTripDialogState extends State<_EndTripDialog> {
  bool _isWithClient = false;
  String? _selectedClientId;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(BauhausDesign.space4),
      child: BauhausCard(
        padding: const EdgeInsets.all(BauhausDesign.space6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Trip Complete',
              style: TerminalTheme.textTheme(context).headlineSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: BauhausDesign.space4),
            Text(
              'Total Distance: ${widget.distance.toStringAsFixed(2)} km',
              style: TerminalTheme.textTheme(context).titleMedium,
            ),
            const SizedBox(height: BauhausDesign.space6),

            // Client Toggle
            Row(
              children: [
                Text(
                  'With Client?',
                  style: TerminalTheme.textTheme(
                    context,
                  ).bodyLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
                const Spacer(),
                BauhausSwitch(
                  value: _isWithClient,
                  onChanged: (val) => setState(() => _isWithClient = val),
                  variant: BauhausSwitchVariant.primary,
                ),
              ],
            ),

            if (_isWithClient) ...[
              const SizedBox(height: BauhausDesign.space4),
              if (widget.clients.isEmpty)
                Text(
                  'No assigned clients found for this account.',
                  style: TerminalTheme.textTheme(context).bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                )
              else
                DropdownButtonFormField<String>(
                  initialValue: _selectedClientId,
                  decoration: BauhausDesign.inputDecoration(
                    context,
                    'Select Client',
                  ),
                  dropdownColor: Theme.of(context).colorScheme.surface,
                  items: widget.clients
                      .map(
                        (client) => DropdownMenuItem(
                          value: client['id'],
                          child: Text(
                            client['name'] ?? client['id'] ?? 'Unknown Client',
                            style: TerminalTheme.textTheme(context).bodyMedium,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (val) => setState(() => _selectedClientId = val),
                ),
            ],

            const SizedBox(height: BauhausDesign.space8),

            BauhausActionButton(
              text: 'Submit Trip',
              onPressed: () =>
                  widget.onSubmit(_isWithClient, _selectedClientId),
              isFullWidth: true,
            ),
          ],
        ),
      ),
    );
  }
}

/// Dark Kinetic Terminal wrapper: applies the employee app theme above
/// [MileageTrackerView] so the screen and anything it opens (dialogs, sheets) render in
/// the terminal palette.
class MileageTrackerView extends StatelessWidget {
  const MileageTrackerView({super.key});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _MileageTrackerViewBody(),
    );
  }
}
