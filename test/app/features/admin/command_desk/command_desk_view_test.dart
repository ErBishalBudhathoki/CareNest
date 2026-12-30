import 'package:carenest/app/features/admin/command_desk/command_desk_registry.dart';
import 'package:carenest/app/features/admin/command_desk/views/command_desk_view.dart';
import 'package:carenest/app/features/admin/models/invoicing_email_setup_state.dart';
import 'package:carenest/app/features/admin/providers/admin_organization_provider.dart';
import 'package:carenest/app/features/admin/providers/invoicing_email_setup_provider.dart';
import 'package:carenest/app/features/admin/utils/command_desk_prefs.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/features/organization/models/organization_model.dart';
import 'package:carenest/app/shared/constants/themes/app_themes.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SetupStub extends InvoicingEmailSetupNotifier {
  _SetupStub(this.initial);
  final InvoicingEmailSetupState initial;

  @override
  InvoicingEmailSetupState build() => initial;

  @override
  Future<void> check(String email) async {}
}

Organization _org({bool? ndiaRegistered}) => Organization(
  id: 'org-1',
  name: 'Care Co',
  code: 'CARE',
  ndisRegistration: ndiaRegistered == null
      ? null
      : NdisRegistration(isRegistered: ndiaRegistered),
);

Future<void> _pumpDesk(
  WidgetTester tester, {
  InvoicingEmailSetupState emailState = InvoicingEmailSetupState.configured,
  Organization? org,
  Map<String, WidgetBuilder> extraRoutes = const {},
  ThemeData? theme,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        invoicingEmailSetupProvider.overrideWith(() => _SetupStub(emailState)),
        adminOrganizationProvider.overrideWith((ref, orgId) async => org),
      ],
      child: MaterialApp(
        theme: theme,
        routes: extraRoutes,
        home: const CommandDeskView(
          email: 'admin@example.com',
          organizationId: 'org-1',
          organizationName: 'Care Co',
          organizationCode: 'CARE',
        ),
      ),
    ),
  );
  await settleBounded(tester);
}

Future<void> _search(WidgetTester tester, String query) async {
  await tester.enterText(find.byType(TextField), query);
  await settleBounded(tester);
}

