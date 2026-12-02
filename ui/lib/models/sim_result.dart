class SimConfigInput {
  const SimConfigInput({
    this.numNeutrons = 100000,
    this.slabThicknessCm = 10.0,
    this.numBins = 10,
    this.initialEnergyMev = 14.0,
    this.numberDensityCm3 = 1e23,
    this.targetMassA = 55.935,
    this.captureMt = 102,
    this.n2nMt = 16,
    this.useMf4Angles = true,
    this.useMf6Distributions = true,
    this.endfFilePath = 'endf_files/n-026_Fe_056.endf',
  });

  final int numNeutrons;
  final double slabThicknessCm;
  final int numBins;
  final double initialEnergyMev;
  final double numberDensityCm3;
  final double targetMassA;
  final int captureMt;
  final int n2nMt;
  final bool useMf4Angles;
  final bool useMf6Distributions;
  final String endfFilePath;
}

class SimResult {
  const SimResult({
    required this.absorbedCount,
    required this.transmittedCount,
    required this.reflectedCount,
    required this.spawnedSecondariesCount,
    required this.totalDepositedEnergyMev,
    required this.errorCode,
    required this.binEnergiesMev,
    required this.slabThicknessCm,
  });

  final int absorbedCount;
  final int transmittedCount;
  final int reflectedCount;
  final int spawnedSecondariesCount;
  final double totalDepositedEnergyMev;
  final int errorCode;
  final List<double> binEnergiesMev;
  final double slabThicknessCm;

  bool get isSuccess => errorCode == 0;
  double get binWidthCm =>
      binEnergiesMev.isNotEmpty ? slabThicknessCm / binEnergiesMev.length : 0.0;
}
