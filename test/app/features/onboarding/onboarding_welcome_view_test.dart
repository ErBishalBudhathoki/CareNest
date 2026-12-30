import 'package:carenest/app/features/onboarding/providers/onboarding_providers.dart';
import 'package:carenest/app/features/onboarding/viewmodels/onboarding_viewmodel.dart';
import 'package:carenest/app/features/onboarding/views/onboarding_welcome_view.dart';
import 'package:carenest/app/shared/constants/themes/app_themes.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:flutter_test/flutter_test.dart';

class _StubOnboardingViewModel extends OnboardingViewModel {
  @override
  OnboardingState build() => OnboardingState();

  @override
  Future<void> loadStatus() async {}
}

Future<void> _pumpWelcome(WidgetTester tester, ThemeData theme) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        onboardingViewModelProvider.overrideWith(_StubOnboardingViewModel.new),
      ],
      child: MaterialApp(
        theme: theme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: const OnboardingWelcomeView(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  for (final entry in {
    'light': AppTheme.lightTheme,
    'dark': AppTheme.darkTheme,
  }.entries) {
    final theme = entry.value;

    testWidgets(
      'welcome header is hazard yellow with ink text and 3D icons render in ${entry.key} theme',
      (tester) async {
        await _pumpWelcome(tester, theme);

        expect(find.text('EMPLOYEE ONBOARDING'), findsOneWidget);
        expect(find.text('Start Onboarding'), findsOneWidget);

        final header = tester.widget<Container>(
          find
              .ancestor(
                of: find.text('EMPLOYEE ONBOARDING'),
                matching: find.byType(Container),
              )
              .first,
        );
        final decoration = header.decoration as BoxDecoration;
        expect(decoration.color, TerminalTheme.primary);
        final expectedInk = entry.key == 'light'
            ? AppTheme.lightTheme.colorScheme.onPrimaryContainer
            : AppTheme.darkTheme.colorScheme.onPrimary;
        expect(
          tester.widget<Text>(find.text('EMPLOYEE ONBOARDING')).style?.color,
          expectedInk,
        );

        // 3D icon assets are rendered on the welcome screen.
        final images = tester.widgetList<Image>(
          find.byType(Image),
        );
        expect(images.length, greaterThanOrEqualTo(4));
      },
    );
  }
}
