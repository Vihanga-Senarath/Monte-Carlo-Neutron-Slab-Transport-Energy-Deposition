import 'dart:io';
import 'dart:isolate';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:ui/theme/app_theme.dart';

import 'ffi/engine_ffi.dart';
import 'models/sim_result.dart';

String resolveRepoRelativePath(String relativePath) {
  final cwd = Directory.current.path;
  final candidateFromRoot = p.normalize(p.join(cwd, relativePath));
  if (File(candidateFromRoot).existsSync()) {
    return candidateFromRoot;
  }

  final parentDir = p.dirname(cwd);
  final candidateFromParent = p.normalize(p.join(parentDir, relativePath));
  return candidateFromParent;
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

void main() {
  runApp(const NeutronTransportApp());
}

class NeutronTransportApp extends StatelessWidget {
  const NeutronTransportApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Neutron Slab Transport',
      theme: buildAppTheme(),
      home: const SimulationDashboardPage(),
    );
  }
}

class SimulationDashboardPage extends StatefulWidget {
  const SimulationDashboardPage({super.key});

  @override
  State<SimulationDashboardPage> createState() =>
      _SimulationDashboardPageState();
}

class _SimulationDashboardPageState extends State<SimulationDashboardPage> {
  final _neutronsCtrl = TextEditingController(text: '100000');
  final _thicknessCtrl = TextEditingController(text: '10.0');
  final _binsCtrl = TextEditingController(text: '10');
  final _energyCtrl = TextEditingController(text: '14.0');
  final _densityCtrl = TextEditingController(text: '1e23');
  final _massCtrl = TextEditingController(text: '55.935');
  final _endfPathCtrl = TextEditingController(
    text: 'endf_files/n-026_Fe_056.endf',
  );

  bool _useMf4 = true;
  bool _useMf6 = true;
  bool _isRunning = false;
  SimResult? _result;
  String? _exceptionMessage;

  @override
  void dispose() {
    _neutronsCtrl.dispose();
    _thicknessCtrl.dispose();
    _binsCtrl.dispose();
    _energyCtrl.dispose();
    _densityCtrl.dispose();
    _massCtrl.dispose();
    _endfPathCtrl.dispose();
    super.dispose();
  }

  Future<void> _runSimulation() async {
    final config = SimConfigInput(
      numNeutrons: int.tryParse(_neutronsCtrl.text) ?? 100000,
      slabThicknessCm: double.tryParse(_thicknessCtrl.text) ?? 10.0,
      numBins: int.tryParse(_binsCtrl.text) ?? 10,
      initialEnergyMev: double.tryParse(_energyCtrl.text) ?? 14.0,
      numberDensityCm3: double.tryParse(_densityCtrl.text) ?? 1e23,
      targetMassA: double.tryParse(_massCtrl.text) ?? 55.935,
      useMf4Angles: _useMf4,
      useMf6Distributions: _useMf6,
      endfFilePath: _endfPathCtrl.text.trim(),
    );

    setState(() {
      _isRunning = true;
      _exceptionMessage = null;
    });

    try {
      final res = await executeSimulationInIsolate(config);
      setState(() {
        _result = res;
      });
    } catch (e) {
      setState(() {
        _exceptionMessage = e.toString();
      });
    } finally {
      setState(() {
        _isRunning = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Neutron Slab Transport & Deposit')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 320,
              child: ListView(
                children: [
                  TextField(
                    controller: _endfPathCtrl,
                    decoration: const InputDecoration(
                      labelText: 'ENDF File Path',
                    ),
                  ),
                  TextField(
                    controller: _neutronsCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Num Neutrons',
                    ),
                    keyboardType: TextInputType.number,
                  ),
                  TextField(
                    controller: _thicknessCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Slab Thickness (cm)',
                    ),
                    keyboardType: TextInputType.number,
                  ),
                  TextField(
                    controller: _binsCtrl,
                    decoration: const InputDecoration(labelText: 'Num Bins'),
                    keyboardType: TextInputType.number,
                  ),
                  TextField(
                    controller: _energyCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Initial Energy (MeV)',
                    ),
                    keyboardType: TextInputType.number,
                  ),
                  TextField(
                    controller: _densityCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Number Density (cm^-3)',
                    ),
                  ),
                  TextField(
                    controller: _massCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Target Mass A',
                    ),
                    keyboardType: TextInputType.number,
                  ),
                  SwitchListTile(
                    title: const Text('Use MF=4 Angular'),
                    value: _useMf4,
                    onChanged: (v) => setState(() => _useMf4 = v),
                  ),
                  SwitchListTile(
                    title: const Text('Use MF=6 Energy-Angle'),
                    value: _useMf6,
                    onChanged: (v) => setState(() => _useMf6 = v),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _isRunning ? null : _runSimulation,
                    icon: _isRunning
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.play_arrow),
                    label: Text(_isRunning ? 'Running...' : 'Run Simulation'),
                  ),
                ],
              ),
            ),
            const VerticalDivider(width: 32),
            Expanded(child: _buildResultsPane()),
          ],
        ),
      ),
    );
  }

  Widget _buildResultsPane() {
    if (_exceptionMessage != null) {
      return Text(
        'FFI / Runtime Error:\n$_exceptionMessage',
        style: const TextStyle(color: Colors.red),
      );
    }
    final res = _result;
    if (res == null) {
      return const Center(
        child: Text('Configure parameters and click Run Simulation.'),
      );
    }
    if (!res.isSuccess) {
      return Text(
        'Simulation returned error code: ${res.errorCode} (check ENDF path or parameters).',
        style: const TextStyle(color: Colors.red),
      );
    }

    final maxBinEnergy = res.binEnergiesMev.fold<double>(
      0.0,
      (prev, e) => e > prev ? e : prev,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _statChip('Absorbed', '${res.absorbedCount}'),
            _statChip('Transmitted', '${res.transmittedCount}'),
            _statChip('Reflected', '${res.reflectedCount}'),
            _statChip('Secondaries', '${res.spawnedSecondariesCount}'),
            _statChip(
              'Total Deposit',
              '${res.totalDepositedEnergyMev.toStringAsFixed(2)} MeV',
            ),
          ],
        ),
        const SizedBox(height: 24),
        const Text(
          'Depth-Binned Energy Deposition (MeV)',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: ListView.builder(
            itemCount: res.binEnergiesMev.length,
            itemBuilder: (context, index) {
              final startCm = index * res.binWidthCm;
              final endCm = (index + 1) * res.binWidthCm;
              final energy = res.binEnergiesMev[index];
              final fraction = maxBinEnergy > 0 ? (energy / maxBinEnergy) : 0.0;

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    SizedBox(
                      width: 110,
                      child: Text(
                        '[${startCm.toStringAsFixed(1)}, ${endCm.toStringAsFixed(1)}) cm',
                      ),
                    ),
                    Expanded(
                      child: LinearProgressIndicator(
                        value: fraction,
                        minHeight: 14,
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 110,
                      child: Text('${energy.toStringAsFixed(2)} MeV'),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _statChip(String label, String value) {
    return Chip(label: Text('$label: $value'));
  }
}
