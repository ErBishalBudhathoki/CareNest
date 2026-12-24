import 'dart:async';

import 'package:carenest/app/features/realtime_portal/models/realtime_portal_models.dart';
import 'package:carenest/app/features/realtime_portal/viewmodels/realtime_tracking_viewmodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

/// Live Insights — worker location for the active shift.
///
/// Location updates are published by the worker's device to
/// `POST /realtime-portal/tracking/update`; this screen polls
/// `GET /realtime-portal/tracking/live/:appointmentId` every 10 seconds.
class LiveTrackingView extends ConsumerStatefulWidget {
  final String? appointmentId;

  const LiveTrackingView({super.key, this.appointmentId});

  @override
  ConsumerState<LiveTrackingView> createState() => _LiveTrackingViewState();
}

class _LiveTrackingViewState extends ConsumerState<LiveTrackingView> {
  static const Duration _pollInterval = Duration(seconds: 10);

  GoogleMapController? _mapController;
  Set<Marker> _markers = {};
  Timer? _pollTimer;
  String? _appointmentId;
  LatLng? _lastMapped;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  void _bootstrap() {
    final args =
        ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    final fromArgs = args?['appointmentId'] as String?;
    final state = ref.read(realtimeTrackingViewModelProvider);
    _appointmentId = (widget.appointmentId != null &&
            widget.appointmentId!.isNotEmpty)
        ? widget.appointmentId
        : ((fromArgs != null && fromArgs.isNotEmpty)
              ? fromArgs
              : state.activeAppointmentId);

    _applyLocation(state.liveLocation);

    if (_appointmentId != null && _appointmentId!.isNotEmpty) {
      _refresh(silent: state.liveLocation != null);
      _pollTimer = Timer.periodic(
        _pollInterval,
        (_) => _refresh(silent: true),
      );
    }
  }

  Future<void> _refresh({required bool silent}) async {
    final appointmentId = _appointmentId;
    if (appointmentId == null || appointmentId.isEmpty) return;
    await ref
        .read(realtimeTrackingViewModelProvider.notifier)
        .getLiveTracking(appointmentId: appointmentId, silent: silent);
    if (!mounted) return;
    _applyLocation(ref.read(realtimeTrackingViewModelProvider).liveLocation);
  }

  void _applyLocation(LiveLocation? location) {
    if (location == null) {
      if (_markers.isNotEmpty) {
        setState(() {
          _markers = {};
          _lastMapped = null;
        });
      }
      return;
    }
    final position = LatLng(location.latitude, location.longitude);
    if (_lastMapped == position && _markers.isNotEmpty) return;
    _lastMapped = position;
    setState(() {
      _markers = {
        Marker(
          markerId: const MarkerId('worker'),
          position: position,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
          infoWindow: const InfoWindow(title: 'Worker Location'),
        ),
      };
    });
    _mapController?.animateCamera(CameraUpdate.newLatLng(position));
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _mapController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final state = ref.watch(realtimeTrackingViewModelProvider);

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        backgroundColor: TerminalTheme.primary,
        foregroundColor: colorScheme.onPrimary,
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
        centerTitle: true,
        title: Text(
          'Live Insights',
          style: TerminalTheme.textTheme(context).titleLarge?.copyWith(
            color: colorScheme.onPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: colorScheme.onPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh_rounded, color: colorScheme.onPrimary),
            tooltip: 'Refresh',
            onPressed: () => _refresh(silent: false),
          ),
          if (state.isTracking)
            Container(
              margin: const EdgeInsets.only(right: 16),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: colorScheme.secondary),
              child: Row(
                children: [
                  Icon(Icons.circle, color: colorScheme.onSecondary, size: 8),
                  SizedBox(width: 6),
                  Text(
                    'LIVE',
                    style: TextStyle(
                      color: colorScheme.onSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Map
                Expanded(
                  flex: 2,
                  child: GoogleMap(
                    initialCameraPosition: CameraPosition(
                      target:
                          state.liveLocation != null
                              ? LatLng(
                                  state.liveLocation!.latitude,
                                  state.liveLocation!.longitude,
                                )
                              : const LatLng(-33.8688, 151.2093),
                      zoom: 14,
                    ),
                    markers: _markers,
                    myLocationEnabled: true,
                    myLocationButtonEnabled: true,
                    zoomControlsEnabled: false,
                    onMapCreated: (controller) {
                      _mapController = controller;
                    },
                  ),
                ),

                // Info Panel
                Expanded(
                  flex: 1,
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(24),
                        topRight: Radius.circular(24),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Theme.of(
                            context,
                          ).colorScheme.inverseSurface.withValues(alpha: 0.1),
                          offset: const Offset(0, -2),
                        ),
                      ],
                    ),
                    child: state.liveLocation != null
                        ? _buildLocationInfo(state)
                        : _buildNoTracking(state),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildLocationInfo(RealtimeTrackingState state) {
    final location = state.liveLocation!;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ETA Card
          if (location.eta != null)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(
                  context,
                ).colorScheme.primary.withValues(alpha: 0.1),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.access_time,
                    color: Theme.of(context).colorScheme.primary,
                    size: 32,
                  ),
                  SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Estimated Arrival',
                        style: TextStyle(
                          fontSize: 14,
                          color: Theme.of(context)
                              .colorScheme
                              .onSurfaceVariant, // Theme.of(context).colorScheme.onSurfaceVariant
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        '${location.eta} minutes',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          SizedBox(height: 16),

          // Distance
          if (location.distance != null)
            _buildInfoRow(
              icon: Icons.straighten,
              label: 'Distance',
              value: '${(location.distance! / 1000).toStringAsFixed(1)} km',
            ),
          SizedBox(height: 12),

          // Status
          _buildInfoRow(
            icon: Icons.info_outline,
            label: 'Status',
            value: location.status ?? 'En Route',
          ),
          SizedBox(height: 12),

          // Accuracy
          _buildInfoRow(
            icon: Icons.gps_fixed,
            label: 'Accuracy',
            value: '${location.accuracy.toStringAsFixed(0)}m',
          ),
          SizedBox(height: 12),

          // Last Updated
          _buildInfoRow(
            icon: Icons.update,
            label: 'Last Updated',
            value: _formatTime(location.timestamp),
          ),
        ],
      ),
    );
  }

  Widget _buildNoTracking(RealtimeTrackingState state) {
    final hasAppointment =
        _appointmentId != null && _appointmentId!.isNotEmpty;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.location_off,
            size: 64,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          SizedBox(height: 16),
          Text(
            'No Active Insights',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          SizedBox(height: 8),
          Text(
            !hasAppointment
                ? 'Select a client with a scheduled shift to see live insights.'
                : (state.error != null
                      ? 'Could not load live insights: ${state.error}'
                      : 'Insights will start when the worker begins the journey.'),
            style: TextStyle(
              fontSize: 14,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Icon(
          icon,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          size: 20,
        ), // Theme.of(context).colorScheme.onSurfaceVariant
        SizedBox(width: 12),
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            color: Theme.of(context)
                .colorScheme
                .onSurfaceVariant, // Theme.of(context).colorScheme.onSurfaceVariant
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ],
    );
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);

    if (diff.inSeconds < 60) {
      return 'Just now';
    } else if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m ago';
    } else {
      return '${diff.inHours}h ago';
    }
  }
}
