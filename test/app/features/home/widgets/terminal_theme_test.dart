import 'package:carenest/app/features/home/widgets/login_theme.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('shared terminal theme uses exact dark tokens from DESIGN.md', () {
    final scheme = TerminalTheme.themeData.colorScheme;

    expect(TerminalTheme.bg, const Color(0xFF0E0E0E));
    expect(TerminalTheme.panel, const Color(0xFF171717));
    expect(TerminalTheme.card, const Color(0xFF1F1F1F));
    expect(TerminalTheme.line, const Color(0xFF333333));
    expect(TerminalTheme.lime, const Color(0xFFCCFF00));
    expect(TerminalTheme.cobalt, const Color(0xFF2550EB));
    expect(TerminalTheme.orange, const Color(0xFFFF4D00));
    expect(TerminalTheme.text, const Color(0xFFF2F2F2));
    expect(TerminalTheme.muted, const Color(0xFFA3A3A3));
    expect(scheme.primaryContainer, const Color(0xFF283500));
    expect(scheme.surfaceContainer, const Color(0xFF1F1F1F));
  });

  test('shared terminal theme uses exact light tokens from DESIGN.md', () {
    final theme = TerminalTheme.lightThemeData;
    final scheme = theme.colorScheme;

    expect(scheme.primary, const Color(0xFF3F5400));
    expect(scheme.onPrimary, const Color(0xFFFFFFFF));
    expect(scheme.primaryContainer, const Color(0xFFCCFF00));
    expect(scheme.onPrimaryContainer, const Color(0xFF111111));
    expect(scheme.secondary, const Color(0xFF1A49E5));
    expect(scheme.tertiary, const Color(0xFFAE3200));
    expect(scheme.error, const Color(0xFFBA1724));
    expect(theme.scaffoldBackgroundColor, const Color(0xFFF5F5F0));
    expect(scheme.surface, const Color(0xFFFFFFFF));
    expect(scheme.surfaceContainer, const Color(0xFFE6E6DF));
    expect(scheme.onSurface, const Color(0xFF111111));
    expect(scheme.onSurfaceVariant, const Color(0xFF3F3F46));
    expect(scheme.outline, const Color(0xFF18181B));
  });

  test('login theme snapshot preserves previous light tokens', () {
    expect(LoginTheme.lightBg, const Color(0xFFF5F5F3));
    expect(LoginTheme.lightCard, const Color(0xFFEBEBE8));
    expect(LoginTheme.lightLine, const Color(0xFFD8D8D4));
    expect(LoginTheme.lightMuted, const Color(0xFF5C5C58));
  });

  test('shared typography matches DESIGN.md roles', () {
    final textTheme = TerminalTheme.themeData.textTheme;

    expect(textTheme.displayLarge?.fontSize, 36);
    expect(textTheme.displayLarge?.fontWeight, FontWeight.w800);
    expect(textTheme.displayMedium?.fontSize, 24);
    expect(textTheme.headlineLarge?.fontSize, 16);
    expect(textTheme.bodyMedium?.fontSize, 14);
    expect(textTheme.bodyMedium?.fontWeight, FontWeight.w600);
    expect(textTheme.bodySmall?.fontSize, 12);
    expect(textTheme.labelSmall?.fontSize, 12);
    expect(textTheme.labelSmall?.letterSpacing, 0.6);
  });
}
