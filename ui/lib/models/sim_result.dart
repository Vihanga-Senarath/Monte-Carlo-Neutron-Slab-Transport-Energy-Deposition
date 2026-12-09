class SimConfigInput {
  const SimConfigInput({
    this.numNeutrons = 100000,
    this.slabThicknessCm = 10.0,
    this.slabWidthCm = 10.0,
    this.numBins = 10,
    this.numBinsX = 10,
    this.numBinsY = 10,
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
  final double slabWidthCm;
  final int numBins;
  final int numBinsX;
  final int numBinsY;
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
    required this.leakedCount,
    required this.spawnedSecondariesCount,
    required this.totalDepositedEnergyMev,
    required this.errorCode,
    required this.binEnergiesMev,
    required this.deposit2dMev,
    required this.slabThicknessCm,
    required this.slabWidthCm,
    required this.numBinsX,
    required this.numBinsY,
  });

  final int absorbedCount;
  final int transmittedCount;
  final int reflectedCount;
  final int leakedCount;
  final int spawnedSecondariesCount;
  final double totalDepositedEnergyMev;
  final int errorCode;
  final List<double> binEnergiesMev;
  final List<double> deposit2dMev;
  final double slabThicknessCm;
  final double slabWidthCm;
  final int numBinsX;
  final int numBinsY;

  bool get isSuccess => errorCode == 0;

  double get binWidthCm =>
      binEnergiesMev.isNotEmpty ? slabThicknessCm / binEnergiesMev.length : 0.0;

  double get binWidthXCm => numBinsX > 0 ? slabThicknessCm / numBinsX : 0.0;

  double get binWidthYCm => numBinsY > 0 ? slabWidthCm / numBinsY : 0.0;

  double depositAt(int ix, int iy) {
    if (ix < 0 || ix >= numBinsX || iy < 0 || iy >= numBinsY) {
      return 0.0;
    }
    final index = iy * numBinsX + ix;
    if (index < 0 || index >= deposit2dMev.length) {
      return 0.0;
    }
    return deposit2dMev[index];
  }
}
