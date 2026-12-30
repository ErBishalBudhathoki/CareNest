import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:google_fonts/google_fonts.dart';

/// "Dark Kinetic Terminal" design tokens — the app-wide theme (imported from
/// the Stitch concept screen). Sharp corners, near-black surfaces, acid lime
/// as the primary accent, cobalt for info, orange for alerts/active sessions,
/// red for errors. See DESIGN.md for the full design-system spec.
class TerminalTheme {
  TerminalTheme._();

  static const Color bg = Color(0xFF0E0E0E);
  static const Color panel = Color(0xFF171717);
  static const Color card = Color(0xFF1F1F1F);
  static const Color darkPrimaryContainer = Color(0xFF283500);
  static const Color line = Color(0xFF333333);
  static const Color lime = Color(0xFFCCFF00);
  static const Color cobalt = Color(0xFF2550EB);
  static const Color orange = Color(0xFFFF4D00);
  static const Color red = Color(0xFFFF4D4D);
  static const Color text = Color(0xFFF2F2F2);
  static const Color muted = Color(0xFFA3A3A3);
  static const Color white = Color(0xFFFFFFFF);

  // Light-mode semantic tokens from DESIGN.md.
  static const Color lightPrimary = Color(0xFF3F5400);
  static const Color lightSecondary = Color(0xFF1A49E5);
  static const Color lightTertiary = Color(0xFFAE3200);
  static const Color lightError = Color(0xFFBA1724);
  static const Color lightBg = Color(0xFFF5F5F0);
  static const Color lightPanel = Color(0xFFFFFFFF);
  static const Color lightCard = Color(0xFFE6E6DF);
  static const Color lightLine = Color(0xFF18181B);
  static const Color lightInk = Color(0xFF111111);
  static const Color lightMuted = Color(0xFF3F3F46);

