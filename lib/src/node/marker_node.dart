import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_marker_cluster/src/node/marker_or_cluster_node.dart';
import 'package:latlong2/latlong.dart';

// ignore: must_be_immutable
class MarkerNode extends MarkerOrClusterNode {
  final Marker marker;

  MarkerNode(this.marker) : super(parent: null);

  Key? get key => marker.key;

  Widget get child => marker.child;

  double get height => marker.height;

  @override
  LatLng get point => marker.point;

  double get width => marker.width;

  bool? get rotate => marker.rotate;

  Alignment? get alignment => marker.alignment;

  @override
  Rect pixelBounds(MapCamera map) => pixelBoundsFrom(map.projectAtZoom(point));

  @override
  Rect pixelBoundsFrom(Offset center) {
    final alignment = this.alignment ?? Alignment.center;
    final left = center.dx + width * (alignment.x - 1) * 0.5;
    final top = center.dy + height * (alignment.y - 1) * 0.5;
    return Rect.fromLTWH(left, top, width, height);
  }
}
