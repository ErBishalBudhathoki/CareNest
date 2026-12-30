import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/client_portal/repositories/client_portal_repository.dart';
import 'package:carenest/app/features/client_portal/views/client_portal_dashboard.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeApiMethod extends ApiMethod {}

final _captureRefProvider = Provider<ApiMethod>((ref) => _FakeApiMethod());

class _FakePortalRepository extends ClientPortalRepository {
  _FakePortalRepository(super.ref, {required this.agreements});

  List<Map<String, dynamic>> agreements;
  Map<String, dynamic>? lastSignPayload;
  String? lastSignedId;

  @override
  Future<List<Map<String, dynamic>>> getSilAgreements() async => agreements;

  @override
  Future<List<Map<String, dynamic>>> getSilQuotes() async => const [];

  @override
  Future<bool> signSilAgreement(
    String agreementId,
    Map<String, dynamic> payload,
  ) async {
    lastSignedId = agreementId;
    lastSignPayload = payload;
    agreements = [
      for (final a in agreements)
        if (a['id'] == agreementId)
          {...a, 'status': 'signed', 'signedBy': payload['signedBy']}
        else
          a,
    ];
    return true;
  }
}

Map<String, dynamic> pendingAgreement() => {
  'id': 'sa1',
  'agreementNumber': 'SA-2026-001',
  'status': 'pending_signature',
  'effectiveFrom': '2026-01-05T00:00:00.000Z',
  'effectiveTo': null,
  'source': 'built',
  'sections': [
    {'key': 'parties', 'title': 'Parties', 'body': 'Provider and participant'},
    {'key': 'public_holidays', 'title': 'Public holidays', 'body': 'PH terms'},
  ],
  'calculation': {
    'state': 'NSW',
    'period': {'from': '2026-01-05', 'to': '2026-01-11'},
    'lines': [
      {
        'supportNumber': '01_801_0138_1_1',
        'hoursPerWeek': 10,
        'periodAmount': 915.56,
      },
    ],
    'phOccurrences': [
      {
        'date': '2026-01-07',
        'supportNumber': '01_801_0138_1_1',
        'phSupportNumber': '01_806_0138_1_1',
        'phUnitPrice': 163.46,
      },
    ],
    'totals': {
      'weeklyAmount': 735.8,
      'periodAmount': 915.56,
      'periodWeeks': 1,
      'years': 0.0192,
    },
  },
};

Widget pumpPortal(_FakePortalRepository repo) {
  return ProviderScope(
    overrides: [
      app_providers.apiMethodProvider.overrideWithValue(_FakeApiMethod()),
      clientPortalRepositoryProvider.overrideWith((ref) => repo),
    ],
    child: const MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: ClientPortalDashboardBody(
          showHeroHeader: false,
          useSafeArea: false,
        ),
      ),
    ),
  );
}

/// The dashboard strip paints an infinite blinking LED by design, so
/// `pumpAndSettle` can never converge. Pump a bounded burst of frames that
/// covers every transition animation used in this test.
Future<void> settleBounded(WidgetTester tester) async {
  for (var i = 0; i < 40; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets(
    'client sees sent agreement with totals, expands lines + PH dates, and signs it',
    (tester) async {
      Ref? capturedRef;
      final container = ProviderContainer(
        overrides: [
          app_providers.apiMethodProvider.overrideWithValue(_FakeApiMethod()),
          _captureRefProvider.overrideWith((ref) {
            capturedRef = ref;
            return _FakeApiMethod();
          }),
        ],
      );
      addTearDown(container.dispose);
      container.read(_captureRefProvider);
      final repo = _FakePortalRepository(
        capturedRef!,
        agreements: [pendingAgreement()],
      );
      await tester.pumpWidget(pumpPortal(repo));
      await settleBounded(tester);

      expect(find.text('Your service agreements'), findsOneWidget);
      expect(find.textContaining('SA-2026-001'), findsOneWidget);
      expect(find.textContaining('\$735.80'), findsOneWidget);
      expect(find.textContaining('\$915.56'), findsOneWidget);
      expect(find.textContaining('GST-free (P2)'), findsOneWidget);
      expect(find.text('Public holidays'), findsOneWidget);
      // Clause text is readable in the portal (expandable), not just titles.
      await tester.ensureVisible(find.text('Public holidays'));
      await settleBounded(tester);
      await tester.tap(find.text('Public holidays'));
      await settleBounded(tester);
      expect(find.text('PH terms'), findsOneWidget);

      // Expand the calculation details: lines + holiday-rated dates.
      await tester.ensureVisible(find.text('View agreement'));
      await settleBounded(tester);
      await tester.tap(find.text('View agreement'));
      await settleBounded(tester);
      expect(find.textContaining('01_801_0138_1_1'), findsWidgets);
      expect(find.textContaining('Holiday-rated dates (1)'), findsOneWidget);
      expect(find.textContaining('2026-01-07'), findsOneWidget);
      expect(find.textContaining('01_806_0138_1_1'), findsOneWidget);
      expect(find.textContaining('\$163.46'), findsOneWidget);

      // Sign: fill name, consent, submit.
      await tester.ensureVisible(find.text('Sign'));
      await settleBounded(tester);
      await tester.tap(find.text('Sign'));
      await settleBounded(tester);
      expect(find.text('Sign your service agreement'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'Nadia Nguyen');
      await settleBounded(tester);
      await tester.tap(find.byType(Checkbox));
      await settleBounded(tester);
      await tester.tap(find.text('Sign').last);
      await settleBounded(tester);

      expect(repo.lastSignedId, 'sa1');
      expect(repo.lastSignPayload!['signedBy'], 'Nadia Nguyen');
      expect(repo.lastSignPayload!['signatoryRole'], 'participant');
      expect(find.text('Agreement signed. It is now active.'), findsOneWidget);
    },
  );
}
