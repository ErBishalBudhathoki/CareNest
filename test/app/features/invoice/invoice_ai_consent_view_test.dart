import 'dart:math' as math;

import 'package:carenest/app/features/invoice/views/invoice_ai_consent_view.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = math.max(la, lb);
  final lo = math.min(la, lb);
  return (hi + 0.05) / (lo + 0.05);
}

Future<ColorScheme> _pump(WidgetTester tester, ThemeData theme) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.75;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(theme: theme, home: const InvoiceAIConsentView()),
  );
  await tester.pumpAndSettle();
  return theme.colorScheme;
}

void main() {
  for (final entry in {
    'light': BauhausDesign.lightTheme,
    'dark': BauhausDesign.darkTheme,
  }.entries) {
    testWidgets('${entry.key} theme: consent card and copy stay readable', (
      tester,
    ) async {
      final scheme = await _pump(tester, entry.value);

      final card = tester.widget<Container>(
        find.byKey(const Key('ai-consent-card')),
      );
      final decoration = card.decoration! as BoxDecoration;

      // Card must sit on the theme surface, never on the ink "onPrimary".
      expect(decoration.color, scheme.surface);
      expect(decoration.color, isNot(scheme.onPrimary));

      final title = tester.widget<Text>(
        find.text('AI-Powered Invoicing uses Google Gemini'),
      );
      expect(title.style?.color, scheme.onSurface);
      expect(_contrast(decoration.color!, title.style!.color!), greaterThan(4.5));

      final body = tester.widget<Text>(
        find.textContaining('To generate, validate, and predict invoices'),
      );
      expect(body.style?.color, scheme.onSurface);
      expect(_contrast(decoration.color!, body.style!.color!), greaterThan(4.5));

      final agree = tester.widget<Text>(
        find.text('I AGREE - ENABLE AI FEATURES'),
      );
      expect(agree.style?.color, scheme.onPrimary);
      expect(_contrast(scheme.primary, agree.style!.color!), greaterThan(4.5));

      final notNow = tester.widget<Text>(find.text('NOT NOW'));
      expect(notNow.style?.color, scheme.onSurface);
      expect(_contrast(decoration.color!, notNow.style!.color!), greaterThan(4.5));

      expect(find.text('NOT NOW'), findsOneWidget);
    });
  }
}
