import 'dart:async';
import 'dart:io';

import 'package:carenest/app/core/services/offline/offline_outbox.dart';
import 'package:carenest/app/core/services/offline/queue_purge_marker.dart';
import 'package:carenest/app/shared/utils/shared_preferences_utils.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _BlockingFakeApi extends ApiMethod {
  Completer<void>? started;
  Completer<void>? gate;
  int calls = 0;

  @override
  Future<OfflineReplayResult> replayOffline({
    required String method,
    required String endpoint,
    Map<String, dynamic>? body,
    required String idempotencyKey,
    DateTime? queuedAt,
  }) async {
    calls++;
    if (started != null && !started!.isCompleted) started!.complete();
    if (gate != null) await gate!.future;
    return const OfflineReplayResult(statusCode: 200, success: true);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late Map<String, String> secureStore;

  setUpAll(() {
    tempDir = Directory.systemTemp.createTempSync('queue_purge_marker_test');
    Hive.init(tempDir.path);
  });

  tearDownAll(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    secureStore = <String, String>{};
    QueuePurgeMarker.configureStorageForTesting(
      read: (key) async => secureStore[key],
      write: (key, value) async => secureStore[key] = value,
      delete: (key) async => secureStore.remove(key),
    );
  });

  tearDown(() {
    QueuePurgeMarker.resetStorageForTesting();
    OfflineOutbox.instance.autoSyncEnabled = true;
  });

  test(
    'per-queue markers keep secondary closed queues flagged after first queue purges',
    () async {
      final outbox = await Hive.openBox<String>('offline_outbox');
      final syncQueue = await Hive.openBox<String>('sync_queue');
      final workedTime = await Hive.openBox<String>('worked_time_queue');
      addTearDown(() async {
        for (final name in QueuePurgeMarker.allQueueBoxes) {
          if (Hive.isBoxOpen(name)) await Hive.box<String>(name).close();
        }
      });

      await outbox.put('a', '{"id":"a"}');
      await syncQueue.put('b', '{"id":"b"}');
      await workedTime.put('c', '{"id":"c"}');

      await QueuePurgeMarker.request();

      // First queue opens and clears itself.
      await QueuePurgeMarker.clearIfRequested(outbox);
      expect(outbox.isEmpty, isTrue);
      expect(
        secureStore.containsKey(QueuePurgeMarker.keyFor('offline_outbox')),
        isFalse,
      );
      // Secondary queues must still be flagged and unpurged until opened.
      expect(
        secureStore[QueuePurgeMarker.keyFor('sync_queue')],
        '1',
        reason: 'purging one queue must not drop the marker for sync_queue',
      );
      expect(
        secureStore[QueuePurgeMarker.keyFor('worked_time_queue')],
        '1',
        reason:
            'purging one queue must not drop the marker for worked_time_queue',
      );

      // Opening secondary queues later still purges their stale items.
      await QueuePurgeMarker.clearIfRequested(syncQueue);
      expect(syncQueue.isEmpty, isTrue);
      expect(workedTime.isNotEmpty, isTrue);

      await QueuePurgeMarker.clearIfRequested(workedTime);
      expect(workedTime.isEmpty, isTrue);
      expect(secureStore, isEmpty);
    },
  );

  test(
    'legacy global marker fans out to per-queue markers before removal',
    () async {
      final outbox = await Hive.openBox<String>('offline_outbox');
      final syncQueue = await Hive.openBox<String>('sync_queue');
      addTearDown(() async {
        if (Hive.isBoxOpen('offline_outbox')) await outbox.close();
        if (Hive.isBoxOpen('sync_queue')) await syncQueue.close();
      });

      await outbox.put('a', '{"id":"a"}');
      await syncQueue.put('b', '{"id":"b"}');
      secureStore[QueuePurgeMarker.legacyKey] = '1';

      await QueuePurgeMarker.clearIfRequested(outbox);
      expect(outbox.isEmpty, isTrue);
      expect(secureStore.containsKey(QueuePurgeMarker.legacyKey), isFalse);
      expect(secureStore[QueuePurgeMarker.keyFor('sync_queue')], '1');
      expect(secureStore[QueuePurgeMarker.keyFor('worked_time_queue')], '1');

      await QueuePurgeMarker.clearIfRequested(syncQueue);
      expect(syncQueue.isEmpty, isTrue);
    },
  );

  test(
    'clearAllUserData purges open offline_outbox and leaves closed queues flagged',
    () async {
      final outbox = await Hive.openBox<String>('offline_outbox');
      addTearDown(() async {
        if (Hive.isBoxOpen('offline_outbox')) await outbox.close();
        if (Hive.isBoxOpen('sync_queue')) {
          await Hive.box<String>('sync_queue').close();
        }
      });
      await outbox.put('stale-1', '{"id":"stale-1"}');

      final prefs = SharedPreferencesUtils();
      await prefs.init();
      await prefs.clearAllUserData();

      expect(
        outbox.isEmpty,
        isTrue,
        reason: 'logout must immediately clear open offline_outbox',
      );
      expect(
        secureStore.containsKey(QueuePurgeMarker.keyFor('offline_outbox')),
        isFalse,
      );
      expect(secureStore[QueuePurgeMarker.keyFor('sync_queue')], '1');
      expect(secureStore[QueuePurgeMarker.keyFor('worked_time_queue')], '1');
    },
  );

  test(
    'prepareForLogout aborts an in-flight OfflineOutbox sync without replaying later items',
    () async {
      final box = await Hive.openBox<String>(
        'outbox_logout_race_${DateTime.now().microsecondsSinceEpoch}',
      );
      addTearDown(() async {
        if (box.isOpen) await box.close();
      });

      final api = _BlockingFakeApi()
        ..started = Completer<void>()
        ..gate = Completer<void>();
      final outbox = OfflineOutbox.instance;
      outbox.autoSyncEnabled = false;
      outbox.configureForTesting(box: box, api: api);

      await outbox.enqueue(
        kind: 'other',
        label: 'First mutation',
        endpoint: 'notes/create',
      );
      await outbox.enqueue(
        kind: 'other',
        label: 'Second mutation',
        endpoint: 'notes/create',
      );

      final syncFuture = outbox.sync();
      await api.started!.future;
      expect(api.calls, 1);

      outbox.prepareForLogout();
      await box.clear();
      api.gate!.complete();
      await syncFuture;

      expect(api.calls, 1, reason: 'second queued item must not replay');
      expect(box.isEmpty, isTrue);
    },
  );
}
