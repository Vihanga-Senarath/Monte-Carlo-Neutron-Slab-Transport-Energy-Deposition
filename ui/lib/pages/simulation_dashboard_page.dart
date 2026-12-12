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
  final _widthCtrl = TextEditingController(text: '10.0');
  final _depthCtrl = TextEditingController(text: '10.0');
  final _binsCtrl = TextEditingController(text: '10');
  final _binsXCtrl = TextEditingController(text: '10');
  final _binsYCtrl = TextEditingController(text: '10');
  final _binsZCtrl = TextEditingController(text: '10');
  final _energyCtrl = TextEditingController(text: '14.0');
  final _densityCtrl = TextEditingController(text: '1e23');
  final _massCtrl = TextEditingController(text: '55.935');

  late final SimulationRunnerController _runner;

  PeriodicElementData _selectedElement = PeriodicTableData.elements.firstWhere(
    (el) => el.atomicNumber == 26,
  );
  late IsotopeData _selectedIsotope;

  bool _useEndfFile = true;
  bool _useMf4 = true;
  bool _useMf6 = true;
  bool _isRunning = false;
  bool _isCancelling = false;
  int _completedNeutrons = 0;
  int _totalNeutrons = 0;
  Duration _elapsed = Duration.zero;
  String _stageLabel = 'Transporting neutrons...';
  SimResult? _result;
  String? _exceptionMessage;

  static const double _borderWidth = 2.0;
  static const double _shadowOffset = 4.0;
  static const BorderRadius _sharpRadius = BorderRadius.all(Radius.circular(4));

  @override
  void initState() {
    super.initState();
    _runner = SimulationRunnerController();
    _selectedIsotope = IsotopeCatalogData.defaultForElement(
      atomicNumber: _selectedElement.atomicNumber,
      symbol: _selectedElement.symbol,
      fallbackAtomicWeight: _selectedElement.atomicWeight,
    );
    _massCtrl.text = _selectedIsotope.atomicMassA.toString();
  }

  @override
  void dispose() {
    _runner.dispose();
    _neutronsCtrl.dispose();
    _thicknessCtrl.dispose();
    _widthCtrl.dispose();
    _depthCtrl.dispose();
    _binsCtrl.dispose();
    _binsXCtrl.dispose();
    _binsYCtrl.dispose();
    _binsZCtrl.dispose();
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

  void _handleCancelSimulation() {
    if (!_isRunning || _isCancelling) return;
    setState(() {
      _isCancelling = true;
      _stageLabel = 'Cancelling simulation...';
    });
    _runner.requestCancel();
  }

  Future<void> _runSimulation() async {
    if (_isRunning) return;

    final endfPath = _useEndfFile ? _selectedIsotope.buildEndfFilePath() : '';
    final config = SimConfigInput(
      numNeutrons: int.tryParse(_neutronsCtrl.text) ?? 100000,
      slabThicknessCm: double.tryParse(_thicknessCtrl.text) ?? 10.0,
      slabWidthCm: double.tryParse(_widthCtrl.text) ?? 10.0,
      slabDepthCm: double.tryParse(_depthCtrl.text) ?? 10.0,
      numBins: int.tryParse(_binsCtrl.text) ?? 10,
      numBinsX: int.tryParse(_binsXCtrl.text) ?? 10,
      numBinsY: int.tryParse(_binsYCtrl.text) ?? 10,
      numBinsZ: int.tryParse(_binsZCtrl.text) ?? 10,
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
      _isCancelling = false;
      _completedNeutrons = 0;
      _totalNeutrons = config.numNeutrons;
      _elapsed = Duration.zero;
      _stageLabel = _useEndfFile
          ? 'Loading ENDF & transporting neutrons...'
          : 'Transporting neutrons...';
      _result = null;
      _exceptionMessage = null;
    });

    try {
      final res = await _runner.run(
        config,
        onProgress: (update) {
          if (!mounted) return;
          setState(() {
            _completedNeutrons = update.completedNeutrons;
            _totalNeutrons = update.totalNeutrons;
            _elapsed = update.elapsed;
            if (!_isCancelling) {
              _stageLabel = update.completedNeutrons == 0
                  ? 'Loading ENDF & starting workers...'
                  : 'Transporting neutrons...';
            }
          });
        },
      );
      if (!mounted) return;
      setState(() => _result = res.errorCode == 4 ? null : res);
    } catch (e) {
      if (!mounted) return;
      setState(() => _exceptionMessage = e.toString());
    } finally {
      if (mounted) {
        setState(() {
          _isRunning = false;
          _isCancelling = false;
        });
      }
    }
  }

  Widget _buildBrutalHeader(
    BuildContext context,
    ColorScheme colorScheme,
    SimulationColors simColors,
  ) {
    final ink = colorScheme.onSurface;
    final statusText = !_isRunning
        ? 'READY'
        : _isCancelling
        ? 'CANCELLING'
        : 'RUNNING';

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: simColors.primaryPathSoft,
        borderRadius: _sharpRadius,
        border: Border.all(color: ink, width: _borderWidth),
        boxShadow: [
          BoxShadow(
            color: ink,
            offset: const Offset(_shadowOffset, _shadowOffset),
            blurRadius: 0,
          ),
        ],
      ),
      child: Row(
        children: [
          Image.asset(
            'assets/images/logo.png',
            width: 34,
            height: 34,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.medium,
            semanticLabel: 'Neutron Slab Transport logo',
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: simColors.primaryPath,
              borderRadius: const BorderRadius.all(Radius.circular(3)),
              border: Border.all(color: ink, width: 1.75),
            ),
            child: Text(
              '1D/2D/3D MONTE CARLO',
              style: TextStyle(
                color: ink,
                fontSize: 11,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.7,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'NEUTRON SLAB TRANSPORT & ENERGY DEPOSITION',
              style: TextStyle(
                color: ink,
                fontSize: 15,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.5,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: _isRunning
                  ? simColors.secondaryChannelSoft
                  : colorScheme.surface,
              borderRadius: const BorderRadius.all(Radius.circular(3)),
              border: Border.all(color: ink, width: 1.75),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _isRunning
                        ? simColors.secondaryChannel
                        : simColors.primaryPath,
                    shape: BoxShape.circle,
                    border: Border.all(color: ink, width: 1.25),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  statusText,
                  style: TextStyle(
                    color: ink,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.6,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final simColors = Theme.of(context).extension<SimulationColors>()!;
    final ink = colorScheme.onSurface;

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainerLowest,
      body: SafeArea(
        child: Column(
          children: [
            _buildBrutalHeader(context, colorScheme, simColors),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SimulationConfigPanel(
                      selectedElement: _selectedElement,
                      selectedIsotope: _selectedIsotope,
                      onElementChanged: _handleElementChanged,
                      onIsotopeChanged: _handleIsotopeChanged,
                      useEndfFile: _useEndfFile,
                      onUseEndfFileChanged: (v) =>
                          setState(() => _useEndfFile = v),
                      neutronsController: _neutronsCtrl,
                      thicknessController: _thicknessCtrl,
                      widthController: _widthCtrl,
                      depthController: _depthCtrl,
                      binsController: _binsCtrl,
                      binsXController: _binsXCtrl,
                      binsYController: _binsYCtrl,
                      binsZController: _binsZCtrl,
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
                    const SizedBox(width: 12),
                    Container(width: _borderWidth, color: ink),
                    const SizedBox(width: 16),
                    Expanded(
                      child: SimulationResultsPane(
                        result: _result,
                        exceptionMessage: _exceptionMessage,
                        isRunning: _isRunning,
                        isCancelling: _isCancelling,
                        completedNeutrons: _completedNeutrons,
                        totalNeutrons: _totalNeutrons,
                        elapsed: _elapsed,
                        stageLabel: _stageLabel,
                        onCancel: _handleCancelSimulation,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
