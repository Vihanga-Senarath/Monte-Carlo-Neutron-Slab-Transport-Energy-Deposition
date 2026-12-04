import 'package:material_ui/material_ui.dart';
import 'package:ui/app_palette.dart';
import 'package:ui/widgets/periodic_table_picker.dart';
import '../models/nuclide_catalog.dart';

class ParticleSelectorField extends StatelessWidget {
  const ParticleSelectorField({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final NuclideOption selected;
  final ValueChanged<NuclideOption> onSelected;

  Future<void> _openPicker(BuildContext context) async {
    final picked = await showModalBottomSheet<NuclideOption>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => PeriodicTablePicker(initialSelection: selected),
    );
    if (picked != null) {
      onSelected(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final simColors = theme.extension<SimulationColors>()!;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: simColors.gridLine),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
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
                  '${selected.atomicNumber}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurface,
                  ),
                ),
                Text(
                  selected.symbol,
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
                  '${selected.label} (${selected.name})',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'A = ${selected.atomicMassA.toStringAsFixed(3)} · ${selected.endfFilePath}',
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
            onPressed: () => _openPicker(context),
            icon: const Icon(Icons.grid_view_rounded),
            label: const Text('Select Particle'),
          ),
        ],
      ),
    );
  }
}