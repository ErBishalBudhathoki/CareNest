import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'package:carenest/app/core/services/offline/offline_cache.dart';
import 'package:carenest/app/core/services/offline/queue_purge_marker.dart';
import 'package:carenest/backend/api_method.dart';

/// One queued write captured while the device was offline.
class OfflineOutboxItem {
  final String id;
  final String kind;
  final String label;
  final String endpoint;
  final String method;
  final Map<String, dynamic>? body;

  /// Typed arguments for kinds that replay through a dedicated helper
  /// (e.g. `worked_time`).
  final Map<String, dynamic>? args;
  final List<String> files;
  final String? fileField;
  final String idempotencyKey;
  final DateTime createdAt;
  int attempts;
  String? lastError;

  /// `pending` | `failed`
  String status;

  OfflineOutboxItem({
    required this.id,
    required this.kind,
    required this.label,
    required this.endpoint,
    required this.method,
    this.body,
    this.args,
    this.files = const [],
    this.fileField,
    required this.idempotencyKey,
    required this.createdAt,
    this.attempts = 0,
    this.lastError,
    this.status = 'pending',
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind,
    'label': label,
    'endpoint': endpoint,
    'method': method,
    'body': body,
    'args': args,
    'files': files,
    'fileField': fileField,
    'idempotencyKey': idempotencyKey,
    'createdAt': createdAt.toIso8601String(),
    'attempts': attempts,
    'lastError': lastError,
    'status': status,
  };

  factory OfflineOutboxItem.fromJson(Map<String, dynamic> json) =>
      OfflineOutboxItem(
        id: json['id']?.toString() ?? '',
        kind: json['kind']?.toString() ?? 'other',
        label: json['label']?.toString() ?? 'Queued action',
        endpoint: json['endpoint']?.toString() ?? '',
        method: json['method']?.toString() ?? 'POST',
        body: json['body'] is Map
            ? Map<String, dynamic>.from(json['body'] as Map)
            : null,
        args: json['args'] is Map
            ? Map<String, dynamic>.from(json['args'] as Map)
            : null,
        files: json['files'] is List
            ? (json['files'] as List).map((e) => e.toString()).toList()
            : const [],
        fileField: json['fileField']?.toString(),
        idempotencyKey: json['idempotencyKey']?.toString() ?? '',
        createdAt:
            DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
            DateTime.now(),
        attempts: (json['attempts'] as num?)?.toInt() ?? 0,
        lastError: json['lastError']?.toString(),
        status: json['status']?.toString() ?? 'pending',
      );
}

class OfflineSyncReport {
  int synced = 0;
  int failed = 0;
  int remaining = 0;
  bool stoppedOffline = false;
  String? lastError;

  @override
  String toString() =>
      'synced=$synced failed=$failed remaining=$remaining stoppedOffline=$stoppedOffline';
}

/// Durable outbox for employee actions captured while offline.
///
/// Each queued action keeps a stable idempotency key. When connectivity
/// returns the outbox replays items one at a time (oldest first) through their
/// normal API endpoints, marked with `X-Offline-Replay: 1` and
/// `X-Idempotency-Key` so the backend counts the burst against its dedicated
/// replay allowance and never creates duplicates on retry.
class OfflineOutbox {
  OfflineOutbox._();
  static final OfflineOutbox instance = OfflineOutbox._();

  static const String _boxName = 'offline_outbox';
  static const String _legacyWorkedTimeBox = 'worked_time_queue';
  static const Duration _pacing = Duration(milliseconds: 450);

  Box<String>? _box;
  ApiMethod? _api;
  bool _initialized = false;
  bool _syncing = false;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  final StreamController<void> _changes = StreamController<void>.broadcast();
  final StreamController<bool> _syncingController =
      StreamController<bool>.broadcast();
  Timer? _immediateSyncTimer;
  Timer? _retryTimer;
  int _retryAttempt = 0;
  int _sessionGeneration = 0;
  static const List<Duration> _retryDelays = [
    Duration(seconds: 10),
    Duration(seconds: 30),
    Duration(minutes: 1),
    Duration(minutes: 2),
  ];

  Stream<void> get changes => _changes.stream;
  Stream<bool> get syncingStream => _syncingController.stream;
  bool get isSyncing => _syncing;

