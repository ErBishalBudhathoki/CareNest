import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:google_fonts/google_fonts.dart';

/// "Dark Kinetic Terminal" design tokens — the employee app theme (imported
/// from the Stitch concept screen). Sharp corners, near-black surfaces, acid
/// lime as the primary accent, cobalt for info, orange for alerts/active
/// sessions.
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
  static const Color white = Color(0xFFFFFFFF);

  // Token aliases matching the names used by the existing screens so their
  // palette can be swapped over without touching layout code.
  static const Color primary = lime;
  static const Color primaryBlue = cobalt;
  static const Color primaryRed = orange;
  static const Color secondary = cobalt;
  static const Color secondaryDeep = cobalt;
  static const Color info = cobalt;
  static const Color success = lime;
  static const Color warning = orange;
  static const Color error = orange;
  static const Color accent = orange;
  static const Color tertiary = orange;
  static const Color neutral = muted;
  static const Color textDark = bg;
  static const Color textLight = text;
  static const Color surfaceOffWhite = card;
  static const Color surfaceWhite = panel;
  static const Color surfaceLight = panel;
  static const Color surfaceDim = card;
  static const Color backgroundLight = bg;
  static const Color background = bg;
  static const Color neoInk = bg;
  static const Color outlineVariant = line;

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

  /// Drop-in replacement for `BauhausDesign.getTextTheme(context)` on terminal
  /// screens: same scale, Archivo headings + JetBrains Mono body/labels.
  static TextTheme textTheme(BuildContext context) {
    final base = Theme.of(context).textTheme;
    return base.copyWith(
      displayLarge: display(
        size: 56,
        weight: FontWeight.w800,
        letterSpacing: -0.56,
        height: 60 / 56,
      ),
      displayMedium: display(
        size: 36,
        weight: FontWeight.w800,
        letterSpacing: -1.08,
        height: 40 / 36,
      ),
      displaySmall: display(
        size: 28,
        weight: FontWeight.w700,
        letterSpacing: -0.56,
        height: 32 / 28,
      ),
      headlineLarge: display(
        size: 40,
        weight: FontWeight.w700,
        letterSpacing: -1.2,
        height: 44 / 40,
      ),
      headlineMedium: display(
        size: 28,
        weight: FontWeight.w700,
        letterSpacing: -0.56,
        height: 32 / 28,
      ),
      headlineSmall: display(
        size: 24,
        weight: FontWeight.w700,
        letterSpacing: -0.24,
        height: 28 / 24,
      ),
      titleLarge: display(size: 20, weight: FontWeight.w700, height: 24 / 20),
      titleMedium: display(size: 16, weight: FontWeight.w700, height: 20 / 16),
      titleSmall: display(size: 14, weight: FontWeight.w700, height: 18 / 14),
      bodyLarge: mono(
        size: 16,
        weight: FontWeight.w400,
        letterSpacing: -0.16,
        height: 24 / 16,
      ),
      bodyMedium: mono(size: 14, weight: FontWeight.w400, height: 20 / 14),
      bodySmall: mono(size: 12, weight: FontWeight.w400, color: muted, height: 16 / 12),
      labelLarge: mono(
        size: 13,
        weight: FontWeight.w700,
        letterSpacing: 0.78,
        height: 16 / 13,
      ),
      labelMedium: mono(size: 12, weight: FontWeight.w700, height: 16 / 12),
      labelSmall: mono(
        size: 11,
        weight: FontWeight.w700,
        color: muted,
        letterSpacing: 0.88,
        height: 14 / 11,
      ),
    );
  }

  /// Drop-in replacement for `BauhausDesign.neoMonoStyle` (JetBrains Mono).
  static TextStyle neoMonoStyle(
    BuildContext context, {
    Color? color,
    double fontSize = 12,
    FontWeight fontWeight = FontWeight.w600,
    double letterSpacing = 0.0,
  }) => mono(
    size: fontSize,
    weight: fontWeight,
    letterSpacing: letterSpacing,
    color: color ?? text,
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

  /// Terminal theme applied to the employee screens.
  static ThemeData get themeData {
    const scheme = ColorScheme.dark(
      primary: lime,
      onPrimary: bg,
      primaryContainer: card,
      onPrimaryContainer: lime,
      secondary: cobalt,
      onSecondary: white,
      secondaryContainer: card,
      onSecondaryContainer: text,
      tertiary: orange,
      onTertiary: bg,
      tertiaryContainer: card,
      onTertiaryContainer: orange,
      error: orange,
      onError: bg,
      errorContainer: card,
      onErrorContainer: orange,
      surface: panel,
      onSurface: text,
      onSurfaceVariant: muted,
      outline: line,
      outlineVariant: line,
      shadow: Color(0xFF000000),
      scrim: Color(0xFF000000),
      inverseSurface: text,
      onInverseSurface: bg,
      inversePrimary: lime,
      surfaceTint: lime,
      surfaceContainerLowest: bg,
      surfaceContainerLow: panel,
      surfaceContainer: panel,
      surfaceContainerHigh: card,
      surfaceContainerHighest: card,
    );

    const sharp = RoundedRectangleBorder(borderRadius: BorderRadius.zero);
    OutlineInputBorder outline(Color color, [double width = 1.5]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: color, width: width),
        );

    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: bg,
      canvasColor: bg,
      fontFamily: 'JetBrains Mono',
      splashFactory: InkRipple.splashFactory,
      visualDensity: VisualDensity.standard,
    );
    final textTheme = textThemeFrom(base.textTheme);

    return base.copyWith(
      textTheme: textTheme,
      iconTheme: const IconThemeData(color: text),
      appBarTheme: AppBarTheme(
        backgroundColor: lime,
        foregroundColor: bg,
        elevation: 0,
        centerTitle: true,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        shape: const Border(bottom: BorderSide(color: line, width: 2)),
        titleTextStyle: display(size: 20, weight: FontWeight.w800, color: bg),
        iconTheme: const IconThemeData(color: bg),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: lime,
          foregroundColor: bg,
          disabledBackgroundColor: line,
          disabledForegroundColor: muted,
          shape: sharp,
          textStyle: mono(size: 12, weight: FontWeight.w700, color: bg),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: lime,
          foregroundColor: bg,
          elevation: 0,
          shape: sharp,
          textStyle: mono(size: 12, weight: FontWeight.w700, color: bg),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: lime,
          side: const BorderSide(color: lime, width: 1.5),
          shape: sharp,
          textStyle: mono(size: 12, weight: FontWeight.w700, color: lime),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: lime,
          shape: sharp,
          textStyle: mono(size: 12, weight: FontWeight.w700, color: lime),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: text),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: panel,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        labelStyle: mono(size: 12, weight: FontWeight.w500, color: muted),
        floatingLabelStyle: mono(size: 12, weight: FontWeight.w700, color: lime),
        hintStyle: mono(size: 12, weight: FontWeight.w500, color: muted),
        prefixIconColor: muted,
        suffixIconColor: muted,
        iconColor: muted,
        errorStyle: mono(size: 11, weight: FontWeight.w600, color: orange),
        border: outline(line),
        enabledBorder: outline(line),
        focusedBorder: outline(lime, 2),
        errorBorder: outline(orange),
        focusedErrorBorder: outline(orange, 2),
        disabledBorder: outline(line),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: panel,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: const BorderSide(color: lime, width: 1.5),
        ),
        titleTextStyle: display(size: 18, weight: FontWeight.w800),
        contentTextStyle: mono(size: 12, weight: FontWeight.w500, height: 1.45),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: panel,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: panel,
        shape: sharp,
      ),
      cardTheme: CardThemeData(
        color: panel,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: const BorderSide(color: line),
        ),
      ),
      dividerTheme: const DividerThemeData(color: line, thickness: 1, space: 1),
      listTileTheme: ListTileThemeData(
        textColor: text,
        iconColor: muted,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: const BorderSide(color: line),
        ),
        titleTextStyle: mono(size: 12, weight: FontWeight.w700, color: text),
        subtitleTextStyle: mono(size: 11, weight: FontWeight.w500, color: muted),
      ),
      snackBarTheme: SnackBarThemeData(
        elevation: 0,
        backgroundColor: text,
        contentTextStyle: mono(size: 12, weight: FontWeight.w600, color: bg),
        actionTextColor: cobalt,
        behavior: SnackBarBehavior.floating,
        shape: sharp,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: bg,
        unselectedLabelColor: text,
        indicatorColor: lime,
        dividerColor: line,
        labelStyle: mono(size: 12, weight: FontWeight.w700),
        unselectedLabelStyle: mono(size: 12, weight: FontWeight.w600),
        indicator: const BoxDecoration(color: lime),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: lime,
        linearTrackColor: line,
        circularTrackColor: line,
      ),
      checkboxTheme: CheckboxThemeData(
        side: const BorderSide(color: muted, width: 1.5),
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? lime : Colors.transparent,
        ),
        checkColor: const WidgetStatePropertyAll(bg),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? lime : muted,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: card,
        selectedColor: lime,
        disabledColor: line,
        side: const BorderSide(color: line),
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        labelStyle: mono(size: 11, weight: FontWeight.w700, color: text),
        secondaryLabelStyle: mono(size: 11, weight: FontWeight.w700, color: bg),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: lime,
        foregroundColor: bg,
        shape: sharp,
        elevation: 0,
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        textStyle: mono(size: 12, weight: FontWeight.w600, color: text),
        menuStyle: MenuStyle(
          backgroundColor: const WidgetStatePropertyAll(panel),
          shape: const WidgetStatePropertyAll(sharp),
          side: const WidgetStatePropertyAll(BorderSide(color: line)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: panel,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: const BorderSide(color: line),
        ),
        textStyle: mono(size: 12, weight: FontWeight.w600, color: text),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: const BoxDecoration(color: text),
        textStyle: mono(size: 11, weight: FontWeight.w600, color: bg),
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: lime,
        selectionColor: line,
        selectionHandleColor: lime,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? bg : muted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? lime : line,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(line),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: lime,
        inactiveTrackColor: line,
        thumbColor: lime,
        overlayColor: lime.withValues(alpha: 0.16),
        trackHeight: 6,
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: panel,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: const BorderSide(color: line),
        ),
        headerBackgroundColor: lime,
        headerForegroundColor: bg,
        dayForegroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? bg : text,
        ),
        dayBackgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? lime : Colors.transparent,
        ),
        todayForegroundColor: const WidgetStatePropertyAll(lime),
        todayBorder: const BorderSide(color: lime),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: panel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: const BorderSide(color: line),
        ),
        dialBackgroundColor: card,
        dialHandColor: lime,
        hourMinuteColor: card,
      ),
    );
  }

  /// Text theme builder usable before a context exists (used by [themeData]).
  static TextTheme textThemeFrom(TextTheme base) => base.copyWith(
    displayLarge: display(size: 56, weight: FontWeight.w800, letterSpacing: -0.56, height: 60 / 56),
    displayMedium: display(size: 36, weight: FontWeight.w800, letterSpacing: -1.08, height: 40 / 36),
    displaySmall: display(size: 28, weight: FontWeight.w700, letterSpacing: -0.56, height: 32 / 28),
    headlineLarge: display(size: 40, weight: FontWeight.w700, letterSpacing: -1.2, height: 44 / 40),
    headlineMedium: display(size: 28, weight: FontWeight.w700, letterSpacing: -0.56, height: 32 / 28),
    headlineSmall: display(size: 24, weight: FontWeight.w700, letterSpacing: -0.24, height: 28 / 24),
    titleLarge: display(size: 20, weight: FontWeight.w700, height: 24 / 20),
    titleMedium: display(size: 16, weight: FontWeight.w700, height: 20 / 16),
    titleSmall: display(size: 14, weight: FontWeight.w700, height: 18 / 14),
    bodyLarge: mono(size: 16, weight: FontWeight.w400, letterSpacing: -0.16, height: 24 / 16),
    bodyMedium: mono(size: 14, weight: FontWeight.w400, height: 20 / 14),
    bodySmall: mono(size: 12, weight: FontWeight.w400, color: muted, height: 16 / 12),
    labelLarge: mono(size: 13, weight: FontWeight.w700, letterSpacing: 0.78, height: 16 / 13),
    labelMedium: mono(size: 12, weight: FontWeight.w700, height: 16 / 12),
    labelSmall: mono(size: 11, weight: FontWeight.w700, color: muted, letterSpacing: 0.88, height: 14 / 11),
  );
}