  // Motion tokens (spec: mechanical, hardware-like transitions).
  static const Duration keyPress = Duration(milliseconds: 80);
  static const Duration hudEnter = Duration(milliseconds: 320);
  static const Curve hudCurve = Cubic(0.2, 0, 0, 1);
  static const Duration ledBlink = Duration(milliseconds: 900);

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
  static const Color error = red;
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
    FontStyle? fontStyle,
    TextDecoration? decoration,
  }) => GoogleFonts.archivo(
    fontSize: size,
    fontWeight: weight,
    color: color,
    letterSpacing: letterSpacing,
    height: height,
  ).copyWith(fontStyle: fontStyle, decoration: decoration);

  /// JetBrains Mono — labels, chips, timers and body copy.
  static TextStyle mono({
    double size = 12,
    FontWeight weight = FontWeight.w700,
    Color color = text,
    double? letterSpacing,
    double? height,
    FontStyle? fontStyle,
    TextDecoration? decoration,
  }) => GoogleFonts.jetBrainsMono(
    fontSize: size,
    fontWeight: weight,
    color: color,
    letterSpacing: letterSpacing,
    height: height,
  ).copyWith(fontStyle: fontStyle, decoration: decoration);

  /// Drop-in replacement for `BauhausDesign.getTextTheme(context)` on terminal
  /// screens: same scale, Archivo headings + JetBrains Mono body/labels, with
  /// foreground colours taken from the ambient theme so light mode stays
  /// readable.
  static TextTheme textTheme(BuildContext context) =>
      textThemeFrom(Theme.of(context).colorScheme);

  /// Same as [textTheme] but keyed off a [ColorScheme], for use before a
  /// context exists (used by [themeData] and [lightThemeData]).
  static TextTheme textThemeFrom(ColorScheme scheme) {
    final fg = scheme.onSurface;
    final mut = scheme.onSurfaceVariant;
    return TextTheme(
      displayLarge: display(
        size: 36,
        weight: FontWeight.w800,
        letterSpacing: -0.5,
        height: 40 / 36,
        color: fg,
      ),
      displayMedium: display(
        size: 24,
        weight: FontWeight.w800,
        letterSpacing: -0.3,
        height: 28 / 24,
        color: fg,
      ),
      displaySmall: display(
        size: 20,
        weight: FontWeight.w700,
        height: 24 / 20,
        color: fg,
      ),
      headlineLarge: display(
        size: 16,
        weight: FontWeight.w700,
        height: 20 / 16,
        color: fg,
      ),
      headlineMedium: display(
        size: 14,
        weight: FontWeight.w600,
        height: 20 / 14,
        color: fg,
      ),
      headlineSmall: display(
        size: 12,
        weight: FontWeight.w500,
        height: 18 / 12,
        color: fg,
      ),
      titleLarge: display(
        size: 20,
        weight: FontWeight.w700,
        height: 24 / 20,
        color: fg,
      ),
      titleMedium: display(
        size: 16,
        weight: FontWeight.w700,
        height: 20 / 16,
        color: fg,
      ),
      titleSmall: display(
        size: 14,
        weight: FontWeight.w600,
        height: 20 / 14,
        color: fg,
      ),
      bodyLarge: display(
        size: 14,
        weight: FontWeight.w600,
        height: 20 / 14,
        color: fg,
      ),
      bodyMedium: display(
        size: 14,
        weight: FontWeight.w600,
        height: 20 / 14,
        color: fg,
      ),
      bodySmall: display(
        size: 12,
        weight: FontWeight.w500,
        height: 18 / 12,
        color: mut,
      ),
      labelLarge: mono(
        size: 12,
        weight: FontWeight.w700,
        height: 16 / 12,
        color: fg,
      ),
      labelMedium: mono(
        size: 12,
        weight: FontWeight.w700,
        letterSpacing: 0.6,
        height: 14 / 12,
        color: fg,
      ),
      labelSmall: mono(
        size: 12,
        weight: FontWeight.w700,
        letterSpacing: 0.6,
        height: 14 / 12,
        color: mut,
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
    color: color ?? Theme.of(context).colorScheme.onSurface,
  );

  static BoxDecoration panelDecoration({
    Color border = line,
    double width = 1,
  }) => BoxDecoration(
    color: panel,
    border: Border.all(color: border, width: width),
  );

  static BoxDecoration tileDecoration({Color border = line}) => BoxDecoration(
    color: panel,
    border: Border.all(color: border, width: 1),
  );

  static const ColorScheme _darkScheme = ColorScheme.dark(
    primary: lime,
    onPrimary: bg,
    primaryContainer: darkPrimaryContainer,
    onPrimaryContainer: lime,
    secondary: cobalt,
    onSecondary: white,
    secondaryContainer: card,
    onSecondaryContainer: text,
    tertiary: orange,
    onTertiary: bg,
    tertiaryContainer: card,
    onTertiaryContainer: orange,
    error: red,
    onError: bg,
    errorContainer: card,
    onErrorContainer: red,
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
    surfaceContainer: card,
    surfaceContainerHigh: card,
    surfaceContainerHighest: card,
  );

  static const ColorScheme _lightScheme = ColorScheme.light(
    primary: lightPrimary,
    onPrimary: white,
    primaryContainer: lime,
    onPrimaryContainer: lightInk,
    secondary: lightSecondary,
    onSecondary: white,
    secondaryContainer: lightCard,
    onSecondaryContainer: lightInk,
    tertiary: lightTertiary,
    onTertiary: white,
    tertiaryContainer: lightCard,
    onTertiaryContainer: lightInk,
    error: lightError,
    onError: white,
    errorContainer: lightCard,
    onErrorContainer: lightError,
    surface: lightPanel,
    onSurface: lightInk,
    onSurfaceVariant: lightMuted,
    outline: lightLine,
    outlineVariant: lightLine,
    shadow: Color(0x33000000),
    scrim: Color(0xFF000000),
    inverseSurface: lightInk,
    onInverseSurface: white,
    inversePrimary: lightPrimary,
    surfaceTint: lightPrimary,
    surfaceContainerLowest: lightBg,
    surfaceContainerLow: lightPanel,
    surfaceContainer: lightCard,
    surfaceContainerHigh: lightCard,
    surfaceContainerHighest: lightCard,
  );

  /// Terminal theme for the current brightness: dark obsidian by default,
  /// light-surface variant of the same language when the app runs light.
  static ThemeData ambient(BuildContext context) =>
      Theme.of(context).brightness == Brightness.light
      ? lightThemeData
      : themeData;

  static bool isLight(BuildContext context) =>
      Theme.of(context).brightness == Brightness.light;

  static Color bgFor(BuildContext context) => isLight(context) ? lightBg : bg;
  static Color panelFor(BuildContext context) =>
      isLight(context) ? lightPanel : panel;
  static Color cardFor(BuildContext context) =>
      isLight(context) ? lightCard : card;
  static Color lineFor(BuildContext context) =>
      isLight(context) ? lightLine : line;
  static Color textFor(BuildContext context) =>
      isLight(context) ? lightInk : text;
  static Color mutedFor(BuildContext context) =>
      isLight(context) ? lightMuted : muted;
  static Color primaryFor(BuildContext context) =>
      isLight(context) ? lightPrimary : lime;
  static Color onPrimaryFor(BuildContext context) =>
      isLight(context) ? white : bg;
  static Color primaryContainerFor(BuildContext context) =>
      isLight(context) ? lime : darkPrimaryContainer;
  static Color onPrimaryContainerFor(BuildContext context) =>
      isLight(context) ? lightInk : lime;
  static Color secondaryFor(BuildContext context) =>
      isLight(context) ? lightSecondary : cobalt;
  static Color tertiaryFor(BuildContext context) =>
      isLight(context) ? lightTertiary : orange;
  static Color errorFor(BuildContext context) =>
      isLight(context) ? lightError : red;

  // Semantic aliases so migrated screens keep their token intent in both
  // modes: success/info/accent/warning/tertiary resolve through the same
  // dual-mode palette rather than baking in the dark-only constants.
  static Color successFor(BuildContext context) => primaryFor(context);
  static Color warningFor(BuildContext context) => tertiaryFor(context);
  static Color accentFor(BuildContext context) => tertiaryFor(context);
  static Color infoFor(BuildContext context) => secondaryFor(context);
  static Color neutralFor(BuildContext context) => mutedFor(context);

  static BoxDecoration panelDecorationFor(
    BuildContext context, {
    Color? border,
    double width = 1,
  }) => BoxDecoration(
    color: panelFor(context),
    border: Border.all(color: border ?? lineFor(context), width: width),
  );

  static BoxDecoration tileDecorationFor(
    BuildContext context, {
    Color? border,
  }) => BoxDecoration(
    color: cardFor(context),
    border: Border.all(color: border ?? lineFor(context), width: 1),
  );

  /// Dark Kinetic Terminal (spec default): obsidian surfaces, acid-lime
  /// telemetry accents.
  static ThemeData get themeData => _themeFor(_darkScheme, dark: true);

  /// Light variant of the terminal language: same sharp 0px modules, borders
  /// and typography on light surfaces so the Light/Dark/System setting keeps
  /// working without leaving the design system.
  static ThemeData get lightThemeData => _themeFor(_lightScheme, dark: false);

  static ThemeData _themeFor(ColorScheme scheme, {required bool dark}) {
    final accent = scheme.primary;
    final onAccent = scheme.onPrimary;
    final surface = scheme.surface;
    final ink = scheme.onSurface;
    final mut = scheme.onSurfaceVariant;
    final stroke = scheme.outline;
    final scaffoldBg = scheme.surfaceContainerLowest;
    final appBarBg = dark ? lime : lightPanel;
    final appBarFg = dark ? bg : lightInk;
    final inverted = dark ? text : lightInk;

    const sharp = RoundedRectangleBorder(borderRadius: BorderRadius.zero);
    OutlineInputBorder outline(Color color, [double width = 1.5]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: color, width: width),
        );

    final base = ThemeData(
      useMaterial3: true,
      brightness: dark ? Brightness.dark : Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffoldBg,
      canvasColor: scaffoldBg,
      fontFamily: 'Archivo',
      splashFactory: InkRipple.splashFactory,
      visualDensity: VisualDensity.standard,
    );

    return base.copyWith(
      textTheme: textThemeFrom(scheme),
      iconTheme: IconThemeData(color: ink),
      appBarTheme: AppBarTheme(
        backgroundColor: appBarBg,
        foregroundColor: appBarFg,
        elevation: 0,
        centerTitle: true,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        systemOverlayStyle: dark
            ? SystemUiOverlayStyle.dark
            : SystemUiOverlayStyle.dark,
        shape: Border(bottom: BorderSide(color: stroke, width: 2)),
        titleTextStyle: display(
          size: 20,
          weight: FontWeight.w800,
          color: appBarFg,
        ),
        iconTheme: IconThemeData(color: appBarFg),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: onAccent,
          disabledBackgroundColor: stroke,
          disabledForegroundColor: mut,
          shape: sharp,
          textStyle: mono(size: 12, weight: FontWeight.w700, color: onAccent),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: onAccent,
          elevation: 0,
          shape: sharp,
          textStyle: mono(size: 12, weight: FontWeight.w700, color: onAccent),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: accent,
          side: BorderSide(color: accent, width: 1.5),
          shape: sharp,
          textStyle: mono(size: 12, weight: FontWeight.w700, color: accent),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accent,
          shape: sharp,
          textStyle: mono(size: 12, weight: FontWeight.w700, color: accent),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: ink),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        labelStyle: mono(size: 12, weight: FontWeight.w500, color: mut),
        floatingLabelStyle: mono(
          size: 12,
          weight: FontWeight.w700,
          color: accent,
        ),
        hintStyle: mono(size: 12, weight: FontWeight.w500, color: mut),
        prefixIconColor: mut,
        suffixIconColor: mut,
        iconColor: mut,
        errorStyle: mono(
          size: 11,
          weight: FontWeight.w600,
          color: scheme.error,
        ),
        border: outline(stroke),
        enabledBorder: outline(stroke),
        focusedBorder: outline(accent, 2),
        errorBorder: outline(scheme.error),
        focusedErrorBorder: outline(scheme.error, 2),
        disabledBorder: outline(stroke),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: accent, width: 1.5),
        ),
        titleTextStyle: display(size: 18, weight: FontWeight.w800, color: ink),
        contentTextStyle: mono(
          size: 12,
          weight: FontWeight.w500,
          color: ink,
          height: 1.45,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: surface,
        shape: sharp,
      ),
      cardTheme: CardThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: stroke),
        ),
      ),
      dividerTheme: DividerThemeData(color: stroke, thickness: 1, space: 1),
      listTileTheme: ListTileThemeData(
        textColor: ink,
        iconColor: mut,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: stroke),
        ),
        titleTextStyle: mono(size: 12, weight: FontWeight.w700, color: ink),
        subtitleTextStyle: mono(size: 11, weight: FontWeight.w500, color: mut),
      ),
      snackBarTheme: SnackBarThemeData(
        elevation: 0,
        backgroundColor: inverted,
        contentTextStyle: mono(
          size: 12,
          weight: FontWeight.w600,
          color: dark ? bg : white,
        ),
        actionTextColor: cobalt,
        behavior: SnackBarBehavior.floating,
        shape: sharp,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: dark ? bg : lightInk,
        unselectedLabelColor: dark ? text : lightInk,
        indicatorColor: lime,
        dividerColor: stroke,
        labelStyle: mono(
          size: 12,
          weight: FontWeight.w700,
          color: dark ? bg : lightInk,
        ),
        unselectedLabelStyle: mono(
          size: 12,
          weight: FontWeight.w600,
          color: dark ? text : lightInk,
        ),
        indicator: const BoxDecoration(color: lime),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: accent,
        linearTrackColor: stroke,
        circularTrackColor: stroke,
      ),
      checkboxTheme: CheckboxThemeData(
        side: BorderSide(color: mut, width: 1.5),
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? accent
              : Colors.transparent,
        ),
        checkColor: WidgetStatePropertyAll(onAccent),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? accent : mut,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: dark ? card : lightCard,
        selectedColor: lime,
        disabledColor: stroke,
        side: BorderSide(color: stroke),
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        labelStyle: mono(size: 11, weight: FontWeight.w700, color: ink),
        secondaryLabelStyle: mono(
          size: 11,
          weight: FontWeight.w700,
          color: lightInk,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: accent,
        foregroundColor: onAccent,
        shape: sharp,
        elevation: 0,
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        textStyle: mono(size: 12, weight: FontWeight.w600, color: ink),
        menuStyle: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(surface),
          shape: const WidgetStatePropertyAll(sharp),
          side: WidgetStatePropertyAll(BorderSide(color: stroke)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: stroke),
        ),
        textStyle: mono(size: 12, weight: FontWeight.w600, color: ink),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(color: inverted),
        textStyle: mono(
          size: 11,
          weight: FontWeight.w600,
          color: dark ? bg : white,
        ),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: accent,
        selectionColor: stroke,
        selectionHandleColor: accent,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? (dark ? bg : lightInk)
              : mut,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? accent : stroke,
        ),
        trackOutlineColor: WidgetStatePropertyAll(stroke),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: accent,
        inactiveTrackColor: stroke,
        thumbColor: accent,
        overlayColor: accent.withValues(alpha: 0.16),
        trackHeight: 6,
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: stroke),
        ),
        headerBackgroundColor: lime,
        headerForegroundColor: lightInk,
        dayForegroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? lightInk
              : (dark ? text : lightInk),
        ),
        dayBackgroundColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? lime : Colors.transparent,
        ),
        todayForegroundColor: const WidgetStatePropertyAll(lime),
        todayBorder: const BorderSide(color: lime),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: stroke),
        ),
        dialBackgroundColor: dark ? card : lightCard,
        dialHandColor: accent,
        hourMinuteColor: dark ? card : lightCard,
      ),
    );
  }

  static TerminalThemeContext forContext(BuildContext context) =>
      TerminalThemeContext(context);
}

