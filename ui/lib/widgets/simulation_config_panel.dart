import 'package:material_ui/material_ui.dart';
import 'package:ui/app_palette.dart';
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
    required this.useEndfFile,
    required this.onUseEndfFileChanged,
    required this.neutronsController,
    required this.thicknessController,
    required this.widthController,
    required this.depthController,
    required this.binsController,
    required this.binsXController,
    required this.binsYController,
    required this.binsZController,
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
  final bool useEndfFile;
  final ValueChanged<bool> onUseEndfFileChanged;
  final TextEditingController neutronsController;
  final TextEditingController thicknessController;
  final TextEditingController widthController;
  final TextEditingController depthController;
  final TextEditingController binsController;
  final TextEditingController binsXController;
  final TextEditingController binsYController;
  final TextEditingController binsZController;
  final TextEditingController energyController;
  final TextEditingController densityController;
  final TextEditingController massController;
  final bool useMf4;
  final ValueChanged<bool> onUseMf4Changed;
  final bool useMf6;
  final ValueChanged<bool> onUseMf6Changed;
  final bool isRunning;
  final VoidCallback onRunPressed;

  static const double _borderWidth = 2.0;
  static const double _shadowOffset = 4.0;
  static const BorderRadius _sharpRadius = BorderRadius.all(Radius.circular(4));

  InputDecoration _brutalInputDecoration(
    BuildContext context, {
    required String labelText,
    String? suffixText,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final ink = colorScheme.onSurface;

    return InputDecoration(
      labelText: labelText,
      suffixText: suffixText,
      labelStyle: TextStyle(
        color: ink.withValues(alpha: 0.78),
        fontWeight: FontWeight.w600,
      ),
      floatingLabelStyle: TextStyle(color: ink, fontWeight: FontWeight.w800),
      filled: true,
      fillColor: colorScheme.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      enabledBorder: OutlineInputBorder(
        borderRadius: _sharpRadius,
        borderSide: BorderSide(color: ink, width: _borderWidth),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: _sharpRadius,
        borderSide: BorderSide(color: ink, width: 2.5),
      ),
    );
  }

  Widget _buildBrutalCard({
    required BuildContext context,
    required String title,
    required Widget child,
    Color? headerAccent,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final simColors = Theme.of(context).extension<SimulationColors>()!;
    final ink = colorScheme.onSurface;
    final accent = headerAccent ?? simColors.primaryPathSoft;

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: accent,
              border: Border(
                bottom: BorderSide(color: ink, width: _borderWidth),
              ),
            ),
            child: Text(
              title.toUpperCase(),
              style: TextStyle(
                color: ink,
                fontSize: 12,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.8,
              ),
            ),
          ),
          Padding(padding: const EdgeInsets.all(12), child: child),
        ],
      ),
    );
  }

  Widget _buildBrutalSwitchTile({
    required BuildContext context,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    required Color activeTrackColor,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final ink = colorScheme.onSurface;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: value
            ? activeTrackColor.withValues(alpha: 0.22)
            : colorScheme.surfaceContainerLowest,
        borderRadius: _sharpRadius,
        border: Border.all(color: ink, width: 1.75),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: ink,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: ink.withValues(alpha: 0.72),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: ink,
            activeTrackColor: activeTrackColor,
            inactiveThumbColor: ink,
            inactiveTrackColor: colorScheme.surfaceContainerHighest,
            trackOutlineColor: WidgetStatePropertyAll(ink),
            trackOutlineWidth: const WidgetStatePropertyAll(1.5),
          ),
        ],
      ),
    );
  }

  Widget _buildRunButton(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final simColors = Theme.of(context).extension<SimulationColors>()!;
    final ink = colorScheme.onSurface;
    final buttonBg = isRunning
        ? simColors.secondaryChannelSoft
        : simColors.primaryPath;

    final double pressShift = isRunning ? 2.0 : 0.0;
    final double shadowDist = isRunning ? 2.0 : _shadowOffset;

    return GestureDetector(
      onTap: isRunning ? null : onRunPressed,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
        transform: Matrix4.translationValues(pressShift, pressShift, 0),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: buttonBg,
          borderRadius: _sharpRadius,
          border: Border.all(color: ink, width: _borderWidth),
          boxShadow: [
            BoxShadow(
              color: ink,
              offset: Offset(shadowDist, shadowDist),
              blurRadius: 0,
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (isRunning)
              SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2.5, color: ink),
              )
            else
              Icon(Icons.play_arrow_rounded, color: ink, size: 22),
            const SizedBox(width: 8),
            Text(
              isRunning ? 'RUNNING SIMULATION...' : 'RUN SIMULATION',
              style: TextStyle(
                color: ink,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.6,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final simColors = Theme.of(context).extension<SimulationColors>()!;

    return SizedBox(
      width: 360,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(4, 4, 8, 16),
        children: [
          _buildBrutalCard(
            context: context,
            title: 'Target Nuclide',
            headerAccent: simColors.primaryPathSoft,
            child: ParticleSelectorField(
              selectedElement: selectedElement,
              selectedIsotope: selectedIsotope,
              onElementChanged: onElementChanged,
              onIsotopeChanged: onIsotopeChanged,
              useEndfFile: useEndfFile,
              onUseEndfFileChanged: onUseEndfFileChanged,
            ),
          ),
          const SizedBox(height: 14),
          _buildBrutalCard(
            context: context,
            title: 'Source & Slab Geometry',
            headerAccent: colorScheme.surfaceContainerHighest,
            child: Column(
              children: [
                TextField(
                  controller: neutronsController,
                  decoration: _brutalInputDecoration(
                    context,
                    labelText: 'Num Neutrons',
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: energyController,
                  decoration: _brutalInputDecoration(
                    context,
                    labelText: 'Initial Energy',
                    suffixText: 'MeV',
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: thicknessController,
                        decoration: _brutalInputDecoration(
                          context,
                          labelText: 'Thickness',
                          suffixText: 'cm',
                        ),
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: widthController,
                        decoration: _brutalInputDecoration(
                          context,
                          labelText: 'Width',
                          suffixText: 'cm',
                        ),
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: depthController,
                  decoration: _brutalInputDecoration(
                    context,
                    labelText: 'Depth',
                    suffixText: 'cm',
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: binsXController,
                        decoration: _brutalInputDecoration(
                          context,
                          labelText: 'Bins X',
                        ),
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: binsYController,
                        decoration: _brutalInputDecoration(
                          context,
                          labelText: 'Bins Y',
                        ),
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: binsZController,
                        decoration: _brutalInputDecoration(
                          context,
                          labelText: 'Bins Z',
                        ),
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: binsController,
                  decoration: _brutalInputDecoration(
                    context,
                    labelText: '1D Depth Bins',
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: densityController,
                  decoration: _brutalInputDecoration(
                    context,
                    labelText: 'Number Density',
                    suffixText: 'cm⁻³',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: massController,
                  decoration: _brutalInputDecoration(
                    context,
                    labelText: 'Target Mass A',
                  ),
                  keyboardType: TextInputType.number,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _buildBrutalCard(
            context: context,
            title: 'ENDF Distributions',
            headerAccent: simColors.secondaryChannelSoft,
            child: Column(
              children: [
                _buildBrutalSwitchTile(
                  context: context,
                  title: 'Use MF=4 Angular',
                  subtitle: 'Angular distribution tables',
                  value: useMf4,
                  onChanged: onUseMf4Changed,
                  activeTrackColor: simColors.primaryPath,
                ),
                const SizedBox(height: 10),
                _buildBrutalSwitchTile(
                  context: context,
                  title: 'Use MF=6 Energy-Angle',
                  subtitle: 'Correlated secondary spectra',
                  value: useMf6,
                  onChanged: onUseMf6Changed,
                  activeTrackColor: simColors.secondaryChannel,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _buildRunButton(context),
        ],
      ),
    );
  }
}
