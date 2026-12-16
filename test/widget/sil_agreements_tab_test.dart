import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/client/models/client_model.dart';
import 'package:carenest/app/features/sil/models/sil_models.dart';
import 'package:carenest/app/features/sil/repositories/sil_repository.dart';
import 'package:carenest/app/features/sil/views/sil_agreements_tab.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeApiMethod extends ApiMethod {
  @override
  Future<List<Patient>> fetchClientData() async => [];
}

class _FakeAgreementsRepository extends SILRepository {
  List<SILClauseLibraryItem> clauseLibrary = [
    const SILClauseLibraryItem(
      id: 'clause1',
      key: 'NSW:after_hours',
      title: 'After-hours contact',
      body: 'Call the on-call coordinator on 0400 000 000.',
      state: 'NSW',
    ),
    const SILClauseLibraryItem(
      id: 'clause2',
      key: 'NSW:house_rules',
      title: 'House rules',
      body: 'Residents agree to quiet hours after 10pm.',
    ),
  ];
  int createClauseCalls = 0;
  int updateClauseCalls = 0;
  int deactivateClauseCalls = 0;
  int importStarterCalls = 0;
  Map<String, dynamic>? lastClauseBody;
  String? lastImportState;

  @override
  Future<List<SILClauseLibraryItem>> getAgreementClauseLibrary({
    bool includeInactive = false,
    String? state,
  }) async {
    return clauseLibrary
        .where((c) => includeInactive || c.isActive)
        .where(
          (c) =>
              state == null ||
              state.isEmpty ||
              c.state.isEmpty ||
              c.state == state,
        )
        .toList();
  }

  @override
  Future<SILClauseLibraryItem> createAgreementClause(
    Map<String, dynamic> body,
  ) async {
    createClauseCalls += 1;
    lastClauseBody = body;
    final clause = SILClauseLibraryItem(
      id: 'clause_new',
      title: body['title']?.toString() ?? '',
      body: body['body']?.toString() ?? '',
      state: body['state']?.toString() ?? '',
    );
    clauseLibrary = [...clauseLibrary, clause];
    return clause;
  }

  @override
  Future<SILClauseLibraryItem> updateAgreementClause(
    String id,
    Map<String, dynamic> body,
  ) async {
    updateClauseCalls += 1;
    lastClauseBody = body;
    final current = clauseLibrary.firstWhere((c) => c.id == id);
    final updated = current.copyWith(
      title: body['title']?.toString() ?? current.title,
      body: body['body']?.toString() ?? current.body,
      state: body['state']?.toString() ?? current.state,
      isActive: body['isActive'] as bool? ?? current.isActive,
    );
    clauseLibrary = [for (final c in clauseLibrary) c.id == id ? updated : c];
    return updated;
  }

  @override
  Future<void> deactivateAgreementClause(String id) async {
    deactivateClauseCalls += 1;
    clauseLibrary = [
      for (final c in clauseLibrary)
        c.id == id ? c.copyWith(isActive: false) : c,
    ];
  }

  @override
  Future<({int created, int skipped})> importAgreementClauseStarter({
    String? state,
  }) async {
    importStarterCalls += 1;
    lastImportState = state;
    clauseLibrary = [
      ...clauseLibrary,
      const SILClauseLibraryItem(
        id: 'clause_imported',
        key: 'NSW:parties',
        title: 'Parties',
        body: 'Provider and participant.',
        state: 'NSW',
      ),
    ];
    return (created: 1, skipped: 9);
  }

  _FakeAgreementsRepository({List<SILServiceAgreement>? agreements})
    : agreements = agreements ?? [],
      super(_FakeApiMethod());

  List<SILServiceAgreement> agreements;
  Map<String, dynamic>? lastCreateBody;
  Map<String, dynamic>? lastExternalSignBody;
  String? lastClauseState;
  String? lastClauseNominee;
  Map<String, dynamic>? lastPreviewBody;
  int createCalls = 0;
  int externalSignCalls = 0;

  @override
  Future<List<SILServiceAgreement>> getServiceAgreements({
    String? clientId,
    String? status,
  }) async => agreements;