/// Context-aware facade for screens that need the same terminal API in both
/// light and dark modes. Colors and default text styles resolve from the
/// active [ThemeData], while the API remains familiar to existing screens.
class TerminalThemeContext {
  const TerminalThemeContext(this.context);

  final BuildContext context;

  bool get isLight => TerminalTheme.isLight(context);
  ThemeData get ambient => TerminalTheme.ambient(context);
  Duration get keyPress => TerminalTheme.keyPress;
  Duration get hudEnter => TerminalTheme.hudEnter;
  Curve get hudCurve => TerminalTheme.hudCurve;
  Duration get ledBlink => TerminalTheme.ledBlink;
  Color get bg => TerminalTheme.bgFor(context);
  Color get panel => TerminalTheme.panelFor(context);
  Color get card => TerminalTheme.cardFor(context);
  Color get line => TerminalTheme.lineFor(context);
  Color get text => TerminalTheme.textFor(context);
  Color get textDark => isLight ? TerminalTheme.lightInk : bg;
  Color get textLight => text;
  Color get muted => TerminalTheme.mutedFor(context);
  Color get lime => TerminalTheme.primaryFor(context);
  Color get accentLime => TerminalTheme.lime;
  Color get cobalt => TerminalTheme.secondaryFor(context);
  Color get orange => TerminalTheme.tertiaryFor(context);
  Color get error => TerminalTheme.errorFor(context);
  Color get white => TerminalTheme.white;
  Color get background => bg;
  Color get backgroundLight => bg;
  Color get surfaceOffWhite => card;
  Color get surfaceWhite => panel;
  Color get surfaceLight => panel;
  Color get surfaceDim => card;
  Color get neoInk => bg;
  Color get outlineVariant => line;
  Color get primary => lime;
  Color get primaryContainer => TerminalTheme.primaryContainerFor(context);
  Color get onPrimary => TerminalTheme.onPrimaryFor(context);
  Color get onPrimaryContainer => TerminalTheme.onPrimaryContainerFor(context);
  Color get secondary => cobalt;
  Color get secondaryDeep => cobalt;
  Color get tertiary => orange;
  Color get warning => orange;
  Color get success => lime;
  Color get accent => orange;
  Color get info => cobalt;
  Color get neutral => muted;