/// Telemetry strips paint an infinite blinking LED by design, so
/// `pumpAndSettle` can never converge. Pump a bounded burst of frames.
Future<void> settleBounded(WidgetTester tester) async {
  for (var i = 0; i < 15; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUp(() {
    // Seed one recent action so the recents strip has a stable fixture.
    SharedPreferences.setMockInitialValues({
      CommandDeskPrefs.recentActionsKey: ['schedule::100'],
    });
  });

  testWidgets('renders domain sections and tiles', (tester) async {
    await _pumpDesk(tester, org: _org(ndiaRegistered: true));
    // Appears once on the filter chip and once as the section header.
    expect(find.text('INVOICING & CLAIMS'), findsWidgets);
    expect(find.text('Generate Invoices'), findsOneWidget);
    expect(find.text('RECENT'), findsOneWidget);
  });

  testWidgets('search narrows across the registry', (tester) async {
    await _pumpDesk(tester, org: _org(ndiaRegistered: true));
    await _search(tester, 'sil');
    expect(find.text('SIL Management'), findsOneWidget);
    expect(find.text('Generate Invoices'), findsNothing);
    expect(find.text('RECENT'), findsNothing);
  });

  testWidgets('search with no matches shows the empty state', (tester) async {
    await _pumpDesk(tester, org: _org(ndiaRegistered: true));
    await _search(tester, 'zzzz-nothing');
    expect(find.text('No actions match "zzzz-nothing"'), findsOneWidget);
  });

  testWidgets('domain chip filters to one domain', (tester) async {
    await _pumpDesk(tester, org: _org(ndiaRegistered: true));
    await tester.dragUntilVisible(
      find.text('EXPENSES'),
      find.byType(ListView).first,
      const Offset(-150, 0),
    );
    await settleBounded(tester);
    await tester.tap(find.text('EXPENSES'));
    await settleBounded(tester);
    expect(find.text('Expense Management'), findsOneWidget);
    expect(find.text('Generate Invoices'), findsNothing);
  });

  testWidgets('unregistered org locks NDIA features with a dialog', (
    tester,
  ) async {
    await _pumpDesk(tester, org: _org(ndiaRegistered: false));
    await _search(tester, 'sil');
    expect(find.byIcon(Icons.lock_outline), findsWidgets);

    await tester.tap(find.text('SIL Management'));
    await settleBounded(tester);
    expect(find.text('NDIA registration required'), findsOneWidget);

    await tester.tap(find.text('NOT NOW'));
    await settleBounded(tester);
    expect(find.text('NDIA registration required'), findsNothing);
  });

  testWidgets('registered org unlocks NDIA features and navigates', (
    tester,
  ) async {
    await _pumpDesk(
      tester,
      org: _org(ndiaRegistered: true),
      extraRoutes: {
        '/ndis-claiming': (_) =>
            const Scaffold(body: Text('claim dashboard probe')),
      },
    );
    await _search(tester, 'ndis claiming');
    expect(find.byIcon(Icons.lock_outline), findsNothing);

    await tester.tap(find.text('NDIS Claiming'));
    await settleBounded(tester);
    expect(find.text('claim dashboard probe'), findsOneWidget);
  });

  testWidgets('email-gated item shows the setup sheet when unconfigured', (
    tester,
  ) async {
    await _pumpDesk(
      tester,
      emailState: InvoicingEmailSetupState.unconfigured,
      org: _org(ndiaRegistered: true),
    );
    expect(find.text('SETUP'), findsWidgets);

    await tester.ensureVisible(find.text('Generate Invoices'));
    await tester.tap(find.text('Generate Invoices'));
    await settleBounded(tester);
    expect(find.text('Complete email setup first'), findsOneWidget);

    await tester.tap(find.text('LATER'));
    await settleBounded(tester);
    expect(find.text('Complete email setup first'), findsNothing);
  });

  testWidgets('recents strip lists recently used items', (tester) async {
    await _pumpDesk(tester, org: _org(ndiaRegistered: true));
    expect(find.text('RECENT'), findsOneWidget);
    // Schedule appears both in the recents strip and in its domain section.
    expect(find.text('Schedule'), findsWidgets);
  });

  group('theming', () {
    for (final entry in {
      'light': AppTheme.lightTheme,
      'dark': AppTheme.darkTheme,
    }.entries) {
      final theme = entry.value;

      testWidgets(
        'recent tile is filled with the theme surface in ${entry.key} theme',
        (tester) async {
          await _pumpDesk(
            tester,
            org: _org(ndiaRegistered: true),
            theme: theme,
          );
          // The seeded recent ('schedule') is the first 'Schedule' in the tree.
          final titleFinder = find.text('Schedule').first;
          final tile = tester.widget<Container>(
            find
                .ancestor(of: titleFinder, matching: find.byType(Container))
                .first,
          );
          final decoration = tile.decoration as BoxDecoration;
          // Regression: a transparent container over a hard shadow rendered
          // the whole card black with an invisible title.
          expect(decoration.color, theme.colorScheme.surface);
          final text = tester.widget<Text>(titleFinder);
          expect(text.style?.color, theme.colorScheme.onSurface);
        },
      );

      testWidgets(
        'grid card is filled with the domain role colour and contrast text in ${entry.key} theme',
        (tester) async {
          await _pumpDesk(
            tester,
            org: _org(ndiaRegistered: true),
            theme: theme,
          );
          final tile = tester.widget<Container>(
            find
                .ancestor(
                  of: find.text('Generate Invoices'),
                  matching: find.byType(Container),
                )
                .first,
          );
          final decoration = tile.decoration as BoxDecoration;
          final fill = CommandDeskDomain.invoicingClaims.color;
          expect(fill, TerminalTheme.primary);
          expect(decoration.color, fill);
          expect(decoration.border, isNotNull);
          final text = tester.widget<Text>(find.text('Generate Invoices'));
          expect(text.style?.color, BauhausDesign.readableOnColor(fill));
        },
      );

      testWidgets(
        'selected domain chip uses its domain colour in ${entry.key} theme',
        (tester) async {
          await _pumpDesk(
            tester,
            org: _org(ndiaRegistered: true),
            theme: theme,
          );
          await tester.tap(find.text('CARE & CLIENTS').first);
          await settleBounded(tester);
          final chip = tester.widget<Container>(
            find
                .ancestor(
                  of: find.text('CARE & CLIENTS').first,
                  matching: find.byType(Container),
                )
                .first,
          );
          final decoration = chip.decoration as BoxDecoration;
          expect(decoration.color, CommandDeskDomain.careClients.color);
          expect(decoration.color, isNot(Colors.black));
        },
      );
    }
  });
}
