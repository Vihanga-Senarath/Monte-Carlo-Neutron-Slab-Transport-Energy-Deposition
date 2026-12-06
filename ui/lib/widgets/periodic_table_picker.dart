import 'package:material_ui/material_ui.dart';
import 'package:ui/enums/element_category.dart';
import 'package:ui/theme/element_category_style.dart';
import 'package:ui/widgets/periodic_table_element.dart';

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
    const double toolbarHeight = 44;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        elevation: 0,
        shape: Border(bottom: BorderSide(color: borderInk, width: 2.5)),
        title: const Text(
          'SELECT ELEMENT',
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 340,
                  height: toolbarHeight,
                  child: TextField(
                    textAlignVertical: TextAlignVertical.center,
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: 'Search symbol, name, type, or Z...',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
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
                SizedBox(
                  height: toolbarHeight - 6,
                  child: InkWell(
                    onTap: () => setState(
                      () =>
                          _onlyWithCatalogIsotopes = !_onlyWithCatalogIsotopes,
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _onlyWithCatalogIsotopes
                            ? colorScheme.primaryContainer
                            : colorScheme.surface,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: borderInk, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: borderInk,
                            offset: const Offset(2.5, 2.5),
                            blurRadius: 0,
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_onlyWithCatalogIsotopes) ...[
                            Icon(Icons.check, size: 18, color: borderInk),
                            const SizedBox(width: 6),
                          ],
                          Text(
                            'Catalog Isotopes Only',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: borderInk,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (_hasActiveFilters) ...[
                  const SizedBox(width: 10),
                  SizedBox(
                    height: toolbarHeight - 6,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: borderInk,
                        backgroundColor: colorScheme.surface,
                        side: BorderSide(color: borderInk, width: 2),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                      onPressed: () => setState(() {
                        _query = '';
                        _onlyWithCatalogIsotopes = false;
                        _selectedCategory = null;
                      }),
                      child: const Text(
                        'Reset Filters',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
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
                        return PeriodicTableElementTile(
                          element: el,
                          isCurrent:
                              el.atomicNumber == widget.initialAtomicNumber,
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
                                return PeriodicTableElementTile(
                                  element: el,
                                  isCurrent:
                                      el.atomicNumber ==
                                      widget.initialAtomicNumber,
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
