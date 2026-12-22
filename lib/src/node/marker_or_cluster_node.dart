import 'dart:ui';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_marker_cluster/src/node/marker_cluster_node.dart';
import 'package:latlong2/latlong.dart';

/// Just a base class which MarkerNode and MarkerClusterNode both extend which
/// allows us to restrict arguments to one of those two classes without having
/// to resort to 'dynamic' which can hide bugs.
abstract class MarkerOrClusterNode {
  MarkerClusterNode? parent;

  MarkerOrClusterNode({required this.parent});

  LatLng get point;

  /// Returns the screen bounds as a Rect for proper culling calculations.
  /// This is the actual position and size of the marker/cluster on screen.
  Rect pixelBounds(MapCamera map);

  /// Pixel bounds from an already projected world [center].
  Rect pixelBoundsFrom(Offset center);
}
