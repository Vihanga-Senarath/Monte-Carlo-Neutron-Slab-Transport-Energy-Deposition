import 'package:material_ui/material_ui.dart';
import 'package:ui/app_palette.dart';
import 'package:ui/enums/element_category.dart';
import 'package:ui/theme/element_category_style.dart';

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
  ElementCategory? _selectedCategory;

  List<PeriodicElementData> get _filtered {
    final q = _query.trim().toLowerCase();
    return PeriodicTableData.elements.where((el) {
      if (_selectedCategory != null && el.category != _selectedCategory) {
        return false;
      }
      if (_onlyWithCatalogIsotopes &&
          IsotopeCatalogData.forAtomicNumber(el.atomicNumber).isEmpty) {
        return false;
      }
      if (q.isEmpty) return true;
      return el.symbol.toLowerCase().contains(q) ||
          el.name.toLowerCase().contains(q) ||
          el.category.label.toLowerCase().contains(q) ||
          '${el.atomicNumber}' == q;
    }).toList();
  }

  bool get _hasActiveFilters =>
      _query.trim().isNotEmpty ||
      _onlyWithCatalogIsotopes ||
      _selectedCategory != null;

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
    final borderInk = colorScheme.onSurface;
    final filtered = _filtered;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        elevation: 0,
        shape: Border(bottom: BorderSide(color: borderInk, width: 2.5)),
        title: const Text(
          'PERIODIC TABLE · SELECT ELEMENT',
          style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 0.6),
        ),
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.close),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                SizedBox(
                  width: 340,
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'Search symbol, name, type, or Z...',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: colorScheme.surface,
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(4),
                        borderSide: BorderSide(color: borderInk, width: 2),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(4),
                        borderSide: BorderSide(color: borderInk, width: 2.5),
                      ),
                    ),
                    onChanged: (value) => setState(() => _query = value),
                  ),
                ),
                const SizedBox(width: 12),
                FilterChip(
                  label: const Text('Catalog Isotopes Only'),
                  selected: _onlyWithCatalogIsotopes,
                  side: BorderSide(color: borderInk, width: 2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                  ),
                  onSelected: (v) =>
                      setState(() => _onlyWithCatalogIsotopes = v),
                ),
                if (_hasActiveFilters) ...[
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () => setState(() {
                      _query = '';
                      _onlyWithCatalogIsotopes = false;
                      _selectedCategory = null;
                    }),
                    child: const Text('Reset Filters'),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ElementCategory.values.map((category) {
                final active = _selectedCategory == category;
                final fill = category.neoBrutalistFill(colorScheme);
                return InkWell(
                  onTap: () => setState(() {
                    _selectedCategory = active ? null : category;
                  }),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: fill,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: borderInk,
                        width: active ? 2.5 : 1.75,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: borderInk,
                          offset: Offset(active ? 3 : 2, active ? 3 : 2),
                          blurRadius: 0,
                        ),
                      ],
                    ),
                    child: Text(
                      category.label,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: borderInk,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: _hasActiveFilters
                  ? GridView.builder(
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 155,
                            mainAxisExtent: 104,
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 10,
                          ),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final el = filtered[index];
                        return _NeoBrutalElementTile(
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
                                return _NeoBrutalElementTile(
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

class _NeoBrutalElementTile extends StatelessWidget {
  const _NeoBrutalElementTile({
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
    final borderInk = colorScheme.onSurface;
    final fill = element.category.neoBrutalistFill(colorScheme);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: isCurrent ? simColors.primaryPath : borderInk,
            width: isCurrent ? 3 : 2,
          ),
          boxShadow: [
            BoxShadow(
              color: borderInk,
              offset: const Offset(2.5, 2.5),
              blurRadius: 0,
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${element.atomicNumber}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: borderInk,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (hasCatalogIsotopes)
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: borderInk,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
            Center(
              child: Text(
                element.symbol,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: borderInk,
                ),
              ),
            ),
            Text(
              element.name,
              style: theme.textTheme.labelSmall?.copyWith(
                color: borderInk,
                fontWeight: FontWeight.w600,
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
