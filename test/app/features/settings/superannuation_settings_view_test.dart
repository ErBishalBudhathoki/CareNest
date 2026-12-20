import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/settings/views/superannuation_settings_view.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';

class _FakeApiMethod extends Mock implements ApiMethod {
  Map<String, dynamic>? lastUpdate;
  Map<String, dynamic> superStep = {
    'status': 'completed',
    'fundType': 'apra',
    'fundName': 'Example Super Fund',
    'fundAbn': '51824753556',
    'usi': 'STA0100AU',
    'memberNumber': 'PERM9988',
    'employeeName': 'Pat Perm',
  };

  @override
  Future<Map<String, dynamic>> getSuperannuationDetails() async {
    return {
      'success': true,
      'data': {
        'steps': {'superannuation': superStep},
      },
    };
  }

  @override
  Future<Map<String, dynamic>> updateSuperannuationDetails(
    Map<String, dynamic> data,
  ) async {
    lastUpdate = data;
    return {'success': true, 'code': 'STEP_UPDATED'};
  }
}

Future<void> _pump(WidgetTester tester, _FakeApiMethod api) async {
  tester.view.physicalSize = const Size(900, 2600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [app_providers.apiMethodProvider.overrideWithValue(api)],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: const SuperannuationSettingsView(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('loads saved super details and saves updated APRA values', (
    tester,
  ) async {
    final api = _FakeApiMethod();
    await _pump(tester, api);

    expect(find.text('Example Super Fund'), findsOneWidget);
    expect(find.text('PERM9988'), findsOneWidget);
    expect(find.text('Fund Name *'), findsOneWidget);
    expect(find.text('Fund ABN *'), findsOneWidget);
    expect(find.text('USI *'), findsOneWidget);
    expect(find.text('Member / Account Number *'), findsOneWidget);
    expect(find.text('Full Name (as on fund record) *'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('super-member-number')),
      'NEWMEM123',
    );
    await tester.pump();
    await tester.tap(find.text('SAVE SUPERANNUATION DETAILS'));
    await tester.pumpAndSettle();

    expect(api.lastUpdate, isNotNull);
    expect(api.lastUpdate!['fundType'], 'apra');
    expect(api.lastUpdate!['fundName'], 'Example Super Fund');
    expect(api.lastUpdate!['fundAbn'], '51824753556');
    expect(api.lastUpdate!['usi'], 'STA0100AU');
    expect(api.lastUpdate!['memberNumber'], 'NEWMEM123');
    expect(api.lastUpdate!['employeeName'], 'Pat Perm');
    expect(api.lastUpdate!['skipped'], false);
    expect(api.lastUpdate!.containsKey('currentStep'), isFalse);
    expect(find.text('Superannuation details updated'), findsOneWidget);
  });

  testWidgets('switches to SMSF fields and blocks invalid input', (
    tester,
  ) async {
    final api = _FakeApiMethod();
    await _pump(tester, api);

    await tester.tap(find.text('SMSF'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('super-smsf-esa')), findsOneWidget);
    expect(find.text('SMSF Name *'), findsOneWidget);
    expect(find.text('SMSF ABN *'), findsOneWidget);
    expect(find.text('ESA (Electronic Service Address) *'), findsOneWidget);
    expect(find.text('BSB *'), findsOneWidget);
    expect(find.text('Account Number *'), findsOneWidget);

    // SMSF-specific fields are empty -> validation blocks the save.
    await tester.tap(find.text('SAVE SUPERANNUATION DETAILS'));
    await tester.pumpAndSettle();
    expect(api.lastUpdate, isNull);
    expect(find.text('Required'), findsWidgets);

    await tester.enterText(
      find.byKey(const Key('super-smsf-esa')),
      'myfund.esa',
    );
    await tester.enterText(find.byKey(const Key('super-smsf-bsb')), '062000');
    await tester.enterText(
      find.byKey(const Key('super-smsf-account')),
      '12345678',
    );
    await tester.pump();
    await tester.tap(find.text('SAVE SUPERANNUATION DETAILS'));
    await tester.pumpAndSettle();

    expect(api.lastUpdate!['fundType'], 'smsf');
    expect(api.lastUpdate!['smsfEsa'], 'myfund.esa');
    expect(api.lastUpdate!['smsfBsb'], '062000');
    expect(api.lastUpdate!['smsfAccountNumber'], '12345678');
    expect(api.lastUpdate!.containsKey('memberNumber'), isFalse);
  });
}
