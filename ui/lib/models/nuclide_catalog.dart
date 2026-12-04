
import 'package:material_ui/material_ui.dart';

@immutable
class NuclideOption {
  const NuclideOption({
    required this.symbol,
    required this.name,
    required this.atomicNumber,
    required this.massNumber,
    required this.atomicMassA,
    required this.endfFilePath,
    required this.period,
    required this.group,
    this.isLanthanide = false,
    this.isActinide = false,
    this.hasEndfEvaluation = true,
  });

  final String symbol;
  final String name;
  final int atomicNumber;
  final int massNumber;
  final double atomicMassA;
  final String endfFilePath;
  final int period;
  final int group;
  final bool isLanthanide;
  final bool isActinide;
  final bool hasEndfEvaluation;

  String get label => '$symbol-$massNumber';
}

abstract final class NuclideCatalog {
  static const List<NuclideOption> entries = [
    NuclideOption(
      symbol: 'H',
      name: 'Hydrogen',
      atomicNumber: 1,
      massNumber: 1,
      atomicMassA: 1.008,
      endfFilePath: 'endf_files/n-001_H_001.endf',
      period: 1,
      group: 1,
    ),
    NuclideOption(
      symbol: 'C',
      name: 'Carbon',
      atomicNumber: 6,
      massNumber: 12,
      atomicMassA: 12.000,
      endfFilePath: 'endf_files/n-006_C_012.endf',
      period: 2,
      group: 14,
    ),
    NuclideOption(
      symbol: 'N',
      name: 'Nitrogen',
      atomicNumber: 7,
      massNumber: 14,
      atomicMassA: 14.003,
      endfFilePath: 'endf_files/n-007_N_014.endf',
      period: 2,
      group: 15,
    ),
    NuclideOption(
      symbol: 'O',
      name: 'Oxygen',
      atomicNumber: 8,
      massNumber: 16,
      atomicMassA: 15.995,
      endfFilePath: 'endf_files/n-008_O_016.endf',
      period: 2,
      group: 16,
    ),
    NuclideOption(
      symbol: 'Al',
      name: 'Aluminum',
      atomicNumber: 13,
      massNumber: 27,
      atomicMassA: 26.982,
      endfFilePath: 'endf_files/n-013_Al_027.endf',
      period: 3,
      group: 13,
    ),
    NuclideOption(
      symbol: 'Fe',
      name: 'Iron',
      atomicNumber: 26,
      massNumber: 56,
      atomicMassA: 55.935,
      endfFilePath: 'endf_files/n-026_Fe_056.endf',
      period: 4,
      group: 8,
    ),
    NuclideOption(
      symbol: 'Cu',
      name: 'Copper',
      atomicNumber: 29,
      massNumber: 63,
      atomicMassA: 62.930,
      endfFilePath: 'endf_files/n-029_Cu_063.endf',
      period: 4,
      group: 11,
    ),
    NuclideOption(
      symbol: 'Zr',
      name: 'Zirconium',
      atomicNumber: 40,
      massNumber: 90,
      atomicMassA: 89.905,
      endfFilePath: 'endf_files/n-040_Zr_090.endf',
      period: 5,
      group: 4,
    ),
    NuclideOption(
      symbol: 'Pb',
      name: 'Lead',
      atomicNumber: 82,
      massNumber: 208,
      atomicMassA: 207.977,
      endfFilePath: 'endf_files/n-082_Pb_208.endf',
      period: 6,
      group: 14,
    ),
    NuclideOption(
      symbol: 'U',
      name: 'Uranium',
      atomicNumber: 92,
      massNumber: 238,
      atomicMassA: 238.051,
      endfFilePath: 'endf_files/n-092_U_238.endf',
      period: 7,
      group: 3,
      isActinide: true,
    ),
  ];

  static NuclideOption findByPathOrDefault(String endfFilePath) {
    return entries.firstWhere(
      (item) => item.endfFilePath == endfFilePath,
      orElse: () => entries.firstWhere((item) => item.symbol == 'Fe'),
    );
  }
}
