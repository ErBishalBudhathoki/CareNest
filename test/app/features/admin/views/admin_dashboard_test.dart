import 'package:carenest/app/features/admin/models/invoicing_email_setup_state.dart';
import 'package:carenest/app/features/admin/providers/invoicing_email_setup_provider.dart';
import 'package:carenest/app/features/admin/views/admin_dashboard_view.dart';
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
  MediaQueryData? mediaQuery,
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
        data: mediaQuery ?? const MediaQueryData(disableAnimations: true),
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

      // Terminal dashboard sections (rebuilt on the Stitch design).
      expect(find.text('GET STARTED'), findsOneWidget);
      expect(find.textContaining('QUICK ACTIONS'), findsOneWidget);
      // Quick action rows (uppercased titles per the design).
      expect(find.text('GENERATE INVOICES'), findsOneWidget);
      expect(find.text('NDIS CLAIMING'), findsOneWidget);
      expect(find.text('PAYROLL EXPORT'), findsOneWidget);
      expect(find.text('CLIENT LIST'), findsOneWidget);
      // Setup telemetry strip + launcher row.
      expect(find.textContaining('FINISH SETUP'), findsOneWidget);
      expect(find.text('COMMAND DESK'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );

  testWidgets('dashboard header respects the system status bar inset', (
    tester,
  ) async {
    await _pumpDashboard(tester);
    final greeting = find.textContaining('GOOD');
    expect(greeting, findsOneWidget);
    final baselineTop = tester.getTopLeft(greeting).dy;

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await _pumpDashboard(
      tester,
      mediaQuery: const MediaQueryData(
        padding: EdgeInsets.only(top: 24),
        disableAnimations: true,
      ),
    );

    expect(find.textContaining('GOOD'), findsOneWidget);
    final insetTop = tester.getTopLeft(find.textContaining('GOOD')).dy;
    expect(insetTop - baselineTop, closeTo(24, 0.1));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('quick action honours the invoicing email gate', (tester) async {
    await _pumpDashboard(
      tester,
      emailState: InvoicingEmailSetupState.unconfigured,
    );

    expect(find.textContaining('FINISH SETUP'), findsOneWidget);

    await tester.tap(find.text('GENERATE INVOICES'));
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
        'quick action rows use terminal stripes and theme ink in ${entry.key} theme',
        (tester) async {
          await _pumpDashboard(tester, theme: entry.value);

          // The rebuilt dashboard renders quick actions as striped terminal
          // rows: a 6px category stripe plus an uppercased display title in
          // the theme foreground.
          final row = tester.widget<Container>(
            find
                .ancestor(
                  of: find.text('GENERATE INVOICES'),
                  matching: find.byType(Container),
                )
                .first,
          );
          expect(row.decoration, isNotNull);
          // The row carries a 6px category stripe in the billing accent.
          final rowFinder = find
              .ancestor(
                of: find.text('GENERATE INVOICES'),
                matching: find.byWidgetPredicate(
                  (w) => w is Container && w.decoration != null,
                ),
              )
              .first;
          expect(
            find.descendant(
              of: rowFinder,
              matching: find.byWidgetPredicate(
                (w) => w is Container && w.color == entry.value.colorScheme.primary,
              ),
            ),
            findsOneWidget,
          );
          final title = tester.widget<Text>(find.text('GENERATE INVOICES'));
          expect(title.style?.color, entry.value.colorScheme.onSurface);

          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        },
      );
    }
  });
}
