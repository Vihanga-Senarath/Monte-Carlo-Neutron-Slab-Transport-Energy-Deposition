import 'package:material_ui/material_ui.dart';
import 'package:ui/app_palette.dart';
import 'package:ui/widgets/depth_profile_2d_view.dart';

import '../models/sim_result.dart';
import '../services/sim_csv_exporter.dart';
import 'depth_profile_1d_view.dart';
import 'depth_profile_3d_view.dart';
import 'results_tally_card.dart';

class SimulationResultsPane extends StatelessWidget {
  const SimulationResultsPane({
    super.key,
    required this.result,
    required this.exceptionMessage,
    this.isRunning = false,
    this.isCancelling = false,
    this.completedNeutrons = 0,
    this.totalNeutrons = 0,
    this.elapsed = Duration.zero,
    this.stageLabel = 'Transporting neutrons...',
    this.onCancel,
  });

  final SimResult? result;
  final String? exceptionMessage;
  final bool isRunning;
  final bool isCancelling;
  final int completedNeutrons;
  final int totalNeutrons;
  final Duration elapsed;
  final String stageLabel;
  final VoidCallback? onCancel;

  static const double _borderWidth = 2.0;
  static const double _shadowOffset = 4.0;
  static const BorderRadius _sharpRadius = BorderRadius.all(Radius.circular(4));

  String _formatDuration(Duration d) {
    final secs = d.inSeconds;
    final mins = secs ~/ 60;
    final remSecs = secs % 60;
    if (mins > 0) {
      return '${mins}m ${remSecs.toString().padLeft(2, '0')}s';
    }
    return '${secs}s';
  }

