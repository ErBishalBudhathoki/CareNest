import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive_flutter/hive_flutter.dart';

/// Records that the offline queues must be dropped before their next use.
///
/// The queues are cleared directly when they are open, but a logout can happen
/// before the queue services have started (or after they stopped). In that case
/// their boxes are closed, so this marker survives in secure storage — outside
/// the SharedPreferences that logout wipes — and the queue service clears
/// itself the next time it opens its box.
class QueuePurgeMarker {
  QueuePurgeMarker._();

  static const String _key = 'offline_queue_purge_pending';
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  /// Flags the queues for purging. Called before anything is cleared so a
  /// crash mid-logout still leaves the marker behind.
  static Future<void> request() => _storage.write(key: _key, value: '1');

  /// Removes the marker once every queue was cleared directly.
  static Future<void> forget() => _storage.delete(key: _key);

  /// Clears [box] if a logout asked for it, then drops the marker.
  static Future<void> clearIfRequested(Box<String> box) async {
    final pending = await _storage.read(key: _key);
    if (pending != '1') return;
    await box.clear();
    await _storage.delete(key: _key);
  }
}
