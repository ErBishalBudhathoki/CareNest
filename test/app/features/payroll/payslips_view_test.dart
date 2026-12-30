import 'package:carenest/app/features/payroll/models/payslip_models.dart';
import 'package:carenest/app/features/payroll/viewmodels/payslips_viewmodel.dart';
import 'package:carenest/app/features/payroll/views/payslips_view.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Payslip _payslip() => Payslip.fromJson({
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
  'earnings': {'ordinaryHours': 40, 'ordinaryPay': 1300},
  'allowances': {'total': 0},
  'grossPay': 1300,
  'paygTax': 150,
  'superannuation': 150,
  'netPay': 1150,
  'employer': {'name': 'Care Co', 'abn': '51824753556'},
  'ytd': {'gross': 2600, 'tax': 300, 'super': 300},
  'leave': {},
  'anomalies': [],
  'status': 'issued',
});

class _FakePayslipsViewModel extends PayslipsViewModel {
  _FakePayslipsViewModel({this.downloadResult = '/saved/payslip.pdf'});

  final String? downloadResult;
  int downloadCalls = 0;

  @override
  Future<PayslipsState> build() async => PayslipsState(payslips: [_payslip()]);

  @override
  Future<String?> downloadPdf(Payslip payslip) async {
    downloadCalls++;
    return downloadResult;
  }
}

Future<void> _pump(
  WidgetTester tester,
  _FakePayslipsViewModel notifier, {
  bool isAdmin = true,
}) async {
  tester.view.physicalSize = const Size(900, 3200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [payslipsViewModelProvider.overrideWith(() => notifier)],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: PayslipsView(organizationId: 'org1', isAdmin: isAdmin),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

/// Telemetry strips paint an infinite blinking LED by design, so
/// `pumpAndSettle` can never converge. Pump a bounded burst of frames.
Future<void> settleBounded(WidgetTester tester) async {
  for (var i = 0; i < 15; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('admin view shows generate controls and the payslip list', (
    tester,
  ) async {
    final fake = _FakePayslipsViewModel();
    await _pump(tester, fake);
    expect(find.text('PAYSLIPS'), findsOneWidget);
    expect(find.text('GENERATE PAYSLIPS'), findsOneWidget);
    expect(find.text('Grace Hopper'), findsOneWidget);
    expect(find.textContaining('Gross \$1,300.00'), findsOneWidget);
  });

  testWidgets(
    'employee view hides generation controls and titles My Payslips',
    (tester) async {
      final fake = _FakePayslipsViewModel();
      await _pump(tester, fake, isAdmin: false);
      expect(find.text('MY PAYSLIPS'), findsOneWidget);
      expect(find.text('GENERATE PAYSLIPS'), findsNothing);
      expect(find.text('Grace Hopper'), findsOneWidget);
    },
  );

  testWidgets('tapping a payslip opens the detail sheet and downloads a PDF', (
    tester,
  ) async {
    final fake = _FakePayslipsViewModel();
    await _pump(tester, fake);
    await tester.tap(find.text('Grace Hopper'));
    await settleBounded(tester);
    expect(find.text('EARNINGS'), findsOneWidget);
    expect(find.text('Ordinary'), findsOneWidget);
    await tester.tap(find.text('DOWNLOAD PDF'));
    await settleBounded(tester);
    expect(fake.downloadCalls, 1);
    expect(find.text('Payslip PDF saved'), findsOneWidget);
  });

  testWidgets('cancelling the save picker shows a neutral message', (
    tester,
  ) async {
    final fake = _FakePayslipsViewModel(downloadResult: null);
    await _pump(tester, fake);
    await tester.tap(find.text('Grace Hopper'));
    await settleBounded(tester);
    await tester.tap(find.text('DOWNLOAD PDF'));
    await settleBounded(tester);
    expect(find.text('Download cancelled'), findsOneWidget);
  });

  testWidgets(
    'admin detail sheet offers Send to employee with prefilled email',
    (tester) async {
      final fake = _FakePayslipsViewModel();
      await _pump(tester, fake);
      await tester.tap(find.text('Grace Hopper'));
      await settleBounded(tester);
      expect(find.text('SEND TO EMPLOYEE'), findsOneWidget);
      await tester.tap(find.text('SEND TO EMPLOYEE'));
      await settleBounded(tester);
      expect(find.text('SEND DOCUMENT'), findsOneWidget);
      final field = tester.widget<TextField>(
        find.byKey(const Key('send-document-recipient')),
      );
      expect(field.controller?.text, 'grace@example.com');
    },
  );

  testWidgets('employee detail sheet hides Send to employee', (tester) async {
    final fake = _FakePayslipsViewModel();
    await _pump(tester, fake, isAdmin: false);
    await tester.tap(find.text('Grace Hopper'));
    await settleBounded(tester);
    expect(find.text('SEND TO EMPLOYEE'), findsNothing);
  });
}
