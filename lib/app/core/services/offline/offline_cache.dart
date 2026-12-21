import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Small SharedPreferences-backed cache for read data the worker needs while
/// offline (e.g. the client/appointment details behind a shift).
class OfflineCache {
  OfflineCache._();

  static const String _prefix = 'offline_cache_';
  static const String _lastSyncKey = 'offline_last_sync_at';

  static String appointmentDetailsKey(String userEmail, String clientEmail) =>
      'appt_${userEmail.trim().toLowerCase()}_${clientEmail.trim().toLowerCase()}';

  static Future<void> writeJson(String key, Map<String, dynamic> value) async {
    if (key.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        '$_prefix$key',
        jsonEncode({
          'cachedAt': DateTime.now().toIso8601String(),
          'data': value,
        }),
      );
    } catch (e) {
      debugPrint('OfflineCache: failed to cache $key: $e');
    }
  }

  static Future<({Map<String, dynamic> data, DateTime cachedAt})?> readJson(
    String key, {
    Duration? maxAge,
  }) async {
    if (key.isEmpty) return null;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('$_prefix$key');
      if (raw == null) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final map = Map<String, dynamic>.from(decoded);
      final cachedAt = DateTime.tryParse(map['cachedAt']?.toString() ?? '');
      final data = map['data'];
      if (cachedAt == null || data is! Map) return null;
      if (maxAge != null && DateTime.now().difference(cachedAt) > maxAge) {
        return null;
      }
      return (data: Map<String, dynamic>.from(data), cachedAt: cachedAt);
    } catch (e) {
      debugPrint('OfflineCache: failed to read $key: $e');
      return null;
    }
  }

  static Future<void> setLastSync(DateTime when) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_lastSyncKey, when.toIso8601String());
    } catch (_) {}
  }

  static Future<DateTime?> lastSync() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return DateTime.tryParse(prefs.getString(_lastSyncKey) ?? '');
    } catch (_) {
      return null;
    }
  }
}