  /// Tests disable the delayed automatic sync to drive [sync] explicitly.
  @visibleForTesting
  bool autoSyncEnabled = true;

  @visibleForTesting
  void configureForTesting({required Box<String> box, required ApiMethod api}) {
    _box = box;
    _api = api;
    _initialized = true;
  }

  /// Cancels scheduled sync/retry timers and invalidates any in-flight sync
  /// loop on logout so prior-account items cannot be replayed or re-saved.
  void prepareForLogout() {
    _sessionGeneration++;
    _immediateSyncTimer?.cancel();
    _immediateSyncTimer = null;
    _retryTimer?.cancel();
    _retryTimer = null;
    _retryAttempt = 0;
  }

  static String newIdempotencyKey() {
    final rnd = Random.secure().nextInt(1 << 32).toRadixString(16);
    return '${DateTime.now().microsecondsSinceEpoch}-$rnd';
  }

  Future<void> init(ApiMethod api) async {
    _api = api;
    if (_initialized) return;
    await _ensureBox();
    await _migrateLegacyWorkedTimeQueue();
    _initialized = true;
    _connectivitySub?.cancel();
    _connectivitySub = Connectivity().onConnectivityChanged.listen((results) {
      if (results.any((r) => r != ConnectivityResult.none)) {
        _retryAttempt = 0;
        _retryTimer?.cancel();
        _retryTimer = null;
        unawaited(sync());
      }
    });
    unawaited(sync());
  }

  Future<Box<String>> _ensureBox() async {
    final existing = _box;
    if (existing != null && existing.isOpen) return existing;
    try {
      await Hive.initFlutter();
    } catch (_) {}
    _box = await Hive.openBox<String>(_boxName);
    try {
      await QueuePurgeMarker.clearIfRequested(_box!);
    } catch (_) {}
    return _box!;
  }

  Future<bool> isOnline() async {
    try {
      final results = await Connectivity().checkConnectivity();
      return results.any((r) => r != ConnectivityResult.none);
    } catch (_) {
      return true;
    }
  }

  void _notify() {
    if (!_changes.isClosed) _changes.add(null);
  }

  Future<List<OfflineOutboxItem>> list() async {
    final box = await _ensureBox();
    final items = <OfflineOutboxItem>[];
    for (final raw in box.values) {
      try {
        items.add(
          OfflineOutboxItem.fromJson(
            Map<String, dynamic>.from(jsonDecode(raw) as Map),
          ),
        );
      } catch (_) {
        // skip unreadable entries
      }
    }
    items.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return items;
  }

  Future<int> pendingCount() async {
    try {
      return (await _ensureBox()).length;
    } catch (_) {
      return 0;
    }
  }

  Future<OfflineOutboxItem> enqueue({
    required String kind,
    required String label,
    String endpoint = '',
    String method = 'POST',
    Map<String, dynamic>? body,
    Map<String, dynamic>? args,
    List<String>? files,
    String? fileField,
    String? idempotencyKey,
  }) async {
    final box = await _ensureBox();
    final key = idempotencyKey ?? newIdempotencyKey();
    final item = OfflineOutboxItem(
      id: key,
      kind: kind,
      label: label,
      endpoint: endpoint,
      method: method,
      body: body,
      args: args,
      files: files ?? const [],
      fileField: fileField,
      idempotencyKey: key,
      createdAt: DateTime.now(),
    );
    await box.put(item.id, jsonEncode(item.toJson()));
    debugPrint('📦 OfflineOutbox: queued ${item.kind} (${item.label})');
    _notify();
    _scheduleImmediateSync();
    return item;
  }

  void _scheduleImmediateSync() {
    if (!autoSyncEnabled) return;
    _immediateSyncTimer?.cancel();
    _immediateSyncTimer = Timer(const Duration(milliseconds: 800), () {
      unawaited(sync());
    });
  }

  Future<void> _save(OfflineOutboxItem item) async {
    final box = await _ensureBox();
    await box.put(item.id, jsonEncode(item.toJson()));
  }

  Future<void> discard(String id) async {
    final box = await _ensureBox();
    await box.delete(id);
    _notify();
  }

