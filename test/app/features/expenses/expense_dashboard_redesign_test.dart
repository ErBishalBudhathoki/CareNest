import 'package:carenest/app/features/expenses/models/expense_analytics_model.dart';
import 'package:carenest/app/features/expenses/models/expense_model.dart';
import 'package:carenest/app/features/expenses/providers/expense_provider.dart';
import 'package:carenest/app/features/expenses/views/widgets/expense_dashboard_tab.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

ExpenseAnalytics _sampleAnalytics() => ExpenseAnalytics.fromJson({
  'scope': 'organization',
  'summary': {
    'totalAmount': 500.0,
    'averageAmount': 125.0,
    'reimbursableAmount': 400.0,
    'approvedAmount': 300.0,
    'pendingAmount': 150.0,
    'rejectedAmount': 50.0,
    'totalCount': 4,
    'approvedCount': 2,
    'pendingCount': 1,
    'rejectedCount': 1,
    'withReceiptsCount': 3,
    'missingReceiptsCount': 1,
    'recurringCount': 1,
  },
  'categories': [
    {'category': 'Travel', 'amount': 300.0, 'count': 2},
    {'category': 'Supplies', 'amount': 200.0, 'count': 2},
  ],
  'trend': [
    {'month': '2026-10', 'amount': 100.0, 'count': 1},
    {'month': '2026-11', 'amount': 250.0, 'count': 2},
    {'month': '2026-12', 'amount': 150.0, 'count': 1},
  ],
  'topSubmitters': [
    {'email': 'worker@test.com', 'amount': 350.0, 'count': 3},
  ],
  'clients': [
    {'clientId': 'c1', 'clientName': 'Nia Ndia', 'amount': 200.0, 'count': 1},
  ],
  'approvals': {
    'pendingCount': 1,
    'pendingAmount': 150.0,
    'oldestPending': {
      'id': 'exp-1',
      'description': 'Taxi to participant',
      'amount': 45.0,
      'submittedBy': 'worker@test.com',
      'category': 'Travel',
      'expenseDate': '2026-12-01T00:00:00.000Z',
    },
  },
  'recurring': {
    'active': 2,
    'paused': 0,
    'monthlyAmount': 152.0,
    'nextRunDate': '2027-01-01T00:00:00.000Z',
  },
});

class _FakeNotifier extends ExpenseNotifier {
  _FakeNotifier(this._state);
  final ExpenseState _state;
  @override
  ExpenseState build() => _state;
}