  @override
  Future<SILServiceAgreement> createServiceAgreement(
    Map<String, dynamic> body,
  ) async {
    createCalls += 1;
    lastCreateBody = body;
    final agreement = SILServiceAgreement(
      id: 'sa_new',
      organizationId: 'org1',
      clientId: 'client1',
      agreementNumber: 'SA-NEW-1',
      effectiveFrom: '2026-01-05',
      customSource: body['source']?.toString() ?? 'built',
    );
    agreements = [agreement];
    return agreement;
  }

  @override
  Future<SILClauseStarter> getAgreementClauseStarter({
    String? state,
    String? clientId,
    String? nomineeName,
    String? effectiveFrom,
    String? effectiveTo,
    String? paymentFrequency,
  }) async {
    lastClauseState = state;
    lastClauseNominee = nomineeName;
    return SILClauseStarter(
      state: 'NSW',
      stateCode: 'NSW',
      stateName: 'New South Wales',
      clauses: const [
        SILAgreementSection(
          key: 'public_holidays',
          title: 'Public holidays',
          body:
              'A service scheduled on a public holiday is not cancelled, removed or replaced.',
        ),
        SILAgreementSection(
          key: 'privacy',
          title: 'Privacy and records',
          body: 'Privacy Act 1988 (Cth).',
        ),
      ],
    );
  }

  @override
  Future<SILAgreementCalculation> previewAgreementCalculation(
    Map<String, dynamic> body,
  ) async {
    lastPreviewBody = body;
    return SILAgreementCalculation.fromJson(const {
      'state': 'NSW',
      'period': {'from': '2026-01-05', 'to': '2026-01-11'},
      'holidays': ['2026-01-07'],
      'holidaysInPeriod': ['2026-01-07'],
      'lines': [
        {
          'supportNumber': '01_801_0138_1_1',
          'shiftType': 'day',
          'days': ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'],
          'hoursPerWeek': 10,
          'unitPrice': 73.58,
          'phSupportNumber': '01_806_0138_1_1',
          'phUnitPrice': 163.46,
          'baseOccurrences': 4,
          'phOccurrences': 1,
          'periodAmount': 915.56,
          'phRated': true,
        },
      ],
      'phOccurrences': [
        {
          'date': '2026-01-07',
          'supportNumber': '01_801_0138_1_1',
          'phSupportNumber': '01_806_0138_1_1',
          'baseUnitPrice': 73.58,
          'phUnitPrice': 163.46,
          'hours': 2,
        },
      ],
      'totals': {
        'weeklyHours': 10,
        'weeklyAmount': 735.8,
        'periodDays': 7,
        'periodWeeks': 1,
        'periodWeeksExact': 1,
        'years': 0.0192,
        'periodAmount': 915.56,
        'annualisedAmount': 47609.12,
        'baselineAnnualisedAmount': 38261.6,
        'gstAmount': 0,
        'gstFree': true,
        'phOccurrences': 1,
        'boardAndLodgingWeekly': 0,
        'boardAndLodgingPeriod': 0,
        'paymentFrequency': 'fortnightly',
      },
    });
  }

  int sendForSignatureCalls = 0;

  @override
  Future<SILServiceAgreement> sendServiceAgreementForSignature(
    String id,
  ) async {
    sendForSignatureCalls += 1;
    final updated = agreements.first.copyWith(status: 'pending_signature');
    agreements = [updated];
    return updated;
  }

  @override
  Future<SILServiceAgreement> markServiceAgreementExternallySigned(
    String id,
    Map<String, dynamic> body,
  ) async {
    externalSignCalls += 1;
    lastExternalSignBody = body;
    final updated = agreements.first.copyWith(
      status: 'signed',
      externalSignedPdfUrl: body['externalSignedPdfUrl']?.toString() ?? '',
      signedByName: body['signedBy']?.toString() ?? '',
    );
    agreements = [updated];
    return updated;
  }
}

