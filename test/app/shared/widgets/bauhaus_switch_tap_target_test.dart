import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_switch.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

/// Guards the touch-target contract for [BauhausSwitch].
///
/// The painted track is 56x32 to stay sharp and compact, and 32dp is below both
/// Apple's 44pt and Android's 48dp floors — a one-handed tap on the vertical
/// edge missed. The widget therefore pads its hit area to
/// [BauhausDesign.minTapTarget] while keeping the painted geometry unchanged.
void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  Future<int Function()> pumpSwitch(WidgetTester tester) async {
    var toggles = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: BauhausDesign.lightTheme,
        home: Scaffold(
          body: Center(
            child: BauhausSwitch(
              value: false,
              onChanged: (_) => toggles++,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return () => toggles;
  }

  testWidgets('painted track keeps its 56x32 geometry', (tester) async {
    await pumpSwitch(tester);

    // The outer box is the tap target; the painted track is the Container
    // inside it.
    final outer = tester.getSize(find.byType(BauhausSwitch));
    expect(outer.height, BauhausDesign.minTapTarget);

    final track = find.descendant(
      of: find.byType(BauhausSwitch),
      matching: find.byWidgetPredicate(
        (w) => w is Container && w.constraints?.maxHeight == switchTrackHeight,
      ),
    );
    expect(track, findsOneWidget);
    expect(tester.getSize(track).width, switchTrackWidth);
  });

  testWidgets('tapping the vertical edge of the target still toggles', (
    tester,
  ) async {
    final toggles = await pumpSwitch(tester);
    final center = tester.getCenter(find.byType(BauhausSwitch));

    // 23px above centre is inside the 48px target but outside the 32px track —
    // this is the tap that used to miss.
    await tester.tapAt(center + const Offset(0, 23));
    await tester.pump();
    expect(toggles(), 1, reason: 'edge tap outside the 32px track was missed');

    await tester.tapAt(center - const Offset(0, 23));
    await tester.pump();
    expect(toggles(), 2, reason: 'bottom edge tap was missed');
  });

  testWidgets('exposes a toggled semantics state', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpSwitch(tester);

    final node = tester.getSemantics(find.byType(BauhausSwitch));
    final data = node.getSemanticsData();
    expect(data.hasFlag(SemanticsFlag.isButton), isTrue);
    expect(data.hasFlag(SemanticsFlag.hasToggledState), isTrue);
    expect(data.hasFlag(SemanticsFlag.isToggled), isFalse);
    expect(data.hasFlag(SemanticsFlag.hasEnabledState), isTrue);
    expect(data.hasFlag(SemanticsFlag.isEnabled), isTrue);
    handle.dispose();
  });
}