  double get space1 => 4;
  double get space2 => 8;
  double get space3 => 12;
  double get space4 => 16;
  double get space6 => 24;

  TextStyle display({
    double size = 16,
    FontWeight weight = FontWeight.w800,
    Color? color,
    double? letterSpacing,
    double? height,
    FontStyle? fontStyle,
    TextDecoration? decoration,
  }) => TerminalTheme.display(
    size: size,
    weight: weight,
    color: color ?? text,
    letterSpacing: letterSpacing,
    height: height,
    fontStyle: fontStyle,
    decoration: decoration,
  );

  TextStyle mono({
    double size = 12,
    FontWeight weight = FontWeight.w700,
    Color? color,
    double? letterSpacing,
    double? height,
    FontStyle? fontStyle,
    TextDecoration? decoration,
  }) => TerminalTheme.mono(
    size: size,
    weight: weight,
    color: color ?? text,
    letterSpacing: letterSpacing,
    height: height,
    fontStyle: fontStyle,
    decoration: decoration,
  );

  TextTheme textTheme(BuildContext context) => TerminalTheme.textTheme(context);

  TextStyle neoMonoStyle(
    BuildContext context, {
    Color? color,
    double fontSize = 12,
    FontWeight fontWeight = FontWeight.w600,
    double letterSpacing = 0,
  }) => TerminalTheme.neoMonoStyle(
    context,
    color: color,
    fontSize: fontSize,
    fontWeight: fontWeight,
    letterSpacing: letterSpacing,
  );

  BoxDecoration panelDecoration({Color? border, double width = 1}) =>
      TerminalTheme.panelDecorationFor(context, border: border, width: width);

  BoxDecoration tileDecoration({Color? border}) =>
      TerminalTheme.tileDecorationFor(context, border: border);
}
