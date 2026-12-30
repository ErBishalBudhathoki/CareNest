import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive_flutter/hive_flutter.dart';

/// Records which offline queues must be dropped before their next use.
///
/// The queues are cleared directly when they are open, but a logout can happen
/// before one or more queue services have started (or after they stopped). Each
/// queue box gets its **own** marker key in secure storage — outside the
/// SharedPreferences that logout wipes — so opening and purging one queue
/// never clears the pending marker for another queue that is still closed.
class QueuePurgeMarker {
  QueuePurgeMarker._();

  /// Legacy single global marker kept only to upgrade pending logouts written
  /// by older app versions.
  static const String legacyKey = 'offline_queue_purge_pending';
  static const String _keyPrefix = 'offline_queue_purge_pending_';

  /// Every Hive box that can hold user-scoped queued offline mutations.
  static const List<String> allQueueBoxes = <String>[
    'sync_queue',
    'offline_outbox',
    'worked_time_queue',
  ];

  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  static Future<String?> Function(String key)? _readOverride;
  static Future<void> Function(String key, String value)? _writeOverride;
  static Future<void> Function(String key)? _deleteOverride;

  /// Returns the secure-storage marker key dedicated to [boxName].
  static String keyFor(String boxName) => '$_keyPrefix$boxName';

  @visibleForTesting
  static void configureStorageForTesting({
    required Future<String?> Function(String key) read,
    required Future<void> Function(String key, String value) write,
    required Future<void> Function(String key) delete,
  }) {
    _readOverride = read;
    _writeOverride = write;
    _deleteOverride = delete;
  }

  @visibleForTesting
  static void resetStorageForTesting() {
    _readOverride = null;
    _writeOverride = null;
    _deleteOverride = null;
  }

  static Future<String?> _read(String key) =>
      _readOverride != null ? _readOverride!(key) : _storage.read(key: key);

  static Future<void> _write(String key, String value) =>
      _writeOverride != null
      ? _writeOverride!(key, value)
      : _storage.write(key: key, value: value);

  static Future<void> _delete(String key) =>
      _deleteOverride != null
      ? _deleteOverride!(key)
      : _storage.delete(key: key);

  /// Flags each queue in [boxNames] (default: [allQueueBoxes]) for purging.
  /// Called before anything is cleared so a crash mid-logout still leaves the
  /// marker behind for every unpurged queue.
  static Future<void> request({
    Iterable<String> boxNames = allQueueBoxes,
  }) async {
    for (final boxName in boxNames) {
      await _write(keyFor(boxName), '1');
    }
  }

  /// Removes the marker for [boxName], or for every known queue plus the legacy
  /// global key when [boxName] is omitted.
  static Future<void> forget([String? boxName]) async {
    if (boxName != null) {
      await _delete(keyFor(boxName));
      return;
    }
    for (final name in allQueueBoxes) {
      await _delete(keyFor(name));
    }
    await _delete(legacyKey);
  }

  /// Clears [box] if a logout flagged it (or the legacy global marker is set),
  /// then drops **only** [box]'s own marker so other closed queues remain
  /// flagged until they open.
  static Future<void> clearIfRequested(Box<String> box) async {
    final legacyPending = await _read(legacyKey);
    if (legacyPending == '1') {
      // Fan the legacy single marker out to per-queue markers before removing
      // it, so secondary queues stay protected across restarts.
      final fanOut = <String>{...allQueueBoxes, box.name};
      await request(boxNames: fanOut);
      await _delete(legacyKey);
    }

    final boxKey = keyFor(box.name);
    final pending = await _read(boxKey);
    if (pending != '1') return;
    await box.clear();
    await _delete(boxKey);
  }
}
