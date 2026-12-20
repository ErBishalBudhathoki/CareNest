import 'dart:async';

import 'package:carenest/backend/api_method.dart';
import 'package:carenest/app/shared/utils/shared_preferences_utils.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

/// Publishes the worker's GPS position to the realtime portal while a shift
/// timer is running, so the client/admin Live Insights view can poll it.
class WorkerLocationPublisher {
  WorkerLocationPublisher._();

  static final WorkerLocationPublisher instance = WorkerLocationPublisher._();

  static const Duration _publishInterval = Duration(seconds: 20);

  Timer? _timer;
  String? _appointmentId;
  String? _workerId;
  String? _lastAppointmentId;
  String? _lastWorkerId;
  bool _publishing = false;

  bool get isPublishing => _timer != null;

  /// Start (or switch) publishing for [appointmentId]. Safe to call again with
  /// the same ids.
  Future<bool> _sharingEnabled() async {
    try {
      final prefs = SharedPreferencesUtils();
      await prefs.init();
      return prefs.getLocationSharingEnabled();
    } catch (e) {
      debugPrint('WorkerLocationPublisher: settings read failed: $e');
      return true;
    }
  }

  Future<void> start({
    required ApiMethod api,
    required String appointmentId,
    required String workerId,
  }) async {
    if (appointmentId.isEmpty || workerId.isEmpty) return;
    if (_timer != null &&
        _appointmentId == appointmentId &&
        _workerId == workerId) {
      return;
    }
    await stop(api: api);
    // Remember the shift so enabling sharing mid-shift can resume publishing.
    _lastAppointmentId = appointmentId;
    _lastWorkerId = workerId;
    if (!await _sharingEnabled()) {
      debugPrint('WorkerLocationPublisher: location sharing disabled');
      return;
    }
    _appointmentId = appointmentId;
    _workerId = workerId;

    try {
      await api.startRealtimeTracking(
        appointmentId: appointmentId,
        workerId: workerId,
        clientLocation: const {},
      );
    } catch (e) {
      debugPrint('WorkerLocationPublisher: start session failed: $e');
    }

    await _publishOnce(api);
    _timer = Timer.periodic(
      _publishInterval,
      (_) => _publishOnce(api),
    );
  }

  Future<void> _publishOnce(ApiMethod api) async {
    if (_publishing) return;
    final appointmentId = _appointmentId;
    final workerId = _workerId;
    if (appointmentId == null || workerId == null) return;

    _publishing = true;
    try {
      if (!await _sharingEnabled()) {
        await stop(api: api);
        return;
      }
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      await api.updateRealtimeLocation(
        appointmentId: appointmentId,
        workerId: workerId,
        latitude: position.latitude,
        longitude: position.longitude,
        accuracy: position.accuracy,
      );
    } catch (e) {
      debugPrint('WorkerLocationPublisher: publish failed: $e');
    } finally {
      _publishing = false;
    }
  }

  /// Resume publishing for the last shift if sharing was turned back on
  /// mid-shift.
  Future<void> resume({required ApiMethod api}) async {
    if (_timer != null) return;
    final appointmentId = _lastAppointmentId;
    final workerId = _lastWorkerId;
    if (appointmentId == null || workerId == null) return;
    await start(api: api, appointmentId: appointmentId, workerId: workerId);
  }

  /// Stop publishing and close the tracking session.
  Future<void> stop({required ApiMethod api}) async {
    _timer?.cancel();
    _timer = null;
    final appointmentId = _appointmentId;
    _appointmentId = null;
    _workerId = null;
    if (appointmentId != null && appointmentId.isNotEmpty) {
      try {
        await api.stopRealtimeTracking(appointmentId: appointmentId);
      } catch (e) {
        debugPrint('WorkerLocationPublisher: stop session failed: $e');
      }
    }
  }
}
