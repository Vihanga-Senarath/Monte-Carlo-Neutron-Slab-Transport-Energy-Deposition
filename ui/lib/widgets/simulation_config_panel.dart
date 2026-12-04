import 'package:material_ui/material_ui.dart';
import 'package:ui/app_palette.dart';
import 'package:ui/theme/app_theme.dart';

import '../data/isotope_data.dart';
import '../data/periodic_table_data.dart';
import 'particle_selector_field.dart';

class SimulationConfigPanel extends StatelessWidget {
  const SimulationConfigPanel({
    super.key,
    required this.selectedElement,
    required this.selectedIsotope,
    required this.onElementChanged,
    required this.onIsotopeChanged,
    required this.neutronsController,
    required this.thicknessController,
    required this.binsController,
    required this.energyController,
    required this.densityController,
    required this.massController,
    required this.useMf4,
    required this.onUseMf4Changed,
    required this.useMf6,
    required this.onUseMf6Changed,
    required this.isRunning,
    required this.onRunPressed,
  });

  final PeriodicElementData selectedElement;
  final IsotopeData selectedIsotope;
  final ValueChanged<PeriodicElementData> onElementChanged;
  final ValueChanged<IsotopeData> onIsotopeChanged;
  final TextEditingController neutronsController;
  final TextEditingController thicknessController;
  final TextEditingController binsController;
  final TextEditingController energyController;
  final TextEditingController densityController;
  final TextEditingController massController;
  final bool useMf4;
  final ValueChanged<bool> onUseMf4Changed;
  final bool useMf6;
  final ValueChanged<bool> onUseMf6Changed;
  final bool isRunning;
  final VoidCallback onRunPressed;

  @override
  Widget build(BuildContext context) {
    final simColors = Theme.of(context).extension<SimulationColors>()!;

    return SizedBox(
      width: 350,
      child: ListView(
        children: [
          ParticleSelectorField(
            selectedElement: selectedElement,
            selectedIsotope: selectedIsotope,
            onElementChanged: onElementChanged,
            onIsotopeChanged: onIsotopeChanged,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: neutronsController,
            decoration: const InputDecoration(labelText: 'Num Neutrons'),
            keyboardType: TextInputType.number,
          ),
          TextField(
            controller: thicknessController,
            decoration: const InputDecoration(labelText: 'Slab Thickness (cm)'),
            keyboardType: TextInputType.number,
          ),
          TextField(
            controller: binsController,
            decoration: const InputDecoration(labelText: 'Num Bins'),
            keyboardType: TextInputType.number,
          ),
          TextField(
            controller: energyController,
            decoration: const InputDecoration(
              labelText: 'Initial Energy (MeV)',
            ),
            keyboardType: TextInputType.number,
          ),
          TextField(
            controller: densityController,
            decoration: const InputDecoration(
              labelText: 'Number Density (cm^-3)',
            ),
          ),
          TextField(
            controller: massController,
            decoration: const InputDecoration(labelText: 'Target Mass A'),
            keyboardType: TextInputType.number,
          ),
          SwitchListTile(
            title: const Text('Use MF=4 Angular'),
            value: useMf4,
            onChanged: onUseMf4Changed,
          ),
          SwitchListTile(
            title: const Text('Use MF=6 Energy-Angle'),
            value: useMf6,
            onChanged: onUseMf6Changed,
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: isRunning ? null : onRunPressed,
            icon: isRunning
                ? SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: simColors.primaryPathSoft,
                    ),
                  )
                : const Icon(Icons.play_arrow),
            label: Text(isRunning ? 'Running...' : 'Run Simulation'),
          ),
        ],
      ),
    );
  }
}
