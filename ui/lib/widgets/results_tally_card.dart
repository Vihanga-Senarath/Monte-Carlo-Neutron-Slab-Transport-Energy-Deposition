import 'package:material_ui/material_ui.dart';
import 'package:ui/app_palette.dart';

import '../models/sim_result.dart';

class ResultsTallyCard extends StatelessWidget {
  const ResultsTallyCard({
    super.key,
    required this.result,
    this.onExportPressed,
  });

  final SimResult result;
  final VoidCallback? onExportPressed;

  static const double _borderWidth = 2.0;
  static const double _shadowOffset = 4.0;
  static const BorderRadius _sharpRadius = BorderRadius.all(Radius.circular(4));

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final simColors = Theme.of(context).extension<SimulationColors>()!;
    final ink = colorScheme.onSurface;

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
              color: simColors.primaryPathSoft,
              border: Border(
                bottom: BorderSide(color: ink, width: _borderWidth),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'OUTCOME TALLIES & ENERGY DEPOSIT',
                    style: TextStyle(
                      color: ink,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                if (onExportPressed != null)
                  InkWell(
                    onTap: onExportPressed,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.surface,
                        borderRadius: const BorderRadius.all(
                          Radius.circular(3),
                        ),
                        border: Border.all(color: ink, width: 1.5),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.download, size: 14, color: ink),
                          const SizedBox(width: 5),
                          Text(
                            'EXPORT CSV',
                            style: TextStyle(
                              color: ink,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _TallyTile(
                  label: 'Absorbed',
                  value: '${result.absorbedCount}',
                  fill: simColors.secondaryChannelSoft,
                ),
                _TallyTile(
                  label: 'Transmitted',
                  value: '${result.transmittedCount}',
                  fill: simColors.primaryPathSoft,
                ),
                _TallyTile(
                  label: 'Reflected',
                  value: '${result.reflectedCount}',
                  fill: colorScheme.surfaceContainerHighest,
                ),
                _TallyTile(
                  label: 'Leaked',
                  value: '${result.leakedCount}',
                  fill: simColors.secondaryChannelSoft,
                ),
                _TallyTile(
                  label: 'Secondaries',
                  value: '${result.spawnedSecondariesCount}',
                  fill: simColors.primaryPathSoft,
                ),
                _TallyTile(
                  label: 'Total Deposit',
                  value:
                      '${result.totalDepositedEnergyMev.toStringAsFixed(2)} MeV',
                  fill: simColors.primaryPath,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TallyTile extends StatelessWidget {
  const _TallyTile({
    required this.label,
    required this.value,
    required this.fill,
  });

  final String label;
  final String value;
  final Color fill;

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onSurface;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: ResultsTallyCard._sharpRadius,
        border: Border.all(color: ink, width: 1.75),
        boxShadow: [
          BoxShadow(color: ink, offset: const Offset(2.5, 2.5), blurRadius: 0),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label.toUpperCase(),
            style: TextStyle(
              color: ink.withValues(alpha: 0.78),
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              color: ink,
              fontSize: 14,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}
