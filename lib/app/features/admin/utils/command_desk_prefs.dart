import 'package:carenest/app/shared/utils/shared_preferences_utils.dart';

/// Persistence for the admin Command Desk's "Recent" strip.
///
/// Recency is tracked per action tap as `itemId::timestampMillis` entries,
/// where `itemId` is the stable [CommandDeskItem.id]. Recents are a
/// per-device convenience, not data.
class CommandDeskPrefs {
  const CommandDeskPrefs._();

  static const String recentActionsKey = 'command_desk_recent_actions';

  /// Maximum stored recency entries (bounds prefs growth).
  static const int maxEntries = 40;

  /// Records an action tap for recency ordering.
  static Future<void> recordActionUse(
    String itemId, {
    SharedPreferencesUtils? prefs,
    int? timestampMillis,
  }) async {
    final utils = prefs ?? SharedPreferencesUtils();
    await utils.init();
    final now = timestampMillis ?? DateTime.now().millisecondsSinceEpoch;
    final entries = utils.getStringList(recentActionsKey) ?? <String>[];
    final filtered = entries.where((e) => !e.startsWith('$itemId::')).toList();
    filtered.insert(0, '$itemId::$now');
    await utils.setStringList(
      recentActionsKey,
      filtered.take(maxEntries).toList(),
    );
  }

  /// Raw recency entries (newest first).
  static Future<List<String>> recentEntries({
    SharedPreferencesUtils? prefs,
  }) async {
    final utils = prefs ?? SharedPreferencesUtils();
    await utils.init();
    return utils.getStringList(recentActionsKey) ?? <String>[];
  }

  /// Item ids from raw entries, most recently used first, deduped and capped
  /// to [limit]. Malformed entries (including the old `category::action::millis`
  /// format) are ignored.
  static List<String> recentItemIds(List<String> entries, {int limit = 5}) {
    final latestById = <String, int>{};
    for (final entry in entries) {
      final parts = entry.split('::');
      if (parts.length != 2) continue;
      final millis = int.tryParse(parts[1]);
      if (millis == null) continue;
      final id = parts[0];
      final existing = latestById[id];
      if (existing == null || millis > existing) latestById[id] = millis;
    }
    final ids = latestById.keys.toList()
      ..sort((a, b) => latestById[b]!.compareTo(latestById[a]!));
    return ids.take(limit).toList();
  }
}
