import 'package:carenest/app/features/payroll/models/payslip_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Payslip.fromJson', () {
    final json = {
      'id': 'slip1',
      'organizationId': 'org1',
      'employeeId': 'emp1',
      'employeeEmail': 'grace@example.com',
      'firstName': 'Grace',
      'lastName': 'Hopper',
      'employmentType': 'part_time',
      'baseRate': 32.5,
      'payFrequency': 'fortnightly',
      'periodStart': '2026-12-14T00:00:00.000Z',
      'periodEnd': '2026-12-27T00:00:00.000Z',
      'payDate': '2026-12-31T00:00:00.000Z',
      'periodKey': '2026-12-14_2026-12-27',
      'earnings': {
        'ordinaryHours': 40,
        'ordinaryPay': 1300,
        'saturdayHours': 8,
        'saturdayPay': 280,
        'totalHours': 48,
        'grossPay': 1580,
      },
      'allowances': {'meal': 15, 'sleepover': 0, 'firstAid': 5, 'total': 20},
      'grossPay': 1600,
      'paygTax': 200,
      'superannuation': 190,
      'netPay': 1400,
      'superFund': 'AustralianSuper',
      'superMemberNumber': '12345678',
      'employer': {'name': 'Care Co', 'abn': '51824753556'},
      'ytd': {'gross': 5200, 'tax': 720, 'super': 626.5},
      'leave': {
        'annualTaken': 7.6,
        'personalTaken': 0,
        'annualAccrued': 3.08,
        'personalAccrued': 3.08,
        'annualBalance': 71.5,
        'personalBalance': 38,
      },
      'anomalies': ['Over 12h shift'],
      'status': 'issued',
      'generatedBy': 'admin@example.com',
      'generatedAt': '2026-12-31T02:00:00.000Z',
    };

    test('maps fields and derived helpers', () {
      final payslip = Payslip.fromJson(json);
      expect(payslip.id, 'slip1');
      expect(payslip.employeeName, 'Grace Hopper');
      expect(payslip.periodStart, '2026-12-14');
      expect(payslip.periodEnd, '2026-12-27');
      expect(payslip.payDate, '2026-12-31');
      expect(payslip.periodLabel, '2026-12-14 → 2026-12-27');
      expect(payslip.employerName, 'Care Co');
      expect(payslip.employerAbn, '51824753556');
      expect(payslip.grossPay, 1600);
      expect(payslip.netPay, 1400);
      expect(payslip.superFund, 'AustralianSuper');
      expect(payslip.totalHours, 48);
      expect(payslip.ytdGross, 5200);
      expect(payslip.annualLeaveBalance, 71.5);
      expect(payslip.anomalies, ['Over 12h shift']);
    });

    test('builds earning and allowance lines only for non-zero categories', () {
      final payslip = Payslip.fromJson(json);
      final lines = payslip.earningLines;
      expect(lines.map((l) => l.label), ['Ordinary', 'Saturday']);
      expect(lines.first.hours, 40);
      expect(lines.first.amount, 1300);
      final allowances = payslip.allowanceLines;
      expect(allowances.map((l) => l.label), ['Meal allowance', 'First aid allowance']);
      expect(allowances.first.amount, 15);
    });
  });

  group('PayslipGenerationSummary.fromJson', () {
    test('parses totals', () {
      final summary = PayslipGenerationSummary.fromJson({
        'employees': 3,
        'payslipsGenerated': 2,
        'skipped': 1,
        'totalHours': 120.5,
        'totalGrossPay': 5000,
        'totalTax': 700,
        'totalSuper': 600,
        'totalNetPay': 4300,
      });
      expect(summary.employees, 3);
      expect(summary.payslipsGenerated, 2);
      expect(summary.skipped, 1);
      expect(summary.totalNetPay, 4300);
    });
  });
}
