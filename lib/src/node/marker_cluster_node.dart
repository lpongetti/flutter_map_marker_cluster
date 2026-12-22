import 'dart:collection';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_marker_cluster/src/node/marker_node.dart';
import 'package:flutter_map_marker_cluster/src/node/marker_or_cluster_node.dart';
import 'package:latlong2/latlong.dart';

/// Unmodifiable view over cluster marker nodes so [List.length] does not
/// allocate a mapped list of [Marker]s.
class ClusterMarkerList extends ListBase<Marker> {
  final List<MarkerNode> _nodes;

  ClusterMarkerList(this._nodes);

  @override
  int get length => _nodes.length;

  @override
  set length(int newLength) =>
      throw UnsupportedError('ClusterMarkerList is unmodifiable');

  @override
  Marker operator [](int index) => _nodes[index].marker;

  @override
  void operator []=(int index, Marker value) =>
      throw UnsupportedError('ClusterMarkerList is unmodifiable');
}

class _Derived {
  final markerNodes = <MarkerNode>[];
  late final LatLngBounds? bounds;
  late final LatLng? barycenter;
  late final List<Marker> markers;
  late final Size? size;

  _Derived(
    List<MarkerOrClusterNode> children,
    Size Function(List<Marker>)? computeSize, {
    required bool recursively,
  }) {
    markerNodes.addAll(children.whereType<MarkerNode>());

    // Depth first traversal.
    void dfs(MarkerClusterNode child) {
      for (final c in child.children) {
        if (c is MarkerClusterNode) {
          dfs(c);
        }
      }
      child.recalculate(recursively: false);
    }

    for (final child in children.whereType<MarkerClusterNode>()) {
      // If `recursively` is true, update children first from the leafs up.
      if (recursively) {
        dfs(child);
      }

      markerNodes.addAll(child.markers);
    }

    bounds = markerNodes.isEmpty
        ? null
        : LatLngBounds.fromPoints(List<LatLng>.generate(
            markerNodes.length, (index) => markerNodes[index].point));

    if (markerNodes.isEmpty) {
      barycenter = null;
    } else {
      var lat = 0.0;
      var lng = 0.0;
      for (final node in markerNodes) {
        lat += node.point.latitude;
        lng += node.point.longitude;
      }
      final count = markerNodes.length;
      barycenter = LatLng(lat / count, lng / count);
    }

    markers = computeSize == null
        ? ClusterMarkerList(markerNodes)
        : markerNodes.map((m) => m.marker).toList(growable: false);
    size = computeSize?.call(markers);
  }
}

class MarkerClusterNode extends MarkerOrClusterNode {
  final int zoom;
  final Alignment? alignment;
  final Size predefinedSize;
  final Size Function(List<Marker>)? computeSize;
  final bool useBarycenter;
  final children = <MarkerOrClusterNode>[];

  late _Derived _derived;

  MarkerClusterNode({
    required this.zoom,
    required this.alignment,
    required this.predefinedSize,
    this.computeSize,
    this.useBarycenter = false,
  }) : super(parent: null) {
    _derived = _Derived(children, computeSize, recursively: false);
  }

  /// A list of all marker nodex recursively, i.e including child layers.
  List<MarkerNode> get markers => _derived.markerNodes;

  /// Number of markers in this cluster, including nested children.
  int get markerCount => _derived.markerNodes.length;

  /// A list of all Marker widgets recursively, i.e. including child layers.
  List<Marker> get mapMarkers => _derived.markers;

  /// LatLong bounds of the transitive markers covered by this cluster.
  /// Note, hacky way of dealing with now null-safe LatLngBounds. Ideally we'd
  // return null here for nodes that are empty and don't have bounds.
  LatLngBounds get bounds =>
      _derived.bounds ?? LatLngBounds(const LatLng(0, 0), const LatLng(0, 0));

  /// Display / anchor point for the cluster icon.
  ///
  /// When [useBarycenter] is true this is the average of marker coordinates;
  /// otherwise it is [LatLngBounds.center] of [bounds].
  @override
  LatLng get point {
    if (useBarycenter) {
      return _derived.barycenter ?? bounds.center;
    }
    return bounds.center;
  }

  Size size() => _derived.size ?? predefinedSize;

  void addChild(
    MarkerOrClusterNode child,
    LatLng childPoint, {
    bool recalculate = true,
  }) {
    children.add(child);
    child.parent = this;
    if (recalculate) {
      this.recalculate(recursively: false);
    }
  }

  void removeChild(MarkerOrClusterNode child, {bool recalculate = true}) {
    children.remove(child);
    if (recalculate) {
      this.recalculate(recursively: false);
    }
  }

  void recalculate({required bool recursively}) {
    _derived = _Derived(children, computeSize, recursively: recursively);
  }

  void recursively(
    int zoomLevel,
    int disableClusteringAtZoom,
    LatLngBounds recursionBounds,
    Function(MarkerOrClusterNode node) fn,
  ) {
    if (zoom == zoomLevel && zoomLevel <= disableClusteringAtZoom) {
      fn(this);

      // Stop recursion. We've recursed to the point where we won't
      // draw any smaller levels
      return;
    }
    assert(zoom <= disableClusteringAtZoom,
        '$zoom $disableClusteringAtZoom $zoomLevel');

    for (final child in children) {
      if (child is MarkerNode) {
        fn(child);
      } else if (child is MarkerClusterNode) {
        // OPTIMIZATION: Skip clusters that don't overlap with given recursion
        // (map) bounds. Their markers would get culled later anyway.
        if (recursionBounds.isOverlapping(child.bounds)) {
          child.recursively(
              zoomLevel, disableClusteringAtZoom, recursionBounds, fn);
        }
      }
    }
  }

  @override
  Rect pixelBounds(MapCamera map) => pixelBoundsFrom(map.projectAtZoom(point));

  @override
  Rect pixelBoundsFrom(Offset center) {
    final alignment = this.alignment ?? Alignment.center;
    final size = this.size();
    final left = center.dx + size.width * (alignment.x - 1) * 0.5;
    final top = center.dy + size.height * (alignment.y - 1) * 0.5;
    return Rect.fromLTWH(left, top, size.width, size.height);
  }
}
