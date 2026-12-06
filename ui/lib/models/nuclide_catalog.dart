import 'package:material_ui/material_ui.dart';

import '../data/periodic_table_data.dart';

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
    this.hasEndfEvaluation = false,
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
  static const Map<int, ({int massNumber, double atomicMassA, String path})>
  _knownEndfEvaluations = {
    1: (massNumber: 1, atomicMassA: 1.008, path: 'endf_files/n-001_H_001.endf'),
    6: (
      massNumber: 12,
      atomicMassA: 12.000,
      path: 'endf_files/n-006_C_012.endf',
    ),
    7: (
      massNumber: 14,
      atomicMassA: 14.003,
      path: 'endf_files/n-007_N_014.endf',
    ),
    8: (
      massNumber: 16,
      atomicMassA: 15.995,
      path: 'endf_files/n-008_O_016.endf',
    ),
    13: (
      massNumber: 27,
      atomicMassA: 26.982,
      path: 'endf_files/n-013_Al_027.endf',
    ),
    20: (
      massNumber: 43,
      atomicMassA: 42.959,
      path: 'endf_files/n-020_Ca_043.endf',
    ),
    21: (
      massNumber: 45,
      atomicMassA: 44.956,
      path: 'endf_files/n-021_Sc_045.endf',
    ),
    22: (
      massNumber: 48,
      atomicMassA: 47.948,
      path: 'endf_files/n-022_Ti_048.endf',
    ),
    23: (
      massNumber: 51,
      atomicMassA: 50.944,
      path: 'endf_files/n-023_V_051.endf',
    ),
    24: (
      massNumber: 52,
      atomicMassA: 51.941,
      path: 'endf_files/n-024_Cr_052.endf',
    ),
    25: (
      massNumber: 55,
      atomicMassA: 54.938,
      path: 'endf_files/n-025_Mn_055.endf',
    ),
    26: (
      massNumber: 56,
      atomicMassA: 55.935,
      path: 'endf_files/n-026_Fe_056.endf',
    ),
    27: (
      massNumber: 59,
      atomicMassA: 58.933,
      path: 'endf_files/n-027_Co_059.endf',
    ),
    28: (
      massNumber: 58,
      atomicMassA: 57.935,
      path: 'endf_files/n-028_Ni_058.endf',
    ),
    29: (
      massNumber: 63,
      atomicMassA: 62.930,
      path: 'endf_files/n-029_Cu_063.endf',
    ),
    30: (
      massNumber: 64,
      atomicMassA: 63.928,
      path: 'endf_files/n-030_Zn_064.endf',
    ),
    31: (
      massNumber: 69,
      atomicMassA: 68.926,
      path: 'endf_files/n-031_Ga_069.endf',
    ),
    32: (
      massNumber: 74,
      atomicMassA: 73.921,
      path: 'endf_files/n-032_Ge_074.endf',
    ),
    33: (
      massNumber: 73,
      atomicMassA: 72.924,
      path: 'endf_files/n-033_As_073.endf',
    ),
    40: (
      massNumber: 90,
      atomicMassA: 89.905,
      path: 'endf_files/n-040_Zr_090.endf',
    ),
    56: (
      massNumber: 138,
      atomicMassA: 137.905,
      path: 'endf_files/n-056_Ba_138.endf',
    ),
    57: (
      massNumber: 139,
      atomicMassA: 138.906,
      path: 'endf_files/n-057_La_139.endf',
    ),
    58: (
      massNumber: 140,
      atomicMassA: 139.905,
      path: 'endf_files/n-058_Ce_140.endf',
    ),
    59: (
      massNumber: 141,
      atomicMassA: 140.908,
      path: 'endf_files/n-059_Pr_141.endf',
    ),
    60: (
      massNumber: 142,
      atomicMassA: 141.909,
      path: 'endf_files/n-060_Nd_142.endf',
    ),
    61: (
      massNumber: 147,
      atomicMassA: 146.915,
      path: 'endf_files/n-061_Pm_147.endf',
    ),
    62: (
      massNumber: 152,
      atomicMassA: 151.920,
      path: 'endf_files/n-062_Sm_152.endf',
    ),
    63: (
      massNumber: 153,
      atomicMassA: 152.921,
      path: 'endf_files/n-063_Eu_153.endf',
    ),
    64: (
      massNumber: 158,
      atomicMassA: 157.924,
      path: 'endf_files/n-064_Gd_158.endf',
    ),
    65: (
      massNumber: 159,
      atomicMassA: 158.925,
      path: 'endf_files/n-065_Tb_159.endf',
    ),
    66: (
      massNumber: 164,
      atomicMassA: 163.929,
      path: 'endf_files/n-066_Dy_164.endf',
    ),
    67: (
      massNumber: 165,
      atomicMassA: 164.930,
      path: 'endf_files/n-067_Ho_165.endf',
    ),
    68: (
      massNumber: 166,
      atomicMassA: 165.930,
      path: 'endf_files/n-068_Er_166.endf',
    ),
    69: (
      massNumber: 169,
      atomicMassA: 168.934,
      path: 'endf_files/n-069_Tm_169.endf',
    ),
    70: (
      massNumber: 174,
      atomicMassA: 173.939,
      path: 'endf_files/n-070_Yb_174.endf',
    ),
    71: (
      massNumber: 175,
      atomicMassA: 174.940,
      path: 'endf_files/n-071_Lu_175.endf',
    ),
    72: (
      massNumber: 178,
      atomicMassA: 177.944,
      path: 'endf_files/n-072_Hf_178.endf',
    ),
    82: (
      massNumber: 208,
      atomicMassA: 207.977,
      path: 'endf_files/n-082_Pb_208.endf',
    ),
    92: (
      massNumber: 238,
      atomicMassA: 238.051,
      path: 'endf_files/n-092_U_238.endf',
    ),
  };

  static final List<NuclideOption> entries = PeriodicTableData.elements
      .map((el) {
        final known = _knownEndfEvaluations[el.atomicNumber];
        final zPad = el.atomicNumber.toString().padLeft(3, '0');
        final aDefault = known?.massNumber ?? el.atomicWeight.round();
        final aPad = aDefault.toString().padLeft(3, '0');

        return NuclideOption(
          symbol: el.symbol,
          name: el.name,
          atomicNumber: el.atomicNumber,
          massNumber: aDefault,
          atomicMassA: known?.atomicMassA ?? el.atomicWeight,
          endfFilePath:
              known?.path ?? 'endf_files/n-${zPad}_${el.symbol}_$aPad.endf',
          period: el.period,
          group: el.group,
          isLanthanide: el.isLanthanide,
          isActinide: el.isActinide,
          hasEndfEvaluation: known != null,
        );
      })
      .toList(growable: false);

  static NuclideOption findByPathOrDefault(String endfFilePath) {
    return entries.firstWhere(
      (item) => item.endfFilePath == endfFilePath,
      orElse: () => entries.firstWhere((item) => item.symbol == 'Fe'),
    );
  }
}
