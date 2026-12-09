import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';

final class FfiSimConfig extends Struct {
  @Size()
  external int numNeutrons;

  @Double()
  external double slabThicknessCm;

  @Double()
  external double slabWidthCm;

  @Int32()
  external int numBins;

  @Int32()
  external int numBinsX;

  @Int32()
  external int numBinsY;

  @Double()
  external double initialEnergyMev;

  @Double()
  external double numberDensityCm3;

  @Double()
  external double targetMassA;

  @Int32()
  external int captureMt;

  @Int32()
  external int n2nMt;

  @Int32()
  external int useMf4Angles;

  @Int32()
  external int useMf6Distributions;

  external Pointer<Utf8> endfFilePath;
}

final class FfiSimSummary extends Struct {
  @Size()
  external int absorbedCount;

  @Size()
  external int transmittedCount;

  @Size()
  external int reflectedCount;

  @Size()
  external int leakedCount;

  @Size()
  external int spawnedSecondariesCount;

  @Double()
  external double totalDepositedEnergyMev;

  @Int32()
  external int errorCode;
}

typedef _RunSlabSimulationNative = Int32 Function(
  Pointer<FfiSimConfig> config,
  Pointer<Double> outBinEnergies,
  Pointer<Double> outDeposit2d,
  Pointer<FfiSimSummary> outSummary,
);

typedef _RunSlabSimulationDart = int Function(
  Pointer<FfiSimConfig> config,
  Pointer<Double> outBinEnergies,
  Pointer<Double> outDeposit2d,
  Pointer<FfiSimSummary> outSummary,
);

class NeutronEngineFfi {
  NeutronEngineFfi({String? libraryPath})
    : this._fromLib(_openLibrary(libraryPath));

  NeutronEngineFfi._fromLib(this._lib)
    : _runSim = _lib
          .lookupFunction<_RunSlabSimulationNative, _RunSlabSimulationDart>(
            'run_slab_simulation',
          );

  // ignore: unused_field
  final DynamicLibrary _lib;
  final _RunSlabSimulationDart _runSim;

  static DynamicLibrary _openLibrary(String? customPath) {
    if (customPath != null && customPath.isNotEmpty) {
      return DynamicLibrary.open(customPath);
    }
    if (Platform.isWindows) {
      return DynamicLibrary.open('build\\neutron_sim.dll');
    } else if (Platform.isMacOS) {
      return DynamicLibrary.open('build/libneutron_sim.dylib');
    } else {
      return DynamicLibrary.open('build/libneutron_sim.so');
    }
  }

  int runSimulation({
    required int numNeutrons,
    required double slabThicknessCm,
    required double slabWidthCm,
    required int numBins,
    required int numBinsX,
    required int numBinsY,
    required double initialEnergyMev,
    required double numberDensityCm3,
    required double targetMassA,
    required int captureMt,
    required int n2nMt,
    required bool useMf4Angles,
    required bool useMf6Distributions,
    required String endfFilePath,
    List<double>? outBinEnergies,
    required List<double> outDeposit2d,
    required void Function(FfiSimSummary summary) onSummaryReady,
  }) {
    final safeBins1D = numBins > 0 ? numBins : 0;
    final grid2dCount = numBinsX * numBinsY;

    final cfgPtr = calloc<FfiSimConfig>();
    final bins1dPtr = safeBins1D > 0 ? calloc<Double>(safeBins1D) : nullptr;
    final deposit2dPtr = calloc<Double>(grid2dCount);
    final summaryPtr = calloc<FfiSimSummary>();
    final pathPtr = endfFilePath.toNativeUtf8();

    try {
      cfgPtr.ref
        ..numNeutrons = numNeutrons
        ..slabThicknessCm = slabThicknessCm
        ..slabWidthCm = slabWidthCm
        ..numBins = safeBins1D
        ..numBinsX = numBinsX
        ..numBinsY = numBinsY
        ..initialEnergyMev = initialEnergyMev
        ..numberDensityCm3 = numberDensityCm3
        ..targetMassA = targetMassA
        ..captureMt = captureMt
        ..n2nMt = n2nMt
        ..useMf4Angles = useMf4Angles ? 1 : 0
        ..useMf6Distributions = useMf6Distributions ? 1 : 0
        ..endfFilePath = pathPtr;

      for (int i = 0; i < safeBins1D; i++) {
        bins1dPtr[i] = 0.0;
      }
      for (int i = 0; i < grid2dCount; i++) {
        deposit2dPtr[i] = 0.0;
      }

      final status = _runSim(cfgPtr, bins1dPtr, deposit2dPtr, summaryPtr);

      if (outBinEnergies != null && safeBins1D > 0) {
        outBinEnergies
          ..clear()
          ..addAll(List<double>.generate(safeBins1D, (i) => bins1dPtr[i]));
      }

      outDeposit2d
        ..clear()
        ..addAll(List<double>.generate(grid2dCount, (i) => deposit2dPtr[i]));

      onSummaryReady(summaryPtr.ref);
      return status;
    } finally {
      calloc.free(pathPtr);
      calloc.free(summaryPtr);
      calloc.free(deposit2dPtr);
      if (bins1dPtr != nullptr) {
        calloc.free(bins1dPtr);
      }
      calloc.free(cfgPtr);
    }
  }
}
