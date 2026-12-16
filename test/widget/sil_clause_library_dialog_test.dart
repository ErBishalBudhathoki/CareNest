import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/sil/models/sil_models.dart';
import 'package:carenest/app/features/sil/repositories/sil_repository.dart';
import 'package:carenest/app/features/sil/views/sil_clause_library_dialog.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeApiMethod extends ApiMethod {}

class _FakeClauseRepository extends SILRepository {
  _FakeClauseRepository() : super(_FakeApiMethod());

  List<SILClauseLibraryItem> clauses = [
    const SILClauseLibraryItem(
      id: 'c1',
      title: 'After-hours contact',
      body: 'Call the on-call coordinator.',
      state: 'NSW',
    ),
    const SILClauseLibraryItem(
      id: 'c2',
      title: 'House rules',
      body: 'Quiet hours after 10pm.',
    ),
  ];
  int importCalls = 0;
  int createCalls = 0;
  int deactivateCalls = 0;
  String? lastImportState;

  @override
  Future<List<SILClauseLibraryItem>> getAgreementClauseLibrary({
    bool includeInactive = false,
    String? state,
  }) async {
    return clauses.where((c) => includeInactive || c.isActive).toList();
  }

  @override
  Future<({int created, int skipped})> importAgreementClauseStarter({
    String? state,
  }) async {
    importCalls += 1;
    lastImportState = state;
    clauses = [
      ...clauses,
      SILClauseLibraryItem(
        id: 'c_imported',
        title: 'Parties',
        body: 'Provider: {{providerName}}.',
        state: state ?? '',
      ),
    ];
    return (created: 1, skipped: 9);
  }

  @override
  Future<SILClauseLibraryItem> createAgreementClause(
    Map<String, dynamic> body,
  ) async {
    createCalls += 1;
    final clause = SILClauseLibraryItem(
      id: 'c_new',
      title: body['title'].toString(),
      body: body['body'].toString(),
      state: body['state']?.toString() ?? '',
    );
    clauses = [...clauses, clause];
    return clause;
  }

  @override
  Future<void> deactivateAgreementClause(String id) async {
    deactivateCalls += 1;
    clauses = [
      for (final c in clauses) c.id == id ? c.copyWith(isActive: false) : c,
    ];
  }
}

Widget pumpDialog(_FakeClauseRepository repo) {
  return ProviderScope(
    overrides: [
      app_providers.apiMethodProvider.overrideWithValue(_FakeApiMethod()),
      silRepositoryProvider.overrideWithValue(repo),
    ],
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: BauhausActionButton(
              text: 'Open library',
              onPressed: () => showSilClauseLibraryDialog(context),
            ),
          ),
        ),
      ),
    ),
  );
}

Future<void> openLibrary(WidgetTester tester) async {
  await tester.tap(find.text('Open library'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('lists clauses and imports the state starter set', (
    tester,
  ) async {
    final repo = _FakeClauseRepository();
    await tester.pumpWidget(pumpDialog(repo));
    await openLibrary(tester);

    expect(find.text('Clause library'), findsOneWidget);
    expect(find.text('After-hours contact'), findsOneWidget);
    expect(find.text('House rules'), findsOneWidget);
    expect(find.text('NSW'), findsOneWidget);

    // Import starter set for NSW: open the picker, choose the state in its
    // dropdown, then confirm in the inner dialog.
    await tester.tap(find.text('Import starter set').first);
    await tester.pumpAndSettle();
    final importDialog = find.byType(BauhausDialog).last;
    await tester.tap(
      find.descendant(
        of: importDialog,
        matching: find.byType(DropdownButtonFormField<String>),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('NSW').last);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: importDialog,
        matching: find.widgetWithText(
          BauhausActionButton,
          'Import starter set',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(repo.importCalls, 1);
    expect(repo.lastImportState, 'NSW');
    expect(find.textContaining('Imported 1 clauses'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Parties'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Parties'), findsOneWidget);
  });

  testWidgets('creates a clause and deactivates another', (tester) async {
    final repo = _FakeClauseRepository();
    await tester.pumpWidget(pumpDialog(repo));
    await openLibrary(tester);

    // New clause.
    await tester.tap(find.text('New clause'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(2));
    await tester.enterText(fields.at(0), 'Transport rules');
    await tester.enterText(fields.at(1), 'Vehicles are logged in and out.');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(repo.createCalls, 1);
    expect(repo.clauses.map((c) => c.title), contains('Transport rules'));
    await tester.scrollUntilVisible(
      find.text('Transport rules'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Transport rules'), findsOneWidget);

    // Scroll back up and deactivate the first clause. Let the saved snackbar
    // clear first.
    await tester.scrollUntilVisible(
      find.text('After-hours contact'),
      -200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pump(const Duration(seconds: 5));
    await tester.tap(find.byIcon(Icons.block_outlined).first);
    await tester.pumpAndSettle();

    expect(repo.deactivateCalls, 1);
    expect(find.text('After-hours contact'), findsNothing);
    expect(find.textContaining('Clause deactivated'), findsOneWidget);
  });

  testWidgets('insert picker marks clauses already present as inserted', (
    tester,
  ) async {
    final repo = _FakeClauseRepository();
    SILClauseLibraryItem? picked;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          app_providers.apiMethodProvider.overrideWithValue(_FakeApiMethod()),
          silRepositoryProvider.overrideWithValue(repo),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: BauhausActionButton(
                  text: 'Open insert',
                  onPressed: () async {
                    picked = await showSilClauseInsertDialog(
                      context,
                      alreadyInsertedTitles: const {'After-hours contact'},
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open insert'));
    await tester.pumpAndSettle();
    expect(find.text('Insert a clause'), findsOneWidget);
    expect(find.text('Clause inserted.'), findsOneWidget);

    await tester.tap(find.text('After-hours contact'));
    await tester.pumpAndSettle();
    expect(picked, isNull);
    expect(find.text('Insert a clause'), findsOneWidget);

    await tester.tap(find.text('House rules'));
    await tester.pumpAndSettle();
    expect(picked?.id, 'c2');
  });
}
