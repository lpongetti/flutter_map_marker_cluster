// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_marker_cluster/src/node/marker_cluster_node.dart';
import 'package:flutter_map_marker_cluster/src/node/marker_node.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

void main() {
  group('MarkerClusterNode.point', () {
    test('defaults to bounds center', () {
      final cluster = MarkerClusterNode(
        zoom: 10,
        alignment: Alignment.center,
        predefinedSize: const Size(40, 40),
      );
      cluster
        ..addChild(
          MarkerNode(const Marker(
            point: LatLng(40, 10),
            child: SizedBox.shrink(),
          )),
          const LatLng(40, 10),
        )
        ..addChild(
          MarkerNode(const Marker(
            point: LatLng(50, 20),
            child: SizedBox.shrink(),
          )),
          const LatLng(50, 20),
        );

      expect(cluster.point, equals(cluster.bounds.center));
    });

    test('uses marker average when useBarycenter is true', () {
      final cluster = MarkerClusterNode(
        zoom: 10,
        alignment: Alignment.center,
        predefinedSize: const Size(40, 40),
        useBarycenter: true,
      );
      // Three markers near (40,10), one outlier at (50,20).
      for (final point in [
        const LatLng(40, 10),
        const LatLng(40.1, 10.1),
        const LatLng(39.9, 9.9),
        const LatLng(50, 20),
      ]) {
        cluster.addChild(
          MarkerNode(Marker(point: point, child: const SizedBox.shrink())),
          point,
        );
      }

      expect(
        cluster.point.latitude,
        isNot(closeTo(cluster.bounds.center.latitude, 0.01)),
      );
      expect(cluster.point.latitude, closeTo(42.5, 0.05));
      expect(cluster.point.longitude, closeTo(12.5, 0.05));
    });
  });

  test('markerCount and mapMarkers expose nested markers without copy', () {
    final cluster = MarkerClusterNode(
      zoom: 10,
      alignment: Alignment.center,
      predefinedSize: const Size(40, 40),
    );
    cluster
      ..addChild(
        MarkerNode(const Marker(
          point: LatLng(40, 10),
          child: SizedBox.shrink(),
        )),
        const LatLng(40, 10),
      )
      ..addChild(
        MarkerNode(const Marker(
          point: LatLng(50, 20),
          child: SizedBox.shrink(),
        )),
        const LatLng(50, 20),
      );

    expect(cluster.markerCount, 2);
    expect(cluster.mapMarkers, hasLength(2));
    expect(cluster.mapMarkers.first.point, const LatLng(40, 10));
  });
}
