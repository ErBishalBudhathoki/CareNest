import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/settings/views/admin_superannuation_view.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';

class _FakeApiMethod extends Mock implements ApiMethod {
  bool failEmployees = false;
  bool failGet = false;
  String? lastUpdatedUserId;
  Map<String, dynamic>? lastUpdate;
  final Map<String, Map<String, dynamic>> superByUser = {
    'u-admin': {
      'fundType': 'apra',
      'fundName': 'AustralianSuper',
      'fundAbn': '60065483250',
      'usi': 'STA0100AU',
      'memberNumber': 'ADM001',
      'employeeName': 'Ada Admin',
    },
    'u-emp': {
      'fundType': 'apra',
      'fundName': 'Example Super Fund',
      'fundAbn': '51824753556',
      'usi': 'STA0100AU',
      'memberNumber': 'PERM9988',
      'employeeName': 'Pat Perm',
    },
  };

  @override
  Future<Map<String, dynamic>> getOrganizationEmployees(
    String organizationId,
  ) async {
    if (failEmployees) {
      return {'success': false, 'message': 'Network down'};
    }
    return {
      'success': true,
      'employees': [
        {
          '_id': 'u-admin',
          'firstName': 'Ada',
          'lastName': 'Admin',
          'email': 'ada@example.com',
          'role': 'admin',
        },
        {
          '_id': 'u-emp',
          'firstName': 'Pat',
          'lastName': 'Perm',
          'email': 'pat@example.com',
          'role': 'employee',
        },
      ],
    };
  }

  @override
  Future<Map<String, dynamic>> getEmployeeSuperannuation(String userId) async {
    if (failGet) {
      return {'success': false, 'message': 'Not found'};
    }
    return {
      'success': true,
      'data': {
        'userId': userId,
        'superannuation': superByUser[userId] ?? {},
      },
    };
  }

  @override
  Future<Map<String, dynamic>> updateEmployeeSuperannuation(
    String userId,
    Map<String, dynamic> data,
  ) async {
    lastUpdatedUserId = userId;
    lastUpdate = data;
    return {
      'success': true,
      'code': 'STEP_UPDATED',
      'data': {'superannuation': data},
    };
  }
}

Future<void> _pumpList(
  WidgetTester tester,
  _FakeApiMethod api, {
  ThemeData? theme,
}) async {
  tester.view.physicalSize = const Size(900, 2600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [app_providers.apiMethodProvider.overrideWithValue(api)],
      child: MaterialApp(
        theme: theme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: AdminSuperannuationView(
          organizationId: 'org-1',
          adminEmail: 'ada@example.com',
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('lists employees, tags the admin as YOU and filters by search', (
    tester,
  ) async {
    final api = _FakeApiMethod();
    await _pumpList(tester, api);

    expect(find.text('Ada Admin'), findsOneWidget);
    expect(find.text('Pat Perm'), findsOneWidget);
    expect(find.text('YOU'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('admin-super-search')),
      'pat',
    );
    await tester.pump();
    expect(find.text('Pat Perm'), findsOneWidget);
    expect(find.text('Ada Admin'), findsNothing);

    await tester.enterText(
      find.byKey(const Key('admin-super-search')),
      'zzz',
    );
    await tester.pump();
    expect(find.text('No employees match this search.'), findsOneWidget);
  });

  testWidgets('opens an employee and saves updated super via admin endpoint', (
    tester,
  ) async {
    final api = _FakeApiMethod();
    await _pumpList(tester, api);

    await tester.tap(find.text('Pat Perm'));
    await tester.pumpAndSettle();

    expect(find.text('Example Super Fund'), findsOneWidget);
    expect(find.text('PERM9988'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('super-member-number')),
      'NEWMEM777',
    );
    await tester.pump();
    await tester.tap(find.text('SAVE SUPERANNUATION DETAILS'));
    await tester.pumpAndSettle();

    expect(api.lastUpdatedUserId, 'u-emp');
    expect(api.lastUpdate, isNotNull);
    expect(api.lastUpdate!['fundName'], 'Example Super Fund');
    expect(api.lastUpdate!['memberNumber'], 'NEWMEM777');
    expect(api.lastUpdate!.containsKey('currentStep'), isFalse);
    expect(find.text('Superannuation details updated'), findsOneWidget);
  });

  testWidgets('shows error with retry when employee list fails', (tester) async {
    final api = _FakeApiMethod()..failEmployees = true;
    await _pumpList(tester, api);

    expect(find.text('Network down'), findsOneWidget);
    api.failEmployees = false;
    await tester.tap(find.text('RETRY'));
    await tester.pumpAndSettle();
    expect(find.text('Pat Perm'), findsOneWidget);
  });

  testWidgets('shows error with retry when employee super load fails', (
    tester,
  ) async {
    final api = _FakeApiMethod()..failGet = true;
    await _pumpList(tester, api);

    await tester.tap(find.text('Pat Perm'));
    await tester.pumpAndSettle();
    expect(find.text('Not found'), findsOneWidget);

    api.failGet = false;
    await tester.tap(find.text('RETRY'));
    await tester.pumpAndSettle();
    expect(find.text('Example Super Fund'), findsOneWidget);
  });

  for (final entry in {
    'light': BauhausDesign.lightTheme,
    'dark': BauhausDesign.darkTheme,
  }.entries) {
    testWidgets('employee card uses themed surface and readable ink (${entry.key})', (
      tester,
    ) async {
      final api = _FakeApiMethod();
      final theme = entry.value;
      await _pumpList(tester, api, theme: theme);

      // The card container must paint the themed surface (a decoration with
      // only a hard shadow and no colour paints the black shadow over the
      // whole card, hiding the dark ink in light mode).
      final card = tester.widget<Container>(
        find
            .ancestor(
              of: find.text('Pat Perm'),
              matching: find.byWidgetPredicate(
                (w) =>
                    w is Container &&
                    w.decoration is BoxDecoration &&
                    (w.decoration as BoxDecoration).boxShadow != null,
              ),
            )
            .first,
      );
      final decoration = card.decoration as BoxDecoration;
      expect(decoration.color, theme.colorScheme.surface);

      final name = tester.widget<Text>(find.text('Pat Perm'));
      expect(name.style?.color, theme.colorScheme.onSurface);
      final email = tester.widget<Text>(find.text('pat@example.com'));
      expect(email.style?.color, theme.colorScheme.onSurfaceVariant);

      // Text must contrast with the painted card surface.
      final bgLum = theme.colorScheme.surface.computeLuminance();
      final fgLum = name.style!.color!.computeLuminance();
      final ratio = (bgLum > fgLum ? (bgLum + 0.05) / (fgLum + 0.05) : (fgLum + 0.05) / (bgLum + 0.05));
      expect(ratio, greaterThan(4.5));
    });
  }
}
