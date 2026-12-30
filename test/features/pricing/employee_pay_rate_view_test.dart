import 'package:carenest/app/features/auth/models/user_model.dart';
import 'package:carenest/app/features/pricing/viewmodels/employee_pay_rate_viewmodel.dart';
import 'package:carenest/app/features/pricing/views/employee_pay_rate_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';

import 'package:carenest/app/features/auth/models/user_role.dart';

// Mock ViewModel
class MockEmployeePayRateViewModel extends EmployeePayRateViewModel {
  MockEmployeePayRateViewModel(List<User> employees) : super('test-org') {
    _employees = employees;
  }

  late final List<User> _employees;

  @override
  EmployeePayRateState build() {
    return EmployeePayRateState(employees: _employees);
  }

  @override
  Future<void> fetchEmployees({bool showLoading = true}) async {}
}

/// Telemetry strips paint an infinite blinking LED by design, so
/// `pumpAndSettle` can never converge. Pump a bounded burst of frames.
Future<void> settleBounded(WidgetTester tester) async {
  for (var i = 0; i < 15; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('EmployeePayRateView dropdown interaction test', (
    WidgetTester tester,
  ) async {
    // 1. Setup Test Data
    final testUser = User(
      id: '1',
      organizationId: 'org1',
      name: 'Test User',
      email: 'test@example.com',
      phone: '1234567890',
      role: UserRole.employee,
      // No classification initially
    );

    // 2. Setup Provider Overrides
    final mockViewModel = MockEmployeePayRateViewModel([testUser]);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          employeePayRateViewModelProvider.overrideWith(() => mockViewModel),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: EmployeePayRateView(
            organizationId: 'org1',
            adminEmail: 'admin@example.com',
          ),
        ),
      ),
    );

    await settleBounded(tester);

    // 3. Open the Dialog
    await tester.tap(find.text('TEST USER'));
    await settleBounded(tester);

    expect(find.text('Set Pay Rates: TEST USER'), findsOneWidget);

    // 4. Find Dropdowns
    final streamDropdown = find.widgetWithText(
      DropdownButtonFormField<String>,
      'Stream',
    );
    final levelDropdown = find.widgetWithText(
      DropdownButtonFormField<String>,
      'Level',
    );
    final payPointDropdown = find.widgetWithText(
      DropdownButtonFormField<String>,
      'Pay Point',
    );

    expect(streamDropdown, findsOneWidget);
    expect(levelDropdown, findsOneWidget);
    expect(payPointDropdown, findsOneWidget);

    final streamWidget = tester.widget<DropdownButtonFormField<String>>(
      streamDropdown,
    );
    streamWidget.onChanged?.call('Social & Community Services');
    await tester.pump();

    final levelWidget = tester.widget<DropdownButtonFormField<String>>(
      levelDropdown,
    );
    levelWidget.onChanged?.call('Level 1');
    await tester.pump();

    final payPointWidget = tester.widget<DropdownButtonFormField<String>>(
      payPointDropdown,
    );
    payPointWidget.onChanged?.call('Pay Point 1');
    await settleBounded(tester);

    // 8. Verify Base Rate Updated
    // $27.55 is the rate for SACS Level 1 PP 1 (effective 01/12/2026)
    final baseRateValueFinder = find.byWidgetPredicate(
      (w) => w is EditableText && w.controller.text == '27.55',
    );
    expect(baseRateValueFinder, findsOneWidget);
  });
}