  /// Move a failed item back to pending and try again.
  Future<void> retry(String id) async {
    final box = await _ensureBox();
    final raw = box.get(id);
    if (raw == null) return;
    final item = OfflineOutboxItem.fromJson(
      Map<String, dynamic>.from(jsonDecode(raw) as Map),
    );
    item.status = 'pending';
    item.lastError = null;
    await _save(item);
    _notify();
    await sync(includeFailed: true);
  }

  Future<OfflineSyncReport> sync({bool includeFailed = false}) async {
    final report = OfflineSyncReport();
    if (_syncing) {
      debugPrint('OfflineOutbox: sync already in progress — skipping trigger');
      return report;
    }
    final api = _api;
    if (api == null) {
      debugPrint('OfflineOutbox: sync skipped — outbox not initialised');
      return report;
    }
    Box<String> box;
    try {
      box = await _ensureBox();
    } catch (_) {
      return report;
    }
    if (box.isEmpty) return report;
    if (!await isOnline()) {
      report.stoppedOffline = true;
      report.remaining = box.length;
      _scheduleRetry();
      return report;
    }

    _syncing = true;
    final generation = _sessionGeneration;
    if (!_syncingController.isClosed) _syncingController.add(true);
    _notify();
    var stopRun = false;
    try {
      final items = await list();
      for (final item in items) {
        if (stopRun || generation != _sessionGeneration) break;
        if (item.status == 'failed' && !includeFailed) continue;
        var attempt = 0;
        while (attempt < 4) {
          if (generation != _sessionGeneration) {
            stopRun = true;
            break;
          }
          attempt++;
          OfflineReplayResult outcome;
          try {
            outcome = await _replay(api, item);
          } catch (e) {
            outcome = OfflineReplayResult.networkError(e.toString());
          }
          if (generation != _sessionGeneration) {
            stopRun = true;
            break;
          }
          if (outcome.success) {
            await box.delete(item.id);
            report.synced++;
            debugPrint('✅ OfflineOutbox: synced ${item.kind} (${item.label})');
            _notify();
            break;
          }
          if (outcome.networkError) {
            report.stoppedOffline = true;
            report.lastError = outcome.message;
            stopRun = true;
            break;
          }
          if (outcome.statusCode == 409 && attempt < 4) {
            // Another attempt of this key is still processing on the server.
            await Future<void>.delayed(Duration(milliseconds: 900 * attempt));
            continue;
          }
          if (outcome.statusCode == 429 && attempt < 4) {
            // Throttled: honour Retry-After, then retry this same item.
            final wait = outcome.retryAfterSeconds ?? 8;
            await Future<void>.delayed(Duration(seconds: wait));
            continue;
          }
          if (outcome.permanentFailure) {
            item.status = 'failed';
            item.lastError = outcome.message ?? 'HTTP ${outcome.statusCode}';
            item.attempts += attempt;
            await _save(item);
            report.failed++;
            debugPrint(
              '⚠️ OfflineOutbox: ${item.kind} rejected (${outcome.statusCode}): ${item.lastError}',
            );
            _notify();
            break;
          }
          // 5xx / unexpected: keep the item pending and stop this run; the next
          // connectivity change or app start retries.
          report.lastError = outcome.message ?? 'HTTP ${outcome.statusCode}';
          stopRun = true;
          break;
        }
        if (!stopRun) {
          await Future<void>.delayed(_pacing);
        }
      }
    } finally {
      _syncing = false;
      if (!_syncingController.isClosed) _syncingController.add(false);
      _notify();
    }
    if (generation != _sessionGeneration) {
      debugPrint('🏁 OfflineOutbox: sync aborted due to logout');
      return report;
    }
    report.remaining = await pendingCount();
    if (report.synced > 0) {
      await OfflineCache.setLastSync(DateTime.now());
    }
    final pendingLeft = (await list())
        .where((i) => i.status != 'failed')
        .length;
    if (pendingLeft == 0) {
      _retryTimer?.cancel();
      _retryTimer = null;
      _retryAttempt = 0;
    } else if (report.stoppedOffline ||
        report.lastError != null ||
        report.failed == 0) {
      // Connectivity dropped or the server was briefly unavailable: retry with
      // backoff instead of waiting for another connectivity event.
      _scheduleRetry();
    }
    debugPrint('🏁 OfflineOutbox: $report');
    return report;
  }

