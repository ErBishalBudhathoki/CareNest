import 'package:carenest/app/features/admin/utils/command_desk_prefs.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('CommandDeskPrefs.recentItemIds (pure logic)', () {
    test('returns ids newest first, deduped', () {
      const entries = [
        'invoice-list::200',
        'generate-invoices::100',
        'invoice-list::150',
      ];
      expect(CommandDeskPrefs.recentItemIds(entries), [
        'invoice-list',
        'generate-invoices',
      ]);
    });

    test('caps to the requested limit', () {
      const entries = ['a::1', 'b::2', 'c::3', 'd::4', 'e::5', 'f::6'];
      expect(CommandDeskPrefs.recentItemIds(entries, limit: 3), [
        'f',
        'e',
        'd',
      ]);
    });

    test('ignores malformed and legacy three-part entries', () {
      const entries = [
        'garbage',
        'Invoices::Add::100', // old category::action::millis format
        'broken::notanum',
        'good::300',
        '',
      ];
      expect(CommandDeskPrefs.recentItemIds(entries), ['good']);
    });

    test('empty entries yield an empty list', () {
      expect(CommandDeskPrefs.recentItemIds(const []), isEmpty);
    });
  });

  group('CommandDeskPrefs persistence', () {
    test('recentEntries reads back what was recorded, deduped by id', () async {
      SharedPreferences.setMockInitialValues({});
      expect(await CommandDeskPrefs.recentEntries(), isEmpty);

      await CommandDeskPrefs.recordActionUse(
        'invoice-list',
        timestampMillis: 100,
      );
      await CommandDeskPrefs.recordActionUse(
        'generate-invoices',
        timestampMillis: 150,
      );
      await CommandDeskPrefs.recordActionUse(
        'invoice-list',
        timestampMillis: 200,
      );
      await CommandDeskPrefs.recordActionUse('schedule', timestampMillis: 250);

      final stored = (await SharedPreferences.getInstance()).getStringList(
        CommandDeskPrefs.recentActionsKey,
      );
      expect(stored, [
        'schedule::250',
        'invoice-list::200',
        'generate-invoices::150',
      ]);
      expect(CommandDeskPrefs.recentItemIds(stored!), [
        'schedule',
        'invoice-list',
        'generate-invoices',
      ]);
      expect(await CommandDeskPrefs.recentEntries(), stored);
    });
  });
}
