// ignore_for_file: deprecated_member_use
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_marker_cluster/flutter_map_marker_cluster.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter/material.dart';

void main() {
  const mapSize = Size(400, 800);
  const padding = EdgeInsets.only(top: 50, bottom: 487);
  const clusterPoint = LatLng(40.7128, -74.0060);
  const clusterKey = Key('cluster');

  testWidgets(
    'cannotDivide cluster tap keeps padded center at the final zoom',
    (tester) async {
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
            options: const MapOptions(
              initialCenter: clusterPoint,
              initialZoom: 15.1678,
            ),
            children: [
              MarkerClusterLayerWidget(
                options: MarkerClusterLayerOptions(
                  maxZoom: 17,
                  padding: padding,
                  markers: const [
                    Marker(
                      point: clusterPoint,
                      width: 30,
                      height: 30,
                      child: SizedBox.shrink(),
                    ),
                    Marker(
                      point: LatLng(40.7128001, -74.0060),
                      width: 30,
                      height: 30,
                      child: SizedBox.shrink(),
                    ),
                  ],
                  builder: (context, markers) {
                    return ColoredBox(
                      key: clusterKey,
                      color: Colors.blue,
                      child: Center(child: Text('${markers.length}')),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byKey(clusterKey), findsOneWidget);
      expect(find.text('2'), findsOneWidget);

      await tester.tap(find.byKey(clusterKey));
      await tester.pumpAndSettle();

      final camera = mapController.camera;
      expect(camera.zoom, 16);

      const paddingOffset = Offset(0, (487 - 50) / 2);
      final expectedCenter = mapSize.center(Offset.zero) - paddingOffset;
      final actualCenter = camera.latLngToScreenOffset(clusterPoint);

      expect(actualCenter.dx, closeTo(expectedCenter.dx, 1));
      expect(actualCenter.dy, closeTo(expectedCenter.dy, 1));
    },
  );
}
