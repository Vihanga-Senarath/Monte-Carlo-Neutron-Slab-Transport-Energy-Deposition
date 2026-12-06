
import 'package:material_ui/material_ui.dart';

abstract final class AppPalette {
  // Neutrals
  static const white = Color(0xFFFFFFFF);
  static const surfaceLight = Color(0xFFF8FAFC);
  static const greyBorder = Color(0xFFCBD5E1);
  static const greyMuted = Color(0xFF64748B);
  static const inkDark = Color(0xFF0F172A);

  // Greens (primary path / nominal series)
  static const brightGreen = Color(0xFF16A34A);
  static const lightGreen = Color(0xFF86EFAC);

  // Oranges (secondary channel / highlights)
  static const brightOrange = Color(0xFFEA580C);
  static const lightOrange = Color(0xFFFDBA74);
}

@immutable
class SimulationColors extends ThemeExtension<SimulationColors> {
  const SimulationColors({
    required this.primaryPath,
    required this.primaryPathSoft,
    required this.secondaryChannel,
    required this.secondaryChannelSoft,
    required this.gridLine,
  });

  final Color primaryPath;
  final Color primaryPathSoft;
  final Color secondaryChannel;
  final Color secondaryChannelSoft;
  final Color gridLine;

  static const light = SimulationColors(
    primaryPath: AppPalette.brightGreen,
    primaryPathSoft: AppPalette.lightGreen,
    secondaryChannel: AppPalette.brightOrange,
    secondaryChannelSoft: AppPalette.lightOrange,
    gridLine: AppPalette.greyBorder,
  );

  @override
  SimulationColors copyWith({
    Color? primaryPath,
    Color? primaryPathSoft,
    Color? secondaryChannel,
    Color? secondaryChannelSoft,
    Color? gridLine,
  }) {
    return SimulationColors(
      primaryPath: primaryPath ?? this.primaryPath,
      primaryPathSoft: primaryPathSoft ?? this.primaryPathSoft,
      secondaryChannel: secondaryChannel ?? this.secondaryChannel,
      secondaryChannelSoft: secondaryChannelSoft ?? this.secondaryChannel,
      gridLine: gridLine ?? this.gridLine,
    );
  }

  @override
  SimulationColors lerp(ThemeExtension<SimulationColors>? other, double t) {
    if (other is! SimulationColors) return this;
    return SimulationColors(
      primaryPath: Color.lerp(primaryPath, other.primaryPath, t)!,
      primaryPathSoft: Color.lerp(primaryPathSoft, other.primaryPathSoft, t)!,
      secondaryChannel: Color.lerp(
        secondaryChannel,
        other.secondaryChannel,
        t,
      )!,
      secondaryChannelSoft: Color.lerp(
        secondaryChannelSoft,
        other.secondaryChannelSoft,
        t,
      )!,
      gridLine: Color.lerp(gridLine, other.gridLine, t)!,
    );
  }
}
