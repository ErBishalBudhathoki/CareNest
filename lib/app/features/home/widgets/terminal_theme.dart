import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// "Dark Kinetic Terminal" design tokens — the employee dashboard theme
/// (imported from the Stitch concept screen). Sharp corners, near-black
/// surfaces, acid lime as the primary accent, cobalt for info, orange for
/// alerts/active sessions.
class TerminalTheme {
  TerminalTheme._();

  static const Color bg = Color(0xFF0E0E0E);
  static const Color panel = Color(0xFF171717);
  static const Color card = Color(0xFF1F1F1F);
  static const Color line = Color(0xFF333333);
  static const Color lime = Color(0xFFCCFF00);
  static const Color cobalt = Color(0xFF2550EB);
  static const Color orange = Color(0xFFFF4D00);
  static const Color text = Color(0xFFF2F2F2);
  static const Color muted = Color(0xFFA3A3A3);

  /// Archivo — headings and client names.
  static TextStyle display({
    double size = 16,
    FontWeight weight = FontWeight.w800,
    Color color = text,
    double? letterSpacing,
    double? height,
  }) => GoogleFonts.archivo(
    fontSize: size,
    fontWeight: weight,
    color: color,
    letterSpacing: letterSpacing,
    height: height,
  );

  /// JetBrains Mono — labels, chips, timers and body copy.
  static TextStyle mono({
    double size = 12,
    FontWeight weight = FontWeight.w700,
    Color color = text,
    double? letterSpacing,
    double? height,
  }) => GoogleFonts.jetBrainsMono(
    fontSize: size,
    fontWeight: weight,
    color: color,
    letterSpacing: letterSpacing,
    height: height,
  );

  static BoxDecoration panelDecoration({Color border = line, double width = 1}) =>
      BoxDecoration(
        color: panel,
        border: Border.all(color: border, width: width),
      );

  static BoxDecoration tileDecoration({Color border = line}) => BoxDecoration(
    color: panel,
    border: Border.all(color: border, width: 1),
  );
}
