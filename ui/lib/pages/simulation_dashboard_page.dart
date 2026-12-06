import 'package:material_ui/material_ui.dart';
import 'package:ui/app_palette.dart';

import '../data/isotope_data.dart';
import '../data/periodic_table_data.dart';
import '../models/sim_result.dart';
import '../services/simulation_runner.dart';
import '../widgets/simulation_config_panel.dart';
import '../widgets/simulation_results_pane.dart';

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

  bool _useEndfFile = true;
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
    final endfPath = _useEndfFile ? _selectedIsotope.buildEndfFilePath() : '';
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
      setState(() => _result = res);
    } catch (e) {
      setState(() => _exceptionMessage = e.toString());
    } finally {
      setState(() => _isRunning = false);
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
            SimulationConfigPanel(
              selectedElement: _selectedElement,
              selectedIsotope: _selectedIsotope,
              onElementChanged: _handleElementChanged,
              onIsotopeChanged: _handleIsotopeChanged,
              useEndfFile: _useEndfFile,
              onUseEndfFileChanged: (v) => setState(() => _useEndfFile = v),
              neutronsController: _neutronsCtrl,
              thicknessController: _thicknessCtrl,
              binsController: _binsCtrl,
              energyController: _energyCtrl,
              densityController: _densityCtrl,
              massController: _massCtrl,
              useMf4: _useMf4,
              onUseMf4Changed: (v) => setState(() => _useMf4 = v),
              useMf6: _useMf6,
              onUseMf6Changed: (v) => setState(() => _useMf6 = v),
              isRunning: _isRunning,
              onRunPressed: _runSimulation,
            ),
            VerticalDivider(width: 32, color: simColors.gridLine),
            Expanded(
              child: SimulationResultsPane(
                result: _result,
                exceptionMessage: _exceptionMessage,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
