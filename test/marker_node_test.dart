// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_marker_cluster/src/node/marker_node.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

void main() {
  test('MarkerNode forwards marker geometry', () {
    const marker = Marker(
      point: LatLng(40.7128, -74.0060),
      width: 40,
      height: 40,
      child: Icon(Icons.location_on),
    );

    final markerNode = MarkerNode(marker);

    expect(markerNode.point, marker.point);
    expect(markerNode.width, 40);
    expect(markerNode.height, 40);
  });
}
