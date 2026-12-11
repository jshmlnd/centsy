import 'package:material_ui/material_ui.dart';

const kPurpleDeep = Color(0xFF2B1AA8);
const kPurple = Color(0xFF6B4BFF);
const kAmber = Color(0xFFF5A524);
const kRed = Color(0xFFE5484D);

const kGradient = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [kPurpleDeep, kPurple],
);

final ThemeData appTheme = ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(seedColor: kPurple, primary: kPurple),
  scaffoldBackgroundColor: const Color(0xFFF6F5FB),
  floatingActionButtonTheme: const FloatingActionButtonThemeData(
    backgroundColor: kPurple,
    foregroundColor: Colors.white,
  ),
  cardTheme: CardThemeData(
    color: Colors.white,
    elevation: 0,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
  ),
);
