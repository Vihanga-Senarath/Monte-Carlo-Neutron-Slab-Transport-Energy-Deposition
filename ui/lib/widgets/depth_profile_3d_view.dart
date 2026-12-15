import 'dart:math' as math;
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui/app_palette.dart';
import '../models/sim_result.dart';

enum _SliceAxis { all, x, y, z }

class DepthProfile3DView extends StatefulWidget {
  const DepthProfile3DView({super.key, required this.result});

  final SimResult result;

  @override
  State<DepthProfile3DView> createState() => _DepthProfile3DViewState();
}

class _DepthProfile3DViewState extends State<DepthProfile3DView> {
  static const double _borderWidth = 2.0;
  static const double _shadowOffset = 3.0;
  static const BorderRadius _sharpRadius = BorderRadius.all(Radius.circular(4));

  double _yaw = -0.65;
  double _pitch = 0.45;
  double _zoom = 1.0;
  double _minNormalizedFilter = 0.02;
  _SliceAxis _sliceAxis = _SliceAxis.all;
  int _sliceIndex = 0;
  _VoxelHit? _hoveredOrSelectedVoxel;

  List<_VoxelHit> _lastRenderedVoxels = const <_VoxelHit>[];

  double _maxDeposit() {
    return widget.result.deposit3dMev.fold<double>(
      0.0,
      (prev, val) => val > prev ? val : prev,
    );
  }

  int _binCountForAxis(_SliceAxis axis) {
    final res = widget.result;
    return switch (axis) {
      _SliceAxis.all => 1,
      _SliceAxis.x => math.max(1, res.numBinsX),
      _SliceAxis.y => math.max(1, res.numBinsY),
      _SliceAxis.z => math.max(1, res.numBinsZ),
    };
  }

  double _sliceCenterCm(_SliceAxis axis, int index) {
    final res = widget.result;
    final count = _binCountForAxis(axis);
    final clamped = index.clamp(0, count - 1);
    return switch (axis) {
      _SliceAxis.all => 0.0,
      _SliceAxis.x => ((clamped + 0.5) / count) * res.slabThicknessCm,
      _SliceAxis.y => ((clamped + 0.5) / count) * res.slabWidthCm,
      _SliceAxis.z => ((clamped + 0.5) / count) * res.slabDepthCm,
    };
  }

  void _selectAxis(_SliceAxis axis) {
    setState(() {
      _sliceAxis = axis;
      final maxIdx = math.max(0, _binCountForAxis(axis) - 1);
      _sliceIndex = _sliceIndex.clamp(0, maxIdx);
      _hoveredOrSelectedVoxel = null;
    });
  }

  void _resetCamera() {
    setState(() {
      _yaw = -0.65;
      _pitch = 0.45;
      _zoom = 1.0;
      _sliceAxis = _SliceAxis.all;
      _sliceIndex = 0;
      _minNormalizedFilter = 0.02;
      _hoveredOrSelectedVoxel = null;
    });
  }

  void _handlePointerSignal(PointerSignalEvent event) {
    if (event is PointerScrollEvent) {
      final zoomFactor = event.scrollDelta.dy < 0 ? 1.1 : 0.9;
      setState(() {
        _zoom = (_zoom * zoomFactor).clamp(0.45, 2.5);
      });
    }
  }

  void _handlePointerAt(Offset localPos) {
    _VoxelHit? best;
    double bestDistSq = double.infinity;

    for (final v in _lastRenderedVoxels) {
      final hitRadius = math.max(10.0, v.screenRadius * 1.15);
      final dx = localPos.dx - v.screenCenter.dx;
      final dy = localPos.dy - v.screenCenter.dy;
      final distSq = dx * dx + dy * dy;
      if (distSq <= hitRadius * hitRadius && distSq < bestDistSq) {
        bestDistSq = distSq;
        best = v;
      }
    }

    if (best?.key != _hoveredOrSelectedVoxel?.key) {
      setState(() => _hoveredOrSelectedVoxel = best);
    }
  }

