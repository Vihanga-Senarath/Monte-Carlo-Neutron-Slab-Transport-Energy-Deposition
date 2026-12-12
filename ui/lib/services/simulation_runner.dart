import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'package:path/path.dart' as p;
import '../ffi/engine_ffi.dart';
import '../models/sim_result.dart';

typedef _SimWorkerParams = ({
  String libraryPath,
  String endfFilePath,
  int numNeutrons,
  double slabThicknessCm,
  double slabWidthCm,
  double slabDepthCm,
  int numBins,
  int numBinsX,
  int numBinsY,
  int numBinsZ,
  double initialEnergyMev,
  double numberDensityCm3,
  double targetMassA,
  int captureMt,
  int n2nMt,
  bool useMf4Angles,
  bool useMf6Distributions,
});

String resolveRepoRelativePath(String relativePath) {
  final cwd = Directory.current.path;
  final candidateFromRoot = p.normalize(p.join(cwd, relativePath));
  if (File(candidateFromRoot).existsSync()) {
    return candidateFromRoot;
  }

  final parentDir = p.dirname(cwd);
  return p.normalize(p.join(parentDir, relativePath));
}

String _defaultLibraryRelativePath() {
  if (Platform.isWindows) {
    return 'build/neutron_sim.dll';
  } else if (Platform.isMacOS) {
    return 'build/libneutron_sim.dylib';
  } else {
    return 'build/libneutron_sim.so';
  }
}

class SimulationProgressUpdate {
  const SimulationProgressUpdate({
    required this.completedNeutrons,
    required this.totalNeutrons,
    required this.elapsed,
  });

  final int completedNeutrons;
  final int totalNeutrons;
  final Duration elapsed;
}

SimResult _runWorkerFromRecord(_SimWorkerParams params) {
  final engine = NeutronEngineFfi(libraryPath: params.libraryPath);
  final bins = <double>[];
  final deposit2d = <double>[];
  final deposit3d = <double>[];

  late int absorbed;
  late int transmitted;
  late int reflected;
  late int leaked;
  late int secondaries;
  late double totalEnergy;
  late int errCode;

  final status = engine.runSimulation(
    numNeutrons: params.numNeutrons,
    slabThicknessCm: params.slabThicknessCm,
    slabWidthCm: params.slabWidthCm,
    slabDepthCm: params.slabDepthCm,
    numBins: params.numBins,
    numBinsX: params.numBinsX,
    numBinsY: params.numBinsY,
    numBinsZ: params.numBinsZ,
    initialEnergyMev: params.initialEnergyMev,
    numberDensityCm3: params.numberDensityCm3,
    targetMassA: params.targetMassA,
    captureMt: params.captureMt,
    n2nMt: params.n2nMt,
    useMf4Angles: params.useMf4Angles,
    useMf6Distributions: params.useMf6Distributions,
    endfFilePath: params.endfFilePath,
    outBinEnergies: bins,
    outDeposit2d: deposit2d,
    outDeposit3d: deposit3d,
    onSummaryReady: (summary) {
      absorbed = summary.absorbedCount;
      transmitted = summary.transmittedCount;
      reflected = summary.reflectedCount;
      leaked = summary.leakedCount;
      secondaries = summary.spawnedSecondariesCount;
      totalEnergy = summary.totalDepositedEnergyMev;
      errCode = summary.errorCode;
    },
  );

  return SimResult(
    absorbedCount: absorbed,
    transmittedCount: transmitted,
    reflectedCount: reflected,
    leakedCount: leaked,
    spawnedSecondariesCount: secondaries,
    totalDepositedEnergyMev: totalEnergy,
    errorCode: status != 0 && errCode == 0 ? status : errCode,
    binEnergiesMev: bins,
    deposit2dMev: deposit2d,
    deposit3dMev: deposit3d,
    slabThicknessCm: params.slabThicknessCm,
    slabWidthCm: params.slabWidthCm,
    slabDepthCm: params.slabDepthCm,
    numBinsX: params.numBinsX,
    numBinsY: params.numBinsY,
    numBinsZ: params.numBinsZ,
  );
}

