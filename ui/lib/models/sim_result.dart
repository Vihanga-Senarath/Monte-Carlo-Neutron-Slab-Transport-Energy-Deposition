class SimConfigInput {
  const SimConfigInput({
    this.numNeutrons = 100000,
    this.slabThicknessCm = 10.0,
    this.slabWidthCm = 10.0,
    this.slabDepthCm = 10.0,
    this.numBins = 10,
    this.numBinsX = 10,
    this.numBinsY = 10,
    this.numBinsZ = 10,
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
  final double slabDepthCm;
  final int numBins;
  final int numBinsX;
  final int numBinsY;
  final int numBinsZ;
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
    this.deposit3dMev = const <double>[],
    required this.slabThicknessCm,
    required this.slabWidthCm,
    this.slabDepthCm = 10.0,
    required this.numBinsX,
    required this.numBinsY,
    this.numBinsZ = 10,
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
  final List<double> deposit3dMev;
  final double slabThicknessCm;
  final double slabWidthCm;
  final double slabDepthCm;
  final int numBinsX;
  final int numBinsY;
  final int numBinsZ;

  bool get isSuccess => errorCode == 0;

  double get binWidthCm =>
      binEnergiesMev.isNotEmpty ? slabThicknessCm / binEnergiesMev.length : 0.0;

  double get binWidthXCm => numBinsX > 0 ? slabThicknessCm / numBinsX : 0.0;

  double get binWidthYCm => numBinsY > 0 ? slabWidthCm / numBinsY : 0.0;

  double get binWidthZCm => numBinsZ > 0 ? slabDepthCm / numBinsZ : 0.0;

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

  double deposit3dAt(int ix, int iy, int iz) {
    if (ix < 0 ||
        ix >= numBinsX ||
        iy < 0 ||
        iy >= numBinsY ||
        iz < 0 ||
        iz >= numBinsZ) {
      return 0.0;
    }
    final index = (iz * numBinsY + iy) * numBinsX + ix;
    if (index < 0 || index >= deposit3dMev.length) {
      return 0.0;
    }
    return deposit3dMev[index];
  }
}
