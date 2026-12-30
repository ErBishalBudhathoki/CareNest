import 'package:carenest/app/features/admin/setup_checklist/admin_setup_checklist.dart';
import 'package:carenest/app/features/admin/widgets/admin_setup_checklist_card.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/constants/themes/app_themes.dart';
import 'package:flutter/material.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:flutter_test/flutter_test.dart';

AdminSetupChecklist _checklist(List<AdminSetupStepStatus> statuses) =>
    AdminSetupChecklist([
      AdminSetupStep(
        id: 'org-profile',
        title: 'Organisation profile',
        subtitle: 'ABN and contact email',
        status: statuses[0],
        itemId: 'organisation-details',
      ),
      AdminSetupStep(
        id: 'ndis-status',
        title: 'NDIS registration status',
        subtitle: 'Registered, applying or unregistered',
        status: statuses[1],
        itemId: 'organisation-details',
      ),
      AdminSetupStep(
        id: 'bank-details',
        title: 'Bank details',
        subtitle: 'Payout account for invoices',
        status: statuses[2],
        itemId: 'bank-details',
      ),
      AdminSetupStep(
        id: 'invoicing-email',
        title: 'Invoicing email',
        subtitle: 'Mailbox that sends invoices and updates',
        status: statuses[3],
        itemId: 'email-settings',
      ),
      AdminSetupStep(
        id: 'first-client',
        title: 'Add your first client',
        subtitle: 'Register a participant to start rostering',
        status: statuses[4],
        itemId: 'add-client',
      ),
    ]);

Future<void> _pump(
  WidgetTester tester,
  AdminSetupChecklist checklist,
  List<AdminSetupStep> tapped, {
  ThemeData? theme,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      home: Scaffold(
        body: SingleChildScrollView(
          child: AdminSetupChecklistCard(
            checklist: checklist,
            onStepTap: tapped.add,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('collapsed card shows progress and the next pending step', (
    tester,
  ) async {
    final statuses = [
      AdminSetupStepStatus.done,
      AdminSetupStepStatus.done,
      AdminSetupStepStatus.todo,
      AdminSetupStepStatus.todo,
      AdminSetupStepStatus.todo,
    ];
    await _pump(tester, _checklist(statuses), []);

    expect(find.text('FINISH SETUP'), findsOneWidget);
    expect(find.text('2 of 5 steps done'), findsOneWidget);
    expect(find.text('NEXT: BANK DETAILS'), findsOneWidget);
    // Collapsed: full step list hidden.
    expect(find.text('Invoicing email'), findsNothing);
  });

  testWidgets('expanding reveals every step; pending steps are tappable', (
    tester,
  ) async {
    final statuses = [
      AdminSetupStepStatus.done,
      AdminSetupStepStatus.unknown,
      AdminSetupStepStatus.todo,
      AdminSetupStepStatus.done,
      AdminSetupStepStatus.done,
    ];
    final tapped = <AdminSetupStep>[];
    await _pump(tester, _checklist(statuses), tapped);

    await tester.tap(find.text('FINISH SETUP'));
    await tester.pumpAndSettle();

    for (final title in [
      'Organisation profile',
      'NDIS registration status',
      'Bank details',
      'Invoicing email',
      'Add your first client',
    ]) {
      expect(find.text(title), findsOneWidget);
    }

    // Pending (todo) step taps are reported.
    await tester.tap(find.text('Bank details'));
    await tester.pumpAndSettle();
    expect(tapped.map((s) => s.id), ['bank-details']);

    // Done steps are muted and not reported.
    await tester.tap(find.text('Invoicing email'));
    await tester.pumpAndSettle();
    expect(tapped.map((s) => s.id), ['bank-details']);
  });

  testWidgets('unknown step shows the review hint', (tester) async {
    final statuses = [
      AdminSetupStepStatus.unknown,
      AdminSetupStepStatus.todo,
      AdminSetupStepStatus.todo,
      AdminSetupStepStatus.todo,
      AdminSetupStepStatus.todo,
    ];
    final tapped = <AdminSetupStep>[];
    await _pump(tester, _checklist(statuses), tapped);
    await tester.tap(find.text('FINISH SETUP'));
    await tester.pumpAndSettle();

    expect(find.text('Could not check — open to review'), findsOneWidget);

    await tester.tap(find.text('Organisation profile'));
    await tester.pumpAndSettle();
    // Unknown steps are still openable so the admin can review.
    expect(tapped.map((s) => s.id), ['org-profile']);
  });

  group('theming', () {
    for (final entry in {
      'light': AppTheme.lightTheme,
      'dark': AppTheme.darkTheme,
    }.entries) {
      final theme = entry.value;

      testWidgets(
        'header strip is hazard yellow with ink text and the next CTA uses the step role colour in ${entry.key} theme',
        (tester) async {
          final statuses = [
            AdminSetupStepStatus.done,
            AdminSetupStepStatus.done,
            AdminSetupStepStatus.todo,
            AdminSetupStepStatus.todo,
            AdminSetupStepStatus.todo,
          ];
          await _pump(tester, _checklist(statuses), [], theme: theme);

          final header = tester.widget<Container>(
            find
                .ancestor(
                  of: find.text('FINISH SETUP'),
                  matching: find.byType(Container),
                )
                .first,
          );
          final headerDecoration = header.decoration as BoxDecoration;
          expect(headerDecoration.color, TerminalTheme.primary);
          final expectedInk = entry.key == 'light'
              ? AppTheme.lightTheme.colorScheme.onPrimaryContainer
              : AppTheme.darkTheme.colorScheme.onPrimary;
          expect(
            tester.widget<Text>(find.text('FINISH SETUP')).style?.color,
            expectedInk,
          );

          // Next step is bank-details (deep gold role colour), text picks
          // the contrast colour.
          final cta = tester.widget<Material>(
            find
                .ancestor(
                  of: find.text('NEXT: BANK DETAILS'),
                  matching: find.byType(Material),
                )
                .first,
          );
          final expectedSecondary = entry.value.colorScheme.secondary;
          expect(cta.color, expectedSecondary);
          expect(
            tester.widget<Text>(find.text('NEXT: BANK DETAILS')).style?.color,
            BauhausDesign.readableOnColor(expectedSecondary),
          );

          // 3D icon assets render on the card.
          final images = tester.widgetList<Image>(
            find.descendant(
              of: find.byType(AdminSetupChecklistCard),
              matching: find.byType(Image),
            ),
          );
          expect(images, isNotEmpty);
        },
      );
    }
  });
}