SILServiceAgreement signedCalculationAgreement() {
  return SILServiceAgreement.fromJson({
    '_id': 'sa_1',
    'organizationId': 'org1',
    'clientId': 'client1',
    'agreementNumber': 'SA-2026-001',
    'status': 'draft',
    'effectiveFrom': '2026-01-05T00:00:00.000Z',
    'custom': {
      'source': 'built',
      'sections': [
        {
          'key': 'public_holidays',
          'title': 'Public holidays',
          'body':
              'A service scheduled on a public holiday is not cancelled, removed or replaced.',
        },
      ],
      'history': [
        {
          'at': '2026-01-01T00:00:00.000Z',
          'by': 'admin@org.com',
          'action': 'created',
          'note': 'Created custom agreement.',
        },
      ],
      'calculation': {
        'state': 'NSW',
        'totals': {
          'weeklyAmount': 735.8,
          'periodAmount': 915.56,
          'annualisedAmount': 47609.12,
          'periodWeeks': 1,
          'years': 0.0192,
        },
        'lines': [
          {
            'supportNumber': '01_801_0138_1_1',
            'hoursPerWeek': 10,
            'periodAmount': 915.56,
            'phOccurrences': 1,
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
      },
    },
  });
}

Patient client() => Patient(
  id: 'client1',
  clientFirstName: 'Nadia',
  clientLastName: 'Nguyen',
  clientEmail: 'nadia@example.com',
  clientPhone: '0400000000',
  clientAddress: '1 Test St',
  clientCity: 'Sydney',
  clientState: 'NSW',
  clientZip: '2000',
  organizationId: 'org1',
);

Widget pumpAgreements(
  _FakeAgreementsRepository repo, {
  List<Patient>? clients,
}) {
  return ProviderScope(
    overrides: [
      app_providers.apiMethodProvider.overrideWithValue(_FakeApiMethod()),
      silRepositoryProvider.overrideWithValue(repo),
    ],
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: SilAgreementsTab(clients: clients ?? [client()])),
    ),
  );
}

