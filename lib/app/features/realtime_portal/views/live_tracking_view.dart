import 'dart:async';

import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/realtime_portal/models/realtime_portal_models.dart';
import 'package:carenest/app/features/realtime_portal/viewmodels/realtime_tracking_viewmodel.dart';
import 'package:carenest/app/features/realtime_portal/widgets/portal_widgets.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

/// Live Insights — worker location telemetry for the active shift.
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
    _appointmentId =
        (widget.appointmentId != null && widget.appointmentId!.isNotEmpty)
        ? widget.appointmentId
        : ((fromArgs != null && fromArgs.isNotEmpty)
              ? fromArgs
              : state.activeAppointmentId);

    _applyLocation(state.liveLocation);

    if (_appointmentId != null && _appointmentId!.isNotEmpty) {
      _refresh(silent: state.liveLocation != null);
      _pollTimer = Timer.periodic(_pollInterval, (_) => _refresh(silent: true));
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
    final t = TerminalTheme.forContext(context);
    final state = ref.watch(realtimeTrackingViewModelProvider);
    final location = state.liveLocation;
    final displayCoords = location != null
        ? '${location.latitude.toStringAsFixed(4)}, ${location.longitude.toStringAsFixed(4)}'
        : '-33.8688, 151.2093';

    return Scaffold(
      backgroundColor: t.bg,
      appBar: PortalAppBar(
        title: 'Live Insights',
        actions: [
          IconButton(
            icon: Icon(Icons.refresh_rounded, color: t.onPrimary),
            tooltip: 'Refresh',
            onPressed: () => _refresh(silent: false),
          ),
        ],
      ),
      body: state.isLoading
          ? const Center(child: BauhausLoadingState())
          : Column(
              children: [
                // Map viewport with sharp coordinate + polling overlay.
                Expanded(
                  flex: 11,
                  child: Stack(
                    children: [
                      GoogleMap(
                        initialCameraPosition: CameraPosition(
                          target: location != null
                              ? LatLng(location.latitude, location.longitude)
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
                      Positioned(
                        top: 12,
                        left: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: t.bg.withValues(alpha: 0.92),
                            border: Border.all(color: t.line, width: 1.5),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                displayCoords,
                                style: t
                                    .mono(
                                      size: 10,
                                      weight: FontWeight.w700,
                                      color: t.text,
                                    )
                                    .copyWith(
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                              ),
                              Container(
                                width: 1,
                                height: 12,
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                                color: t.line,
                              ),
                              Text(
                                'POLLING 10S',
                                style: t.mono(
                                  size: 10,
                                  weight: FontWeight.w800,
                                  color: t.lime,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Telemetry deck
                Expanded(
                  flex: 9,
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: t.bg,
                      border: Border(top: BorderSide(color: t.line, width: 2)),
                    ),
                    child: SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildTelemetryStrip(t, state),
                            const SizedBox(height: 10),
                            Expanded(
                              child: location != null
                                  ? _buildLocationInfo(t, location)
                                  : _buildNoTracking(t, state),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildTelemetryStrip(
    TerminalThemeContext t,
    RealtimeTrackingState state,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: t.card,
        border: Border.all(color: t.line, width: 1),
      ),
      child: Row(
        children: [
          Icon(
            state.isTracking ? Icons.gps_fixed : Icons.gps_off,
            size: 16,
            color: state.isTracking ? t.lime : t.muted,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'LIVE TRACKING // TELEMETRY',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.mono(
                size: 10,
                weight: FontWeight.w700,
                color: t.text,
                letterSpacing: 0.9,
              ),
            ),
          ),
          const SizedBox(width: 8),
          PortalStatusChip(
            label: state.isTracking ? 'LIVE' : 'IDLE',
            color: state.isTracking ? t.lime : t.muted,
            showLed: true,
            fontSize: 9,
          ),
        ],
      ),
    );
  }

  Widget _buildLocationInfo(TerminalThemeContext t, LiveLocation location) {
    final statusText = _humanize(location.status ?? 'En Route');
    final distanceText = location.distance != null
        ? '${(location.distance! / 1000).toStringAsFixed(1)} km'
        : '—';
    final accuracyText = '${location.accuracy.toStringAsFixed(0)}m';
    final updatedText = _formatTime(location.timestamp);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (location.eta != null) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: t.card,
                border: Border.all(color: t.lime, width: 2),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ESTIMATED ARRIVAL',
                          style: t.mono(
                            size: 10,
                            weight: FontWeight.w700,
                            color: t.muted,
                            letterSpacing: 0.9,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${location.eta} min',
                          style: t
                              .mono(
                                size: 28,
                                weight: FontWeight.w800,
                                color: t.lime,
                              )
                              .copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                                height: 1.0,
                              ),
                        ),
                      ],
                    ),
                  ),
                  PortalStatusChip(
                    label: statusText,
                    color: t.lime,
                    filled: true,
                    fontSize: 10,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          Container(
            decoration: BoxDecoration(
              color: t.panel,
              border: Border.all(color: t.line, width: 1),
            ),
            child: Column(
              children: [
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _TelemetryCell(
                          label: 'DISTANCE',
                          value: distanceText,
                        ),
                      ),
                      VerticalDivider(color: t.line, width: 1, thickness: 1),
                      Expanded(
                        child: _TelemetryCell(
                          label: 'ACCURACY',
                          value: accuracyText,
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(color: t.line, height: 1, thickness: 1),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _TelemetryCell(
                          label: 'STATUS',
                          value: statusText,
                          valueColor: t.lime,
                        ),
                      ),
                      VerticalDivider(color: t.line, width: 1, thickness: 1),
                      Expanded(
                        child: _TelemetryCell(
                          label: 'UPDATED',
                          value: updatedText,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoTracking(TerminalThemeContext t, RealtimeTrackingState state) {
    final hasAppointment = _appointmentId != null && _appointmentId!.isNotEmpty;
    return Center(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: t.card,
          border: Border.all(color: t.line, width: 1),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.location_off_outlined, size: 40, color: t.muted),
            const SizedBox(height: 10),
            Text(
              'NO ACTIVE INSIGHTS',
              style: t.mono(
                size: 13,
                weight: FontWeight.w800,
                color: t.text,
                letterSpacing: 0.9,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              !hasAppointment
                  ? 'Select a client with a scheduled shift to see live insights.'
                  : (state.error != null
                        ? 'Could not load live insights: ${state.error}'
                        : 'Telemetry starts when the worker begins the journey.'),
              style: t.mono(size: 11, weight: FontWeight.w500, color: t.muted),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  String _humanize(String raw) {
    final cleaned = raw.replaceAll('_', ' ').trim();
    if (cleaned.isEmpty) return 'En Route';
    return cleaned[0].toUpperCase() + cleaned.substring(1);
  }

  String _formatTime(DateTime time) {
    final diff = DateTime.now().difference(time.toLocal());
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    return '${diff.inHours}h ago';
  }
}

class _TelemetryCell extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _TelemetryCell({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: t.mono(
              size: 9,
              weight: FontWeight.w700,
              color: t.muted,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t
                .mono(
                  size: 14,
                  weight: FontWeight.w800,
                  color: valueColor ?? t.text,
                )
                .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ],
      ),
    );
  }
}