abstract final class _IsolateSimulationLauncher {
  static Future<SimResult> spawn(_SimWorkerParams params) {
    return Isolate.run(() => _runWorkerFromRecord(params));
  }
}

class SimulationRunnerController {
  SimulationRunnerController({String? libraryPath})
    : _libraryPath =
          libraryPath ?? resolveRepoRelativePath(_defaultLibraryRelativePath());

  final String _libraryPath;
  Timer? _pollTimer;
  Stopwatch? _stopwatch;
  bool _isRunning = false;
  bool _isCancelling = false;

  bool get isRunning => _isRunning;
  bool get isCancelling => _isCancelling;

  void requestCancel() {
    if (!_isRunning) return;
    _isCancelling = true;
    final ffi = NeutronEngineFfi(libraryPath: _libraryPath);
    ffi.requestCancel();
  }

  Future<SimResult> run(
    SimConfigInput input, {
    void Function(SimulationProgressUpdate update)? onProgress,
  }) async {
    final resolvedEndfPath = input.endfFilePath.isEmpty
        ? ''
        : resolveRepoRelativePath(input.endfFilePath);

    final workerParams = (
      libraryPath: _libraryPath,
      endfFilePath: resolvedEndfPath,
      numNeutrons: input.numNeutrons,
      slabThicknessCm: input.slabThicknessCm,
      slabWidthCm: input.slabWidthCm,
      slabDepthCm: input.slabDepthCm,
      numBins: input.numBins,
      numBinsX: input.numBinsX,
      numBinsY: input.numBinsY,
      numBinsZ: input.numBinsZ,
      initialEnergyMev: input.initialEnergyMev,
      numberDensityCm3: input.numberDensityCm3,
      targetMassA: input.targetMassA,
      captureMt: input.captureMt,
      n2nMt: input.n2nMt,
      useMf4Angles: input.useMf4Angles,
      useMf6Distributions: input.useMf6Distributions,
    );

    _isRunning = true;
    _isCancelling = false;
    _stopwatch = Stopwatch()..start();

    NeutronEngineFfi? progressFfi;

    if (onProgress != null) {
      progressFfi = NeutronEngineFfi(libraryPath: _libraryPath);
      onProgress(
        SimulationProgressUpdate(
          completedNeutrons: 0,
          totalNeutrons: input.numNeutrons,
          elapsed: Duration.zero,
        ),
      );

      final poller = progressFfi;
      final expectedTotal = input.numNeutrons;
      _pollTimer = Timer.periodic(const Duration(milliseconds: 150), (_) {
        if (!_isRunning) return;
        final snap = poller.readProgress();
        final total = snap.total > 0 ? snap.total : expectedTotal;
        onProgress(
          SimulationProgressUpdate(
            completedNeutrons: snap.completed,
            totalNeutrons: total,
            elapsed: _stopwatch?.elapsed ?? Duration.zero,
          ),
        );
      });
    }

    try {
      final result = await _IsolateSimulationLauncher.spawn(workerParams);

      if (onProgress != null) {
        final finalCompleted = result.isSuccess
            ? input.numNeutrons
            : (progressFfi?.readProgress().completed ?? 0);
        onProgress(
          SimulationProgressUpdate(
            completedNeutrons: finalCompleted.clamp(0, input.numNeutrons),
            totalNeutrons: input.numNeutrons,
            elapsed: _stopwatch?.elapsed ?? Duration.zero,
          ),
        );
      }

      return result;
    } finally {
      _pollTimer?.cancel();
      _pollTimer = null;
      _stopwatch?.stop();
      _isRunning = false;
      _isCancelling = false;
    }
  }

  void dispose() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }
}

Future<SimResult> executeSimulationInIsolate(SimConfigInput input) {
  final controller = SimulationRunnerController();
  return controller.run(input).whenComplete(controller.dispose);
}
