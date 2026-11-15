import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_switch.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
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
            child: BauhausSwitch(value: false, onChanged: (_) => toggles++),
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

  for (final brightness in Brightness.values) {
    testWidgets('keyboard and semantics toggle once in $brightness', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var value = false;
      var changes = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: brightness == Brightness.dark
              ? BauhausDesign.darkTheme
              : BauhausDesign.lightTheme,
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => Center(
                child: BauhausSwitch(
                  value: value,
                  semanticLabel: 'Arrival reminders',
                  onChanged: (next) => setState(() {
                    value = next;
                    changes++;
                  }),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      final node = tester.getSemantics(find.byType(BauhausSwitch));
      expect(node.label, 'Arrival reminders');
      expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      expect(node.hasFlag(SemanticsFlag.isFocused), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(value, isTrue);
      expect(changes, 1);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(value, isFalse);
      expect(changes, 2);
      tester.binding.pipelineOwner.semanticsOwner!.performAction(
        node.id,
        SemanticsAction.tap,
      );
      await tester.pumpAndSettle();
      expect(value, isTrue);
      expect(changes, 3);
      handle.dispose();
    });
  }

  testWidgets('disabled switch cannot activate by tap or keyboard', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    var changes = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BauhausSwitch(
            value: false,
            enabled: false,
            onChanged: (_) => changes++,
          ),
        ),
      ),
    );
    await tester.tap(find.byType(BauhausSwitch));
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(changes, 0);
    final data = tester
        .getSemantics(find.byType(BauhausSwitch))
        .getSemanticsData();
    expect(data.hasAction(SemanticsAction.tap), isFalse);
    expect(data.hasFlag(SemanticsFlag.isEnabled), isFalse);
    handle.dispose();
  });

  testWidgets('reduced motion snaps the thumb and track to the new state', (
    tester,
  ) async {
    var value = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: BauhausDesign.lightTheme,
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => BauhausSwitch(
                value: value,
                onChanged: (next) => setState(() => value = next),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(BauhausSwitch));
    await tester.pump();
    final alignment = tester.widget<AnimatedAlign>(find.byType(AnimatedAlign));
    expect(alignment.alignment, Alignment.centerRight);
    expect(alignment.duration, Duration.zero);
    final track = tester.widget<Container>(
      find.descendant(
        of: find.byType(BauhausSwitch),
        matching: find.byWidgetPredicate(
          (w) =>
              w is Container && w.constraints?.maxHeight == switchTrackHeight,
        ),
      ),
    );
    expect(
      (track.decoration! as BoxDecoration).color,
      BauhausDesign.lightTheme.colorScheme.primary,
    );
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
