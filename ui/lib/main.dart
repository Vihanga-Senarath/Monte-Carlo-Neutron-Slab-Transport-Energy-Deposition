import 'dart:io';
import 'dart:isolate';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:ui/app_palette.dart';

import 'data/isotope_data.dart';
import 'data/periodic_table_data.dart';
import 'ffi/engine_ffi.dart';
import 'models/sim_result.dart';
import 'theme/app_theme.dart';
import 'widgets/particle_selector_field.dart';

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

  PeriodicElementData _selectedElement = PeriodicTableData.elements.firstWhere(
    (el) => el.atomicNumber == 26,
  );
  late IsotopeData _selectedIsotope;

  bool _useMf4 = true;
  bool _useMf6 = true;
  bool _isRunning = false;
  SimResult? _result;
  String? _exceptionMessage;

  @override
  void initState() {
    super.initState();
    _selectedIsotope = IsotopeCatalogData.defaultForElement(
      atomicNumber: _selectedElement.atomicNumber,
      symbol: _selectedElement.symbol,
      fallbackAtomicWeight: _selectedElement.atomicWeight,
    );
    _massCtrl.text = _selectedIsotope.atomicMassA.toString();
  }

  @override
  void dispose() {
    _neutronsCtrl.dispose();
    _thicknessCtrl.dispose();
    _binsCtrl.dispose();
    _energyCtrl.dispose();
    _densityCtrl.dispose();
    _massCtrl.dispose();
    super.dispose();
  }

  void _handleElementChanged(PeriodicElementData pickedElement) {
    final isotopes = IsotopeCatalogData.forAtomicNumber(
      pickedElement.atomicNumber,
    );
    final chosenIsotope = isotopes.isNotEmpty
        ? isotopes.first
        : IsotopeData(
            atomicNumber: pickedElement.atomicNumber,
            symbol: pickedElement.symbol,
            massNumber: pickedElement.atomicWeight.round(),
            atomicMassA: pickedElement.atomicWeight,
            hasEndfEvaluation: false,
          );

    setState(() {
      _selectedElement = pickedElement;
      _selectedIsotope = chosenIsotope;
      _massCtrl.text = chosenIsotope.atomicMassA.toString();
    });
  }

  void _handleIsotopeChanged(IsotopeData pickedIsotope) {
    setState(() {
      _selectedIsotope = pickedIsotope;
      _massCtrl.text = pickedIsotope.atomicMassA.toString();
    });
  }

  Future<void> _runSimulation() async {
    final endfPath = _selectedIsotope.buildEndfFilePath();
    final config = SimConfigInput(
      numNeutrons: int.tryParse(_neutronsCtrl.text) ?? 100000,
      slabThicknessCm: double.tryParse(_thicknessCtrl.text) ?? 10.0,
      numBins: int.tryParse(_binsCtrl.text) ?? 10,
      initialEnergyMev: double.tryParse(_energyCtrl.text) ?? 14.0,
      numberDensityCm3: double.tryParse(_densityCtrl.text) ?? 1e23,
      targetMassA:
          double.tryParse(_massCtrl.text) ?? _selectedIsotope.atomicMassA,
      useMf4Angles: _useMf4,
      useMf6Distributions: _useMf6,
      endfFilePath: endfPath,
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
    final simColors = Theme.of(context).extension<SimulationColors>()!;

    return Scaffold(
      appBar: AppBar(title: const Text('Neutron Slab Transport & Deposit')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 350,
              child: ListView(
                children: [
                  ParticleSelectorField(
                    selectedElement: _selectedElement,
                    selectedIsotope: _selectedIsotope,
                    onElementChanged: _handleElementChanged,
                    onIsotopeChanged: _handleIsotopeChanged,
                  ),
                  const SizedBox(height: 12),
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
                        ? SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: simColors.primaryPathSoft,
                            ),
                          )
                        : const Icon(Icons.play_arrow),
                    label: Text(_isRunning ? 'Running...' : 'Run Simulation'),
                  ),
                ],
              ),
            ),
            VerticalDivider(width: 32, color: simColors.gridLine),
            Expanded(child: _buildResultsPane()),
          ],
        ),
      ),
    );
  }

  Widget _buildResultsPane() {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final simColors = theme.extension<SimulationColors>()!;

    if (_exceptionMessage != null) {
      return Text(
        'FFI / Runtime Error:\n$_exceptionMessage',
        style: TextStyle(color: colorScheme.error),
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
        'Simulation returned error code: ${res.errorCode} (check ENDF file or parameters).',
        style: TextStyle(color: colorScheme.error),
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
            _statChip(
              'Absorbed',
              '${res.absorbedCount}',
              fill: simColors.secondaryChannelSoft,
              border: simColors.secondaryChannel,
            ),
            _statChip(
              'Transmitted',
              '${res.transmittedCount}',
              fill: simColors.primaryPathSoft,
              border: simColors.primaryPath,
            ),
            _statChip(
              'Reflected',
              '${res.reflectedCount}',
              fill: colorScheme.surface,
              border: simColors.gridLine,
            ),
            _statChip(
              'Secondaries',
              '${res.spawnedSecondariesCount}',
              fill: simColors.secondaryChannelSoft,
              border: simColors.secondaryChannel,
            ),
            _statChip(
              'Total Deposit',
              '${res.totalDepositedEnergyMev.toStringAsFixed(2)} MeV',
              fill: simColors.primaryPathSoft,
              border: simColors.primaryPath,
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text(
          'Depth-Binned Energy Deposition (MeV)',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
          ),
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
                        color: simColors.primaryPath,
                        backgroundColor: simColors.primaryPathSoft,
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

  Widget _statChip(
    String label,
    String value, {
    required Color fill,
    required Color border,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
      ),
      child: Text(
        '$label: $value',
        style: TextStyle(
          color: colorScheme.onSurface,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
