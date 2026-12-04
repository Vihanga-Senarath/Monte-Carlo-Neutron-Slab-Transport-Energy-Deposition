import 'package:material_ui/material_ui.dart';
import 'package:ui/app_palette.dart';

import '../data/isotope_data.dart';
import '../data/periodic_table_data.dart';

class PeriodicTablePicker extends StatefulWidget {
  const PeriodicTablePicker({super.key, this.initialAtomicNumber});

  final int? initialAtomicNumber;

  @override
  State<PeriodicTablePicker> createState() => _PeriodicTablePickerState();
}

class _PeriodicTablePickerState extends State<PeriodicTablePicker> {
  String _query = '';
  bool _onlyWithCatalogIsotopes = false;

  List<PeriodicElementData> get _filtered {
    final q = _query.trim().toLowerCase();
    return PeriodicTableData.elements.where((el) {
      if (_onlyWithCatalogIsotopes &&
          IsotopeCatalogData.forAtomicNumber(el.atomicNumber).isEmpty) {
        return false;
      }
      if (q.isEmpty) return true;
      return el.symbol.toLowerCase().contains(q) ||
          el.name.toLowerCase().contains(q) ||
          '${el.atomicNumber}' == q;
    }).toList();
  }

  PeriodicElementData? _elementAtGridSlot(int rowIndex, int colIndex) {
    final period = rowIndex + 1;
    final group = colIndex + 1;

    if (period >= 1 && period <= 7) {
      for (final el in PeriodicTableData.elements) {
        if (!el.isLanthanide &&
            !el.isActinide &&
            el.period == period &&
            el.group == group) {
          return el;
        }
      }
      return null;
    }

    if (rowIndex == 8 && colIndex >= 2 && colIndex <= 16) {
      final targetZ = 57 + (colIndex - 2);
      for (final el in PeriodicTableData.elements) {
        if (el.atomicNumber == targetZ) return el;
      }
    }

    if (rowIndex == 9 && colIndex >= 2 && colIndex <= 16) {
      final targetZ = 89 + (colIndex - 2);
      for (final el in PeriodicTableData.elements) {
        if (el.atomicNumber == targetZ) return el;
      }
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final simColors = theme.extension<SimulationColors>()!;
    final filtered = _filtered;
    final useSearchGrid = _query.trim().isNotEmpty || _onlyWithCatalogIsotopes;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: const Text('Select Target Element'),
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.close),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 360,
                  child: TextField(
                    decoration: InputDecoration(
                      hintText:
                          'Search symbol, name, or Z (e.g. Fe, Carbon, 26)',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onChanged: (value) => setState(() => _query = value),
                  ),
                ),
                FilterChip(
                  label: const Text('Catalog Isotopes Only'),
                  selected: _onlyWithCatalogIsotopes,
                  onSelected: (selected) {
                    setState(() => _onlyWithCatalogIsotopes = selected);
                  },
                ),
                _LegendItem(
                  label: 'Current Element',
                  fill: simColors.primaryPathSoft,
                  border: simColors.primaryPath,
                ),
                _LegendItem(
                  label: 'Isotopes in Catalog',
                  fill: colorScheme.surface,
                  border: simColors.gridLine,
                ),
                _LegendItem(
                  label: 'Fallback Mass Only',
                  fill: simColors.secondaryChannelSoft,
                  border: simColors.secondaryChannel,
                ),
              ],
            ),
            const SizedBox(height: 18),
            Expanded(
              child: useSearchGrid
                  ? GridView.builder(
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 150,
                            mainAxisExtent: 100,
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 10,
                          ),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final el = filtered[index];
                        return _ElementTile(
                          element: el,
                          isCurrent:
                              el.atomicNumber == widget.initialAtomicNumber,
                          hasCatalogIsotopes:
                              IsotopeCatalogData.forAtomicNumber(
                                el.atomicNumber,
                              ).isNotEmpty,
                          onTap: () => Navigator.of(context).pop(el),
                        );
                      },
                    )
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        const columns = 18;
                        const rows = 10;
                        const spacing = 6.0;
                        final tileWidth =
                            (constraints.maxWidth - (columns - 1) * spacing) /
                            columns;
                        final tileHeight =
                            (constraints.maxHeight - (rows - 1) * spacing) /
                            rows;
                        final cellSize = tileWidth < tileHeight
                            ? tileWidth
                            : tileHeight;
                        final gridWidth =
                            cellSize * columns + spacing * (columns - 1);
                        final gridHeight =
                            cellSize * rows + spacing * (rows - 1);

                        return Center(
                          child: SizedBox(
                            width: gridWidth,
                            height: gridHeight,
                            child: GridView.builder(
                              physics: const NeverScrollableScrollPhysics(),
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: columns,
                                    mainAxisSpacing: spacing,
                                    crossAxisSpacing: spacing,
                                    childAspectRatio: 1.0,
                                  ),
                              itemCount: rows * columns,
                              itemBuilder: (context, cellIndex) {
                                final rowIndex = cellIndex ~/ columns;
                                final colIndex = cellIndex % columns;
                                if (rowIndex == 7) {
                                  return const SizedBox.shrink();
                                }
                                final el = _elementAtGridSlot(
                                  rowIndex,
                                  colIndex,
                                );
                                if (el == null) {
                                  return const SizedBox.shrink();
                                }
                                return _ElementTile(
                                  element: el,
                                  isCurrent:
                                      el.atomicNumber ==
                                      widget.initialAtomicNumber,
                                  hasCatalogIsotopes:
                                      IsotopeCatalogData.forAtomicNumber(
                                        el.atomicNumber,
                                      ).isNotEmpty,
                                  onTap: () => Navigator.of(context).pop(el),
                                );
                              },
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ElementTile extends StatelessWidget {
  const _ElementTile({
    required this.element,
    required this.isCurrent,
    required this.hasCatalogIsotopes,
    required this.onTap,
  });

  final PeriodicElementData element;
  final bool isCurrent;
  final bool hasCatalogIsotopes;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final simColors = theme.extension<SimulationColors>()!;

    final fillColor = isCurrent
        ? simColors.primaryPathSoft
        : hasCatalogIsotopes
        ? colorScheme.surface
        : simColors.secondaryChannelSoft;

    final borderColor = isCurrent
        ? simColors.primaryPath
        : hasCatalogIsotopes
        ? simColors.gridLine
        : simColors.secondaryChannel;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: fillColor,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: borderColor, width: isCurrent ? 2 : 1),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${element.atomicNumber}',
              style: theme.textTheme.labelSmall?.copyWith(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
            Center(
              child: Text(
                element.symbol,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
            ),
            Text(
              element.name,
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

class _LegendItem extends StatelessWidget {
  const _LegendItem({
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
