import 'package:carenest/app/features/onboarding/providers/onboarding_providers.dart';
import 'package:carenest/app/features/onboarding/viewmodels/admin_onboarding_viewmodel.dart';
import 'package:carenest/app/features/onboarding/views/admin/admin_onboarding_list_view.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _StubAdminOnboardingViewModel extends AdminOnboardingViewModel {
  @override
  AdminOnboardingState build() => AdminOnboardingState(
    pendingList: [
      {
        'userId': 'u1',
        'status': 'submitted',
        'user': {
          'firstName': 'Roi',
          'lastName': 'Raker',
          'email': 'roi@example.com',
        },
      },
      {
        'userId': 'u2',
        'status': 'completed',
        'user': {
          'firstName': 'Casey',
          'lastName': 'Casual',
          'email': 'casey@example.com',
        },
      },
    ],
  );

  @override
  Future<void> loadPendingList() async {}
}

void main() {
  testWidgets('onboarding cards are spaced apart and show status badges', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          adminOnboardingViewModelProvider.overrideWith(
            _StubAdminOnboardingViewModel.new,
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: const AdminOnboardingListView(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Roi Raker'), findsOneWidget);
    expect(find.text('Casey Casual'), findsOneWidget);
    expect(find.text('SUBMITTED'), findsOneWidget);
    expect(find.text('COMPLETED'), findsOneWidget);

    // Cards must not touch: there is a clear gap between them.
    final first = tester.getRect(
      find
          .ancestor(of: find.text('Roi Raker'), matching: find.byType(Container))
          .first,
    );
    final second = tester.getRect(
      find
          .ancestor(
            of: find.text('Casey Casual'),
            matching: find.byType(Container),
          )
          .first,
    );
    expect(second.top - first.bottom, greaterThanOrEqualTo(8));
  });
}
