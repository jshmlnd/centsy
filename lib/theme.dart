import 'package:material_ui/material_ui.dart';

// Salapi: banknote security print. Paper and ink carry the shell; the peso
// denomination colours carry categories, data and state.

const kPaper = Color(0xFFF7F3EA);
const kPaperDeep = Color(0xFFF1ECE0);
const kPaperLift = Color(0xFFFBF8F2);
const kNoteGround = Color(0xFFEEF3F6);
const kInk = Color(0xFF14213D);
const kInkSoft = Color(0xFF4A5468);
const kRule = Color(0xFFD9D2C2);

/// Paper-toned text and rules on the ink stage (scan).
const kPaperMuted = Color(0xC8F7F3EA);
const kPaperFaint = Color(0x4DF7F3EA);
const kIndicator = Color(0xFFDCE6EF);

// Denomination colours.
const kOrange = Color(0xFFE4572E);
const kRed = Color(0xFFC0392B);
const kViolet = Color(0xFF6C4AB6);
const kGreen = Color(0xFF2E8B57);
const kGold = Color(0xFFD4A017);
const kBlue = Color(0xFF1F6FB2);

/// Text-safe variants on paper (4.5:1 or better).
const kIncomeText = Color(0xFF1E6B43);
const kWarnText = Color(0xFF8A6400);

/// Category colours offered in the picker: the six denominations plus four
/// deeper print inks for the long tail.
const kCategoryPalette = <int>[
  0xFFE4572E, 0xFFC0392B, 0xFF6C4AB6, 0xFF2E8B57, 0xFFD4A017, //
  0xFF1F6FB2, 0xFF1B8A8F, 0xFFA23B72, 0xFF8C5A2B, 0xFF6B7A2E, //
  0xFF5B6474,
];

/// The one motion constant for state changes.
const kMotion = Duration(milliseconds: 400);
const kMotionCurve = Curves.easeOutCubic;

const kFigureFamily = 'NotoSerifDisplay';

/// Engraved figures: the display serif with lining, tabular numerals.
TextStyle figures(double size, {double weight = 800, Color? color}) =>
    TextStyle(
      fontFamily: kFigureFamily,
      fontSize: size,
      fontWeight: FontWeight.values[((weight / 100).round() - 1).clamp(0, 8)],
      fontVariations: [FontVariation('wght', weight)],
      fontFeatures: const [
        FontFeature.tabularFigures(),
        FontFeature.liningFigures(),
      ],
      color: color,
      height: 1.05,
      letterSpacing: -0.2,
    );

TextStyle _display(double size, double weight) => TextStyle(
  fontFamily: kFigureFamily,
  fontSize: size,
  fontWeight: FontWeight.values[((weight / 100).round() - 1).clamp(0, 8)],
  fontVariations: [FontVariation('wght', weight)],
  color: kInk,
);

const _scheme = ColorScheme(
  brightness: Brightness.light,
  primary: kInk,
  onPrimary: kPaper,
  primaryContainer: kIndicator,
  onPrimaryContainer: kInk,
  secondary: kBlue,
  onSecondary: Colors.white,
  secondaryContainer: kIndicator,
  onSecondaryContainer: kInk,
  tertiary: kRed,
  onTertiary: Colors.white,
  error: kRed,
  onError: Colors.white,
  surface: kPaper,
  onSurface: kInk,
  onSurfaceVariant: kInkSoft,
  outline: Color(0xFF8A8F99),
  outlineVariant: kRule,
  surfaceContainerLowest: kPaperLift,
  surfaceContainerLow: Color(0xFFF4EFE4),
  surfaceContainer: kPaperDeep,
  surfaceContainerHigh: Color(0xFFECE6D8),
  surfaceContainerHighest: Color(0xFFE6DFCF),
  inverseSurface: kInk,
  onInverseSurface: kPaper,
  inversePrimary: kIndicator,
  shadow: Colors.black,
  scrim: Colors.black,
);

final ThemeData appTheme = () {
  final base = ThemeData(useMaterial3: true, colorScheme: _scheme);
  final text = base.textTheme
      .apply(bodyColor: kInk, displayColor: kInk)
      .copyWith(
        displayLarge: _display(52, 800),
        displayMedium: _display(42, 800),
        displaySmall: _display(34, 700),
        headlineLarge: _display(30, 700),
        headlineMedium: _display(26, 700),
        headlineSmall: _display(22, 700),
        titleLarge: _display(20, 700),
      );
  const stadium = StadiumBorder();
  return base.copyWith(
    scaffoldBackgroundColor: kPaper,
    textTheme: text,
    appBarTheme: AppBarTheme(
      backgroundColor: kPaper,
      foregroundColor: kInk,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: _display(22, 700),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: kPaperDeep,
      indicatorColor: kIndicator,
      elevation: 0,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontSize: 12,
          color: kInk,
          fontWeight: s.contains(WidgetState.selected)
              ? FontWeight.w600
              : FontWeight.w400,
        ),
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: kBlue,
      foregroundColor: Colors.white,
      elevation: 2,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: kInk,
        foregroundColor: kPaper,
        shape: stadium,
        minimumSize: const Size(64, 52),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: kInk,
        side: const BorderSide(color: kInk),
        shape: stadium,
        minimumSize: const Size(64, 52),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: kBlue,
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
    cardTheme: CardThemeData(
      color: kPaperLift,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: kRule),
      ),
    ),
    dividerTheme: const DividerThemeData(color: kRule, thickness: 1, space: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: kPaperLift,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: kRule),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: kRule),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: kInk, width: 1.5),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: kPaperLift,
      selectedColor: kIndicator,
      side: const BorderSide(color: kRule),
      shape: stadium,
      labelStyle: const TextStyle(color: kInk, fontSize: 14),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: kInk,
      contentTextStyle: TextStyle(color: kPaper),
      behavior: SnackBarBehavior.floating,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: kPaper,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      titleTextStyle: _display(22, 700),
    ),
    bottomSheetTheme: const BottomSheetThemeData(backgroundColor: kPaper),
    listTileTheme: const ListTileThemeData(iconColor: kInk),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: kInk),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: kInk,
      selectionColor: kIndicator,
      selectionHandleColor: kBlue,
    ),
  );
}();
