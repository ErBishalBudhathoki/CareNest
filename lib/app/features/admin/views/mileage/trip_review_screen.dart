import 'package:carenest/app/features/admin/viewmodels/admin_mileage_view_model.dart';
import 'package:carenest/app/features/admin/viewmodels/mileage_settings_view_model.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/platform_map_widget.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:carenest/models/trip.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class TripReviewScreen extends ConsumerStatefulWidget {
  final String tripId;

  const TripReviewScreen({super.key, required this.tripId});

  @override
  ConsumerState<TripReviewScreen> createState() => _TripReviewScreenState();
}

class _TripReviewScreenState extends ConsumerState<TripReviewScreen> {
  TerminalThemeContext get t => TerminalTheme.forContext(context);

  late final TextEditingController _distanceController;
  late final TextEditingController _clientIdController;
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    _distanceController = TextEditingController();
    _clientIdController = TextEditingController();
  }

  @override
  void dispose() {
    _distanceController.dispose();
    _clientIdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = ref.watch(adminMileageViewModelProvider);
    final rate = ref.watch(mileageSettingsViewModelProvider).reimbursementRate;

    Trip? trip;
    for (final candidate in viewModel.trips) {
      if (candidate.id == widget.tripId) {
        trip = candidate;
        break;
      }
    }

    if (trip == null) {
      return Scaffold(
        backgroundColor: t.bg,
        appBar: const TerminalAppBar(title: 'REVIEW TRIP'),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: BauhausErrorState(
              title: 'Trip Not Found',
              message:
                  'This mileage claim could not be located in the current queue.',
              onRetry: () =>
                  ref.read(adminMileageViewModelProvider.notifier).fetchTrips(),
            ),
          ),
        ),
      );
    }

    final currentTrip = trip;
    final rawTrip = viewModel.rawTripsById[currentTrip.id];
    final routePoints = _extractRoutePoints(rawTrip, currentTrip);
    final startPoint = routePoints.isNotEmpty ? routePoints.first : null;
    final endPoint = routePoints.isNotEmpty ? routePoints.last : null;
    final status = _normalizeStatus(
      currentTrip.status,
      rawTrip?['adminApprovalStatus'],
    );
    final statusColor = _getStatusColor(status);
    final updatedAt = _tryParseDate(rawTrip?['updatedAt']?.toString());
    final shortRef = _shortTripRef(currentTrip.id);
    final employeeName = _employeeDisplayName(currentTrip.employee);
    final participantLabel = _participantDisplayLabel(rawTrip, currentTrip);
    final durationLabel = _durationOrBillingLabel(rawTrip, currentTrip);
    final totalClaim = currentTrip.distance * rate;

    if (!_isEditing) {
      final expectedDist = currentTrip.distance.toString();
      if (_distanceController.text.isEmpty) {
        _distanceController.text = expectedDist;
      }
      if (_clientIdController.text.isEmpty) {
        _clientIdController.text = currentTrip.clientId ?? '';
      }
    }

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: 'REVIEW TRIP',
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 2),
            child: Center(
              heightFactor: 1,
              child: Text(
                shortRef,
                style: t.mono(
                  size: 10.5,
                  weight: FontWeight.w800,
                  color: t.onPrimary.withValues(alpha: 0.85),
                  letterSpacing: 0.6,
                ),
              ),
            ),
          ),
          IconButton(
            icon: Icon(
              _isEditing ? Icons.close : Icons.edit_outlined,
              color: t.onPrimary,
              size: 20,
            ),
            tooltip: _isEditing ? 'Cancel edit' : 'Edit trip',
            onPressed: () {
              setState(() {
                _isEditing = !_isEditing;
                if (!_isEditing) {
                  _distanceController.text = currentTrip.distance.toString();
                  _clientIdController.text = currentTrip.clientId ?? '';
                }
              });
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
        children: [
          _buildRouteTelemetryPanel(
            trip: currentTrip,
            routePoints: routePoints,
            startPoint: startPoint,
            endPoint: endPoint,
          ),
          const SizedBox(height: 12),
          _buildWorkerBanner(
            trip: currentTrip,
            employeeName: employeeName,
            status: status,
            statusColor: statusColor,
            updatedAt: updatedAt,
          ),
          const SizedBox(height: 12),
          _buildTelemetryGrid(
            distanceKm: currentTrip.distance,
            durationLabel: durationLabel,
            rate: rate,
            totalClaim: totalClaim,
          ),
          const SizedBox(height: 12),
          _buildDetailsOrEditPanel(
            trip: currentTrip,
            participantLabel: participantLabel,
          ),
        ],
      ),
      bottomNavigationBar: TerminalBottomActionBar(
        child: _isEditing
            ? TerminalActionButton(
                label: 'SAVE CHANGES',
                icon: Icons.save_outlined,
                onPressed: () => _saveEdits(currentTrip),
              )
            : Row(
                children: [
                  Expanded(
                    child: TerminalActionButton(
                      label: status == 'REJECTED' ? 'MARK REJECTED' : 'REJECT',
                      outlined: true,
                      borderColor: t.error,
                      foreground: t.error,
                      onPressed: () =>
                          _updateStatus(currentTrip.id, 'REJECTED'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TerminalActionButton(
                      label: status == 'APPROVED' ? 'MARK APPROVED' : 'APPROVE',
                      background: t.lime,
                      foreground: t.onPrimary,
                      onPressed: () =>
                          _updateStatus(currentTrip.id, 'APPROVED'),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildRouteTelemetryPanel({
    required Trip trip,
    required List<LatLng> routePoints,
    required LatLng? startPoint,
    required LatLng? endPoint,
  }) {
    final hasGpsRoute = routePoints.length >= 2;
    final startLabel = _locationTag(trip.startLocation, 'ORIGIN');
    final endLabel = _locationTag(trip.endLocation, 'DESTINATION');
    final coordBadge = startPoint != null
        ? '${startPoint.latitude.toStringAsFixed(4)}°, ${startPoint.longitude.toStringAsFixed(4)}°'
        : null;

    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: t.card,
              border: Border(bottom: BorderSide(color: t.line, width: 1)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'ROUTE TELEMETRY',
                    style: t.mono(
                      size: 10.5,
                      weight: FontWeight.w700,
                      color: t.muted,
                      letterSpacing: 0.7,
                    ),
                  ),
                ),
                Text(
                  hasGpsRoute ? 'GPS LOCKED' : 'NO GPS TRACK',
                  style: t.mono(
                    size: 10.5,
                    weight: FontWeight.w800,
                    color: hasGpsRoute ? t.lime : t.muted,
                    letterSpacing: 0.7,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 204,
            width: double.infinity,
            child: hasGpsRoute
                ? Stack(
                    fit: StackFit.expand,
                    children: [
                      PlatformMapWidget(
                        center: endPoint!,
                        zoom: 14,
                        routePoints: routePoints,
                        startMarker: startPoint,
                        endMarker: endPoint,
                        showMyLocation: false,
                      ),
                      if (coordBadge != null)
                        Positioned(
                          top: 8,
                          left: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: t.panel.withValues(alpha: 0.92),
                              border: Border.all(color: t.line, width: 1),
                            ),
                            child: Text(
                              coordBadge,
                              style: t
                                  .mono(
                                    size: 9.5,
                                    weight: FontWeight.w700,
                                    color: t.text,
                                  )
                                  .copyWith(
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                            ),
                          ),
                        ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: t.panel.withValues(alpha: 0.92),
                            border: Border.all(color: t.lime, width: 1),
                          ),
                          child: Text(
                            '${routePoints.length} PTS',
                            style: t.mono(
                              size: 9.5,
                              weight: FontWeight.w800,
                              color: t.lime,
                            ),
                          ),
                        ),
                      ),
                    ],
                  )
                : CustomPaint(
                    painter: _TacticalGridPainter(lineColor: t.line),
                    child: Container(
                      color: t.bg.withValues(alpha: 0.6),
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: t.panel,
                                  border: Border.all(color: t.line, width: 1),
                                ),
                                child: Text(
                                  coordBadge ?? 'NO TRACKED ROUTE DATA',
                                  style: t.mono(
                                    size: 9.5,
                                    weight: FontWeight.w700,
                                    color: t.muted,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: t.panel,
                                  border: Border.all(color: t.line, width: 1),
                                ),
                                child: Text(
                                  trip.tripType.replaceAll('_', ' '),
                                  style: t.mono(
                                    size: 9.5,
                                    weight: FontWeight.w700,
                                    color: t.text,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              Flexible(
                                child: _EndpointTag(
                                  label: startLabel,
                                  color: t.lime,
                                ),
                              ),
                              Expanded(
                                child: Container(height: 2, color: t.lime),
                              ),
                              Flexible(
                                child: _EndpointTag(
                                  label: endLabel,
                                  color: t.orange,
                                ),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              Text(
                                'DEPART',
                                style: t.mono(
                                  size: 9.5,
                                  weight: FontWeight.w700,
                                  color: t.muted,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                'ARRIVE',
                                style: t.mono(
                                  size: 9.5,
                                  weight: FontWeight.w700,
                                  color: t.muted,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildWorkerBanner({
    required Trip trip,
    required String employeeName,
    required String status,
    required Color statusColor,
    required DateTime? updatedAt,
  }) {
    final dateStr = DateFormat(
      'EEE dd MMM yyyy',
    ).format(trip.date.toLocal()).toUpperCase();
    final metaLine = updatedAt != null
        ? '$dateStr • UPDATED ${DateFormat('HH:mm').format(updatedAt.toLocal())}'
        : '$dateStr • ${trip.tripType.replaceAll('_', ' ')}';

    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      stripeColor: statusColor,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TerminalMonogramTile(
                name: employeeName,
                accent: statusColor,
                size: 40,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SUPPORT WORKER',
                      style: t.mono(
                        size: 9.5,
                        weight: FontWeight.w700,
                        color: t.muted,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      employeeName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.display(
                        size: 18,
                        weight: FontWeight.w800,
                        color: t.text,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              TerminalStatusChip(
                label: status,
                color: statusColor,
                filled: true,
                fontSize: 9.5,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Divider(color: t.line, height: 1, thickness: 1),
          const SizedBox(height: 8),
          Text(
            metaLine,
            style: t
                .mono(
                  size: 10,
                  weight: FontWeight.w700,
                  color: t.muted,
                  letterSpacing: 0.5,
                )
                .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ],
      ),
    );
  }

  Widget _buildTelemetryGrid({
    required double distanceKm,
    required (String label, String value) durationLabel,
    required double rate,
    required double totalClaim,
  }) {
    return Container(
      decoration: BoxDecoration(border: Border.all(color: t.line, width: 1)),
      child: Column(
        children: [
          IntrinsicHeight(
            child: Row(
              children: [
                Expanded(
                  child: _TelemetryCell(
                    label: 'DISTANCE',
                    value: '${distanceKm.toStringAsFixed(1)} KM',
                    bg: t.panel,
                  ),
                ),
                Container(width: 1, color: t.line),
                Expanded(
                  child: _TelemetryCell(
                    label: durationLabel.$1,
                    value: durationLabel.$2,
                    bg: t.card,
                  ),
                ),
              ],
            ),
          ),
          Container(height: 1, color: t.line),
          IntrinsicHeight(
            child: Row(
              children: [
                Expanded(
                  child: _TelemetryCell(
                    label: 'CLAIM RATE',
                    value: '\$${rate.toStringAsFixed(2)}/KM',
                    bg: t.card,
                  ),
                ),
                Container(width: 1, color: t.line),
                Expanded(
                  child: _TelemetryCell(
                    label: 'TOTAL',
                    value: '\$${totalClaim.toStringAsFixed(2)}',
                    bg: t.primaryContainer,
                    labelColor: t.onPrimaryContainer,
                    valueColor: t.onPrimaryContainer,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsOrEditPanel({
    required Trip trip,
    required String participantLabel,
  }) {
    if (_isEditing) {
      return TerminalPanel(
        color: t.panel,
        borderColor: t.lime,
        borderWidth: 1.5,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const TerminalSectionBar(title: '01 // EDIT CLAIM'),
            const SizedBox(height: 12),
            Text(
              'DISTANCE (KM)',
              style: t.mono(size: 10, weight: FontWeight.w700, color: t.muted),
            ),
            const SizedBox(height: 6),
            BauhausTextField(
              controller: _distanceController,
              hintText: '0.0',
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'PARTICIPANT REFERENCE',
              style: t.mono(size: 10, weight: FontWeight.w700, color: t.muted),
            ),
            const SizedBox(height: 6),
            BauhausTextField(
              controller: _clientIdController,
              hintText: 'Optional participant reference',
            ),
          ],
        ),
      );
    }

    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '01 // CLAIM METADATA',
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w800,
                    color: t.lime,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
              TerminalStatusChip(
                label: trip.isReimbursable ? 'REIMBURSABLE' : 'INTERNAL',
                color: trip.isReimbursable ? t.lime : t.muted,
                fontSize: 9,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Divider(color: t.line, height: 1, thickness: 1),
          const SizedBox(height: 10),
          _kvRow('PARTICIPANT', participantLabel),
          const SizedBox(height: 6),
          _kvRow('TRIP TYPE', trip.tripType.replaceAll('_', ' ')),
          const SizedBox(height: 6),
          _kvRow('BILLABLE', trip.isBillable ? 'YES' : 'NO'),
        ],
      ),
    );
  }

  Widget _kvRow(String label, String value) {
    return Row(
      children: [
        Text(
          label,
          style: t.mono(
            size: 10,
            weight: FontWeight.w700,
            color: t.muted,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.mono(size: 11.5, weight: FontWeight.w700, color: t.text),
          ),
        ),
      ],
    );
  }

  Future<void> _saveEdits(Trip trip) async {
    final success = await ref
        .read(adminMileageViewModelProvider.notifier)
        .updateTripDetails(
          trip.id,
          double.tryParse(_distanceController.text) ?? trip.distance,
          _clientIdController.text.trim().isEmpty
              ? null
              : _clientIdController.text.trim(),
        );
    if (!mounted) return;
    if (success) {
      setState(() => _isEditing = false);
    }
  }

  Future<void> _updateStatus(String tripId, String status) async {
    final success = await ref
        .read(adminMileageViewModelProvider.notifier)
        .updateTripStatus(tripId, status);
    if (!mounted) return;
    final l10n = AppLocalizations.of(context)!;
    if (success) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            status == 'APPROVED'
                ? l10n.tripApprovedSuccessfully
                : l10n.tripRejectedSuccessfully,
            style: t.mono(
              size: 11.5,
              weight: FontWeight.w700,
              color: terminalInkOn(status == 'APPROVED' ? t.lime : t.error),
            ),
          ),
          backgroundColor: status == 'APPROVED' ? t.lime : t.error,
          behavior: SnackBarBehavior.floating,
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        ),
      );
    } else {
      final message =
          ref.read(adminMileageViewModelProvider).error ??
          (status == 'APPROVED'
              ? 'Failed to approve trip'
              : 'Failed to reject trip');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: t.mono(
              size: 11.5,
              weight: FontWeight.w700,
              color: terminalInkOn(t.error),
            ),
          ),
          backgroundColor: t.error,
          behavior: SnackBarBehavior.floating,
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        ),
      );
    }
  }

  String _normalizeStatus(String? status, dynamic rawStatus) {
    final value = (status ?? rawStatus ?? 'PENDING').toString().toUpperCase();
    if (value == 'APPROVED' || value == 'REJECTED' || value == 'PENDING') {
      return value;
    }
    return 'PENDING';
  }

  DateTime? _tryParseDate(String? value) {
    if (value == null || value.isEmpty) return null;
    return DateTime.tryParse(value);
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'APPROVED':
        return t.lime;
      case 'REJECTED':
        return t.error;
      case 'PENDING':
      default:
        return t.orange;
    }
  }

  List<LatLng> _extractRoutePoints(
    Map<String, dynamic>? tripData,
    Trip tripModel,
  ) {
    final points = <LatLng>[];

    final route = tripData?['routePath'];
    if (route is List) {
      for (final item in route) {
        final point = _parseCoordinateObject(item);
        if (point != null) {
          points.add(point);
        }
      }
    }

    if (points.length >= 2) {
      return _dedupeSequential(points);
    }

    final startPoint =
        _parseCoordinateObject(tripData?['startCoordinates']) ??
        _tryParseCoordinateString(tripModel.startLocation);
    final endPoint =
        _parseCoordinateObject(tripData?['endCoordinates']) ??
        _tryParseCoordinateString(tripModel.endLocation);

    if (startPoint != null) points.add(startPoint);
    if (endPoint != null) points.add(endPoint);

    return _dedupeSequential(points);
  }

  LatLng? _parseCoordinateObject(dynamic value) {
    if (value is! Map) return null;
    final map = Map<String, dynamic>.from(value);
    final lat = double.tryParse(map['lat']?.toString() ?? '');
    final lng = double.tryParse(map['lng']?.toString() ?? '');
    if (lat == null || lng == null) return null;
    return LatLng(lat, lng);
  }

  LatLng? _tryParseCoordinateString(String? value) {
    if (value == null) return null;
    final parts = value.split(',');
    if (parts.length != 2) return null;
    final lat = double.tryParse(parts[0].trim());
    final lng = double.tryParse(parts[1].trim());
    if (lat == null || lng == null) return null;
    return LatLng(lat, lng);
  }

  List<LatLng> _dedupeSequential(List<LatLng> points) {
    if (points.isEmpty) return points;
    final deduped = <LatLng>[points.first];
    for (final point in points.skip(1)) {
      final previous = deduped.last;
      if (previous.latitude != point.latitude ||
          previous.longitude != point.longitude) {
        deduped.add(point);
      }
    }
    return deduped;
  }
}

class _TelemetryCell extends StatelessWidget {
  final String label;
  final String value;
  final Color bg;
  final Color? labelColor;
  final Color? valueColor;

  const _TelemetryCell({
    required this.label,
    required this.value,
    required this.bg,
    this.labelColor,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return Container(
      color: bg,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.mono(
              size: 10,
              weight: FontWeight.w700,
              color: labelColor ?? t.muted,
              letterSpacing: 0.7,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t
                .mono(
                  size: 20,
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

class _EndpointTag extends StatelessWidget {
  final String label;
  final Color color;

  const _EndpointTag({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
      decoration: BoxDecoration(
        color: t.panel,
        border: Border.all(color: color, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 7, height: 7, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.mono(
                size: 9.5,
                weight: FontWeight.w800,
                color: t.text,
                letterSpacing: 0.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TacticalGridPainter extends CustomPainter {
  final Color lineColor;

  const _TacticalGridPainter({required this.lineColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = lineColor.withValues(alpha: 0.55)
      ..strokeWidth = 1;
    const step = 24.0;
    for (double x = 0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _TacticalGridPainter oldDelegate) =>
      oldDelegate.lineColor != lineColor;
}

final _tripObjectIdPattern = RegExp(r'^[a-fA-F0-9]{24}$');
final _tripCoordPattern = RegExp(r'^-?\d+(?:\.\d+)?\s*,\s*-?\d+(?:\.\d+)?$');

String _employeeDisplayName(EmployeeInfo? info) {
  final full = '${info?.firstName ?? ''} ${info?.lastName ?? ''}'.trim();
  if (full.isEmpty ||
      full.contains('@') ||
      _tripObjectIdPattern.hasMatch(full)) {
    return 'Employee';
  }
  return full;
}

String _participantDisplayLabel(Map<String, dynamic>? rawTrip, Trip trip) {
  final directName = (rawTrip?['clientName'] ?? '').toString().trim();
  if (directName.isNotEmpty &&
      !directName.contains('@') &&
      !_tripObjectIdPattern.hasMatch(directName)) {
    return directName;
  }
  final clientMap = rawTrip?['client'];
  if (clientMap is Map) {
    final first = (clientMap['firstName'] ?? '').toString().trim();
    final last = (clientMap['lastName'] ?? '').toString().trim();
    final full = '$first $last'.trim();
    if (full.isNotEmpty &&
        !full.contains('@') &&
        !_tripObjectIdPattern.hasMatch(full)) {
      return full;
    }
  }
  final cid = (trip.clientId ?? '').trim();
  if (cid.isEmpty) return 'Unassigned';
  if (cid.contains('@') || _tripObjectIdPattern.hasMatch(cid)) {
    return 'Participant';
  }
  return cid;
}

(String, String) _durationOrBillingLabel(
  Map<String, dynamic>? rawTrip,
  Trip trip,
) {
  final rawDuration = rawTrip?['durationMinutes'] ?? rawTrip?['duration'];
  if (rawDuration is num && rawDuration > 0) {
    return ('DURATION', '${rawDuration.round()} MIN');
  }
  final parsedDuration = double.tryParse(rawDuration?.toString() ?? '');
  if (parsedDuration != null && parsedDuration > 0) {
    return ('DURATION', '${parsedDuration.round()} MIN');
  }
  return ('BILLING', trip.isBillable ? 'BILLABLE' : 'INTERNAL');
}

String _locationTag(String raw, String fallback) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty || _tripCoordPattern.hasMatch(trimmed)) return fallback;
  return trimmed.toUpperCase();
}

String _shortTripRef(String id) {
  final clean = id.trim();
  if (clean.isEmpty) return 'TRP-0000';
  final tail = clean.length > 4 ? clean.substring(clean.length - 4) : clean;
  return 'TRP-${tail.toUpperCase()}';
}
