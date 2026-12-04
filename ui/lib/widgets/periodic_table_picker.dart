
import 'package:material_ui/material_ui.dart';
import 'package:ui/app_palette.dart';
import '../models/nuclide_catalog.dart';

class PeriodicTablePicker extends StatefulWidget {
  const PeriodicTablePicker({super.key, required this.initialSelection});

  final NuclideOption initialSelection;

  @override
  State<PeriodicTablePicker> createState() => _PeriodicTablePickerState();
}

class _PeriodicTablePickerState extends State<PeriodicTablePicker> {
  String _query = '';
  late NuclideOption _candidate;

  @override
  void initState() {
    super.initState();
    _candidate = widget.initialSelection;
  }

  List<NuclideOption> get _filtered {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return NuclideCatalog.entries;
    return NuclideCatalog.entries.where((item) {
      return item.symbol.toLowerCase().contains(q) ||
          item.name.toLowerCase().contains(q) ||
          item.label.toLowerCase().contains(q) ||
          '${item.atomicNumber}' == q;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final simColors = theme.extension<SimulationColors>()!;
    final items = _filtered;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'Select Target Nuclide',
                style: theme.textTheme.titleLarge?.copyWith(
                  color: colorScheme.onSurface,
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            decoration: InputDecoration(
              hintText:
                  'Filter by symbol, name, Z, or nuclide (e.g. Fe-56, C, 26)',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onChanged: (value) => setState(() => _query = value),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              _LegendChip(
                label: 'Selected',
                fill: simColors.primaryPathSoft,
                border: simColors.primaryPath,
              ),
              _LegendChip(
                label: 'ENDF Ready',
                fill: colorScheme.surface,
                border: simColors.gridLine,
              ),
              _LegendChip(
                label: 'Highlight / Secondary',
                fill: simColors.secondaryChannelSoft,
                border: simColors.secondaryChannel,
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 290,
            child: _query.trim().isNotEmpty
                ? GridView.builder(
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 120,
                          mainAxisExtent: 84,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                        ),
                    itemCount: items.length,
                    itemBuilder: (context, index) => _ElementTile(
                      option: items[index],
                      isSelected:
                          items[index].endfFilePath == _candidate.endfFilePath,
                      onTap: () => setState(() => _candidate = items[index]),
                    ),
                  )
                : SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(
                      width: 18 * 76,
                      child: GridView.builder(
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 18,
                              mainAxisSpacing: 6,
                              crossAxisSpacing: 6,
                              childAspectRatio: 0.9,
                            ),
                        itemCount: 7 * 18,
                        itemBuilder: (context, cellIndex) {
                          final period = (cellIndex ~/ 18) + 1;
                          final group = (cellIndex % 18) + 1;
                          NuclideOption? match;
                          for (final item in NuclideCatalog.entries) {
                            if (item.period == period && item.group == group) {
                              match = item;
                              break;
                            }
                          }
                          if (match == null) {
                            return const SizedBox.shrink();
                          }
                          final item = match;
                          return _ElementTile(
                            option: item,
                            isSelected:
                                item.endfFilePath == _candidate.endfFilePath,
                            onTap: () => setState(() => _candidate = item),
                          );
                        },
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Selected: ${_candidate.label} · ${_candidate.endfFilePath}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurface,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 12),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(_candidate),
                child: const Text('Use Particle'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ElementTile extends StatelessWidget {
  const _ElementTile({
    required this.option,
    required this.isSelected,
    required this.onTap,
  });

  final NuclideOption option;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final simColors = theme.extension<SimulationColors>()!;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: isSelected ? simColors.primaryPathSoft : colorScheme.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? simColors.primaryPath : simColors.gridLine,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${option.atomicNumber}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurface,
                  ),
                ),
                Text(
                  '${option.massNumber}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            Center(
              child: Text(
                option.symbol,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
            ),
            Text(
              option.name,
              style: theme.textTheme.labelSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendChip extends StatelessWidget {
  const _LegendChip({
    required this.label,
    required this.fill,
    required this.border,
  });

  final String label;
  final Color fill;
  final Color border;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: fill,
            border: Border.all(color: border),
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium
              ?.copyWith(color: colorScheme.onSurface),
        ),
      ],
    );
  }
}
