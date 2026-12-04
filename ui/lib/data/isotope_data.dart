
import 'package:material_ui/material_ui.dart';

@immutable
class IsotopeData {
  const IsotopeData({
    required this.atomicNumber,
    required this.symbol,
    required this.massNumber,
    required this.atomicMassA,
    this.isomerSuffix = '',
    this.hasEndfEvaluation = true,
  });

  final int atomicNumber;
  final String symbol;
  final int massNumber;
  final double atomicMassA;
  final String isomerSuffix;
  final bool hasEndfEvaluation;

  String get label => '$symbol-$massNumber$isomerSuffix';

  /// Builds the ENDF file path on demand from the selected isotope,
  /// e.g. Z=26, Symbol="Fe", A=56 -> "endf_files/n-026_Fe_056.endf".
  String buildEndfFilePath({String directory = 'endf_files'}) {
    final zPad = atomicNumber.toString().padLeft(3, '0');
    final aPad = massNumber.toString().padLeft(3, '0');
    return '$directory/n-${zPad}_${symbol}_$aPad$isomerSuffix.endf';
  }
}

abstract final class IsotopeCatalogData {
  static const List<IsotopeData> isotopes = [
    IsotopeData(
      atomicNumber: 1,
      symbol: 'H',
      massNumber: 1,
      atomicMassA: 1.008,
    ),
    IsotopeData(
      atomicNumber: 1,
      symbol: 'H',
      massNumber: 2,
      atomicMassA: 2.014,
    ),
    IsotopeData(
      atomicNumber: 6,
      symbol: 'C',
      massNumber: 12,
      atomicMassA: 12.000,
    ),
    IsotopeData(
      atomicNumber: 6,
      symbol: 'C',
      massNumber: 13,
      atomicMassA: 13.003,
    ),
    IsotopeData(
      atomicNumber: 7,
      symbol: 'N',
      massNumber: 14,
      atomicMassA: 14.003,
    ),
    IsotopeData(
      atomicNumber: 8,
      symbol: 'O',
      massNumber: 16,
      atomicMassA: 15.995,
    ),
    IsotopeData(
      atomicNumber: 13,
      symbol: 'Al',
      massNumber: 27,
      atomicMassA: 26.982,
    ),
    IsotopeData(
      atomicNumber: 26,
      symbol: 'Fe',
      massNumber: 54,
      atomicMassA: 53.940,
    ),
    IsotopeData(
      atomicNumber: 26,
      symbol: 'Fe',
      massNumber: 56,
      atomicMassA: 55.935,
    ),
    IsotopeData(
      atomicNumber: 26,
      symbol: 'Fe',
      massNumber: 57,
      atomicMassA: 56.935,
    ),
    IsotopeData(
      atomicNumber: 29,
      symbol: 'Cu',
      massNumber: 63,
      atomicMassA: 62.930,
    ),
    IsotopeData(
      atomicNumber: 29,
      symbol: 'Cu',
      massNumber: 65,
      atomicMassA: 64.928,
    ),
    IsotopeData(
      atomicNumber: 40,
      symbol: 'Zr',
      massNumber: 90,
      atomicMassA: 89.905,
    ),
    IsotopeData(
      atomicNumber: 82,
      symbol: 'Pb',
      massNumber: 208,
      atomicMassA: 207.977,
    ),
    IsotopeData(
      atomicNumber: 92,
      symbol: 'U',
      massNumber: 235,
      atomicMassA: 235.044,
    ),
    IsotopeData(
      atomicNumber: 92,
      symbol: 'U',
      massNumber: 238,
      atomicMassA: 238.051,
    ),
  ];

  static List<IsotopeData> forAtomicNumber(int atomicNumber) {
    return isotopes
        .where((iso) => iso.atomicNumber == atomicNumber)
        .toList(growable: false);
  }

  static IsotopeData defaultForElement({
    required int atomicNumber,
    required String symbol,
    required double fallbackAtomicWeight,
  }) {
    final matching = forAtomicNumber(atomicNumber);
    if (matching.isNotEmpty) {
      return matching.firstWhere(
        (iso) => iso.massNumber == 56 && atomicNumber == 26,
        orElse: () => matching.first,
      );
    }
    return IsotopeData(
      atomicNumber: atomicNumber,
      symbol: symbol,
      massNumber: fallbackAtomicWeight.round(),
      atomicMassA: fallbackAtomicWeight,
      hasEndfEvaluation: false,
    );
  }
}
