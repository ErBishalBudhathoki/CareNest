import 'package:carenest/app/core/providers/app_providers.dart';
import 'package:carenest/app/features/auth/models/user_role.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bottom_nav_bar_widget.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

class _StubPhotoDataNotifier extends PhotoDataNotifier {
  @override
  Future<void> fetchPhotoData(
    String email, {
    bool forceRefresh = false,
  }) async {}
}

class _StubRoleNotifier extends UserRoleNotifier {
  @override
  Future<void> refreshRole() async {}
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/firebase_messaging'),
      (call) async => 1,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/core'),
      (call) async => null,
    );
  });
  tearDown(() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/firebase_messaging'),
      null,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/core'),
      null,
    );
  });

  Future<void> pumpEmployeeShell(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          photoDataProvider.overrideWith(_StubPhotoDataNotifier.new),
          userRoleProvider.overrideWith(_StubRoleNotifier.new),
        ],
        child: MaterialApp(
          theme: BauhausDesign.lightTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: BottomNavBarWidget(
            email: 'worker@carenest.test',
            role: UserRole.employee,
            organizationId: 'org-1',
            organizationName: 'Onboard Care Co',
            organizationCode: 'OCC',
            screensBuilder: (_) => const [
              Scaffold(body: Center(child: Text('HOME_SCREEN'))),
              Scaffold(body: Center(child: Text('SETTINGS_SCREEN'))),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
  }

  test('terminal palette matches the Dark Kinetic Terminal concept', () {
    expect(TerminalTheme.bg, const Color(0xFF0E0E0E));
    expect(TerminalTheme.panel, const Color(0xFF171717));
    expect(TerminalTheme.line, const Color(0xFF333333));
    expect(TerminalTheme.lime, const Color(0xFFCCFF00));
    expect(TerminalTheme.cobalt, const Color(0xFF2550EB));
    expect(TerminalTheme.orange, const Color(0xFFFF4D00));
  });

  testWidgets('employee shell uses the dark terminal dock with lime active tab', (
    tester,
  ) async {
    await pumpEmployeeShell(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('HOME'), findsOneWidget);
    expect(find.text('SETTINGS'), findsOneWidget);

    final homeText = tester.widget<Text>(find.text('HOME'));
    expect(homeText.style?.color, TerminalTheme.bg);
    final homeBox = tester.widget<Container>(
      find
          .ancestor(of: find.text('HOME'), matching: find.byType(Container))
          .first,
    );
    expect(homeBox.color, TerminalTheme.lime);

    await tester.tap(find.text('SETTINGS'));
    await tester.pump();
    expect(find.text('SETTINGS_SCREEN'), findsOneWidget);
    final settingsText = tester.widget<Text>(find.text('SETTINGS'));
    expect(settingsText.style?.color, TerminalTheme.bg);
  });
}
