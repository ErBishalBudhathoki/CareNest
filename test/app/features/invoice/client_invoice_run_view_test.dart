import 'package:carenest/app/features/invoice/models/client_invoice_run_models.dart';
import 'package:carenest/app/features/invoice/viewmodels/client_invoice_run_viewmodel.dart';
import 'package:carenest/app/features/invoice/views/client_invoice_run_view.dart';
import 'package:carenest/app/shared/widgets/bauhaus_switch.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

ClientInvoiceRunResult _previewResult() => ClientInvoiceRunResult.fromJson({
  'success': true,
  'preview': true,
  'period': {'from': '2026-12-14', 'to': '2026-12-20'},
  'registration': {'status': 'unregistered', 'isRegistered': false},
  'summary': {
    'clientsConsidered': 1,
    'clientsWithInvoices': 1,
    'invoicesGenerated': 0,
    'invoicesExisting': 0,
    'invoicesFailed': 0,
    'invoicesPreview': 1,
    'silInvoices': 0,
    'lineItems': 1,
    'subtotal': 360,
    'totalAmount': 360,
    'warnings': 1,
  },
  'invoices': [
    {
      'kind': 'ndis',
      'status': 'preview',
      'clientId': 'c1',
      'clientEmail': 'ada@example.com',
      'clientName': 'Ada Nguyen',
      'subtotal': 360,
      'totalAmount': 360,
      'lineItems': [
        {
          'supportItemNumber': '04_013_0107_1_1',
          'supportItemName': 'Saturday support',
          'quantity': 3,
          'unitPrice': 120,
          'totalPrice': 360,
          'pricingMetadata': {'timeBand': 'Saturday'},
        },
      ],
    },
  ],
  'warnings': [
    {
      'code': 'price_capped',
      'message': 'Price clamped to the NDIS cap',
      'clientEmail': 'ada@example.com',
    },
  ],
});

class _FakeRunViewModel extends ClientInvoiceRunViewModel {
  final List<Map<String, dynamic>> calls = [];

  @override
  Future<ClientInvoiceRunState> build() async => const ClientInvoiceRunState();

  @override
  Future<bool> run({
    required String organizationId,
    required DateTime from,
    required DateTime to,
    required bool persist,
    bool allowBlockedItems = false,
    String? overrideReason,
  }) async {
    calls.add({
      'organizationId': organizationId,
      'persist': persist,
      'allowBlockedItems': allowBlockedItems,
      'overrideReason': overrideReason,
    });
    state = AsyncValue.data(
      ClientInvoiceRunState(result: _previewResult(), isLoading: false),
    );
    return true;
  }
}

Future<void> _pump(WidgetTester tester, _FakeRunViewModel notifier) async {
  tester.view.physicalSize = const Size(900, 4200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        clientInvoiceRunViewModelProvider.overrideWith(() => notifier),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: const ClientInvoiceRunView(organizationId: 'org1'),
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
  testWidgets('preview renders summary, invoice lines and warnings', (
    tester,
  ) async {
    final fake = _FakeRunViewModel();
    await _pump(tester, fake);

    await tester.tap(find.text('PREVIEW'));
    await settleBounded(tester);

    expect(fake.calls, hasLength(1));
    expect(fake.calls.first['persist'], false);
    // Redesigned layout: telemetry strip, billable client rows, warnings.
    expect(find.text('BATCH TELEMETRY SUMMARY'), findsOneWidget);
    expect(find.text('ADA NGUYEN'), findsOneWidget);
    expect(find.textContaining('ada@example.com'), findsWidgets);
    expect(find.text('PRICE_CAPPED'), findsOneWidget);
    expect(find.text('UNREGISTERED'), findsOneWidget);
  });

  testWidgets('generate uses persist=true and passes the override reason', (
    tester,
  ) async {
    final fake = _FakeRunViewModel();
    await _pump(tester, fake);

    await tester.tap(find.byType(BauhausSwitch));
    await settleBounded(tester);
    await tester.enterText(
      find.byType(TextField),
      'Approved by director for legacy supports',
    );
    await tester.pump();
    await tester.tap(find.text('GENERATE INVOICES'));
    await settleBounded(tester);

    expect(fake.calls, hasLength(1));
    expect(fake.calls.first['persist'], true);
    expect(fake.calls.first['allowBlockedItems'], true);
    expect(
      fake.calls.first['overrideReason'],
      'Approved by director for legacy supports',
    );
  });

  testWidgets(
    'override with a short reason is blocked before calling the API',
    (tester) async {
      final fake = _FakeRunViewModel();
      await _pump(tester, fake);

      await tester.tap(find.byType(BauhausSwitch));
      await settleBounded(tester);
      await tester.enterText(find.byType(TextField), 'short');
      await tester.pump();
      await tester.tap(find.text('GENERATE INVOICES'));
      await settleBounded(tester);

      expect(fake.calls, isEmpty);
      expect(
        find.text('Enter an override reason of at least 10 characters'),
        findsOneWidget,
      );
    },
  );
}
