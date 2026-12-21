import 'dart:io';

import 'package:carenest/app/core/services/offline/offline_outbox.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

class _Call {
  final String method;
  final String endpoint;
  final Map<String, dynamic>? body;
  final String key;
  _Call(this.method, this.endpoint, this.body, this.key);
}

class _FakeApi extends ApiMethod {
  final List<_Call> calls = [];
  final List<String> uploadedFiles = [];
  final Map<String, OfflineReplayResult> responses = {};
  Future<OfflineReplayResult> Function(_Call call)? handler;

  @override
  Future<OfflineReplayResult> replayOffline({
    required String method,
    required String endpoint,
    Map<String, dynamic>? body,
    required String idempotencyKey,
    DateTime? queuedAt,
  }) async {
    final call = _Call(method, endpoint, body, idempotencyKey);
    calls.add(call);
    if (handler != null) return handler!(call);
    return responses[endpoint] ??
        const OfflineReplayResult(statusCode: 200, success: true);
  }

  @override
  Future<OfflineReplayResult> replayWorkedTime(
    Map<String, dynamic> args, {
    required String idempotencyKey,
  }) async {
    final call = _Call('POST', 'setWorkedTime', args, idempotencyKey);
    calls.add(call);
    if (handler != null) return handler!(call);
    return const OfflineReplayResult(statusCode: 200, success: true);
  }

  @override
  Future<String> uploadReceiptFile(File file) async {
    uploadedFiles.add(file.path);
    return 'https://files.example/${file.uri.pathSegments.last}';
  }
}

