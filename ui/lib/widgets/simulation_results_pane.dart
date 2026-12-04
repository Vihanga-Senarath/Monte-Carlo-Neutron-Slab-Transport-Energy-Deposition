import 'package:material_ui/material_ui.dart';
import 'package:ui/app_palette.dart';
import 'package:ui/theme/app_theme.dart';

import '../models/sim_result.dart';

class SimulationResultsPane extends StatelessWidget {
  const SimulationResultsPane({
    super.key,
    required this.result,
    required this.exceptionMessage,
  });

  final SimResult? result;
  final String? exceptionMessage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final simColors = theme.extension<SimulationColors>()!;

    if (exceptionMessage != null) {
      return Text(
        'FFI / Runtime Error:\n$exceptionMessage',
        style: TextStyle(color: colorScheme.error),
      );
    }

    final res = result;
    if (res == null) {
      return const Center(
        child: Text('Configure parameters and click Run Simulation.'),
      );
    }

    if (!res.isSuccess) {
      return Text(
        'Simulation returned error code: ${res.errorCode} (check ENDF file or parameters).',
        style: TextStyle(color: colorScheme.error),
      );
    }

    final maxBinEnergy = res.binEnergiesMev.fold<double>(
      0.0,
      (prev, e) => e > prev ? e : prev,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _StatChip(
              label: 'Absorbed',
              value: '${res.absorbedCount}',
              fill: simColors.secondaryChannelSoft,
              border: simColors.secondaryChannel,
            ),
            _StatChip(
              label: 'Transmitted',
              value: '${res.transmittedCount}',
              fill: simColors.primaryPathSoft,
              border: simColors.primaryPath,
            ),
            _StatChip(
              label: 'Reflected',
              value: '${res.reflectedCount}',
              fill: colorScheme.surface,
              border: simColors.gridLine,
            ),
            _StatChip(
              label: 'Secondaries',
              value: '${res.spawnedSecondariesCount}',
              fill: simColors.secondaryChannelSoft,
              border: simColors.secondaryChannel,
            ),
            _StatChip(
              label: 'Total Deposit',
              value: '${res.totalDepositedEnergyMev.toStringAsFixed(2)} MeV',
              fill: simColors.primaryPathSoft,
              border: simColors.primaryPath,
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text(
          'Depth-Binned Energy Deposition (MeV)',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: ListView.builder(
            itemCount: res.binEnergiesMev.length,
            itemBuilder: (context, index) {
              final startCm = index * res.binWidthCm;
              final endCm = (index + 1) * res.binWidthCm;
              final energy = res.binEnergiesMev[index];
              final fraction = maxBinEnergy > 0 ? (energy / maxBinEnergy) : 0.0;

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    SizedBox(
                      width: 110,
                      child: Text(
                        '[${startCm.toStringAsFixed(1)}, ${endCm.toStringAsFixed(1)}) cm',
                      ),
                    ),
                    Expanded(
                      child: LinearProgressIndicator(
                        value: fraction,
                        minHeight: 14,
                        color: simColors.primaryPath,
                        backgroundColor: simColors.primaryPathSoft,
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 110,
                      child: Text('${energy.toStringAsFixed(2)} MeV'),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.label,
    required this.value,
    required this.fill,
    required this.border,
  });

  final String label;
  final String value;
  final Color fill;
  final Color border;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
      ),
      child: Text(
        '$label: $value',
        style: TextStyle(
          color: colorScheme.onSurface,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
