import 'dart:async';

import 'package:carenest/app/features/timesheet/viewmodels/payroll_export_viewmodel.dart';
import 'package:carenest/app/features/timesheet/views/admin_payroll_export_view.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

PayrollExportRecord _record() => const PayrollExportRecord(
  id: 'rec-1',
  filename: 'payroll_export_2026-12-01_2026-12-31_monthly_quickbooks.csv',
  format: 'quickbooks',
  periodStart: '2026-12-01',
  periodEnd: '2026-12-31',
  payFrequency: 'monthly',
  payDate: '2026-12-31',
  summary: PayrollExportSummary(
    employees: 3,
    totalHours: 121.5,
    totalGrossPay: 5747,
    totalTax: 434,
    totalSuper: 633,
    totalNetPay: 5313,
    totalAllowances: 0,
    anomalies: 2,
    periodStart: '2026-12-01',
    periodEnd: '2026-12-31',
    payDate: '2026-12-31',
    payFrequency: 'monthly',
    format: 'quickbooks',
  ),
);

/// Fake notifier whose download/share/delete outcomes are scripted per test.
class _FakePayrollExportViewModel extends PayrollExportViewModel {
  _FakePayrollExportViewModel(this.onDownload);

  final Future<String?> Function(PayrollExportRecord) onDownload;
  int downloadCalls = 0;

  @override
  Future<PayrollExportsState> build() async =>
      PayrollExportsState(exports: [_record()]);

  @override
  Future<String?> downloadExport(PayrollExportRecord record) {
    downloadCalls++;
    return onDownload(record);
  }
}

Future<void> _pump(
  WidgetTester tester,
  _FakePayrollExportViewModel notifier,
) async {
  tester.view.physicalSize = const Size(800, 2600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        payrollExportViewModelProvider.overrideWith(() => notifier),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: const AdminPayrollExportView(organizationId: 'org-1'),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  testWidgets('backing out of the save picker shows a neutral cancel message', (
    tester,
  ) async {
    final notifier = _FakePayrollExportViewModel((_) async => null);
    await _pump(tester, notifier);

    await tester.ensureVisible(find.text('DOWNLOAD'));
    await tester.tap(find.text('DOWNLOAD'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Download cancelled'), findsOneWidget);
    expect(find.textContaining('Download failed'), findsNothing);
    expect(notifier.downloadCalls, 1);
  });

  testWidgets('a cancelled platform exception is treated as a cancel', (
    tester,
  ) async {
    final notifier = _FakePayrollExportViewModel(
      (_) async => throw PlatformException(code: 'cancel', message: 'cancelled'),
    );
    await _pump(tester, notifier);

    await tester.ensureVisible(find.text('DOWNLOAD'));
    await tester.tap(find.text('DOWNLOAD'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Download cancelled'), findsOneWidget);
    expect(find.textContaining('Download failed'), findsNothing);
  });

  testWidgets('a real failure still shows the error message', (tester) async {
    final notifier = _FakePayrollExportViewModel(
      (_) async => throw PlatformException(code: 'error', message: 'disk full'),
    );
    await _pump(tester, notifier);

    await tester.ensureVisible(find.text('DOWNLOAD'));
    await tester.tap(find.text('DOWNLOAD'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.textContaining('Download failed'), findsOneWidget);
    expect(find.text('Download cancelled'), findsNothing);
  });

  testWidgets('saving shows the saved message', (tester) async {
    final notifier = _FakePayrollExportViewModel(
      (_) async => '/storage/emulated/0/Download/file.csv',
    );
    await _pump(tester, notifier);

    await tester.ensureVisible(find.text('DOWNLOAD'));
    await tester.tap(find.text('DOWNLOAD'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(
      find.text('Saved payroll_export_2026-12-01_2026-12-31_monthly_quickbooks.csv'),
      findsOneWidget,
    );
  });

  testWidgets('rapid double-tap only opens the picker once', (tester) async {
    final completer = Completer<String?>();
    final notifier = _FakePayrollExportViewModel((_) => completer.future);
    await _pump(tester, notifier);

    await tester.ensureVisible(find.text('DOWNLOAD'));
    await tester.tap(find.text('DOWNLOAD'));
    await tester.pump();
    // Button is disabled while the picker is open: second tap is ignored.
    await tester.tap(find.text('DOWNLOAD'), warnIfMissed: false);
    await tester.pump();
    expect(notifier.downloadCalls, 1);

    completer.complete(null);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Download cancelled'), findsOneWidget);
  });
}
