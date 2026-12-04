import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:ui/app_palette.dart';

import '../data/isotope_data.dart';
import '../data/periodic_table_data.dart';
import '../main.dart' show resolveRepoRelativePath;
import 'periodic_table_picker.dart';

class ParticleSelectorField extends StatelessWidget {
  const ParticleSelectorField({
    super.key,
    required this.selectedElement,
    required this.selectedIsotope,
    required this.onElementChanged,
    required this.onIsotopeChanged,
  });

  final PeriodicElementData selectedElement;
  final IsotopeData selectedIsotope;
  final ValueChanged<PeriodicElementData> onElementChanged;
  final ValueChanged<IsotopeData> onIsotopeChanged;

  Future<void> _openPeriodicTable(BuildContext context) async {
    final pickedElement = await showModalBottomSheet<PeriodicElementData>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => PeriodicTablePicker(
        initialAtomicNumber: selectedElement.atomicNumber,
      ),
    );

    if (pickedElement != null) {
      onElementChanged(pickedElement);
    }
  }

  bool _checkEndfExists(String relativePath) {
    final resolved = resolveRepoRelativePath(relativePath);
    return File(resolved).existsSync();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final simColors = theme.extension<SimulationColors>()!;

    final isotopes = IsotopeCatalogData.forAtomicNumber(
      selectedElement.atomicNumber,
    );
    final endfPath = selectedIsotope.buildEndfFilePath();
    final endfAvailable = _checkEndfExists(endfPath);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: simColors.gridLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 50,
                height: 50,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: simColors.primaryPathSoft,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: simColors.primaryPath),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${selectedElement.atomicNumber}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurface,
                      ),
                    ),
                    Text(
                      selectedElement.symbol,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${selectedIsotope.label} · ${selectedElement.name}',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'A = ${selectedIsotope.atomicMassA.toStringAsFixed(3)} · $endfPath',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.tonalIcon(
                onPressed: () => _openPeriodicTable(context),
                icon: const Icon(Icons.grid_view_rounded),
                label: const Text('Select Particle'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: endfAvailable
                      ? simColors.primaryPathSoft
                      : simColors.secondaryChannelSoft,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: endfAvailable
                        ? simColors.primaryPath
                        : simColors.secondaryChannel,
                  ),
                ),
                child: Text(
                  endfAvailable ? 'ENDF File Available' : 'ENDF File Not Found',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                isotopes.length <= 1
                    ? 'Single isotope selected automatically'
                    : '${isotopes.length} isotopes available',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          if (isotopes.length > 1) ...[
            const SizedBox(height: 10),
            Text(
              'Select Isotope:',
              style: theme.textTheme.labelMedium?.copyWith(
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: isotopes.map((iso) {
                final isSelected =
                    iso.label == selectedIsotope.label &&
                    iso.massNumber == selectedIsotope.massNumber;
                return ChoiceChip(
                  label: Text('${iso.label} (A=${iso.atomicMassA})'),
                  selected: isSelected,
                  onSelected: (_) => onIsotopeChanged(iso),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}
