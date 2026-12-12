import 'package:material_ui/material_ui.dart';
import 'package:ui/app_palette.dart';
import 'package:ui/widgets/depth_profile_2d_view.dart';
import '../models/sim_result.dart';
import 'depth_profile_1d_view.dart';
import 'depth_profile_3d_view.dart';
import 'results_tally_card.dart';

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

    return DefaultTabController(
      length: 3,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ResultsTallyCard(result: res),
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
