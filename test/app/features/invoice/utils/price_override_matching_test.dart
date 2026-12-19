import 'package:carenest/app/features/invoice/utils/price_override_matching.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('overriddenItemNumbersFor', () {
    test('matches item numbers containing underscores at token boundaries', () {
      final matched = overriddenItemNumbersFor(
        ['01_011_0107_1_1', '04_013_0107_1_1'],
        {
          'roiraket@guerrillamailblock.com_01_011_0107_1_1_2026-12-19_09:00': {
            'unitPrice': 70.0,
          },
        },
      );
      expect(matched, {'01_011_0107_1_1'});
    });

    test('ignores overrides with zero or missing price', () {
      final matched = overriddenItemNumbersFor(
        ['01_011_0107_1_1'],
        {
          'emp_01_011_0107_1_1_2026-12-19_09:00': {'unitPrice': 0},
          'emp_01_011_0107_1_1_2026-12-19_10:00': {'description': 'no price'},
        },
      );
      expect(matched, isEmpty);
    });

    test('does not match partial item number prefixes', () {
      final matched = overriddenItemNumbersFor(
        ['01_011_0107_1_1'],
        {
          'emp_01_011_0107_1_10_2026-12-19_09:00': {'unitPrice': 70.0},
        },
      );
      expect(matched, isEmpty);
    });

    test('handles empty inputs', () {
      expect(overriddenItemNumbersFor([], {'a': {'unitPrice': 1.0}}), isEmpty);
      expect(overriddenItemNumbersFor(['01_011_0107_1_1'], {}), isEmpty);
    });
  });
}