Future<void> _pump(
  WidgetTester tester, {
  required bool isAdmin,
  required ThemeData theme,
  ExpensePeriod period = ExpensePeriod.thisMonth,
  ValueChanged<ExpensePeriod>? onPeriodChanged,
  double width = 390,
}) async {
  tester.view.physicalSize = Size(width, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final state = ExpenseState(
    expenses: [
      ExpenseModel(
        id: 'exp-1',
        title: 'Taxi to participant',
        amount: 45,
        category: 'Travel',
        date: DateTime(2026, 12, 1),
        status: 'pending',
        submittedBy: 'worker@test.com',
        createdAt: DateTime(2026, 12, 1),
        isRecurring: false,
        organizationId: 'org-1',
      ),
    ],
    isLoading: false,
    analytics: _sampleAnalytics(),
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [expenseProvider.overrideWith(() => _FakeNotifier(state))],
      child: MaterialApp(
        theme: theme,
        home: Scaffold(
          body: ExpenseDashboardTab(
            organizationId: 'org-1',
            isAdmin: isAdmin,
            period: period,
            onPeriodChanged: onPeriodChanged ?? (_) {},
            onRefresh: () {},
            onOpenAdd: () {},
            onOpenList: () {},
            onOpenApprovals: () {},
            onOpenReports: () {},
            onOpenDetail: (_) {},
            onApprove: (_) async {},
            onReject: (_) async {},
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  for (final entry in {
    'light': BauhausDesign.lightTheme,
    'dark': BauhausDesign.darkTheme,
  }.entries) {
    testWidgets('admin dashboard shows KPIs, trend, categories and approvals (${entry.key})', (
      tester,
    ) async {
      await _pump(tester, isAdmin: true, theme: entry.value);
      expect(tester.takeException(), isNull);

      expect(find.text('Total spend'), findsOneWidget);
      expect(find.text('\$500.00'), findsWidgets);
      expect(find.text('APPROVALS WAITING'), findsOneWidget);
      expect(find.text('Oldest waiting'), findsOneWidget);
      expect(find.text('Taxi to participant'), findsWidgets);
      expect(find.text('SPEND TREND'), findsOneWidget);
      expect(find.text('BY CATEGORY'), findsOneWidget);
      expect(find.text('Travel'), findsWidgets);
      expect(find.text('Top submitters'), findsOneWidget);
      expect(find.text('worker@test.com'), findsWidgets);
      expect(find.text('By client'), findsOneWidget);
      expect(find.text('Nia Ndia'), findsOneWidget);
      expect(find.textContaining('missing a receipt'), findsOneWidget);
    });
  }

  testWidgets('employee dashboard is scoped: no approvals queue or people insights', (
    tester,
  ) async {
    await _pump(tester, isAdmin: false, theme: BauhausDesign.lightTheme);
    expect(tester.takeException(), isNull);
    expect(find.text('My spend'), findsOneWidget);
    expect(find.text('APPROVALS WAITING'), findsNothing);
    expect(find.text('Top submitters'), findsNothing);
    expect(find.text('By client'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('RECENT TRANSACTIONS'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('RECENT TRANSACTIONS'), findsOneWidget);
  });

  testWidgets('period selector reports the chosen window', (tester) async {
    ExpensePeriod? picked;
    await _pump(
      tester,
      isAdmin: true,
      theme: BauhausDesign.lightTheme,
      onPeriodChanged: (p) => picked = p,
    );
    await tester.tap(find.text('Last 30 days'));
    await tester.pump();
    expect(picked, ExpensePeriod.last30Days);
  });

  testWidgets('dashboard fits a narrow phone without overflow', (tester) async {
    await _pump(tester, isAdmin: true, theme: BauhausDesign.lightTheme, width: 320);
    expect(tester.takeException(), isNull);
  });

  test('analytics and recurring models parse the backend payload', () {
    final analytics = _sampleAnalytics();
    expect(analytics.summary.totalAmount, 500);
    expect(analytics.summary.missingReceiptsCount, 1);
    expect(analytics.categories.first.category, 'Travel');
    expect(analytics.trend.length, 3);
    expect(analytics.approvals.oldestPending?.id, 'exp-1');
    expect(analytics.recurring.monthlyAmount, 152);

    final template = RecurringTemplate.fromJson({
      'id': 'tpl-1',
      'description': 'Office rent',
      'amount': 500,
      'category': 'Administration',
      'frequency': 'monthly',
      'status': 'active',
      'submittedBy': 'admin@test.com',
      'requiresApproval': true,
      'nextRunDate': '2027-01-01T00:00:00.000Z',
    });
    expect(template.id, 'tpl-1');
    expect(template.requiresApproval, isTrue);
    expect(template.nextRunDate, isNotNull);
  });

  test('period ranges are inclusive calendar windows', () {
    final now = DateTime(2026, 12, 21, 10, 30);
    final (monthStart, monthEnd) = ExpensePeriod.thisMonth.range(now);
    expect(monthStart, DateTime(2026, 12, 1));
    expect(monthEnd.day, 21);
    final (qStart, _) = ExpensePeriod.thisQuarter.range(now);
    expect(qStart, DateTime(2026, 10, 1));
    final (yearStart, _) = ExpensePeriod.thisYear.range(now);
    expect(yearStart, DateTime(2026, 1, 1));
    final (d30Start, _) = ExpensePeriod.last30Days.range(now);
    expect(now.difference(d30Start).inDays, 29);
  });
}
