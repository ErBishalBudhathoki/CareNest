import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/constants/themes/app_themes.dart';
import 'package:carenest/app/shared/widgets/home_detail_card_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pumpCard(WidgetTester tester, ThemeData theme) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      home: Scaffold(
        body: SizedBox(
          width: 200,
          height: 220,
          child: HomeDetailCard(
            buttonLabel: 'Add Client',
            cardLabel: 'Know Your Client!',
            image: Image.asset(
              'assets/images/she_with_phone.png',
              fit: BoxFit.contain,
            ),
            onPressed: () {},
            gradientStartColor: BauhausDesign.secondary,
            gradientEndColor: BauhausDesign.secondary,
          ),
        ),
      ),
    ),
  );
  // The floating figure animates forever, so never pumpAndSettle here.
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  for (final entry in {
    'light': AppTheme.lightTheme,
    'dark': AppTheme.darkTheme,
  }.entries) {
    testWidgets(
      'heading and button stay light on the fixed gradient in ${entry.key} theme',
      (tester) async {
        await _pumpCard(tester, entry.value);

        final heading = tester.widget<Text>(find.text('Know Your Client!'));
        expect(heading.style?.color, BauhausDesign.surfaceWhite);

        final button = tester.widget<Material>(
          find
              .ancestor(
                of: find.text('Add Client'),
                matching: find.byType(Material),
              )
              .first,
        );
        expect(
          button.color,
          BauhausDesign.surfaceWhite.withValues(alpha: 0.95),
        );
      },
    );
  }
}
