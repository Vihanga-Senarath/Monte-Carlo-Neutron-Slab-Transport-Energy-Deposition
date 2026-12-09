import 'package:material_ui/material_ui.dart';
import 'package:ui/app_palette.dart';

import '../models/sim_result.dart';

class DepthProfile2DView extends StatefulWidget {
  const DepthProfile2DView({super.key, required this.result});

  final SimResult result;

  @override
  State<DepthProfile2DView> createState() => _DepthProfile2DViewState();
}

class _DepthProfile2DViewState extends State<DepthProfile2DView> {
  static const double _borderWidth = 2.0;
  static const double _shadowOffset = 4.0;
  static const BorderRadius _sharpRadius = BorderRadius.all(Radius.circular(4));

  int? _selectedX;
  int? _selectedY;

  @override
  void didUpdateWidget(covariant DepthProfile2DView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.result != widget.result) {
      _selectedX = null;
      _selectedY = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final simColors = Theme.of(context).extension<SimulationColors>()!;
    final ink = colorScheme.onSurface;

    final gridX = widget.result.numBinsX;
    final gridY = widget.result.numBinsY;
    final data = widget.result.deposit2dMev;

    if (gridX <= 0 || gridY <= 0 || data.isEmpty) {
      return Center(
        child: Text(
          'No 2D deposit grid available for this run.',
          style: TextStyle(
            color: ink.withValues(alpha: 0.8),
            fontWeight: FontWeight.w700,
          ),
        ),
      );
    }

    final maxEnergy = data.fold<double>(0.0, (prev, v) => v > prev ? v : prev);

    final dx = widget.result.slabThicknessCm / gridX;
    final dy = widget.result.slabWidthCm / gridY;
    final aspectRatio = (widget.result.slabWidthCm > 0)
        ? (widget.result.slabThicknessCm / widget.result.slabWidthCm)
        : 1.0;

    final activeX =
        (_selectedX != null && _selectedX! >= 0 && _selectedX! < gridX)
        ? _selectedX!
        : 0;
    final activeY =
        (_selectedY != null && _selectedY! >= 0 && _selectedY! < gridY)
        ? _selectedY!
        : 0;
    final activeEnergy = widget.result.depositAt(activeX, activeY);
    final faintGridColor = ink.withValues(alpha: 0.16);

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
              color: colorScheme.surfaceContainerHighest,
              border: Border(
                bottom: BorderSide(color: ink, width: _borderWidth),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '2D SPATIAL ENERGY DEPOSITION (X, Y)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: ink,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '$gridX×$gridY · ${widget.result.slabThicknessCm.toStringAsFixed(1)}×${widget.result.slabWidthCm.toStringAsFixed(1)} CM',
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    color: ink.withValues(alpha: 0.78),
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: simColors.primaryPathSoft,
              border: Border(bottom: BorderSide(color: ink, width: 1.5)),
            ),
            child: Text(
              'Cell ($activeX, $activeY) · '
              'x=[${(activeX * dx).toStringAsFixed(2)}, ${((activeX + 1) * dx).toStringAsFixed(2)}) cm, '
              'y=[${(activeY * dy).toStringAsFixed(2)}, ${((activeY + 1) * dy).toStringAsFixed(2)}) cm · '
              '${activeEnergy.toStringAsFixed(4)} MeV',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: ink,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Center(
                child: AspectRatio(
                  aspectRatio: aspectRatio.clamp(0.25, 4.0),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerLowest,
                      border: Border.all(color: ink, width: 1.75),
                    ),
                    child: Column(
                      children: List.generate(gridY, (iy) {
                        return Expanded(
                          child: Row(
                            children: List.generate(gridX, (ix) {
                              final energy = widget.result.depositAt(ix, iy);
                              final fraction = (maxEnergy > 0 && energy > 0)
                                  ? (energy / maxEnergy).clamp(0.0, 1.0)
                                  : 0.0;
                              final cellColor = energy <= 0
                                  ? colorScheme.surfaceContainerLowest
                                  : Color.lerp(
                                      simColors.primaryPathSoft,
                                      simColors.primaryPath,
                                      fraction,
                                    )!;
                              final isSelected =
                                  _selectedX == ix && _selectedY == iy;

                              return Expanded(
                                child: GestureDetector(
                                  onTap: () => setState(() {
                                    _selectedX = ix;
                                    _selectedY = iy;
                                  }),
                                  child: Container(
                                    color: cellColor,
                                    foregroundDecoration: BoxDecoration(
                                      border: isSelected
                                          ? Border.all(
                                              color: simColors.secondaryChannel,
                                              width: 2.0,
                                            )
                                          : Border.all(
                                              color: faintGridColor,
                                              width: 0.6,
                                            ),
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                        );
                      }),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
