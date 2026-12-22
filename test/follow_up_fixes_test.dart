// ignore_for_file: deprecated_member_use
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_marker_cluster/flutter_map_marker_cluster.dart';
import 'package:flutter_map_marker_cluster/src/node/marker_node.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter/material.dart';

void main() {
  const mapSize = Size(800, 600);
  const center = LatLng(40.7128, -74.0060);
  const clusterKey = Key('cluster');

  Future<MapController> pumpClusterMap(
    WidgetTester tester, {
    required List<Marker> markers,
    required MarkerClusterLayerOptions options,
    double initialZoom = 12,
  }) async {
    tester.view.physicalSize = mapSize;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final mapController = MapController();
    addTearDown(mapController.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: FlutterMap(
          mapController: mapController,
          options: MapOptions(
            initialCenter: center,
            initialZoom: initialZoom,
            maxZoom: 18,
          ),
          children: [
            MarkerClusterLayerWidget(options: options),
          ],
        ),
      ),
    );
    return mapController;
  }

  Marker markerAt(LatLng point) {
    return Marker(
      point: point,
      width: 30,
      height: 30,
      child: const SizedBox.shrink(),
    );
  }

  test('deferred addChild/removeChild then one recalculate', () {
    final cluster = MarkerClusterNode(
      zoom: 10,
      alignment: Alignment.center,
      predefinedSize: const Size(40, 40),
    );
    final first = MarkerNode(const Marker(
      point: LatLng(40, 10),
      child: SizedBox.shrink(),
    ));
    final second = MarkerNode(const Marker(
      point: LatLng(50, 20),
      child: SizedBox.shrink(),
    ));

    cluster
      ..addChild(first, first.point, recalculate: false)
      ..addChild(second, second.point, recalculate: false);

    expect(cluster.markerCount, 0);

    cluster.recalculate(recursively: false);
    expect(cluster.markerCount, 2);

    cluster.removeChild(first, recalculate: false);
    expect(cluster.markerCount, 2);
    cluster.recalculate(recursively: false);
    expect(cluster.markerCount, 1);
  });

  testWidgets(
    'cluster tap works before the initial zoom animation duration',
    (tester) async {
      final markers = [
        markerAt(center),
        markerAt(const LatLng(40.7228, -74.0060)),
      ];

      final mapController = await pumpClusterMap(
        tester,
        markers: markers,
        options: MarkerClusterLayerOptions(
          maxClusterRadius: 80,
          showPolygon: false,
          markers: markers,
          builder: (context, clusterMarkers) {
            return ColoredBox(
              key: clusterKey,
              color: Colors.blue,
              child: Text('c${clusterMarkers.length}'),
            );
          },
        ),
      );
      await tester.pump();

      expect(find.byKey(clusterKey), findsOneWidget);
      expect(mapController.camera.zoom, 12);
      await tester.tap(find.byKey(clusterKey));
      await tester.pumpAndSettle();

      expect(mapController.camera.zoom, greaterThan(12));
    },
  );

  testWidgets(
    'cluster polygon is drawn outside the inner MobileLayerTransformer',
    (tester) async {
      final markers = [
        markerAt(center),
        markerAt(const LatLng(40.7228, -74.0060)),
      ];

      await pumpClusterMap(
        tester,
        markers: markers,
        options: MarkerClusterLayerOptions(
          maxClusterRadius: 80,
          showPolygon: true,
          markers: markers,
          builder: (context, clusterMarkers) {
            return ColoredBox(
              key: clusterKey,
              color: Colors.blue,
              child: Text('c${clusterMarkers.length}'),
            );
          },
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(clusterKey));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byType(PolygonLayer), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(MobileLayerTransformer),
          matching: find.byType(PolygonLayer),
        ),
        findsNothing,
      );
    },
  );
}
