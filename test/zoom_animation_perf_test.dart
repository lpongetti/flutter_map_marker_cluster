// ignore_for_file: deprecated_member_use
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_marker_cluster/flutter_map_marker_cluster.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter/material.dart';

void main() {
  const mapSize = Size(800, 600);
  const center = LatLng(40.7128, -74.0060);

  Future<MapController> pumpClusterMap(
    WidgetTester tester, {
    required List<Marker> markers,
    required MarkerClusterLayerOptions options,
    double initialZoom = 10,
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
    await tester.pumpAndSettle();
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

  testWidgets(
    'zoom-in draws each parent cluster once while children animate',
    (tester) async {
      final markers = [
        markerAt(const LatLng(40.7128, -74.0060)),
        markerAt(const LatLng(40.7328, -74.0060)),
        markerAt(const LatLng(40.7128, -73.9860)),
        markerAt(const LatLng(40.7328, -73.9860)),
      ];

      final mapController = await pumpClusterMap(
        tester,
        markers: markers,
        initialZoom: 12,
        options: MarkerClusterLayerOptions(
          maxClusterRadius: 80,
          showPolygon: false,
          animationsOptions: const AnimationsOptions(
            maxAnimatedZoomMarkers: 0,
          ),
          markers: markers,
          builder: (context, clusterMarkers) {
            return Text(
              'c${clusterMarkers.length}',
              key: Key('cluster-${clusterMarkers.length}'),
            );
          },
        ),
      );

      expect(find.text('c4'), findsOneWidget);

      mapController.move(center, 13);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));

      expect(find.text('c4'), findsOneWidget);
    },
  );

  testWidgets(
    'skips zoom animation when animated nodes exceed the threshold',
    (tester) async {
      final markers = <Marker>[
        for (var i = 0; i < 12; i++)
          markerAt(LatLng(40.7128 + i * 0.004, -74.0060)),
      ];

      final mapController = await pumpClusterMap(
        tester,
        markers: markers,
        initialZoom: 12,
        options: MarkerClusterLayerOptions(
          maxClusterRadius: 80,
          showPolygon: false,
          animationsOptions: const AnimationsOptions(
            maxAnimatedZoomMarkers: 4,
          ),
          markers: markers,
          builder: (context, clusterMarkers) {
            return Text('c${clusterMarkers.length}');
          },
        ),
      );

      mapController.move(center, 16);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));

      expect(find.text('c12'), findsNothing);
      expect(
        find.descendant(
          of: find.byType(MarkerClusterLayer),
          matching: find.byType(FadeTransition),
        ),
        findsNothing,
      );
    },
  );
}