  Widget _buildAxisButton({
    required String label,
    required _SliceAxis axis,
    required Color ink,
    required Color activeColor,
    required Color surfaceColor,
  }) {
    final selected = _sliceAxis == axis;
    return InkWell(
      onTap: () => _selectAxis(axis),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? activeColor : surfaceColor,
          borderRadius: const BorderRadius.all(Radius.circular(3)),
          border: Border.all(color: ink, width: 1.5),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: ink,
            fontSize: 11,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final res = widget.result;
    final colorScheme = Theme.of(context).colorScheme;
    final simColors = Theme.of(context).extension<SimulationColors>()!;
    final ink = colorScheme.onSurface;

    if (res.numBinsX <= 0 ||
        res.numBinsY <= 0 ||
        res.numBinsZ <= 0 ||
        res.deposit3dMev.isEmpty) {
      return Container(
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: _sharpRadius,
          border: Border.all(color: ink, width: _borderWidth),
        ),
        child: Center(
          child: Text(
            'NO 3D VOXEL DEPOSITION DATA AVAILABLE FOR THIS RUN.',
            style: TextStyle(
              color: ink.withValues(alpha: 0.75),
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
            ),
          ),
        ),
      );
    }

    final maxEnergy = _maxDeposit();
    final axisBins = _binCountForAxis(_sliceAxis);
    final maxSliceIndex = math.max(0, axisBins - 1);
    final activeSlice = _sliceIndex.clamp(0, maxSliceIndex);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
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
          child: Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'SLICE:',
                    style: TextStyle(
                      color: ink,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(width: 6),
                  _buildAxisButton(
                    label: 'ALL',
                    axis: _SliceAxis.all,
                    ink: ink,
                    activeColor: simColors.primaryPath,
                    surfaceColor: colorScheme.surfaceContainerLowest,
                  ),
                  const SizedBox(width: 4),
                  _buildAxisButton(
                    label: 'X',
                    axis: _SliceAxis.x,
                    ink: ink,
                    activeColor: simColors.primaryPath,
                    surfaceColor: colorScheme.surfaceContainerLowest,
                  ),
                  const SizedBox(width: 4),
                  _buildAxisButton(
                    label: 'Y',
                    axis: _SliceAxis.y,
                    ink: ink,
                    activeColor: simColors.primaryPath,
                    surfaceColor: colorScheme.surfaceContainerLowest,
                  ),
                  const SizedBox(width: 4),
                  _buildAxisButton(
                    label: 'Z',
                    axis: _SliceAxis.z,
                    ink: ink,
                    activeColor: simColors.primaryPath,
                    surfaceColor: colorScheme.surfaceContainerLowest,
                  ),
                  if (_sliceAxis != _SliceAxis.all) ...[
                    const SizedBox(width: 8),
                    Text(
                      '${_sliceAxis.name.toUpperCase()}=$activeSlice (${_sliceCenterCm(_sliceAxis, activeSlice).toStringAsFixed(2)} cm)',
                      style: TextStyle(
                        color: ink,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(
                      width: 120,
                      child: Slider(
                        value: activeSlice.toDouble(),
                        min: 0,
                        max: math.max(1, maxSliceIndex).toDouble(),
                        divisions: math.max(1, maxSliceIndex),
                        label: '${_sliceAxis.name}=$activeSlice',
                        onChanged: maxSliceIndex == 0
                            ? null
                            : (v) => setState(() {
                                _sliceIndex = v.round();
                                _hoveredOrSelectedVoxel = null;
                              }),
                      ),
                    ),
                  ],
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'MIN ${(_minNormalizedFilter * 100).toStringAsFixed(0)}%',
                    style: TextStyle(
                      color: ink,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  SizedBox(
                    width: 115,
                    child: Slider(
                      value: _minNormalizedFilter,
                      min: 0.0,
                      max: 0.75,
                      onChanged: (v) =>
                          setState(() => _minNormalizedFilter = v),
                    ),
                  ),
                ],
              ),
              OutlinedButton.icon(
                onPressed: _resetCamera,
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('RESET VIEW'),
              ),
              Text(
                'MAX: ${maxEnergy.toStringAsFixed(3)} MeV  •  ZOOM: ${(_zoom * 100).toStringAsFixed(0)}%  •  DRAG TO ORBIT / SCROLL TO ZOOM',
                style: TextStyle(
                  color: ink,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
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
                    vertical: 7,
                  ),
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
                          _hoveredOrSelectedVoxel == null
                              ? 'GRID ${res.numBinsX}×${res.numBinsY}×${res.numBinsZ}  •  SLAB ${res.slabThicknessCm.toStringAsFixed(1)}×${res.slabWidthCm.toStringAsFixed(1)}×${res.slabDepthCm.toStringAsFixed(1)} CM  •  HOVER OR TAP A VOXEL'
                              : 'VOXEL (${_hoveredOrSelectedVoxel!.ix}, ${_hoveredOrSelectedVoxel!.iy}, ${_hoveredOrSelectedVoxel!.iz})  •  ${_hoveredOrSelectedVoxel!.energyMeV.toStringAsFixed(4)} MeV  •  [${_hoveredOrSelectedVoxel!.x0.toStringAsFixed(1)}, ${_hoveredOrSelectedVoxel!.x1.toStringAsFixed(1)})×[${_hoveredOrSelectedVoxel!.y0.toStringAsFixed(1)}, ${_hoveredOrSelectedVoxel!.y1.toStringAsFixed(1)})×[${_hoveredOrSelectedVoxel!.z0.toStringAsFixed(1)}, ${_hoveredOrSelectedVoxel!.z1.toStringAsFixed(1)}) CM',
                          style: TextStyle(
                            color: ink,
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.4,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Listener(
                    onPointerSignal: _handlePointerSignal,
                    child: MouseRegion(
                      onHover: (e) => _handlePointerAt(e.localPosition),
                      onExit: (_) =>
                          setState(() => _hoveredOrSelectedVoxel = null),
                      child: GestureDetector(
                        onTapDown: (d) => _handlePointerAt(d.localPosition),
                        onPanUpdate: (d) {
                          setState(() {
                            _yaw += d.delta.dx * 0.01;
                            _pitch = (_pitch + d.delta.dy * 0.01).clamp(
                              -1.25,
                              1.25,
                            );
                          });
                        },
                        child: CustomPaint(
                          painter: _Volume3dPainter(
                            result: res,
                            maxEnergy: maxEnergy,
                            yaw: _yaw,
                            pitch: _pitch,
                            zoom: _zoom,
                            threshold: _minNormalizedFilter,
                            sliceAxis: _sliceAxis,
                            sliceIndex: activeSlice,
                            selectedVoxelKey: _hoveredOrSelectedVoxel?.key,
                            primaryColor: simColors.primaryPath,
                            secondaryColor: simColors.secondaryChannel,
                            inkColor: ink,
                            onFrameVoxels: (hits) => _lastRenderedVoxels = hits,
                          ),
                          child: const SizedBox.expand(),
                        ),
                      ),
                    ),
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

class _VoxelHit implements Comparable<_VoxelHit> {
  _VoxelHit({
    required this.ix,
    required this.iy,
    required this.iz,
    required this.energyMeV,
    required this.normalized,
    required this.depthScore,
    required this.screenCenter,
    required this.screenRadius,
    required this.x0,
    required this.x1,
    required this.y0,
    required this.y1,
    required this.z0,
    required this.z1,
  });

  final int ix;
  final int iy;
  final int iz;
  final double energyMeV;
  final double normalized;
  final double depthScore;
  final Offset screenCenter;
  final double screenRadius;
  final double x0;
  final double x1;
  final double y0;
  final double y1;
  final double z0;
  final double z1;

  String get key => '$ix:$iy:$iz';

  @override
  int compareTo(_VoxelHit other) => depthScore.compareTo(other.depthScore);
}

class _Volume3dPainter extends CustomPainter {
  _Volume3dPainter({
    required this.result,
    required this.maxEnergy,
    required this.yaw,
    required this.pitch,
    required this.zoom,
    required this.threshold,
    required this.sliceAxis,
    required this.sliceIndex,
    required this.selectedVoxelKey,
    required this.primaryColor,
    required this.secondaryColor,
    required this.inkColor,
    required this.onFrameVoxels,
  });

  final SimResult result;
  final double maxEnergy;
  final double yaw;
  final double pitch;
  final double zoom;
  final double threshold;
  final _SliceAxis sliceAxis;
  final int sliceIndex;
  final String? selectedVoxelKey;
  final Color primaryColor;
  final Color secondaryColor;
  final Color inkColor;
  final ValueChanged<List<_VoxelHit>> onFrameVoxels;

  (double sx, double sy, double sz) _proportionalScales() {
    final lx = math.max(1e-6, result.slabThicknessCm);
    final ly = math.max(1e-6, result.slabWidthCm);
    final lz = math.max(1e-6, result.slabDepthCm);
    final maxDim = math.max(lx, math.max(ly, lz));
    return (lx / maxDim, ly / maxDim, lz / maxDim);
  }

  (double x, double y, double z) _rotate(
    double nx,
    double ny,
    double nz,
    (double sx, double sy, double sz) scales,
  ) {
    final cx = (nx - 0.5) * scales.$1;
    final cy = (ny - 0.5) * scales.$2;
    final cz = (nz - 0.5) * scales.$3;

    final cosY = math.cos(yaw);
    final sinY = math.sin(yaw);
    final x1 = cx * cosY - cz * sinY;
    final z1 = cx * sinY + cz * cosY;

    final cosP = math.cos(pitch);
    final sinP = math.sin(pitch);
    final y2 = cy * cosP - z1 * sinP;
    final z2 = cy * sinP + z1 * cosP;

    return (x1, y2, z2);
  }

  Offset _project(
    double nx,
    double ny,
    double nz,
    Offset center,
    double baseScale,
    (double sx, double sy, double sz) scales,
  ) {
    final r = _rotate(nx, ny, nz, scales);
    return Offset(center.dx + r.$1 * baseScale, center.dy + r.$2 * baseScale);
  }

  void _drawSlicePlane(
    Canvas canvas,
    Offset center,
    double baseScale,
    (double sx, double sy, double sz) scales,
  ) {
    if (sliceAxis == _SliceAxis.all) return;

    final quad = switch (sliceAxis) {
      _SliceAxis.all => const <Offset>[],
      _SliceAxis.x => () {
        final t = (sliceIndex + 0.5) / math.max(1, result.numBinsX);
        return [
          _project(t, 0.0, 0.0, center, baseScale, scales),
          _project(t, 1.0, 0.0, center, baseScale, scales),
          _project(t, 1.0, 1.0, center, baseScale, scales),
          _project(t, 0.0, 1.0, center, baseScale, scales),
        ];
      }(),
      _SliceAxis.y => () {
        final t = (sliceIndex + 0.5) / math.max(1, result.numBinsY);
        return [
          _project(0.0, t, 0.0, center, baseScale, scales),
          _project(1.0, t, 0.0, center, baseScale, scales),
          _project(1.0, t, 1.0, center, baseScale, scales),
          _project(0.0, t, 1.0, center, baseScale, scales),
        ];
      }(),
      _SliceAxis.z => () {
        final t = (sliceIndex + 0.5) / math.max(1, result.numBinsZ);
        return [
          _project(0.0, 0.0, t, center, baseScale, scales),
          _project(1.0, 0.0, t, center, baseScale, scales),
          _project(1.0, 1.0, t, center, baseScale, scales),
          _project(0.0, 1.0, t, center, baseScale, scales),
        ];
      }(),
    };

    if (quad.length != 4) return;
    final path = Path()..addPolygon(quad, true);
    canvas.drawPath(
      path,
      Paint()
        ..color = primaryColor.withValues(alpha: 0.12)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = primaryColor.withValues(alpha: 0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  void _drawArrowLine(
    Canvas canvas,
    Offset start,
    Offset tip, {
    required Color strokeColor,
    required Color headFillColor,
    double strokeWidth = 2.5,
    double headLength = 10.0,
  }) {
    canvas.drawLine(
      start,
      tip,
      Paint()
        ..color = strokeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.square,
    );

    final angle = math.atan2(tip.dy - start.dy, tip.dx - start.dx);
    const spread = 0.52;
    final p1 = Offset(
      tip.dx - headLength * math.cos(angle - spread),
      tip.dy - headLength * math.sin(angle - spread),
    );
    final p2 = Offset(
      tip.dx - headLength * math.cos(angle + spread),
      tip.dy - headLength * math.sin(angle + spread),
    );

    final headPath = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(p1.dx, p1.dy)
      ..lineTo(p2.dx, p2.dy)
      ..close();

    canvas.drawPath(
      headPath,
      Paint()
        ..color = headFillColor
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      headPath,
      Paint()
        ..color = strokeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  void _drawBombardmentArrow(
    Canvas canvas,
    Offset center,
    double baseScale,
    (double sx, double sy, double sz) scales,
  ) {
    final tail = _project(-0.34, 0.5, 0.5, center, baseScale, scales);
    final tip = _project(-0.02, 0.5, 0.5, center, baseScale, scales);

    _drawArrowLine(
      canvas,
      tail,
      tip,
      strokeColor: inkColor,
      headFillColor: secondaryColor,
      strokeWidth: 2.5,
      headLength: 11.0,
    );

    final labelPainter = TextPainter(
      text: TextSpan(
        text: 'BEAM (+X)',
        style: TextStyle(
          color: inkColor,
          fontSize: 10.5,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.4,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final labelPos = Offset(
      tail.dx - labelPainter.width - 8,
      tail.dy - labelPainter.height * 0.5,
    );
    canvas.drawRect(
      (labelPos & labelPainter.size).inflate(3),
      Paint()
        ..color = secondaryColor.withValues(alpha: 0.25)
        ..style = PaintingStyle.fill,
    );
    labelPainter.paint(canvas, labelPos);
  }

  void _drawAxisTriad(Canvas canvas, Size size) {
    const origin = Offset(46, 52);
    const len = 26.0;
    const unitScales = (1.0, 1.0, 1.0);

    final axes = [
      ('X', _rotate(1.0, 0.5, 0.5, unitScales), secondaryColor),
      ('Y', _rotate(0.5, 1.0, 0.5, unitScales), primaryColor),
      ('Z', _rotate(0.5, 0.5, 1.0, unitScales), inkColor),
    ];

    for (final (label, rot, col) in axes) {
      final end = Offset(origin.dx + rot.$1 * len, origin.dy + rot.$2 * len);
      canvas.drawLine(
        origin,
        end,
        Paint()
          ..color = col
          ..strokeWidth = 2.0,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            color: inkColor,
            fontSize: 10,
            fontWeight: FontWeight.w900,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(end.dx + 3, end.dy - tp.height * 0.5));
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final scales = _proportionalScales();
    final center = Offset(size.width * 0.54, size.height * 0.52);
    final baseScale = math.min(size.width, size.height) * 0.66 * zoom;

    _drawAxisTriad(canvas, size);

    final boxPaint = Paint()
      ..color = inkColor.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final corners = [
      for (final z in [0.0, 1.0])
        for (final y in [0.0, 1.0])
          for (final x in [0.0, 1.0])
            _project(x, y, z, center, baseScale, scales),
    ];

    const edges = [
      [0, 1],
      [1, 3],
      [3, 2],
      [2, 0],
      [4, 5],
      [5, 7],
      [7, 6],
      [6, 4],
      [0, 4],
      [1, 5],
      [2, 6],
      [3, 7],
    ];
    for (final e in edges) {
      canvas.drawLine(corners[e[0]], corners[e[1]], boxPaint);
    }

    _drawSlicePlane(canvas, center, baseScale, scales);
    _drawBombardmentArrow(canvas, center, baseScale, scales);

    if (maxEnergy <= 0.0) {
      onFrameVoxels(const <_VoxelHit>[]);
      return;
    }

    final xStart = sliceAxis == _SliceAxis.x ? sliceIndex : 0;
    final xEnd = sliceAxis == _SliceAxis.x ? sliceIndex + 1 : result.numBinsX;
    final yStart = sliceAxis == _SliceAxis.y ? sliceIndex : 0;
    final yEnd = sliceAxis == _SliceAxis.y ? sliceIndex + 1 : result.numBinsY;
    final zStart = sliceAxis == _SliceAxis.z ? sliceIndex : 0;
    final zEnd = sliceAxis == _SliceAxis.z ? sliceIndex + 1 : result.numBinsZ;

    final dxCm = result.binWidthXCm;
    final dyCm = result.binWidthYCm;
    final dzCm = result.binWidthZCm;

    final cellBaseSize =
        (baseScale /
                math.max(
                  result.numBinsX * scales.$1,
                  math.max(
                    result.numBinsY * scales.$2,
                    result.numBinsZ * scales.$3,
                  ),
                ))
            .clamp(4.0, 24.0);

    final hits = <_VoxelHit>[];
    for (int iz = zStart; iz < zEnd; iz++) {
      final nz = (iz + 0.5) / result.numBinsZ;
      for (int iy = yStart; iy < yEnd; iy++) {
        final ny = (iy + 0.5) / result.numBinsY;
        for (int ix = xStart; ix < xEnd; ix++) {
          final e = result.deposit3dAt(ix, iy, iz);
          final norm = e / maxEnergy;
          if (e <= 0.0 || norm < threshold) continue;

          final nx = (ix + 0.5) / result.numBinsX;
          final rotated = _rotate(nx, ny, nz, scales);
          final pos = Offset(
            center.dx + rotated.$1 * baseScale,
            center.dy + rotated.$2 * baseScale,
          );
          final radius = cellBaseSize * (0.38 + 0.62 * norm);

          hits.add(
            _VoxelHit(
              ix: ix,
              iy: iy,
              iz: iz,
              energyMeV: e,
              normalized: norm,
              depthScore: rotated.$3,
              screenCenter: pos,
              screenRadius: radius,
              x0: ix * dxCm,
              x1: (ix + 1) * dxCm,
              y0: iy * dyCm,
              y1: (iy + 1) * dyCm,
              z0: iz * dzCm,
              z1: (iz + 1) * dzCm,
            ),
          );
        }
      }
    }

    hits.sort();
    onFrameVoxels(hits);

    for (final v in hits) {
      final isSelected = v.key == selectedVoxelKey;
      final fillColor = Color.lerp(
        primaryColor,
        secondaryColor,
        v.normalized.clamp(0.0, 1.0),
      )!.withValues(alpha: (0.32 + 0.68 * v.normalized).clamp(0.0, 1.0));

      final rect = Rect.fromCenter(
        center: v.screenCenter,
        width: v.screenRadius,
        height: v.screenRadius,
      );

      canvas.drawRect(
        rect,
        Paint()
          ..color = fillColor
          ..style = PaintingStyle.fill,
      );
      canvas.drawRect(
        rect,
        Paint()
          ..color = isSelected
              ? secondaryColor
              : inkColor.withValues(alpha: 0.75)
          ..style = PaintingStyle.stroke
          ..strokeWidth = isSelected ? 2.5 : 1.0,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _Volume3dPainter oldDelegate) {
    return oldDelegate.result != result ||
        oldDelegate.maxEnergy != maxEnergy ||
        oldDelegate.yaw != yaw ||
        oldDelegate.pitch != pitch ||
        oldDelegate.zoom != zoom ||
        oldDelegate.threshold != threshold ||
        oldDelegate.sliceAxis != sliceAxis ||
        oldDelegate.sliceIndex != sliceIndex ||
        oldDelegate.selectedVoxelKey != selectedVoxelKey;
  }
}
