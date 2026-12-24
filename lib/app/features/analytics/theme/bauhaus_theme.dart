import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

/// Legacy compatibility surface for the analytics-era Bauhaus theme.
///
/// The palette used to be a second, drifted source of truth (`#D02020` red,
/// `#1D55C0` blue, `#F0C520` yellow) that no longer matched
/// [BauhausDesign]. Every colour below now aliases the canonical token so the
/// app has exactly one palette.
///
/// Typography intentionally keeps Inter for these older worker screens, but
/// no longer bakes in an ink colour: `Text` merges these styles onto the
/// ambient [DefaultTextStyle], so labels follow the active light/dark theme
/// instead of painting near-black text on a dark card. Widgets that paint an
/// explicit light block (for example the status chip) must pass their own
/// colour with `copyWith`.
class BauhausTheme {
  static const Color red = TerminalTheme.error;
  static const Color blue = BauhausDesign.primaryBlue;
  static const Color yellow = TerminalTheme.primary;
  static const Color black = TerminalTheme.neutral;
  static const Color white = TerminalTheme.background;
  static const Color textDark = TerminalTheme.textDark;

  // Text Styles
  static TextStyle get headerStyle =>
      GoogleFonts.inter(fontSize: 24, fontWeight: FontWeight.w900, height: 1.2);

  static TextStyle get subHeaderStyle =>
      GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold);

  static TextStyle get bodyStyle =>
      GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600);

  static TextStyle get labelStyle => GoogleFonts.inter(
    fontSize: 12,
    fontWeight: FontWeight.bold,
    letterSpacing: 0.5,
  );

  // Layout Constants
  static const double borderWidth = BauhausDesign.neoBorderWidth;
  static const EdgeInsets blockPadding = EdgeInsets.all(BauhausDesign.space4);
  static const BorderRadius zeroRadius = BorderRadius.zero;

  /// Themed block surface. Replaces the old static `blockDecoration`, which
  /// hardcoded white and therefore stayed bright in dark mode while the ink
  /// around it switched to light-on-dark.
  static BoxDecoration blockDecorationFor(BuildContext context) =>
      BauhausDesign.neoCardDecoration(context: context);
}
