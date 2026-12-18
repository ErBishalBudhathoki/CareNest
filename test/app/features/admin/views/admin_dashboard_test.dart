import 'package:carenest/app/features/admin/command_desk/command_desk_registry.dart';
import 'package:carenest/app/features/admin/command_desk/widgets/command_desk_tile.dart';
import 'package:carenest/app/features/admin/models/invoicing_email_setup_state.dart';
import 'package:carenest/app/features/admin/providers/invoicing_email_setup_provider.dart';
import 'package:carenest/app/features/admin/views/admin_dashboard_view.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/constants/themes/app_themes.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _SetupStub extends InvoicingEmailSetupNotifier {
  _SetupStub(this.initial);
  final InvoicingEmailSetupState initial;

  @override
  InvoicingEmailSetupState build() => initial;

  @override
  Future<void> check(String email) async {}
}

Future<void> _pumpDashboard(
  WidgetTester tester, {
  InvoicingEmailSetupState emailState = InvoicingEmailSetupState.configured,
  ThemeData? theme,
}) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        invoicingEmailSetupProvider.overrideWith(() => _SetupStub(emailState)),
      ],
      child: MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: MaterialApp(
          theme: theme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: const AdminDashboardView(email: 'admin@example.com'),
        ),
      ),
    ),
  );
  // Let _fetchInitialData's failure path settle (no network in tests).
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  testWidgets(
    'home shows Get Started, Quick Actions, checklist and desk entry',
    (tester) async {
      await _pumpDashboard(tester);

      expect(find.text('Get Started'), findsOneWidget);
      expect(find.text('Quick Actions'), findsOneWidget);
      // Quick action tiles.
      expect(find.text('Generate Invoices'), findsOneWidget);
      expect(find.text('NDIS Claiming'), findsOneWidget);
      expect(find.text('Payroll Export'), findsOneWidget);
      expect(find.text('Client List'), findsOneWidget);
      // Setup checklist + launcher entry.
      expect(find.text('FINISH SETUP'), findsOneWidget);
      expect(find.text('COMMAND DESK'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );

  testWidgets('quick action honours the invoicing email gate', (tester) async {
    await _pumpDashboard(
      tester,
      emailState: InvoicingEmailSetupState.unconfigured,
    );

    expect(find.text('SETUP'), findsOneWidget);

    await tester.tap(find.text('Generate Invoices'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Complete email setup first'), findsOneWidget);

    await tester.tap(find.text('LATER'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Complete email setup first'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  group('theming', () {
    for (final entry in {
      'light': AppTheme.lightTheme,
      'dark': AppTheme.darkTheme,
    }.entries) {
      testWidgets(
        'quick action cards use Bauhaus role colours with contrast text and 3D icons in ${entry.key} theme',
        (tester) async {
          await _pumpDashboard(tester, theme: entry.value);

          BoxDecoration tileDecorationOf(String label) {
            final tile = tester.widget<Container>(
              find
                  .ancestor(
                    of: find.text(label),
                    matching: find.byType(Container),
                  )
                  .first,
            );
            return tile.decoration as BoxDecoration;
          }

          // Cards are filled with the DESIGN.md role colours in both themes;
          // text uses the contrast-picked ink or paper.
          final invoicing = CommandDeskDomain.invoicingClaims.color;
          expect(invoicing, BauhausDesign.primary);
          expect(tileDecorationOf('Generate Invoices').color, invoicing);
          expect(
            tester.widget<Text>(find.text('Generate Invoices')).style?.color,
            BauhausDesign.readableOnColor(invoicing),
          );
          final rostering = CommandDeskDomain.rosteringShifts.color;
          expect(rostering, BauhausDesign.info);
          expect(tileDecorationOf('Schedule').color, rostering);
          expect(
            tester.widget<Text>(find.text('Schedule')).style?.color,
            BauhausDesign.readableOnColor(rostering),
          );
          final images = tester.widgetList<Image>(
            find.descendant(
              of: find.byType(CommandDeskTile),
              matching: find.byType(Image),
            ),
          );
          expect(images, isNotEmpty);

          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        },
      );
    }
  });
}
