// ignore_for_file: deprecated_member_use
import 'package:flutter_map_marker_cluster/flutter_map_marker_cluster.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';

void main() {
  MarkerClusterLayerOptions options({
    bool spiderfyCluster = true,
    int disableSpiderfyAboveMarkerCount = 0,
  }) {
    return MarkerClusterLayerOptions(
      builder: (_, __) => const SizedBox.shrink(),
      spiderfyCluster: spiderfyCluster,
      disableSpiderfyAboveMarkerCount: disableSpiderfyAboveMarkerCount,
    );
  }

  group('MarkerClusterLayerOptions.canSpiderfy', () {
    test('allows any count when limit is 0', () {
      final opts = options(disableSpiderfyAboveMarkerCount: 0);
      expect(opts.canSpiderfy(1), isTrue);
      expect(opts.canSpiderfy(1000), isTrue);
    });

    test('allows any count when limit is negative', () {
      final opts = options(disableSpiderfyAboveMarkerCount: -1);
      expect(opts.canSpiderfy(500), isTrue);
    });

    test('allows counts up to and including the limit', () {
      final opts = options(disableSpiderfyAboveMarkerCount: 3);
      expect(opts.canSpiderfy(1), isTrue);
      expect(opts.canSpiderfy(3), isTrue);
      expect(opts.canSpiderfy(4), isFalse);
    });

    test('is false when spiderfyCluster is disabled', () {
      final opts = options(
        spiderfyCluster: false,
        disableSpiderfyAboveMarkerCount: 0,
      );
      expect(opts.canSpiderfy(2), isFalse);
    });
  });
}
