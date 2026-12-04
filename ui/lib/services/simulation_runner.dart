import 'dart:io';
import 'dart:isolate';

import 'package:path/path.dart' as p;

import '../ffi/engine_ffi.dart';
import '../models/sim_result.dart';

String resolveRepoRelativePath(String relativePath) {
  final cwd = Directory.current.path;
  final candidateFromRoot = p.normalize(p.join(cwd, relativePath));
  if (File(candidateFromRoot).existsSync()) {
    return candidateFromRoot;
  }

  final parentDir = p.dirname(cwd);
  return p.normalize(p.join(parentDir, relativePath));
}

Future<SimResult> executeSimulationInIsolate(SimConfigInput input) async {
  final resolvedLibPath = resolveRepoRelativePath(
    Platform.isWindows
        ? 'build/neutron_sim.dll'
        : Platform.isMacOS
        ? 'build/libneutron_sim.dylib'
        : 'build/libneutron_sim.so',
  );
  final resolvedEndfPath = resolveRepoRelativePath(input.endfFilePath);

  return Isolate.run(() {
    final engine = NeutronEngineFfi(libraryPath: resolvedLibPath);
    final bins = <double>[];
    late int absorbed;
    late int transmitted;
    late int reflected;
    late int secondaries;
    late double totalEnergy;
    late int errCode;

    final status = engine.runSimulation(
      numNeutrons: input.numNeutrons,
      slabThicknessCm: input.slabThicknessCm,
      numBins: input.numBins,
      initialEnergyMev: input.initialEnergyMev,
      numberDensityCm3: input.numberDensityCm3,
      targetMassA: input.targetMassA,
      captureMt: input.captureMt,
      n2nMt: input.n2nMt,
      useMf4Angles: input.useMf4Angles,
      useMf6Distributions: input.useMf6Distributions,
      endfFilePath: resolvedEndfPath,
      outBinEnergies: bins,
      onSummaryReady: (summary) {
        absorbed = summary.absorbedCount;
        transmitted = summary.transmittedCount;
        reflected = summary.reflectedCount;
        secondaries = summary.spawnedSecondariesCount;
        totalEnergy = summary.totalDepositedEnergyMev;
        errCode = summary.errorCode;
      },
    );

    return SimResult(
      absorbedCount: absorbed,
      transmittedCount: transmitted,
      reflectedCount: reflected,
      spawnedSecondariesCount: secondaries,
      totalDepositedEnergyMev: totalEnergy,
      errorCode: status != 0 && errCode == 0 ? status : errCode,
      binEnergiesMev: bins,
      slabThicknessCm: input.slabThicknessCm,
    );
  });
}