  void _scheduleRetry() {
    if (!autoSyncEnabled) return;
    if (_retryTimer?.isActive ?? false) return;
    final delay = _retryDelays[_retryAttempt.clamp(0, _retryDelays.length - 1)];
    _retryAttempt++;
    debugPrint(
      'OfflineOutbox: retry scheduled in ${delay.inSeconds}s (attempt $_retryAttempt)',
    );
    _retryTimer = Timer(delay, () {
      _retryTimer = null;
      unawaited(sync());
    });
  }

  Future<OfflineReplayResult> _replay(
    ApiMethod api,
    OfflineOutboxItem item,
  ) async {
    switch (item.kind) {
      case 'worked_time':
        return api.replayWorkedTime(
          item.args ?? const {},
          idempotencyKey: item.idempotencyKey,
        );
      case 'expense':
        var body = Map<String, dynamic>.from(item.body ?? const {});
        if (item.files.isNotEmpty) {
          final urls = <String>[];
          final photos = <String>[];
          for (final path in item.files) {
            final file = File(path);
            if (!await file.exists()) {
              return OfflineReplayResult(
                statusCode: 422,
                success: false,
                message:
                    'Receipt file is no longer on this device: ${path.split('/').last}',
              );
            }
            try {
              final url = await api.uploadReceiptFile(file);
              urls.add(url);
              if (_isImage(path)) photos.add(url);
            } catch (e) {
              final text = e.toString().toLowerCase();
              final network =
                  text.contains('socket') ||
                  text.contains('timeout') ||
                  text.contains('failed host lookup') ||
                  text.contains('network') ||
                  text.contains('connection');
              if (network)
                return OfflineReplayResult.networkError(e.toString());
              return OfflineReplayResult(
                statusCode: 400,
                success: false,
                message: 'Receipt upload failed: $e',
              );
            }
          }
          body['receiptFiles'] = urls;
          body['receiptPhotos'] = photos.isNotEmpty ? photos : null;
          body['receiptUrl'] = photos.isNotEmpty ? photos.first : null;
        }
        return api.replayOffline(
          method: 'POST',
          endpoint: 'expenses/create',
          body: body,
          idempotencyKey: item.idempotencyKey,
          queuedAt: item.createdAt,
        );
      default:
        // Drop null optional fields: the API validators treat null as a value
        // (e.g. clientId must be a MongoId), which rejected valid payloads.
        final body = item.body == null
            ? null
            : (Map<String, dynamic>.from(item.body!)
                ..removeWhere((_, value) => value == null));
        return api.replayOffline(
          method: item.method,
          endpoint: item.endpoint,
          body: body,
          idempotencyKey: item.idempotencyKey,
          queuedAt: item.createdAt,
        );
    }
  }

  static bool _isImage(String path) {
    final lower = path.toLowerCase();
    return lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png') ||
        lower.endsWith('.gif') ||
        lower.endsWith('.bmp') ||
        lower.endsWith('.webp');
  }

  /// Moves entries queued by the legacy worked-time queue into the outbox so
  /// nothing captured before this upgrade is lost.
  Future<void> _migrateLegacyWorkedTimeQueue() async {
    try {
      if (!Hive.isBoxOpen(_legacyWorkedTimeBox)) {
        await Hive.openBox<String>(_legacyWorkedTimeBox);
      }
      final legacy = Hive.box<String>(_legacyWorkedTimeBox);
      // Purge before migrating: if a logout happened while the legacy box was
      // closed, its entries belong to the previous account and must not be
      // copied into the next user's outbox.
      try {
        await QueuePurgeMarker.clearIfRequested(legacy);
      } catch (e) {
        debugPrint('OfflineOutbox: legacy queue purge check failed: $e');
        return;
      }
      if (legacy.isEmpty) return;
      for (final key in legacy.keys.toList()) {
        final raw = legacy.get(key);
        if (raw == null) continue;
        try {
          final map = Map<String, dynamic>.from(jsonDecode(raw) as Map);
          final clientEmail = map['clientEmail']?.toString() ?? '';
          await enqueue(
            kind: 'worked_time',
            label: 'Worked time — $clientEmail',
            args: map,
            idempotencyKey: map['clientRequestId']?.toString(),
          );
        } catch (_) {
          // drop unreadable legacy entries
        }
        await legacy.delete(key);
      }
    } catch (e) {
      debugPrint('OfflineOutbox: legacy worked-time migration skipped: $e');
    }
  }
}
