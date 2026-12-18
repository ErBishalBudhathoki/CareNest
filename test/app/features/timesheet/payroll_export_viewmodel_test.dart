import 'package:carenest/app/features/timesheet/viewmodels/payroll_export_viewmodel.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PayrollExportViewModel.isPickerCancel', () {
    test('treats cancel/back-out platform errors as a cancel, not a failure', () {
      for (final code in ['cancel', 'cancelled', 'canceled', 'already_active']) {
        expect(
          PayrollExportViewModel.isPickerCancel(
            PlatformException(code: code, message: 'x'),
          ),
          isTrue,
          reason: code,
        );
      }
      expect(
        PayrollExportViewModel.isPickerCancel(
          PlatformException(code: 'unknown', message: 'User cancelled the picker'),
        ),
        isTrue,
      );
    });

    test('real failures are not treated as cancels', () {
      expect(
        PayrollExportViewModel.isPickerCancel(
          PlatformException(code: 'error', message: 'Error while saving file'),
        ),
        isFalse,
      );
      expect(PayrollExportViewModel.isPickerCancel(Exception('boom')), isFalse);
    });
  });

  group('PayrollExportRecord.fromJson', () {
    test('parses a list record and its summary', () {
      final record = PayrollExportRecord.fromJson({
        'id': 'abc',
        'filename': 'payroll_export_2026-12-01_2026-12-31_monthly_quickbooks.csv',
        'format': 'quickbooks',
        'periodStart': '2026-12-01',
        'periodEnd': '2026-12-31',
        'payFrequency': 'monthly',
        'payDate': '2026-12-31',
        'createdAt': '2026-12-19T01:42:00.000Z',
        'summary': {
          'employees': 3,
          'totalHours': 121.5,
          'totalGrossPay': 5747,
          'totalTax': 434,
          'totalSuper': 633,
          'totalNetPay': 5313,
          'anomalies': 2,
        },
      });
      expect(record.id, 'abc');
      expect(record.format, 'quickbooks');
      expect(record.summary.employees, 3);
      expect(record.summary.totalGrossPay, 5747);
      expect(record.summary.anomalies, 2);
      expect(record.createdAt, isNotNull);
    });

    test('tolerates missing fields', () {
      final record = PayrollExportRecord.fromJson({});
      expect(record.id, '');
      expect(record.filename, 'payroll_export.csv');
      expect(record.summary.employees, 0);
    });
  });
}
