import 'dart:io';

import 'package:path/path.dart' as p;

import '../models/sim_result.dart';

enum SimExportDataset { summaryAnd1d, grid2d, voxels3dNonZero, voxels3dAll }

class SimCsvExporter {
  static String buildSummaryAnd1dCsv(SimResult res) {
    final buf = StringBuffer()
      ..writeln('metric,value')
      ..writeln('absorbed_count,${res.absorbedCount}')
      ..writeln('transmitted_count,${res.transmittedCount}')
      ..writeln('reflected_count,${res.reflectedCount}')
      ..writeln('leaked_count,${res.leakedCount}')
      ..writeln('spawned_secondaries_count,${res.spawnedSecondariesCount}')
      ..writeln('total_deposited_energy_mev,${res.totalDepositedEnergyMev}')
      ..writeln('error_code,${res.errorCode}')
      ..writeln('slab_thickness_cm,${res.slabThicknessCm}')
      ..writeln('slab_width_cm,${res.slabWidthCm}')
      ..writeln('slab_depth_cm,${res.slabDepthCm}')
      ..writeln()
      ..writeln('bin_index,x_min_cm,x_max_cm,energy_mev');

    final count = res.binEnergiesMev.length;
    final dx = count > 0 ? res.slabThicknessCm / count : 0.0;
    for (int i = 0; i < count; i++) {
      final x0 = i * dx;
      final x1 = (i + 1) * dx;
      buf.writeln('$i,$x0,$x1,${res.binEnergiesMev[i]}');
    }
    return buf.toString();
  }

  static String buildGrid2dCsv(SimResult res) {
    final buf = StringBuffer()
      ..writeln('ix,iy,x_min_cm,x_max_cm,y_min_cm,y_max_cm,energy_mev');

    final nx = res.numBinsX;
    final ny = res.numBinsY;
    final dx = nx > 0 ? res.slabThicknessCm / nx : 0.0;
    final dy = ny > 0 ? res.slabWidthCm / ny : 0.0;

    for (int iy = 0; iy < ny; iy++) {
      for (int ix = 0; ix < nx; ix++) {
        final idx = iy * nx + ix;
        final val = (idx >= 0 && idx < res.deposit2dMev.length)
            ? res.deposit2dMev[idx]
            : 0.0;
        buf.writeln(
          '$ix,$iy,${ix * dx},${(ix + 1) * dx},${iy * dy},${(iy + 1) * dy},$val',
        );
      }
    }
    return buf.toString();
  }

  static String buildVoxels3dCsv(SimResult res, {required bool nonZeroOnly}) {
    final buf = StringBuffer()
      ..writeln(
        'ix,iy,iz,x_min_cm,x_max_cm,y_min_cm,y_max_cm,z_min_cm,z_max_cm,energy_mev',
      );

    final nx = res.numBinsX;
    final ny = res.numBinsY;
    final nz = res.numBinsZ;
    final dx = nx > 0 ? res.slabThicknessCm / nx : 0.0;
    final dy = ny > 0 ? res.slabWidthCm / ny : 0.0;
    final dz = nz > 0 ? res.slabDepthCm / nz : 0.0;

    for (int iz = 0; iz < nz; iz++) {
      for (int iy = 0; iy < ny; iy++) {
        for (int ix = 0; ix < nx; ix++) {
          final val = res.deposit3dAt(ix, iy, iz);
          if (nonZeroOnly && val == 0.0) continue;
          buf.writeln(
            '$ix,$iy,$iz,'
            '${ix * dx},${(ix + 1) * dx},'
            '${iy * dy},${(iy + 1) * dy},'
            '${iz * dz},${(iz + 1) * dz},'
            '$val',
          );
        }
      }
    }
    return buf.toString();
  }

  static Future<String> saveDataset(
    SimResult res,
    SimExportDataset dataset, {
    String? outputDirectory,
  }) async {
    final baseDir =
        outputDirectory ??
        p.normalize(p.join(Directory.current.path, 'exports'));
    await Directory(baseDir).create(recursive: true);

    final stamp = DateTime.now()
        .toIso8601String()
        .replaceAll(':', '-')
        .replaceAll('.', '-');

    final (fileName, csv) = switch (dataset) {
      SimExportDataset.summaryAnd1d => (
        'sim_summary_1d_$stamp.csv',
        buildSummaryAnd1dCsv(res),
      ),
      SimExportDataset.grid2d => (
        'sim_deposit_2d_$stamp.csv',
        buildGrid2dCsv(res),
      ),
      SimExportDataset.voxels3dNonZero => (
        'sim_deposit_3d_nonzero_$stamp.csv',
        buildVoxels3dCsv(res, nonZeroOnly: true),
      ),
      SimExportDataset.voxels3dAll => (
        'sim_deposit_3d_all_$stamp.csv',
        buildVoxels3dCsv(res, nonZeroOnly: false),
      ),
    };

    final filePath = p.join(baseDir, fileName);
    await File(filePath).writeAsString(csv);
    return filePath;
  }
}
