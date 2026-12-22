import 'dart:collection';
import 'dart:ui';

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class MapCalculator {
  MapCamera mapState;

  /// Unscaled CRS projections, reused across pan and fractional zoom.
  final _unscaled = HashMap<LatLng, (double, double)>();

  MapCalculator(this.mapState);

  void updateCamera(MapCamera camera) {
    mapState = camera;
  }

  void clearProjectionCache() {
    _unscaled.clear();
  }

  Offset getPixelFromPoint(LatLng point) {
    final pxPoint = project(point);
    return Offset(
      pxPoint.dx - mapState.pixelOrigin.dx,
      pxPoint.dy - mapState.pixelOrigin.dy,
    );
  }

  /// Projects [latLng] at the current camera zoom, reusing the unscaled CRS
  /// projection. Integer zoom overrides still go through [MapCamera.projectAtZoom].
  Offset project(LatLng latLng, {double? zoom}) {
    if (zoom != null && zoom != mapState.zoom) {
      return mapState.projectAtZoom(latLng, zoom);
    }

    final (x, y) =
        _unscaled[latLng] ??= mapState.crs.projection.projectXY(latLng);
    final (sx, sy) = mapState.crs.transform(
      x,
      y,
      mapState.crs.scale(mapState.zoom),
    );
    return Offset(sx, sy);
  }

  LatLng unproject(Offset point, {double? zoom}) =>
      mapState.unprojectAtZoom(point, zoom);
}
