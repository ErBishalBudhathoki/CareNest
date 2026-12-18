import 'package:carenest/app/features/timesheet/utils/payroll_export_period.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Wednesday 16 December 2026 (Monday of that week: 14 Dec; Sunday: 20 Dec).
  final now = DateTime(2026, 12, 16, 10, 30);

  String span(PayrollExportPeriod p) =>
      '${formatDateKey(p.start)}..${formatDateKey(p.end)}';

  group('resolvePayrollPreset', () {
    test('this week is Monday to Sunday', () {
      expect(
        span(resolvePayrollPreset(PayrollExportPreset.thisWeek, now)),
        '2026-12-14..2026-12-20',
      );
    });

    test('last week is the previous Monday to Sunday', () {
      expect(
        span(resolvePayrollPreset(PayrollExportPreset.lastWeek, now)),
        '2026-12-07..2026-12-13',
      );
    });

    test('this fortnight is a 14-day block ending this Sunday', () {
      expect(
        span(resolvePayrollPreset(PayrollExportPreset.thisFortnight, now)),
        '2026-12-07..2026-12-20',
      );
    });

    test('last fortnight is the 14 days before this fortnight', () {
      expect(
        span(resolvePayrollPreset(PayrollExportPreset.lastFortnight, now)),
        '2026-11-23..2026-12-06',
      );
    });

    test('this month is the full calendar month', () {
      expect(
        span(resolvePayrollPreset(PayrollExportPreset.thisMonth, now)),
        '2026-12-01..2026-12-31',
      );
    });

    test('last month is the previous calendar month', () {
      expect(
        span(resolvePayrollPreset(PayrollExportPreset.lastMonth, now)),
        '2026-11-01..2026-11-30',
      );
    });

    test('last month in January rolls back to December of prior year', () {
      final jan = DateTime(2027, 1, 5);
      expect(
        span(resolvePayrollPreset(PayrollExportPreset.lastMonth, jan)),
        '2026-12-01..2026-12-31',
      );
    });
  });

  group('defaultFrequencyForPreset', () {
    test('week presets default to weekly', () {
      expect(defaultFrequencyForPreset(PayrollExportPreset.thisWeek), 'weekly');
      expect(defaultFrequencyForPreset(PayrollExportPreset.lastWeek), 'weekly');
    });

    test('fortnight presets default to fortnightly', () {
      expect(
        defaultFrequencyForPreset(PayrollExportPreset.thisFortnight),
        'fortnightly',
      );
      expect(
        defaultFrequencyForPreset(PayrollExportPreset.lastFortnight),
        'fortnightly',
      );
    });

    test('month presets default to monthly', () {
      expect(
        defaultFrequencyForPreset(PayrollExportPreset.thisMonth),
        'monthly',
      );
      expect(
        defaultFrequencyForPreset(PayrollExportPreset.lastMonth),
        'monthly',
      );
    });
  });

  test('formatDateKey zero-pads to YYYY-MM-DD', () {
    expect(formatDateKey(DateTime(2026, 1, 5, 23, 59)), '2026-01-05');
    expect(formatDateKey(DateTime(2026, 12, 20)), '2026-12-20');
  });

  test('mondayOfWeek returns the Monday for any day in the week', () {
    expect(formatDateKey(mondayOfWeek(DateTime(2026, 12, 14))), '2026-12-14');
    expect(formatDateKey(mondayOfWeek(DateTime(2026, 12, 20))), '2026-12-14');
  });
}
