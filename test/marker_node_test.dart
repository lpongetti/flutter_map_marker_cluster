import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_marker_cluster/src/node/marker_node.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

void main() {
  test('MarkerNode forwards useDimensionsInMeters from its marker', () {
    const constraints = BoxConstraints(maxWidth: 200, maxHeight: 200);
    const marker = Marker(
      point: LatLng(40.7128, -74.0060),
      width: 40,
      height: 40,
      useDimensionsInMeters: constraints,
      child: Icon(Icons.location_on),
    );

    final markerNode = MarkerNode(marker);

    expect(markerNode.useDimensionsInMeters, equals(constraints));
  });
}
