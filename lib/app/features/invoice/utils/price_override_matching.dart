/// Helpers for matching local price overrides to NDIS support item numbers.
///
/// Override keys are `'<assignment|email>_<itemNumber>_<date>_<startTime>'`.
/// Item numbers themselves contain underscores (`01_011_0107_1_1`), so keys
/// must be matched by token boundary rather than splitting on `'_'`.
Set<String> overriddenItemNumbersFor(
  Iterable<String> supportItemNumbers,
  Map<String, Map<String, dynamic>> overrides,
) {
  final result = <String>{};
  if (overrides.isEmpty) return result;
  final items = supportItemNumbers.where((item) => item.isNotEmpty).toList();
  if (items.isEmpty) return result;

  overrides.forEach((id, payload) {
    try {
      final overridePrice = (payload['unitPrice'] as num?)?.toDouble() ?? 0.0;
      if (overridePrice <= 0) return;
      for (final itemNum in items) {
        final pattern = RegExp('(^|_)${RegExp.escape(itemNum)}(_|\$)');
        if (pattern.hasMatch(id)) result.add(itemNum);
      }
    } catch (_) {
      // Ignore malformed override payloads.
    }
  });
  return result;
}
