import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_marker_cluster/src/cluster_manager.dart';
import 'package:flutter_map_marker_cluster/src/map_calculator.dart';
import 'package:flutter_map_marker_cluster/src/node/marker_node.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

class _RecordingCalculator extends MapCalculator {
  final zooms = <double>[];

  _RecordingCalculator()
      : super(MapCamera(
          crs: const Epsg3857(),
          center: const LatLng(50, 9),
          zoom: 6,
          rotation: 0,
          nonRotatedSize: const Size(800, 600),
        ));

  @override
  Offset project(LatLng latLng, {double? zoom}) {
    if (zoom != null) zooms.add(zoom);
    return super.project(latLng, zoom: zoom);
  }
}

void main() {
  test('addLayer does no work above disableClusteringAtZoom', () {
    final calculator = _RecordingCalculator();
    ClusterManager.initialize(
      mapCalculator: calculator,
      alignment: null,
      predefinedSize: const Size(40, 40),
      computeSize: null,
      useBarycenter: false,
      minZoom: 1,
      maxZoom: 18,
      maxClusterRadius: 80,
    ).addLayer(
      MarkerNode(const Marker(point: LatLng(50, 9), child: SizedBox.shrink())),
      14,
      18,
      1,
    );

    expect(calculator.zooms.reduce(max), 14);
  });
}
