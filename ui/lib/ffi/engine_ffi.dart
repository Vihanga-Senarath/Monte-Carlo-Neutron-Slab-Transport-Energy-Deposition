import 'dart:ffi';
import 'dart:io';
import 'package:ffi/ffi.dart';

final class FfiSimConfig extends Struct {
  @Size()
  external int numNeutrons;

  @Double()
  external double slabThicknessCm;

  @Int32()
  external int numBins;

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
  external int spawnedSecondariesCount;

  @Double()
  external double totalDepositedEnergyMev;

  @Int32()
  external int errorCode;
}

typedef _RunSlabSimulationNative =
    Int32 Function(
      Pointer<FfiSimConfig> config,
      Pointer<Double> outBinEnergies,
      Pointer<FfiSimSummary> outSummary,
    );

typedef _RunSlabSimulationDart =
    int Function(
      Pointer<FfiSimConfig> config,
      Pointer<Double> outBinEnergies,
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
      return DynamicLibrary.open('build/neutron_sim.dll');
    } else if (Platform.isMacOS) {
      return DynamicLibrary.open('build/libneutron_sim.dylib');
    } else {
      return DynamicLibrary.open('build/libneutron_sim.so');
    }
  }

  int runSimulation({
    required int numNeutrons,
    required double slabThicknessCm,
    required int numBins,
    required double initialEnergyMev,
    required double numberDensityCm3,
    required double targetMassA,
    required int captureMt,
    required int n2nMt,
    required bool useMf4Angles,
    required bool useMf6Distributions,
    required String endfFilePath,
    required List<double> outBinEnergies,
    required void Function(FfiSimSummary summary) onSummaryReady,
  }) {
    final cfgPtr = calloc<FfiSimConfig>();
    final binsPtr = calloc<Double>(numBins);
    final summaryPtr = calloc<FfiSimSummary>();
    final pathPtr = endfFilePath.toNativeUtf8();

    try {
      cfgPtr.ref
        ..numNeutrons = numNeutrons
        ..slabThicknessCm = slabThicknessCm
        ..numBins = numBins
        ..initialEnergyMev = initialEnergyMev
        ..numberDensityCm3 = numberDensityCm3
        ..targetMassA = targetMassA
        ..captureMt = captureMt
        ..n2nMt = n2nMt
        ..useMf4Angles = useMf4Angles ? 1 : 0
        ..useMf6Distributions = useMf6Distributions ? 1 : 0
        ..endfFilePath = pathPtr;

      for (int i = 0; i < numBins; i++) {
        binsPtr[i] = 0.0;
      }

      final status = _runSim!(cfgPtr, binsPtr, summaryPtr);

      outBinEnergies.clear();
      for (int i = 0; i < numBins; i++) {
        outBinEnergies.add(binsPtr[i]);
      }

      onSummaryReady(summaryPtr.ref);
      return status;
    } finally {
      calloc.free(pathPtr);
      calloc.free(summaryPtr);
      calloc.free(binsPtr);
      calloc.free(cfgPtr);
    }
  }
}
