import 'dart:io';

import 'package:carenest/app/core/services/offline/offline_outbox.dart';
import 'package:carenest/app/core/services/offline/worked_time_queue_service.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

class _FakeApi extends ApiMethod {
  int calls = 0;
  bool failPermanently = false;
  Map<String, dynamic>? lastArgs;
  String? lastIdempotencyKey;

  @override
  Future<OfflineReplayResult> replayWorkedTime(
    Map<String, dynamic> args, {
    required String idempotencyKey,
  }) async {
    calls += 1;
    lastArgs = args;
    lastIdempotencyKey = idempotencyKey;
    if (failPermanently) {
      return const OfflineReplayResult(
        statusCode: 400,
        success: false,
        message: 'Bad request, please check your input data',
      );
    }
    return const OfflineReplayResult(statusCode: 200, success: true);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late Box<String> box;
  late _FakeApi api;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('worked_time_queue_test');
    Hive.init(tempDir.path);
  });

  tearDownAll(() async {
    await Hive.close();
    await tempDir.delete(recursive: true);
  });

  setUp(() async {
    box = await Hive.openBox<String>(
      'offline_outbox_${DateTime.now().microsecondsSinceEpoch}',
    );
    api = _FakeApi();
    OfflineOutbox.instance.autoSyncEnabled = false;
    OfflineOutbox.instance.configureForTesting(box: box, api: api);
  });

  tearDown(() async {
    OfflineOutbox.instance.autoSyncEnabled = true;
    await box.close();
  });

  test('queues an offline save and replays it through the outbox', () async {
    final queue = WorkedTimeQueueService.instance;
    await queue.enqueue(
      userEmail: 'worker@example.com',
      clientEmail: 'sil.ndia@mailinator.com',
      workedTime: '08:00:00',
      shiftIndex: 0,
      shiftDate: '2026-10-24',
      shiftStartTime: '15:00',
      shiftEndTime: '23:00',
      shiftBreak: '00:30',
      clientRequestId: 'offline-request-1',
    );

    expect(await queue.pendingCount(), 1);
    final items = await OfflineOutbox.instance.list();
    expect(items.single.kind, 'worked_time');
    expect(items.single.idempotencyKey, 'offline-request-1');

    final synced = await queue.flush(api);
    expect(synced, 1);
    expect(api.calls, 1);
    expect(api.lastArgs?['workedTime'], '08:00:00');
    expect(api.lastIdempotencyKey, 'offline-request-1');
    expect(await queue.pendingCount(), 0);
  });

  test('marks a permanently invalid save as failed for review', () async {
    final queue = WorkedTimeQueueService.instance;
    await queue.enqueue(
      userEmail: 'worker@example.com',
      clientEmail: 'sil.ndia@mailinator.com',
      workedTime: '08:00:00',
      shiftIndex: 0,
      shiftDate: '2026-10-24',
      shiftStartTime: '15:00',
      shiftEndTime: '23:00',
    );

    api.failPermanently = true;
    final synced = await queue.flush(api);
    expect(synced, 0);
    // The rejected save stays visible in Offline Mode (with Retry/Discard)
    // instead of being retried forever or silently dropped.
    final items = await OfflineOutbox.instance.list();
    expect(items, hasLength(1));
    expect(items.single.status, 'failed');
    expect(items.single.lastError, contains('Bad request'));

    // A normal flush skips failed items.
    api.failPermanently = false;
    final secondFlush = await queue.flush(api);
    expect(secondFlush, 0);
    expect(api.calls, 1);
  });
}