  Widget _buildExportOptionTile({
    required BuildContext context,
    required String title,
    required String subtitle,
    required Color fill,
    required VoidCallback onTap,
  }) {
    final ink = Theme.of(context).colorScheme.onSurface;

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: const BorderRadius.all(Radius.circular(3)),
          border: Border.all(color: ink, width: 1.75),
          boxShadow: [
            BoxShadow(
              color: ink,
              offset: const Offset(2.5, 2.5),
              blurRadius: 0,
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title.toUpperCase(),
                    style: TextStyle(
                      color: ink,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: ink.withValues(alpha: 0.8),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.download, size: 16, color: ink),
          ],
        ),
      ),
    );
  }

  Future<void> _showExportDialog(BuildContext context, SimResult res) async {
    final colorScheme = Theme.of(context).colorScheme;
    final simColors = Theme.of(context).extension<SimulationColors>()!;
    final ink = colorScheme.onSurface;

    final chosen = await showDialog<SimExportDataset>(
      context: context,
      barrierColor: ink.withValues(alpha: 0.35),
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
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
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: simColors.primaryPathSoft,
                      border: Border(
                        bottom: BorderSide(color: ink, width: _borderWidth),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: simColors.primaryPath,
                            borderRadius: const BorderRadius.all(
                              Radius.circular(2),
                            ),
                            border: Border.all(color: ink, width: 1.5),
                          ),
                          child: Text(
                            'CSV EXPORT',
                            style: TextStyle(
                              color: ink,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'SELECT DATASET TO SAVE',
                            style: TextStyle(
                              color: ink,
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        InkWell(
                          onTap: () => Navigator.pop(dialogContext),
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              color: colorScheme.surface,
                              borderRadius: const BorderRadius.all(
                                Radius.circular(2),
                              ),
                              border: Border.all(color: ink, width: 1.5),
                            ),
                            child: Icon(Icons.close, size: 14, color: ink),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildExportOptionTile(
                          context: context,
                          title: 'Summary Tallies + 1D Depth Bins',
                          subtitle: 'Outcome counts, deposited energy & X bins',
                          fill: simColors.primaryPathSoft,
                          onTap: () => Navigator.pop(
                            dialogContext,
                            SimExportDataset.summaryAnd1d,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _buildExportOptionTile(
                          context: context,
                          title: '2D Spatial Grid (X, Y)',
                          subtitle:
                              '${res.numBinsX}×${res.numBinsY} cells with cm bounds & MeV',
                          fill: colorScheme.surfaceContainerHighest,
                          onTap: () => Navigator.pop(
                            dialogContext,
                            SimExportDataset.grid2d,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _buildExportOptionTile(
                          context: context,
                          title: '3D Voxels - Non-Zero Only (X, Y, Z)',
                          subtitle:
                              'Compact voxel table for active energy cells',
                          fill: simColors.secondaryChannelSoft,
                          onTap: () => Navigator.pop(
                            dialogContext,
                            SimExportDataset.voxels3dNonZero,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _buildExportOptionTile(
                          context: context,
                          title: '3D Voxels - Full Volume (X, Y, Z)',
                          subtitle:
                              'All ${res.numBinsX}×${res.numBinsY}×${res.numBinsZ} voxels including zeros',
                          fill: simColors.primaryPath,
                          onTap: () => Navigator.pop(
                            dialogContext,
                            SimExportDataset.voxels3dAll,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (chosen == null || !context.mounted) return;

    try {
      final savedPath = await SimCsvExporter.saveDataset(res, chosen);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Exported CSV: $savedPath')));
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('CSV export failed: $e')));
    }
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

  Widget _buildRunningCard(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final simColors = Theme.of(context).extension<SimulationColors>()!;
    final ink = colorScheme.onSurface;

    final safeTotal = totalNeutrons > 0 ? totalNeutrons : 1;
    final safeCompleted = completedNeutrons.clamp(0, safeTotal);
    final fraction = totalNeutrons > 0 ? (safeCompleted / safeTotal) : 0.0;
    final pct = (fraction * 100).toStringAsFixed(1);

    String etaText = 'Calculating...';
    if (safeCompleted > 0 && elapsed.inMilliseconds > 250) {
      final remaining = safeTotal - safeCompleted;
      final msPerNeutron = elapsed.inMilliseconds / safeCompleted;
      final etaMs = (remaining * msPerNeutron).round();
      etaText = _formatDuration(Duration(milliseconds: etaMs));
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: Container(
          padding: const EdgeInsets.all(18),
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
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: simColors.secondaryChannelSoft,
                      borderRadius: const BorderRadius.all(Radius.circular(3)),
                      border: Border.all(color: ink, width: 1.75),
                    ),
                    child: Text(
                      isCancelling ? 'CANCELLING' : 'RUNNING',
                      style: TextStyle(
                        color: ink,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      stageLabel.toUpperCase(),
                      style: TextStyle(
                        color: ink,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    '$pct%',
                    style: TextStyle(
                      color: ink,
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                height: 20,
                decoration: BoxDecoration(
                  color: simColors.primaryPathSoft,
                  borderRadius: const BorderRadius.all(Radius.circular(3)),
                  border: Border.all(color: ink, width: _borderWidth),
                ),
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: fraction.clamp(0.0, 1.0),
                  child: Container(color: simColors.primaryPath),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'NEUTRONS: $safeCompleted / $totalNeutrons',
                    style: TextStyle(
                      color: ink,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'ELAPSED: ${_formatDuration(elapsed)}  •  ETA: $etaText',
                    style: TextStyle(
                      color: ink.withValues(alpha: 0.85),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton.icon(
                  onPressed: (isCancelling || onCancel == null)
                      ? null
                      : onCancel,
                  icon: const Icon(Icons.stop_circle_outlined, size: 18),
                  label: Text(isCancelling ? 'STOPPING...' : 'CANCEL'),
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
    if (isRunning && res == null) {
      return _buildRunningCard(context);
    }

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

    return DefaultTabController(
      length: 3,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ResultsTallyCard(
            result: res,
            onExportPressed: () => _showExportDialog(context, res),
          ),
          const SizedBox(height: 14),
          Container(
            decoration: BoxDecoration(
              color: colorScheme.surface,
              borderRadius: _sharpRadius,
              border: Border.all(color: ink, width: _borderWidth),
              boxShadow: [
                BoxShadow(
                  color: ink,
                  offset: const Offset(2.5, 2.5),
                  blurRadius: 0,
                ),
              ],
            ),
            child: TabBar(
              indicatorSize: TabBarIndicatorSize.tab,
              dividerColor: ink,
              dividerHeight: _borderWidth,
              indicator: BoxDecoration(
                color: simColors.primaryPath,
                border: Border.all(color: ink, width: 1.5),
              ),
              labelColor: ink,
              unselectedLabelColor: ink.withValues(alpha: 0.72),
              labelStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.7,
              ),
              unselectedLabelStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.7,
              ),
              tabs: const [
                Tab(text: '1D DEPTH'),
                Tab(text: '2D SPATIAL (X, Y)'),
                Tab(text: '3D VOLUME (X, Y, Z)'),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: TabBarView(
              children: [
                DepthProfile1DView(result: res),
                DepthProfile2DView(result: res),
                DepthProfile3DView(result: res),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
