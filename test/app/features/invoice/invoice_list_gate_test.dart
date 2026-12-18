import 'package:carenest/app/core/providers/connectivity_providers.dart';
import 'package:carenest/app/features/admin/models/invoicing_email_setup_state.dart';
import 'package:carenest/app/features/admin/providers/invoicing_email_setup_provider.dart';
import 'package:carenest/app/features/invoice/viewmodels/invoice_list_viewmodel.dart';
import 'package:carenest/app/features/invoice/views/invoice_list_view.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _UnconfiguredEmailStub extends InvoicingEmailSetupNotifier {
  @override
  InvoicingEmailSetupState build() => InvoicingEmailSetupState.unknown;

  @override
  Future<void> check(String email) async {
    state = InvoicingEmailSetupState.unconfigured;
  }
}

class _StubInvoiceListViewModel extends InvoiceListViewModel {
  @override
  InvoiceListState build() => InvoiceListState();

  @override
  Future<void> loadInvoices(
    String organizationId, {
    int page = 1,
    int limit = 20,
    String? status,
    String? invoiceType,
    String? search,
  }) async {}
}

Future<void> _pumpInvoiceList(WidgetTester tester) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        invoicingEmailSetupProvider.overrideWith(_UnconfiguredEmailStub.new),
        invoiceListViewModelProvider.overrideWith(
          _StubInvoiceListViewModel.new,
        ),
        isOnlineProvider.overrideWith((ref) => Stream.value(true)),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routes: {
          '/employeeSelection': (_) =>
              const Scaffold(body: Text('employee selection probe')),
        },
        home: const InvoiceListView(
          organizationId: 'org-1',
          userEmail: 'admin@example.com',
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('invoice-creation FAB is gated on invoicing email setup', (
    tester,
  ) async {
    await _pumpInvoiceList(tester);

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    expect(find.text('Complete email setup first'), findsOneWidget);
    expect(find.text('employee selection probe'), findsNothing);

    await tester.tap(find.text('LATER'));
    await tester.pumpAndSettle();
    expect(find.text('Complete email setup first'), findsNothing);
    expect(find.text('employee selection probe'), findsNothing);
  });
}
