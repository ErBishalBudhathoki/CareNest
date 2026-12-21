import 'package:carenest/backend/api_method.dart';
import 'package:carenest/app/core/services/offline/offline_outbox.dart';
import 'package:flutter/foundation.dart';

/// Compatibility facade for the end-of-shift worked-time queue.
///
/// Worked-time saves now live in the shared [OfflineOutbox] alongside clock
/// in/out, progress notes, expenses and mileage trips, so they replay in the
/// order they were captured. Kept so older call sites and the app start-up hook
/// keep working.
class WorkedTimeQueueService {
  WorkedTimeQueueService._();
  static final WorkedTimeQueueService instance = WorkedTimeQueueService._();

  Future<void> enqueue({
    required String userEmail,
    required String clientEmail,
    required String workedTime,
    required int shiftIndex,
    String? shiftDate,
    String? shiftStartTime,
    String? shiftEndTime,
    dynamic shiftBreak,
    String? clientRequestId,
    String? shiftType,
    List<Map<String, dynamic>>? disturbances,
    bool? convertedToActiveNight,
  }) async {
    try {
      await OfflineOutbox.instance.enqueue(
        kind: 'worked_time',
        label: 'Worked time — $clientEmail',
        args: {
          'userEmail': userEmail,
          'clientEmail': clientEmail,
          'workedTime': workedTime,
          'shiftIndex': shiftIndex,
          'shiftDate': shiftDate,
          'shiftStartTime': shiftStartTime,
          'shiftEndTime': shiftEndTime,
          'shiftBreak': shiftBreak,
          'clientRequestId': clientRequestId,
          'shiftType': ?shiftType,
          'disturbances': ?disturbances,
          'convertedToActiveNight': ?convertedToActiveNight,
        },
        idempotencyKey: clientRequestId,
      );
    } catch (e) {
      debugPrint('WorkedTimeQueue: failed to persist save: $e');
    }
  }

  Future<int> pendingCount() => OfflineOutbox.instance.pendingCount();

  /// Replays pending saves in the order they were captured. Returns the number
  /// synced during this run.
  Future<int> flush(ApiMethod api) async {
    final report = await OfflineOutbox.instance.sync();
    return report.synced;
  }
}
