import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:flutter/material.dart';

/// The single source of truth for app theming.
///
/// Both modes are the Dark Kinetic Terminal system ([TerminalTheme]): the dark
/// obsidian default and its light-surface variant. See DESIGN.md.
class AppTheme {
  static ThemeData get lightTheme => TerminalTheme.lightThemeData;
  static ThemeData get darkTheme => TerminalTheme.themeData;
}
