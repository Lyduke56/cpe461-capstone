import 'package:material_ui/material_ui.dart';

// Warm paper, timber, and moss. All body text stays dark against these surfaces.
const houseInk = Color(0xff343b32);
const houseMuted = Color(0xff6c6e62);
const houseGreen = Color(0xff566448);
const houseBackground = Color(0xfff3f0e8);
const houseSurface = Color(0xfffcfaf5);
const houseLine = Color(0xffded9cc);
const houseWood = Color(0xff7b6249);
const houseClay = Color(0xff895946);
const houseSand = Color(0xffe8dfce);
const houseWarning = Color(0xff845b2b);
const houseDanger = Color(0xffa13f32);

ThemeData houseTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: houseGreen).copyWith(
    primary: houseGreen,
    onPrimary: houseSurface,
    primaryContainer: const Color(0xffe4e8d9),
    onPrimaryContainer: houseInk,
    secondary: houseWood,
    secondaryContainer: houseSand,
    onSecondaryContainer: houseInk,
    tertiary: houseClay,
    surface: houseSurface,
    onSurface: houseInk,
    onSurfaceVariant: houseMuted,
    outline: const Color(0xff8a8b7c),
    outlineVariant: houseLine,
    error: houseDanger,
    errorContainer: const Color(0xfff2dfd7),
    onErrorContainer: houseDanger,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme);
  TextStyle? heading(TextStyle? style, double size) => style?.copyWith(
    fontFamily: 'Lora',
    fontSize: size,
    fontWeight: FontWeight.w400,
    letterSpacing: -.7,
    height: 1.18,
    color: houseInk,
  );
  return base.copyWith(
    scaffoldBackgroundColor: houseBackground,
    textTheme: base.textTheme.copyWith(
      headlineMedium: heading(base.textTheme.headlineMedium, 30),
      headlineSmall: heading(base.textTheme.headlineSmall, 26),
      titleLarge: base.textTheme.titleLarge?.copyWith(
        fontSize: 19,
        fontWeight: FontWeight.w500,
        letterSpacing: -.2,
      ),
      titleMedium: base.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w500,
      ),
      bodyMedium: base.textTheme.bodyMedium?.copyWith(height: 1.5),
      bodySmall: base.textTheme.bodySmall?.copyWith(height: 1.45),
      labelLarge: base.textTheme.labelLarge?.copyWith(
        fontWeight: FontWeight.w500,
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: houseBackground,
      foregroundColor: houseInk,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: 'Roboto',
        color: houseInk,
        fontSize: 17,
        fontWeight: FontWeight.w500,
        letterSpacing: .5,
      ),
    ),
    cardTheme: CardThemeData(
      color: houseSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: houseLine),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        side: const BorderSide(color: Color(0xffb7b9a9)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
        side: const WidgetStatePropertyAll(BorderSide(color: houseLine)),
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? houseGreen.withValues(alpha: .12)
              : houseSurface,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.disabled) ? houseMuted : houseInk,
        ),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: houseSurface,
      selectedColor: const Color(0xffe3e7d9),
      side: const BorderSide(color: houseLine),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      labelStyle: const TextStyle(
        fontFamily: 'Roboto',
        color: houseInk,
        fontSize: 13,
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: houseBackground,
      contentPadding: const EdgeInsets.all(16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: houseLine),
      ),
      helperStyle: const TextStyle(color: houseMuted, fontSize: 12),
      helperMaxLines: 3,
      errorMaxLines: 3,
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 76,
      backgroundColor: houseSurface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: const Color(0xffe3e7d9),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          color: states.contains(WidgetState.selected) ? houseInk : houseMuted,
          fontSize: 11,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w600
              : FontWeight.w400,
        ),
      ),
    ),
    navigationRailTheme: const NavigationRailThemeData(
      backgroundColor: houseSurface,
      indicatorColor: Color(0xffe3e7d9),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: houseGreen,
      linearTrackColor: houseSand,
    ),
    dividerTheme: const DividerThemeData(color: houseLine, thickness: 1),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: houseInk,
      contentTextStyle: const TextStyle(color: houseSurface, fontSize: 14),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}
