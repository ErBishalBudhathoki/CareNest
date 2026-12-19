import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/invoice/views/invoice_email_view.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';

class _FakeApiMethod extends Mock implements ApiMethod {
  String mailbox = 'old.mailbox@gmail.com';
  String businessName = 'Care Co';
  int detailFetches = 0;

  @override
  Future<Map<String, dynamic>> getInvoicingEmailDetails(
    String email,
    String genKey,
  ) async {
    detailFetches++;
    return {
      'success': true,
      'message': 'Invoicing email details found',
      'data': {
        'userEmail': email,
        'invoicingBusinessName': businessName,
        'email': mailbox,
        'encryptedPassword': 'v2:xxx',
      },
    };
  }

  @override
  Future<Map<String, dynamic>> addUpdateInvoicingEmailDetail(
    String userEmail,
    String invoicingBusinessName,
    String invoicingEmail,
    String invoicingEmailAppPassword,
  ) async {
    mailbox = invoicingEmail.trim();
    return {
      'success': true,
      'message': 'Invoicing email details updated successfully',
    };
  }

  @override
  Future<Map<String, dynamic>> checkInvoicingEmailKey(String email) async {
    return {
      'success': true,
      'message': 'Invoicing email key found',
      'hasKey': true,
    };
  }
}

void main() {
  testWidgets('returning from the update form refreshes the displayed mailbox', (
    tester,
  ) async {
    final fake = _FakeApiMethod();
    tester.view.physicalSize = const Size(900, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [app_providers.apiMethodProvider.overrideWithValue(fake)],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: const InvoicingEmailView(
            'admin@example.com',
            'found',
            'Care Co',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('old.mailbox@gmail.com'), findsOneWidget);
    expect(find.text('UPDATE EMAIL DETAILS'), findsOneWidget);
    final fetchesBefore = fake.detailFetches;

    await tester.tap(find.text('UPDATE EMAIL DETAILS'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'new.mailbox@gmail.com');
    await tester.enterText(fields.at(1), 'abcd efgh ijkl mnop');
    await tester.pump();

    await tester.tap(find.text('Update Email Details'));
    await tester.pumpAndSettle();

    // Dismiss the success popup if present.
    final ok = find.text('OK');
    if (ok.evaluate().isNotEmpty) {
      await tester.tap(ok.first);
      await tester.pumpAndSettle();
    }

    // Back on the same screen, the updated mailbox is shown without needing to
    // leave and reopen the page.
    expect(fake.detailFetches, greaterThan(fetchesBefore));
    expect(find.text('new.mailbox@gmail.com'), findsOneWidget);
    expect(find.text('old.mailbox@gmail.com'), findsNothing);
  });
}
