import 'package:material_ui/material_ui.dart';
import 'package:ui/app_palette.dart';

import '../models/sim_result.dart';

class DepthProfile1DView extends StatelessWidget {
  const DepthProfile1DView({super.key, required this.result});

  final SimResult result;

  static const double _borderWidth = 2.0;
  static const double _shadowOffset = 4.0;
  static const BorderRadius _sharpRadius = BorderRadius.all(Radius.circular(4));

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final simColors = Theme.of(context).extension<SimulationColors>()!;
    final ink = colorScheme.onSurface;

    final bins = result.binEnergiesMev;
    if (bins.isEmpty) {
      return Center(
        child: Text(
          'No 1D depth bins recorded for this run.',
          style: TextStyle(
            color: ink.withValues(alpha: 0.8),
            fontWeight: FontWeight.w700,
          ),
        ),
      );
    }

    final maxBinEnergy = bins.fold<double>(
      0.0,
      (prev, e) => e > prev ? e : prev,
    );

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
                    '1D DEPTH-BINNED ENERGY DEPOSITION (MEV)',
                    style: TextStyle(
                      color: ink,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                Text(
                  '${bins.length} BINS · ${result.slabThicknessCm.toStringAsFixed(1)} CM',
                  style: TextStyle(
                    color: ink.withValues(alpha: 0.78),
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: bins.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final startCm = index * result.binWidthCm;
                final endCm = (index + 1) * result.binWidthCm;
                final energy = bins[index];
                final fraction = maxBinEnergy > 0
                    ? (energy / maxBinEnergy)
                    : 0.0;

                return Row(
                  children: [
                    SizedBox(
                      width: 116,
                      child: Text(
                        '[${startCm.toStringAsFixed(1)}, ${endCm.toStringAsFixed(1)}) cm',
                        style: TextStyle(
                          color: ink,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Container(
                        height: 18,
                        decoration: BoxDecoration(
                          color: simColors.primaryPathSoft,
                          borderRadius: const BorderRadius.all(
                            Radius.circular(3),
                          ),
                          border: Border.all(color: ink, width: 1.75),
                        ),
                        child: FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: fraction.clamp(0.0, 1.0),
                          child: Container(color: simColors.primaryPath),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 105,
                      child: Text(
                        '${energy.toStringAsFixed(2)} MeV',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          color: ink,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
