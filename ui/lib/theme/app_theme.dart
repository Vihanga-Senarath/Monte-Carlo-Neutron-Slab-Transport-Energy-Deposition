import 'package:material_ui/material_ui.dart';
import 'package:ui/app_palette.dart';

ThemeData buildAppTheme() {
  final colorScheme = ColorScheme.fromSeed(
    seedColor: AppPalette.brightGreen,
    brightness: Brightness.light,
    surface: AppPalette.white,
    onSurface: AppPalette.inkDark,
    primary: AppPalette.brightGreen,
    secondary: AppPalette.brightOrange,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: AppPalette.surfaceLight,
    extensions: const [SimulationColors.light],
  );
}
