import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/assignment_list/views/assignment_list_view.dart';
import 'package:carenest/app/features/client/models/client_model.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Minimal ApiMethod stub: the card only touches these two on init.
class _FakeApiMethod extends ApiMethod {
  @override
  Future<List<Patient>> fetchMultiplePatientData(String emails) async => [];

  @override
  Future<Map<String, dynamic>?> checkEmail(String email) async => null;
}

/// Pins the SIL badge rule on assignment cards: rendered only when the
/// assignment carries a silContext (the field the backend list endpoint now
/// projects), never for general assignments.
void main() {
  Widget wrap(Widget child) => ProviderScope(
    overrides: [
      app_providers.apiMethodProvider.overrideWithValue(_FakeApiMethod()),
    ],
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: child),
    ),
  );

  testWidgets('SIL badge shows only for SIL-linked assignments', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        EnhancedAssignmentCard(
          assignment: const {
            'userEmail': 'staff@example.com',
            'clientEmail': 'client@example.com',
            'silContext': {'propertyId': 'p1', 'rosterOfCareId': 'r1'},
          },
          onEdit: () {},
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('SIL'), findsOneWidget);

    await tester.pumpWidget(
      wrap(
        EnhancedAssignmentCard(
          assignment: const {
            'userEmail': 'staff@example.com',
            'clientEmail': 'client@example.com',
          },
          onEdit: () {},
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('SIL'), findsNothing);
  });
}
