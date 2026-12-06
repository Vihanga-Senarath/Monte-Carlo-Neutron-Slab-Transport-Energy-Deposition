import 'package:material_ui/material_ui.dart';
import 'package:ui/app_palette.dart';

import '../models/sim_result.dart';

class SimulationResultsPane extends StatelessWidget {
  const SimulationResultsPane({
    super.key,
    required this.result,
    required this.exceptionMessage,
  });

  final SimResult? result;
  final String? exceptionMessage;

  static const double _borderWidth = 2.0;
  static const double _shadowOffset = 4.0;
  static const BorderRadius _sharpRadius = BorderRadius.all(Radius.circular(4));

  Widget _buildBrutalCard({
    required BuildContext context,
    required String title,
    required Color headerColor,
    required Widget child,
    Widget? trailing,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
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
              color: headerColor,
              border: Border(
                bottom: BorderSide(color: ink, width: _borderWidth),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title.toUpperCase(),
                    style: TextStyle(
                      color: ink,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                if (trailing != null) trailing,
              ],
            ),
          ),
          Padding(padding: const EdgeInsets.all(12), child: child),
        ],
      ),
    );
  }

  Widget _buildNoticeBox({
    required BuildContext context,
    required String badge,
    required String title,
    required String message,
    required Color accentColor,
    required Color bodyColor,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final ink = colorScheme.onSurface;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: bodyColor,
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
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: accentColor,
                  borderRadius: const BorderRadius.all(Radius.circular(3)),
                  border: Border.all(color: ink, width: 1.75),
                ),
                child: Text(
                  badge.toUpperCase(),
                  style: TextStyle(
                    color: ink,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                title.toUpperCase(),
                style: TextStyle(
                  color: ink,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                message,
                style: TextStyle(
                  color: ink.withValues(alpha: 0.85),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final simColors = Theme.of(context).extension<SimulationColors>()!;
    final ink = colorScheme.onSurface;

    if (exceptionMessage != null) {
      return _buildNoticeBox(
        context: context,
        badge: 'Runtime Error',
        title: 'FFI / Execution Failure',
        message: exceptionMessage!,
        accentColor: simColors.secondaryChannel,
        bodyColor: simColors.secondaryChannelSoft,
      );
    }

    final res = result;
    if (res == null) {
      return _buildNoticeBox(
        context: context,
        badge: 'Awaiting Run',
        title: 'No Simulation Output Yet',
        message: 'Adjust nuclide, ENDF options, and slab parameters on the left, then press Run Simulation.',
        accentColor: simColors.primaryPathSoft,
        bodyColor: colorScheme.surface,
      );
    }

    if (!res.isSuccess) {
      return _buildNoticeBox(
        context: context,
        badge: 'Error ${res.errorCode}',
        title: 'Simulation Returned Non-Zero Status',
        message:
            'Error code ${res.errorCode}. Verify the selected ENDF evaluation file path and parameter ranges.',
        accentColor: simColors.secondaryChannel,
        bodyColor: simColors.secondaryChannelSoft,
      );
    }

    final maxBinEnergy = res.binEnergiesMev.fold<double>(
      0.0,
      (prev, e) => e > prev ? e : prev,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildBrutalCard(
          context: context,
          title: 'Outcome Tallies & Energy Deposit',
          headerColor: simColors.primaryPathSoft,
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _BrutalTallyTile(
                label: 'Absorbed',
                value: '${res.absorbedCount}',
                fill: simColors.secondaryChannelSoft,
              ),
              _BrutalTallyTile(
                label: 'Transmitted',
                value: '${res.transmittedCount}',
                fill: simColors.primaryPathSoft,
              ),
              _BrutalTallyTile(
                label: 'Reflected',
                value: '${res.reflectedCount}',
                fill: colorScheme.surfaceContainerHighest,
              ),
              _BrutalTallyTile(
                label: 'Secondaries',
                value: '${res.spawnedSecondariesCount}',
                fill: simColors.secondaryChannelSoft,
              ),
              _BrutalTallyTile(
                label: 'Total Deposit',
                value: '${res.totalDepositedEnergyMev.toStringAsFixed(2)} MeV',
                fill: simColors.primaryPath,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: Container(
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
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
                          'DEPTH-BINNED ENERGY DEPOSITION (MEV)',
                          style: TextStyle(
                            color: ink,
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                      Text(
                        '${res.binEnergiesMev.length} BINS · ${res.slabThicknessCm.toStringAsFixed(1)} CM',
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
                    itemCount: res.binEnergiesMev.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final startCm = index * res.binWidthCm;
                      final endCm = (index + 1) * res.binWidthCm;
                      final energy = res.binEnergiesMev[index];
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
          ),
        ),
      ],
    );
  }
}

class _BrutalTallyTile extends StatelessWidget {
  const _BrutalTallyTile({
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
        borderRadius: SimulationResultsPane._sharpRadius,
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