void main() {
  testWidgets('lists agreements with holiday-rated totals', (tester) async {
    final repo = _FakeAgreementsRepository(
      agreements: [signedCalculationAgreement()],
    );
    await tester.pumpWidget(pumpAgreements(repo));
    await tester.pumpAndSettle();

    expect(find.textContaining('Nadia Nguyen'), findsOneWidget);
    expect(find.textContaining('SA-2026-001'), findsOneWidget);
    expect(find.textContaining('Period total'), findsOneWidget);
    expect(find.textContaining('\$915.56'), findsOneWidget);
    expect(find.textContaining('1.0 weeks'), findsOneWidget);

    // Detail dialog shows the holiday-rated occurrence and sections.
    await tester.tap(find.textContaining('Nadia Nguyen'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Holiday-rated dates'), findsOneWidget);
    expect(find.textContaining('2026-01-07'), findsOneWidget);
    expect(find.textContaining('01_806_0138_1_1'), findsOneWidget);
    expect(find.text('Public holidays'), findsOneWidget);
    expect(find.textContaining('Mark externally signed'), findsOneWidget);

    // Send for signature transitions the draft to pending_signature.
    await tester.tap(find.text('Send for signature'));
    await tester.pumpAndSettle();
    expect(repo.sendForSignatureCalls, 1);
    expect(find.textContaining('Agreement sent for signature'), findsOneWidget);
    expect(find.textContaining('pending_signature'), findsWidgets);
  });

  testWidgets('wizard walks five steps, loads clauses, previews, and saves', (
    tester,
  ) async {
    final repo = _FakeAgreementsRepository();
    await tester.pumpWidget(pumpAgreements(repo));
    await tester.pumpAndSettle();

    expect(find.textContaining('No service agreements yet'), findsOneWidget);

    await tester.tap(find.text('New agreement').first);
    await tester.pumpAndSettle();
    expect(find.text('New service agreement'), findsOneWidget);
    expect(find.textContaining('1/5'), findsOneWidget);

    // Step 1: Parties → Next. Enter an optional nominee; it is forwarded to
    // the starter-clause endpoint so the Parties clause renders the name.
    await tester.enterText(find.byType(TextFormField).first, 'Nora Lovelace');
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.textContaining('2/5'), findsOneWidget);
    expect(find.text('Support item number'), findsOneWidget);

    // Enter a support line: support item, hours/week, unit price.
    final lineFields = find.byType(TextFormField);
    expect(lineFields, findsNWidgets(3));
    await tester.enterText(lineFields.at(0), '01_801_0138_1_1');
    await tester.enterText(lineFields.at(1), '10');
    await tester.enterText(lineFields.at(2), '73.58');
    for (final day in const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri']) {
      final chip = find.widgetWithText(BauhausChip, day);
      await tester.ensureVisible(chip);
      await tester.tap(chip, warnIfMissed: false);
      await tester.pump();
    }

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.textContaining('3/5'), findsOneWidget);
    expect(find.textContaining('NEVER removed or replaced'), findsNothing);
    expect(find.textContaining('never removed or replaced'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.textContaining('4/5'), findsOneWidget);
    expect(repo.lastClauseState, 'NSW');
    expect(repo.lastClauseNominee, 'Nora Lovelace');
    // Insert a reusable org clause from the clause library; its text is
    // snapshotted into the agreement and its id recorded as provenance.
    await tester.tap(find.text('Insert from library'));
    await tester.pumpAndSettle();
    expect(find.text('Insert a clause'), findsOneWidget);
    expect(find.text('After-hours contact'), findsOneWidget);
    await tester.tap(find.text('After-hours contact'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Clause inserted'), findsOneWidget);

    // Two starter sections + the inserted clause = 3 × (title, body) fields.
    final clauseFields = find.byType(TextFormField);
    expect(clauseFields, findsNWidgets(6));
    expect(
      tester.widget<TextFormField>(clauseFields.at(0)).controller?.text,
      'Public holidays',
    );
    expect(
      tester.widget<TextFormField>(clauseFields.at(2)).controller?.text,
      'Privacy and records',
    );
    expect(
      tester.widget<TextFormField>(clauseFields.at(1)).controller?.text,
      contains('not cancelled, removed or replaced'),
    );
    expect(
      tester.widget<TextFormField>(clauseFields.at(4)).controller?.text,
      'After-hours contact',
    );
    expect(
      tester.widget<TextFormField>(clauseFields.at(5)).controller?.text,
      contains('0400 000 000'),
    );

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.textContaining('5/5'), findsOneWidget);
    expect(repo.lastPreviewBody, isNotNull);
    expect(repo.lastPreviewBody!['state'], 'NSW');
    expect((repo.lastPreviewBody!['lines'] as List).length, 1);
    expect(find.textContaining('Period total'), findsOneWidget);
    expect(find.textContaining('\$915.56'), findsNWidgets(2));
    expect(find.textContaining('Holiday-rated dates'), findsNWidgets(2));
    expect(find.textContaining('2026-01-07'), findsOneWidget);

    await tester.tap(find.text('Save draft'));
    await tester.pumpAndSettle();
    expect(repo.createCalls, 1);
    expect(repo.lastCreateBody!['clientId'], 'client1');
    expect(repo.lastCreateBody!['source'], 'built');
    expect(repo.lastCreateBody!['state'], 'NSW');
    expect((repo.lastCreateBody!['lines'] as List).length, 1);
    final savedLine = Map<String, dynamic>.from(
      (repo.lastCreateBody!['lines'] as List).first as Map,
    );
    expect(savedLine['supportNumber'], '01_801_0138_1_1');
    expect(savedLine['hoursPerWeek'], 10.0);
    expect(savedLine['unitPrice'], 73.58);
    expect(savedLine['days'], ['Mon', 'Tue', 'Wed', 'Thu', 'Fri']);
    expect((repo.lastCreateBody!['sections'] as List).length, 3);
    expect(repo.lastCreateBody!['clauseLibraryIds'], ['clause1']);
    // An earlier "Clause inserted." snackbar may still be queued, so the
    // saved message is not asserted here; the repository assertions above
    // prove the save payload.
  });
}
