import 'package:carenest/app/features/invoice/widgets/bauhaus_date_range_picker.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

/// Guards the platform touch-target floors for the Bauhaus date pickers.
///
/// The painted geometry is deliberately small (30px close box, 34px month
/// chevrons, 38px day cells) to keep the dialogs compact, but Apple asks
/// 44x44pt and Android 48x48dp. The fix is to separate paint from hit area:
/// the painted box keeps its size and a 48px tap target wraps it. These tests
/// fail if that separation is lost, or if the taller geometry reintroduces a
/// layout overflow on a small phone.
void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  /// Screens the dialogs must survive: iPhone SE (1st gen) through Pro Max.
  const sizes = [
    Size(320, 568),
    Size(360, 640),
    Size(375, 667),
    Size(390, 844),
    Size(430, 932),
  ];

  Future<void> pumpPickerHost(
    WidgetTester tester,
    void Function(BuildContext) openRange,
    void Function(BuildContext) openSingle,
  ) {
    return tester.pumpWidget(
      MaterialApp(
        theme: BauhausDesign.lightTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => Column(
              children: [
                ElevatedButton(
                  onPressed: () => openRange(context),
                  child: const Text('range'),
                ),
                ElevatedButton(
                  onPressed: () => openSingle(context),
                  child: const Text('single'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  for (final size in sizes) {
    testWidgets('both pickers lay out without overflow at '
        '${size.width.toInt()}x${size.height.toInt()}', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await pumpPickerHost(
        tester,
        (c) => showBauhausDateRangePicker(
          context: c,
          initialStart: DateTime(2026, 11),
          initialEnd: DateTime(2026, 12),
        ),
        (c) => showBauhausDatePicker(context: c, initialDate: DateTime(2026, 11)),
      );

      for (final label in ['range', 'single']) {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: '$label picker overflowed at $size',
        );

        final close = find.byIcon(Icons.close_rounded);
        if (close.evaluate().isNotEmpty) {
          await tester.tap(close.first, warnIfMissed: false);
        } else {
          await tester.tap(find.text('CANCEL'));
        }
        await tester.pumpAndSettle();
      }
    });
  }

  testWidgets('day cells meet the 48dp touch-target floor', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await pumpPickerHost(
      tester,
      (c) => showBauhausDateRangePicker(
        context: c,
        initialStart: DateTime(2026, 11),
        initialEnd: DateTime(2026, 12),
      ),
      (c) => showBauhausDatePicker(context: c, initialDate: DateTime(2026, 11)),
    );
    await tester.tap(find.text('range'));
    await tester.pumpAndSettle();

    // Day cells are the GestureDetectors wrapping a Container with the 1.5px
    // inter-cell gutter as their margin.
    final cells = find.byWidgetPredicate((w) {
      if (w is! GestureDetector) return false;
      final child = w.child;
      return child is Container && child.margin == const EdgeInsets.all(1.5);
    });

    expect(cells, findsWidgets, reason: 'expected day cells in the grid');
    final cellSize = tester.getSize(cells.first);
    expect(
      cellSize.height,
      greaterThanOrEqualTo(BauhausDesign.minTapTarget),
      reason: 'day cell height ${cellSize.height} is below the 48dp floor',
    );
  });

  testWidgets('header close box and month chevrons have 48dp tap targets', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await pumpPickerHost(
      tester,
      (c) => showBauhausDateRangePicker(
        context: c,
        initialStart: DateTime(2026, 11),
        initialEnd: DateTime(2026, 12),
      ),
      (c) => showBauhausDatePicker(context: c, initialDate: DateTime(2026, 11)),
    );
    await tester.tap(find.text('single'));
    await tester.pumpAndSettle();

    for (final icon in [Icons.close_rounded, Icons.chevron_left_rounded]) {
      final target = tester.getSize(
        find
            .ancestor(
              of: find.byIcon(icon),
              matching: find.byType(SizedBox),
            )
            .first,
      );
      expect(
        target.height,
        greaterThanOrEqualTo(BauhausDesign.minTapTarget),
        reason: '$icon tap target is ${target.height}px, below the 48dp floor',
      );
      expect(
        target.width,
        greaterThanOrEqualTo(BauhausDesign.minTapTarget),
        reason: '$icon tap target is ${target.width}px wide, below floor',
      );
    }
  });
}
