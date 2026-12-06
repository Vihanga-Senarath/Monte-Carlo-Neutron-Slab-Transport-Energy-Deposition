import 'package:material_ui/material_ui.dart';
import 'package:ui/app_palette.dart';
import 'package:ui/data/periodic_table_data.dart';
import 'package:ui/theme/element_category_style.dart';

class PeriodicTableElementTile extends StatelessWidget {
  const PeriodicTableElementTile({
    super.key,
    required this.element,
    required this.isCurrent,
    required this.onTap,
  });

  final PeriodicElementData element;
  final bool isCurrent;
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
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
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
            Text(
              '${element.atomicNumber}',
              style: theme.textTheme.labelSmall?.copyWith(
                color: borderInk,
                fontWeight: FontWeight.w800,
                height: 1.0,
              ),
              maxLines: 1,
              softWrap: false,
            ),
            Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  element.symbol,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: borderInk,
                    height: 1.05,
                  ),
                  maxLines: 1,
                  softWrap: false,
                ),
              ),
            ),
            Text(
              element.name,
              style: theme.textTheme.labelSmall?.copyWith(
                color: borderInk,
                fontWeight: FontWeight.w600,
                height: 1.05,
              ),
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
