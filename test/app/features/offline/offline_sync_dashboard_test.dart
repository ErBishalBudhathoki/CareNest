import 'dart:io';

import 'package:carenest/app/core/services/offline/offline_outbox.dart';
import 'package:carenest/app/features/offline/views/offline_sync_dashboard.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _NoopApi extends ApiMethod {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late Box<String> box;

  setUpAll(() {
    tempDir = Directory.systemTemp.createTempSync('offline_dashboard_test');
    Hive.init(tempDir.path);
  });

  tearDownAll(() async {
    await Hive.close();
    try {
      tempDir.deleteSync(recursive: true);
    } catch (_) {}
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/connectivity'),
      (call) async => <String>['wifi'],
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/connectivity_status'),
      (call) async => null,
    );
    box = await Hive.openBox<String>(
      'outbox_dash_${DateTime.now().microsecondsSinceEpoch}',
    );
    OfflineOutbox.instance.autoSyncEnabled = false;
    OfflineOutbox.instance.configureForTesting(box: box, api: _NoopApi());
  });

  tearDown(() async {
    OfflineOutbox.instance.autoSyncEnabled = true;
    await box.close();
  });

  Future<void> pump(WidgetTester tester, ThemeData theme) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: OfflineSyncDashboard(outbox: OfflineOutbox.instance),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  for (final entry in {
    'light': BauhausDesign.lightTheme,
    'dark': BauhausDesign.darkTheme,
  }.entries) {
    testWidgets('shows queued and failed actions (${entry.key})', (tester) async {
      await tester.runAsync(() async {
        await OfflineOutbox.instance.enqueue(
          kind: 'expense',
          label: 'Expense — Taxi to participant',
          endpoint: 'expenses/create',
          idempotencyKey: 'q1',
        );
        final failed = await OfflineOutbox.instance.enqueue(
          kind: 'progress_note',
          label: 'Progress note — Nia Ndia',
          endpoint: 'notes',
          idempotencyKey: 'q2',
        );
        // Force the second item into the failed state.
        failed.status = 'failed';
        failed.lastError = 'Note must have content';
        await box.put(failed.id, _encode(failed));
      });

      await pump(tester, entry.value);
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 200));

      expect(tester.takeException(), isNull);
      expect(find.text('PENDING ON THIS DEVICE'), findsOneWidget);
      expect(find.text('Expense — Taxi to participant'), findsOneWidget);
      expect(find.text('Progress note — Nia Ndia'), findsOneWidget);
      expect(find.text('FAILED'), findsOneWidget);
      expect(find.text('QUEUED'), findsOneWidget);
      expect(find.text('Note must have content'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(find.text('Discard'), findsWidgets);
    });
  }

  testWidgets('empty queue shows the all-synced state', (tester) async {
    await pump(tester, BauhausDesign.lightTheme);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
    expect(find.text('Nothing waiting to sync'), findsOneWidget);
    expect(find.textContaining('ALL SYNCED'), findsOneWidget);
  });
}

String _encode(OfflineOutboxItem item) {
  // Minimal JSON matching OfflineOutboxItem.toJson.
  return '{"id":"${item.id}","kind":"${item.kind}","label":"${item.label}",'
      '"endpoint":"${item.endpoint}","method":"${item.method}",'
      '"idempotencyKey":"${item.idempotencyKey}",'
      '"createdAt":"${item.createdAt.toIso8601String()}",'
      '"status":"${item.status}","attempts":${item.attempts},'
      '"lastError":${item.lastError == null ? 'null' : '"${item.lastError}"'},'
      '"files":[]}';
}
