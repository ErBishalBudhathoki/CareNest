/// Pay-period presets and helpers for the payroll export.
///
/// Australian payroll weeks run Monday–Sunday. All dates are local date-only
/// (time zeroed) so they serialize to `YYYY-MM-DD` for the backend.
enum PayrollExportPreset {
  thisWeek,
  lastWeek,
  thisFortnight,
  lastFortnight,
  thisMonth,
  lastMonth,
  custom,
}

class PayrollExportPeriod {
  final DateTime start;
  final DateTime end;

  const PayrollExportPeriod({required this.start, required this.end});
}

DateTime dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

DateTime mondayOfWeek(DateTime value) {
  final day = dateOnly(value);
  return day.subtract(Duration(days: day.weekday - DateTime.monday));
}

DateTime lastDayOfMonth(int year, int month) => DateTime(year, month + 1, 0);

/// Resolves a preset against [now]. Fortnights are 14-day blocks ending on
/// the current (or previous) week's Sunday.
PayrollExportPeriod resolvePayrollPreset(
  PayrollExportPreset preset,
  DateTime now,
) {
  final today = dateOnly(now);
  final monday = mondayOfWeek(today);
  final sunday = monday.add(const Duration(days: 6));

  switch (preset) {
    case PayrollExportPreset.thisWeek:
      return PayrollExportPeriod(start: monday, end: sunday);
    case PayrollExportPreset.lastWeek:
      return PayrollExportPeriod(
        start: monday.subtract(const Duration(days: 7)),
        end: monday.subtract(const Duration(days: 1)),
      );
    case PayrollExportPreset.thisFortnight:
      return PayrollExportPeriod(
        start: sunday.subtract(const Duration(days: 13)),
        end: sunday,
      );
    case PayrollExportPreset.lastFortnight:
      return PayrollExportPeriod(
        start: sunday.subtract(const Duration(days: 27)),
        end: sunday.subtract(const Duration(days: 14)),
      );
    case PayrollExportPreset.thisMonth:
      return PayrollExportPeriod(
        start: DateTime(today.year, today.month, 1),
        end: lastDayOfMonth(today.year, today.month),
      );
    case PayrollExportPreset.lastMonth:
      final firstOfThisMonth = DateTime(today.year, today.month, 1);
      final lastOfPrevMonth = firstOfThisMonth.subtract(
        const Duration(days: 1),
      );
      return PayrollExportPeriod(
        start: DateTime(lastOfPrevMonth.year, lastOfPrevMonth.month, 1),
        end: lastOfPrevMonth,
      );
    case PayrollExportPreset.custom:
      return PayrollExportPeriod(start: today, end: today);
  }
}

/// Default pay frequency for a preset (custom keeps the caller's choice).
String defaultFrequencyForPreset(PayrollExportPreset preset) {
  switch (preset) {
    case PayrollExportPreset.thisWeek:
    case PayrollExportPreset.lastWeek:
      return 'weekly';
    case PayrollExportPreset.thisMonth:
    case PayrollExportPreset.lastMonth:
      return 'monthly';
    default:
      return 'fortnightly';
  }
}

String formatDateKey(DateTime date) {
  final d = dateOnly(date);
  final month = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '${d.year}-$month-$day';
}