void main() {
  late Directory tempDir;
  late Box<String> box;
  late _FakeApi api;
  late OfflineOutbox outbox;

  setUpAll(() {
    tempDir = Directory.systemTemp.createTempSync('offline_outbox_test');
    Hive.init(tempDir.path);
  });

  tearDownAll(() async {
    await Hive.close();
    try {
      tempDir.deleteSync(recursive: true);
    } catch (_) {}
  });

  setUp(() async {
    box = await Hive.openBox<String>(
      'outbox_${DateTime.now().microsecondsSinceEpoch}',
    );
    api = _FakeApi();
    outbox = OfflineOutbox.instance;
    outbox.autoSyncEnabled = false;
    outbox.configureForTesting(box: box, api: api);
  });

  tearDown(() async {
    outbox.autoSyncEnabled = true;
    await box.close();
  });

  test('enqueue stores an item with a stable idempotency key', () async {
    final item = await outbox.enqueue(
      kind: 'clock_in',
      label: 'Clock in — client@test.com',
      endpoint: 'active-timers/start',
      body: {'userEmail': 'w@test.com', 'clientEmail': 'client@test.com'},
    );
    expect(item.idempotencyKey, isNotEmpty);
    final items = await outbox.list();
    expect(items, hasLength(1));
    expect(items.first.kind, 'clock_in');
    expect(items.first.status, 'pending');
    expect(await outbox.pendingCount(), 1);
  });

  test('sync replays items oldest first and removes them on success', () async {
    await outbox.enqueue(
      kind: 'clock_in',
      label: 'Clock in',
      endpoint: 'active-timers/start',
      body: {'n': 1},
      idempotencyKey: 'key-1',
    );
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await outbox.enqueue(
      kind: 'progress_note',
      label: 'Note',
      endpoint: 'notes',
      body: {'n': 2},
      idempotencyKey: 'key-2',
    );

    final report = await outbox.sync();

    expect(report.synced, 2);
    expect(report.failed, 0);
    expect(report.remaining, 0);
    expect(api.calls.map((c) => c.key).toList(), ['key-1', 'key-2']);
    expect(api.calls.map((c) => c.endpoint).toList(), [
      'active-timers/start',
      'notes',
    ]);
    expect(await outbox.pendingCount(), 0);
  });

  test('worked time replays through replayWorkedTime with the queued args', () async {
    await outbox.enqueue(
      kind: 'worked_time',
      label: 'Worked time — client@test.com',
      args: {
        'userEmail': 'w@test.com',
        'clientEmail': 'client@test.com',
        'workedTime': '04:00:00',
        'shiftIndex': 0,
      },
      idempotencyKey: 'wt-key',
    );
    await outbox.sync();
    expect(api.calls.single.endpoint, 'setWorkedTime');
    expect(api.calls.single.key, 'wt-key');
    expect(api.calls.single.body?['workedTime'], '04:00:00');
  });

  test('expense replays by uploading receipts then creating with URLs merged', () async {
    final receipt = File('${tempDir.path}/receipt.jpg');
    await receipt.writeAsBytes([1, 2, 3]);
    await outbox.enqueue(
      kind: 'expense',
      label: 'Expense — Taxi',
      endpoint: 'expenses/create',
      body: {'description': 'Taxi', 'amount': 22.5},
      files: [receipt.path],
      idempotencyKey: 'exp-key',
    );

    final report = await outbox.sync();

    expect(report.synced, 1);
    expect(api.uploadedFiles, [receipt.path]);
    final call = api.calls.single;
    expect(call.endpoint, 'expenses/create');
    expect(call.body?['receiptFiles'], ['https://files.example/receipt.jpg']);
    expect(call.body?['receiptPhotos'], ['https://files.example/receipt.jpg']);
    expect(call.body?['receiptUrl'], 'https://files.example/receipt.jpg');
    expect(call.body?['amount'], 22.5);
  });

  test('permanent 4xx marks the item failed and keeps going', () async {
    api.handler = (call) async {
      if (call.endpoint == 'notes') {
        return const OfflineReplayResult(
          statusCode: 400,
          success: false,
          message: 'Note must have content',
        );
      }
      return const OfflineReplayResult(statusCode: 200, success: true);
    };
    await outbox.enqueue(kind: 'progress_note', label: 'Bad note', endpoint: 'notes', idempotencyKey: 'bad');
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await outbox.enqueue(kind: 'trip', label: 'Trip', endpoint: 'api/trips', idempotencyKey: 'good');

    final report = await outbox.sync();

    expect(report.synced, 1);
    expect(report.failed, 1);
    final items = await outbox.list();
    expect(items, hasLength(1));
    expect(items.single.idempotencyKey, 'bad');
    expect(items.single.status, 'failed');
    expect(items.single.lastError, 'Note must have content');
  });

  test('network error stops the run and keeps remaining items pending', () async {
    api.handler = (call) async =>
        OfflineReplayResult.networkError('SocketException: offline');
    await outbox.enqueue(kind: 'clock_in', label: 'Clock in', endpoint: 'active-timers/start', idempotencyKey: 'k1');
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await outbox.enqueue(kind: 'trip', label: 'Trip', endpoint: 'api/trips', idempotencyKey: 'k2');

    final report = await outbox.sync();

    expect(report.synced, 0);
    expect(report.stoppedOffline, isTrue);
    expect(report.remaining, 2);
    expect(api.calls, hasLength(1), reason: 'stops after the first network failure');
    final items = await outbox.list();
    expect(items.every((i) => i.status == 'pending'), isTrue);
  });

  test('409 in-progress and 429 throttled are retried before giving up', () async {
    var attempts = 0;
    api.handler = (call) async {
      attempts++;
      if (attempts == 1) {
        return const OfflineReplayResult(
          statusCode: 409,
          success: false,
          message: 'This action is already being processed. Retry shortly.',
        );
      }
      if (attempts == 2) {
        return const OfflineReplayResult(
          statusCode: 429,
          success: false,
          message: 'Too many offline sync requests',
          retryAfterSeconds: 0,
        );
      }
      return const OfflineReplayResult(statusCode: 201, success: true);
    };
    await outbox.enqueue(kind: 'expense', label: 'Taxi', endpoint: 'expenses/create', idempotencyKey: 'retry-key');

    final report = await outbox.sync();

    expect(report.synced, 1);
    expect(attempts, 3);
    expect(api.calls.every((c) => c.key == 'retry-key'), isTrue,
        reason: 'every retry reuses the same idempotency key');
  });

  test('null optional fields are stripped from replayed bodies', () async {
    await outbox.enqueue(
      kind: 'trip',
      label: 'Mileage trip',
      endpoint: 'api/trips',
      body: {
        'startLocation': 'Office',
        'endLocation': 'Home',
        'distance': 12.5,
        'clientId': null,
      },
      idempotencyKey: 'null-key',
    );
    await outbox.sync();
    final body = api.calls.single.body!;
    expect(body.containsKey('clientId'), isFalse);
    expect(body['distance'], 12.5);
  });

  test('discard removes an item and retry resets a failed one', () async {
    api.handler = (call) async =>
        const OfflineReplayResult(statusCode: 400, success: false, message: 'nope');
    final item = await outbox.enqueue(
      kind: 'trip',
      label: 'Trip',
      endpoint: 'api/trips',
      idempotencyKey: 't1',
    );
    await outbox.sync();
    expect((await outbox.list()).single.status, 'failed');

    api.handler = (call) async => const OfflineReplayResult(statusCode: 200, success: true);
    await outbox.retry('t1');
    expect(await outbox.pendingCount(), 0);

    await outbox.enqueue(kind: 'trip', label: 'Trip 2', endpoint: 'api/trips', idempotencyKey: 't2');
    await outbox.discard('t2');
    expect(await outbox.pendingCount(), 0);
    expect(item.id, 't1');
  });
}
