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

  @Double()
  external double slabDepthCm;

  @Int32()
  external int numBins;

  @Int32()
  external int numBinsX;

  @Int32()
  external int numBinsY;

  @Int32()
  external int numBinsZ;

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
  Pointer<Double> outDeposit3d,
);

typedef _RunSlabSimulationDart = int Function(
  Pointer<FfiSimConfig> config,
  Pointer<Double> outBinEnergies,
  Pointer<Double> outDeposit2d,
  Pointer<FfiSimSummary> outSummary,
  Pointer<Double> outDeposit3d,
);

typedef _RequestSimulationCancelNative = Void Function();
typedef _RequestSimulationCancelDart = void Function();

typedef _GetSimulationProgressNative = Void Function(
  Pointer<Size> outCompleted,
  Pointer<Size> outTotal,
);
typedef _GetSimulationProgressDart = void Function(
  Pointer<Size> outCompleted,
  Pointer<Size> outTotal,
);

class SimulationProgressSnapshot {
  const SimulationProgressSnapshot({
    required this.completed,
    required this.total,
  });

  final int completed;
  final int total;
}

class NeutronEngineFfi {
  NeutronEngineFfi({String? libraryPath})
    : this._fromLib(_openLibrary(libraryPath));

  NeutronEngineFfi._fromLib(this._lib)
    : _runSim = _lib
          .lookupFunction<_RunSlabSimulationNative, _RunSlabSimulationDart>(
            'run_slab_simulation',
          ),
      _requestCancel = _lib
          .lookupFunction<
            _RequestSimulationCancelNative,
            _RequestSimulationCancelDart
          >('request_simulation_cancel'),
      _getProgress = _lib
          .lookupFunction<
            _GetSimulationProgressNative,
            _GetSimulationProgressDart
          >('get_simulation_progress');

  // ignore: unused_field
  final DynamicLibrary _lib;
  final _RunSlabSimulationDart _runSim;
  final _RequestSimulationCancelDart _requestCancel;
  final _GetSimulationProgressDart _getProgress;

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

  void requestCancel() {
    _requestCancel();
  }

  SimulationProgressSnapshot readProgress() {
    final completedPtr = calloc<Size>();
    final totalPtr = calloc<Size>();
    try {
      completedPtr.value = 0;
      totalPtr.value = 0;
      _getProgress(completedPtr, totalPtr);
      return SimulationProgressSnapshot(
        completed: completedPtr.value,
        total: totalPtr.value,
      );
    } finally {
      calloc.free(totalPtr);
      calloc.free(completedPtr);
    }
  }

  int runSimulation({
    required int numNeutrons,
    required double slabThicknessCm,
    required double slabWidthCm,
    required double slabDepthCm,
    required int numBins,
    required int numBinsX,
    required int numBinsY,
    required int numBinsZ,
    required double initialEnergyMev,
    required double numberDensityCm3,
    required double targetMassA,
    required int captureMt,
    required int n2nMt,
    required bool useMf4Angles,
    required bool useMf6Distributions,
    required String endfFilePath,
    List<double>? outBinEnergies,
    List<double>? outDeposit2d,
    List<double>? outDeposit3d,
    required void Function(FfiSimSummary summary) onSummaryReady,
  }) {
    final safeBins1D = numBins > 0 ? numBins : 0;
    final safeX = numBinsX > 0 ? numBinsX : 0;
    final safeY = numBinsY > 0 ? numBinsY : 0;
    final safeZ = numBinsZ > 0 ? numBinsZ : 0;

    final grid2dCount = outDeposit2d != null ? safeX * safeY : 0;
    final grid3dCount = outDeposit3d != null ? safeX * safeY * safeZ : 0;

    final cfgPtr = calloc<FfiSimConfig>();
    final bins1dPtr = safeBins1D > 0 ? calloc<Double>(safeBins1D) : nullptr;
    final deposit2dPtr = grid2dCount > 0
        ? calloc<Double>(grid2dCount)
        : nullptr;
    final deposit3dPtr = grid3dCount > 0
        ? calloc<Double>(grid3dCount)
        : nullptr;
    final summaryPtr = calloc<FfiSimSummary>();
    final pathPtr = endfFilePath.toNativeUtf8();

    try {
      cfgPtr.ref
        ..numNeutrons = numNeutrons
        ..slabThicknessCm = slabThicknessCm
        ..slabWidthCm = slabWidthCm
        ..slabDepthCm = slabDepthCm
        ..numBins = safeBins1D
        ..numBinsX = safeX
        ..numBinsY = safeY
        ..numBinsZ = safeZ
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
      for (int i = 0; i < grid3dCount; i++) {
        deposit3dPtr[i] = 0.0;
      }

      final status = _runSim(
        cfgPtr,
        bins1dPtr,
        deposit2dPtr,
        summaryPtr,
        deposit3dPtr,
      );

      if (outBinEnergies != null && safeBins1D > 0) {
        outBinEnergies
          ..clear()
          ..addAll(List<double>.generate(safeBins1D, (i) => bins1dPtr[i]));
      }

      if (outDeposit2d != null && grid2dCount > 0) {
        outDeposit2d
          ..clear()
          ..addAll(List<double>.generate(grid2dCount, (i) => deposit2dPtr[i]));
      }

      if (outDeposit3d != null && grid3dCount > 0) {
        outDeposit3d
          ..clear()
          ..addAll(List<double>.generate(grid3dCount, (i) => deposit3dPtr[i]));
      }

      onSummaryReady(summaryPtr.ref);
      return status;
    } finally {
      calloc.free(pathPtr);
      calloc.free(summaryPtr);
      if (deposit3dPtr != nullptr) calloc.free(deposit3dPtr);
      if (deposit2dPtr != nullptr) calloc.free(deposit2dPtr);
      if (bins1dPtr != nullptr) calloc.free(bins1dPtr);
      calloc.free(cfgPtr);
    }
  }
}
