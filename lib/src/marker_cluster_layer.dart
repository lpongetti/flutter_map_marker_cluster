import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_marker_cluster/flutter_map_marker_cluster.dart';
import 'package:flutter_map_marker_cluster/src/cluster_manager.dart';
import 'package:flutter_map_marker_cluster/src/cluster_widget.dart';
import 'package:flutter_map_marker_cluster/src/core/quick_hull.dart';
import 'package:flutter_map_marker_cluster/src/core/spiderfy.dart';
import 'package:flutter_map_marker_cluster/src/fade.dart';
import 'package:flutter_map_marker_cluster/src/map_calculator.dart';
import 'package:flutter_map_marker_cluster/src/map_widget.dart';
import 'package:flutter_map_marker_cluster/src/marker_widget.dart';
import 'package:flutter_map_marker_cluster/src/node/marker_node.dart';
import 'package:flutter_map_marker_cluster/src/node/marker_or_cluster_node.dart';
import 'package:flutter_map_marker_cluster/src/rotate.dart';
import 'package:flutter_map_marker_cluster/src/translate.dart';
import 'package:latlong2/latlong.dart';

class MarkerClusterLayer extends StatefulWidget {
  final MarkerClusterLayerOptions options;
  final MapController mapController;
  final MapCamera mapCamera;

  const MarkerClusterLayer({
    required this.mapController,
    required this.mapCamera,
    required this.options,
    super.key,
  });

  @override
  State<MarkerClusterLayer> createState() => _MarkerClusterLayerState();
}

class _MarkerClusterLayerState extends State<MarkerClusterLayer>
    with TickerProviderStateMixin {
  late MapCalculator _mapCalculator;
  late ClusterManager _clusterManager;
  late int _maxZoom;
  late int _minZoom;
  late int _currentZoom;
  late int _previousZoom;
  late AnimationController _zoomController;
  late AnimationController _fitBoundController;
  late AnimationController _centerMarkerController;
  late AnimationController _spiderfyController;

  /// Bumps when a zoom animation is cancelled/restarted so stale `.then`
  /// callbacks from previous `forward()` calls are ignored.
  int _zoomAnimationGeneration = 0;
  Timer? _hoverPopupTimer;

  /// Ensures [onMarkersClustered] / popup hide run once per zoom-out animation,
  /// not on every rebuild while `_zoomingOut`.
  bool _zoomOutCallbacksFired = false;
  List<Marker>? _zoomOutMarkersAccum;

  PolygonLayer? _polygon;
  MarkerClusterNode? spiderfyCluster;

  /// Parents already drawn during the current zoom-in animation frame.
  final _zoomInAnimationParents = <MarkerClusterNode>{};

  /// Set when a zoom-out transition skipped animation and callbacks still
  /// need to run after the static render.
  bool _pendingSkippedZoomOutCallbacks = false;

  VoidCallback? _fitBoundListener;
  VoidCallback? _centerMarkerListenerCallback;

  _MarkerClusterLayerState();

  bool _shouldSpiderfy(MarkerClusterNode cluster) {
    return widget.options.canSpiderfy(cluster.markers.length);
  }

  bool _isSpiderfyCluster(MarkerClusterNode cluster) {
    return identical(spiderfyCluster, cluster);
  }

  bool get _animating =>
      _zoomController.isAnimating ||
      _fitBoundController.isAnimating ||
      _centerMarkerController.isAnimating ||
      _spiderfyController.isAnimating;

  bool get _zoomingIn =>
      _zoomController.isAnimating && _currentZoom > _previousZoom;

  bool get _zoomingOut =>
      _zoomController.isAnimating && _currentZoom < _previousZoom;

  @override
  void initState() {
    _mapCalculator = MapCalculator(widget.mapCamera);

    _currentZoom = _previousZoom = widget.mapCamera.zoom.ceil();
    _minZoom = widget.mapCamera.minZoom?.ceil() ?? 1;
    _maxZoom = widget.mapCamera.maxZoom?.floor() ?? 20;
    _initializeAnimationControllers();
    _initializeClusterManager();
    _addLayers();

    // Stay at the settled animation value so the first frame does not mark
    // the layer as animating and ignore cluster/marker taps.
    _zoomController.value = 1.0;
    super.initState();
  }

  void _initializeAnimationControllers() {
    _zoomController = AnimationController(
      vsync: this,
      duration: widget.options.animationsOptions.zoom,
    );

    _fitBoundController = AnimationController(
      vsync: this,
      duration: widget.options.animationsOptions.fitBound,
    );

    _centerMarkerController = AnimationController(
      vsync: this,
      duration: widget.options.animationsOptions.centerMarker,
    );

    _spiderfyController = AnimationController(
      vsync: this,
      duration: widget.options.animationsOptions.spiderfy,
    );
  }

  @override
  void dispose() {
    _hoverPopupTimer?.cancel();
    _detachFitBoundListener();
    _detachCenterMarkerListener();
    _zoomController.dispose();
    _fitBoundController.dispose();
    _centerMarkerController.dispose();
    _spiderfyController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(MarkerClusterLayer oldWidget) {
    final oldOptions = oldWidget.options;
    final newOptions = widget.options;
    _syncAnimationDurations();

    final minZoom = widget.mapCamera.minZoom?.ceil() ?? 1;
    final maxZoom = widget.mapCamera.maxZoom?.floor() ?? 20;
    final zoomLimitsChanged = minZoom != _minZoom || maxZoom != _maxZoom;
    if (zoomLimitsChanged) {
      _minZoom = minZoom;
      _maxZoom = maxZoom;
    }

    final crsChanged = oldWidget.mapCamera.crs != widget.mapCamera.crs;
    final markersOrClusteringChanged =
        oldOptions.markers != newOptions.markers ||
            oldOptions.maxClusterRadius != newOptions.maxClusterRadius ||
            oldOptions.disableClusteringAtZoom !=
                newOptions.disableClusteringAtZoom ||
            oldOptions.size != newOptions.size ||
            oldOptions.alignment != newOptions.alignment ||
            oldOptions.computeSize != newOptions.computeSize ||
            oldOptions.useBarycenter != newOptions.useBarycenter;

    _mapCalculator.updateCamera(widget.mapCamera);

    if (markersOrClusteringChanged || crsChanged || zoomLimitsChanged) {
      spiderfyCluster = null;
      _polygon = null;
      _hoverPopupTimer?.cancel();
      _hoverPopupTimer = null;
      _mapCalculator.clearProjectionCache();
      _initializeClusterManager();
      _addLayers();
    }

    if (widget.mapCamera.zoom != oldWidget.mapCamera.zoom) {
      _unspiderfy();
    }
    super.didUpdateWidget(oldWidget);
  }

  void _syncAnimationDurations() {
    final animations = widget.options.animationsOptions;
    _zoomController.duration = animations.zoom;
    _fitBoundController.duration = animations.fitBound;
    _centerMarkerController.duration = animations.centerMarker;
    _spiderfyController.duration = animations.spiderfy;
  }

  void _detachFitBoundListener() {
    final listener = _fitBoundListener;
    if (listener == null) return;
    _fitBoundController.removeListener(listener);
    _fitBoundListener = null;
  }

  void _detachCenterMarkerListener() {
    final listener = _centerMarkerListenerCallback;
    if (listener == null) return;
    _centerMarkerController.removeListener(listener);
    _centerMarkerListenerCallback = null;
  }

  void _initializeClusterManager() {
    _clusterManager = ClusterManager.initialize(
      alignment: widget.options.alignment,
      mapCalculator: _mapCalculator,
      predefinedSize: widget.options.size,
      computeSize: widget.options.computeSize,
      useBarycenter: widget.options.useBarycenter,
      minZoom: _minZoom,
      maxZoom: _maxZoom,
      maxClusterRadius: widget.options.maxClusterRadius,
    );
  }

  void _addLayers() {
    for (final marker in widget.options.markers) {
      _clusterManager.addLayer(
        MarkerNode(marker),
        widget.options.disableClusteringAtZoom,
        _maxZoom,
        _minZoom,
      );
    }

    _clusterManager.recalculateTopClusterLevelProperties();
  }

  @override
  Widget build(BuildContext context) {
    final popupOptions = widget.options.popupOptions;
    return Stack(
      children: [
        // PolygonLayer already applies its own MobileLayerTransformer.
        if (_polygon != null) _polygon!,
        // Keep the marker/cluster widgets in a MobileTransformStack
        MobileLayerTransformer(
          child: Stack(
            children: _buildMobileTransformStack(),
          ),
        ),
        // Move the PopupLayer outside the MobileLayerTransformer since it has its own
        if (popupOptions != null)
          PopupLayer(
            popupDisplayOptions: PopupDisplayOptions(
              builder: popupOptions.popupBuilder,
              animation: popupOptions.popupAnimation,
              snap: popupOptions.popupSnap,
            ),
          )
      ],
    );
  }

  Widget _buildMarker({
    required MarkerNode marker,
    required AnimationController controller,
    required Translate translate,
    Fade? fade,
  }) {
    return MapWidget(
      size: Size(marker.width, marker.height),
      animationController: controller,
      translate: translate,
      fade: fade,
      rotate: marker.rotate != true && widget.options.rotate != true
          ? null
          : Rotate(
              angle: -widget.mapCamera.rotationRad,
              alignment: marker.alignment,
            ),
      key: marker.key ?? ObjectKey(marker.marker),
      child: MarkerWidget(
        marker: marker,
        markerChildBehavior: widget.options.markerChildBehavior,
        onTap: _onMarkerTap(marker),
        onDoubleTap: _onMarkerDoubleTap(marker),
        onHover: (bool value) => _onMarkerHover(marker, value),
        buildOnHover:
            (widget.options.popupOptions?.buildPopupOnHover ?? false) ||
                widget.options.onMarkerHoverEnter != null ||
                widget.options.onMarkerHoverExit != null,
      ),
    );
  }

  /// Function that is called when the marker is hover (if popup building on hover is selected).
  /// if enter == true then it's onHoverEnter, if enter == false it's onHoverExit
  void _onMarkerHover(MarkerNode marker, bool enter) {
    if (_zoomController.isAnimating ||
        _centerMarkerController.isAnimating ||
        _fitBoundController.isAnimating) {
      return;
    }

    final popupOptions = widget.options.popupOptions;
    if (popupOptions != null && popupOptions.buildPopupOnHover) {
      _hoverPopupTimer?.cancel();
      _hoverPopupTimer = null;

      if (enter) {
        final delayMs = popupOptions.timeToShowPopupOnHover >= 0
            ? popupOptions.timeToShowPopupOnHover
            : 0;
        _hoverPopupTimer = Timer(Duration(milliseconds: delayMs), () {
          if (!mounted) return;
          final popupState = PopupState.maybeOf(context, listen: false);
          if (popupState == null) return;
          popupOptions.markerTapBehavior.apply(
            PopupSpec.wrap(marker.marker),
            popupState,
            popupOptions.popupController,
          );
        });
      } else {
        popupOptions.popupController.hideAllPopups();
      }
    }

    if (enter) {
      widget.options.onMarkerHoverEnter?.call(marker.marker);
    } else {
      widget.options.onMarkerHoverExit?.call(marker.marker);
    }
  }

  void _spiderfy(MarkerClusterNode cluster) {
    setState(() {
      spiderfyCluster = cluster;
    });
    _spiderfyController.forward();
  }

  Future<void> _unspiderfy() async {
    switch (_spiderfyController.status) {
      case AnimationStatus.completed:
        final markersGettingClustered = spiderfyCluster?.markers
            .map((markerNode) => markerNode.marker)
            .toList();

        if (widget.options.popupOptions != null &&
            markersGettingClustered != null) {
          widget.options.popupOptions!.popupController.hidePopupsOnlyFor(
            markersGettingClustered,
          );
        }
        if (widget.options.onMarkersClustered != null &&
            markersGettingClustered != null) {
          widget.options.onMarkersClustered!(markersGettingClustered);
        }

        await _spiderfyController.reverse().then(
              (_) => setState(() {
                spiderfyCluster = null;
              }),
            );
        break;
      case AnimationStatus.forward:
        final markersGettingClustered = spiderfyCluster?.markers
            .map((markerNode) => markerNode.marker)
            .toList();

        if (markersGettingClustered != null) {
          widget.options.popupOptions?.popupController
              .hidePopupsOnlyFor(markersGettingClustered);
          widget.options.onMarkersClustered?.call(markersGettingClustered);
        }

        _spiderfyController.stop();
        await _spiderfyController.reverse().then(
              (_) => setState(() {
                spiderfyCluster = null;
              }),
            );
        break;
      default:
        break;
    }
  }

  void _addMarkerLayer(MarkerNode markerNode, List<Widget> layers) {
    final parent = markerNode.parent;
    if (_zoomingIn && parent != null && parent.zoom == _previousZoom) {
      _addZoomingInMarkerLayer(markerNode, layers);
    } else {
      layers.add(_buildMarker(
        marker: markerNode,
        controller: _zoomController,
        translate: StaticTranslate(_mapCalculator, markerNode),
      ));
    }
  }

  void _addZoomingInMarkerLayer(MarkerNode markerNode, List<Widget> layers) {
    final parent = markerNode.parent!;
    layers.add(
      _buildMarker(
        marker: markerNode,
        controller: _zoomController,
        fade: Fade.fadeIn(curve: widget.options.animationsOptions.fadeInCurve),
        translate: AnimatedTranslate.fromNewPosToMyPos(
          mapCalculator: _mapCalculator,
          from: markerNode,
          to: parent,
          curve: widget.options.animationsOptions.clusterExpandCurve,
        ),
      ),
    );

    _addZoomInAnimationParent(parent, layers);
  }

  void _addZoomInAnimationParent(
    MarkerClusterNode parent,
    List<Widget> layers,
  ) {
    if (!_zoomInAnimationParents.add(parent)) return;

    layers.add(
      MapWidget(
        size: parent.size(),
        animationController: _zoomController,
        translate: StaticTranslate(_mapCalculator, parent),
        rotate: widget.options.rotate != true
            ? null
            : Rotate(
                angle: -widget.mapCamera.rotationRad,
                alignment: widget.options.alignment,
              ),
        fade:
            Fade.fadeOut(curve: widget.options.animationsOptions.fadeOutCurve),
        child: ClusterWidget(
          cluster: parent,
          builder: widget.options.builder,
          onTap: _onClusterTap(parent),
        ),
      ),
    );
  }

  void _addMarkerClusterLayer(MarkerClusterNode clusterNode,
      List<Widget> layers, List<Widget> spiderfyLayers) {
    final parent = clusterNode.parent;
    if (_zoomingOut && clusterNode.children.length > 1) {
      _addClusterClosingLayer(clusterNode, layers);
    } else if (_zoomingIn &&
        parent != null &&
        parent.point != clusterNode.point) {
      _addClusterOpeningLayer(clusterNode, layers);
    } else if (_isSpiderfyCluster(clusterNode)) {
      spiderfyLayers.addAll(_buildSpiderfyCluster(clusterNode, _currentZoom));
    } else {
      layers.add(
        MapWidget.static(
          key: ObjectKey(clusterNode),
          size: clusterNode.size(),
          translate: StaticTranslate(_mapCalculator, clusterNode),
          rotate: widget.options.rotate != true
              ? null
              : Rotate(
                  angle: -widget.mapCamera.rotationRad,
                  alignment: widget.options.alignment,
                ),
          child: ClusterWidget(
            cluster: clusterNode,
            builder: widget.options.builder,
            onTap: _onClusterTap(clusterNode),
          ),
        ),
      );
    }
  }

  void _addClusterClosingLayer(
      MarkerClusterNode clusterNode, List<Widget> layers) {
    // cluster
    layers.add(
      MapWidget(
        size: clusterNode.size(),
        animationController: _zoomController,
        translate: StaticTranslate(_mapCalculator, clusterNode),
        fade: Fade.fadeIn(curve: widget.options.animationsOptions.fadeInCurve),
        rotate: widget.options.rotate != true
            ? null
            : Rotate(
                angle: -widget.mapCamera.rotationRad,
                alignment: widget.options.alignment,
              ),
        child: ClusterWidget(
          cluster: clusterNode,
          builder: widget.options.builder,
          onTap: _onClusterTap(clusterNode),
        ),
      ),
    );

    // children
    final markersGettingClustered = <Marker>[];
    for (final child in clusterNode.children) {
      if (child is MarkerNode) {
        markersGettingClustered.add(child.marker);

        layers.add(
          _buildMarker(
            marker: child,
            controller: _zoomController,
            fade: Fade.fadeOut(
                curve: widget.options.animationsOptions.fadeOutCurve),
            translate: AnimatedTranslate.fromMyPosToNewPos(
              mapCalculator: _mapCalculator,
              from: child,
              to: clusterNode,
              curve: widget.options.animationsOptions.clusterCollapseCurve,
            ),
          ),
        );
      } else {
        child as MarkerClusterNode;
        layers.add(
          MapWidget(
            size: child.size(),
            animationController: _zoomController,
            translate: AnimatedTranslate.fromMyPosToNewPos(
              mapCalculator: _mapCalculator,
              from: child,
              to: clusterNode,
              curve: widget.options.animationsOptions.clusterCollapseCurve,
            ),
            rotate: widget.options.rotate != true
                ? null
                : Rotate(
                    angle: -widget.mapCamera.rotationRad,
                    alignment: widget.options.alignment,
                  ),
            fade: Fade.fadeOut(
                curve: widget.options.animationsOptions.fadeOutCurve),
            child: ClusterWidget(
              cluster: child,
              builder: widget.options.builder,
              onTap: _onClusterTap(child),
            ),
          ),
        );
      }
    }

    if (!_zoomOutCallbacksFired) {
      (_zoomOutMarkersAccum ??= []).addAll(markersGettingClustered);
    }
  }

  void _flushZoomOutCallbacks() {
    if (_zoomOutCallbacksFired) return;
    final markersGettingClustered = _zoomOutMarkersAccum;
    _zoomOutMarkersAccum = null;
    if (markersGettingClustered == null) return;

    _zoomOutCallbacksFired = true;
    widget.options.popupOptions?.popupController.hidePopupsOnlyFor(
      markersGettingClustered,
    );
    widget.options.onMarkersClustered?.call(markersGettingClustered);
  }

  void _addClusterOpeningLayer(
      MarkerClusterNode clusterNode, List<Widget> layers) {
    final parent = clusterNode.parent!;
    // cluster
    layers.add(MapWidget(
      size: clusterNode.size(),
      animationController: _zoomController,
      translate: AnimatedTranslate.fromNewPosToMyPos(
        mapCalculator: _mapCalculator,
        from: clusterNode,
        to: parent,
        curve: widget.options.animationsOptions.clusterCollapseCurve,
      ),
      rotate: widget.options.rotate != true
          ? null
          : Rotate(
              angle: -widget.mapCamera.rotationRad,
              alignment: widget.options.alignment,
            ),
      fade: Fade.fadeIn(curve: widget.options.animationsOptions.fadeInCurve),
      child: ClusterWidget(
        cluster: clusterNode,
        builder: widget.options.builder,
        onTap: _onClusterTap(clusterNode),
      ),
    ));
    _addZoomInAnimationParent(parent, layers);
  }

  List<Widget> _buildSpiderfyCluster(
    MarkerClusterNode cluster,
    int currentZoom,
  ) {
    final results = <Widget>[];
    results.add(
      MapWidget(
        size: cluster.size(),
        animationController: _spiderfyController,
        translate: StaticTranslate(_mapCalculator, cluster),
        rotate: widget.options.rotate != true
            ? null
            : Rotate(
                angle: -widget.mapCamera.rotationRad,
                alignment: widget.options.alignment,
              ),
        fade: Fade.almostFadeOut(
            curve: widget.options.animationsOptions.fadeOutCurve),
        child: ClusterWidget(
          cluster: cluster,
          builder: widget.options.builder,
          onTap: _onClusterTap(cluster),
        ),
      ),
    );
    final points = _generatePointSpiderfy(
      cluster.markers.length,
      _mapCalculator.getPixelFromPoint(cluster.point),
    );

    for (var i = 0; i < cluster.markers.length; i++) {
      final marker = cluster.markers[i];

      results.add(
        _buildMarker(
          marker: marker,
          controller: _spiderfyController,
          fade:
              Fade.fadeIn(curve: widget.options.animationsOptions.fadeInCurve),
          translate: AnimatedTranslate.spiderfy(
            mapCalculator: _mapCalculator,
            cluster: cluster,
            marker: marker,
            point: points[i]!,
            curve: widget.options.animationsOptions.spiderifyCurve,
          ),
        ),
      );
    }
    return results;
  }

  List<Widget> _buildMobileTransformStack() {
    final zoom = widget.mapCamera.zoom.ceil();
    final layers = <Widget>[];
    final spiderfyLayers = <Widget>[];
    _zoomInAnimationParents.clear();

    if (zoom < _currentZoom || zoom > _currentZoom) {
      final zoomingOut = zoom < _currentZoom;
      _previousZoom = _currentZoom;
      _currentZoom = zoom;
      _zoomOutCallbacksFired = false;
      _zoomOutMarkersAccum = null;
      _pendingSkippedZoomOutCallbacks = false;

      if (_zoomController.isAnimating) {
        // Rapid pinch crossed another integer zoom while an animation was
        // still running. Restarting would cascade and freeze the UI (#245).
        // Settle at the new zoom with a static render instead.
        _zoomAnimationGeneration++;
        _zoomController
          ..stop()
          ..value = 1.0;
        if (widget.options.showPolygon) {
          _polygon = null;
        }
        _pendingSkippedZoomOutCallbacks = zoomingOut;
      } else if (_shouldSkipZoomAnimation(zoomingOut: zoomingOut)) {
        _zoomAnimationGeneration++;
        _zoomController
          ..stop()
          ..value = 1.0;
        if (widget.options.showPolygon) {
          _polygon = null;
        }
        _pendingSkippedZoomOutCallbacks = zoomingOut;
      } else {
        final generation = ++_zoomAnimationGeneration;
        _zoomController
          ..reset()
          ..forward().then(
            (_) {
              if (!mounted || generation != _zoomAnimationGeneration) {
                return;
              }
              setState(() {
                _hidePolygon();
              });
            },
          );
      }
    }

    // We bounds so that we only recurse into clusters that stick into a
    // bounding box that is 4x the size of what's on screen (i.e. stick on
    // factor of 0.5 for the lack of a better name). Note that this could lead
    // to visual glitches if someone had markers that are larger than the map
    // viewport itself. Doing that however would be very silly, i.e. you
    // wouldn't see the map anymore because it's entirely covered by the
    // marker.
    final recursionBounds = _extendBounds(
      widget.mapCamera.visibleBounds,
      0.5,
    );

    _clusterManager.recursivelyFromTopClusterLevel(
        _currentZoom, widget.options.disableClusteringAtZoom, recursionBounds,
        (MarkerOrClusterNode layer) {
      // This is the performance critical hot path recursed on every map event!

      // Cull markers/clusters that are not on screen.
      final projected = _mapCalculator.project(layer.point);
      if (!widget.mapCamera.pixelBounds.overlaps(
        layer.pixelBoundsFrom(projected),
      )) {
        return;
      }

      if (layer is MarkerNode) {
        _addMarkerLayer(layer, layers);
      } else if (layer is MarkerClusterNode) {
        _addMarkerClusterLayer(layer, layers, spiderfyLayers);
      } else {
        throw 'Unexpected layer type: ${layer.runtimeType}';
      }
    });

    // ensures the spiderfy layers markers are on top of other markers and clusters
    layers.addAll(spiderfyLayers);

    if (_zoomingOut) {
      _flushZoomOutCallbacks();
    } else if (_pendingSkippedZoomOutCallbacks) {
      _pendingSkippedZoomOutCallbacks = false;
      _collectSkippedZoomOutMarkers(recursionBounds);
      _flushZoomOutCallbacks();
    }

    return layers;
  }

  bool _shouldSkipZoomAnimation({required bool zoomingOut}) {
    final limit = widget.options.animationsOptions.maxAnimatedZoomMarkers;
    if (limit <= 0) return false;
    return _countAnimatedZoomNodes(zoomingOut: zoomingOut) > limit;
  }

  int _countAnimatedZoomNodes({required bool zoomingOut}) {
    var count = 0;
    final recursionBounds = _extendBounds(
      widget.mapCamera.visibleBounds,
      0.5,
    );

    _clusterManager.recursivelyFromTopClusterLevel(
      _currentZoom,
      widget.options.disableClusteringAtZoom,
      recursionBounds,
      (MarkerOrClusterNode layer) {
        final projected = _mapCalculator.project(layer.point);
        if (!widget.mapCamera.pixelBounds.overlaps(
          layer.pixelBoundsFrom(projected),
        )) {
          return;
        }

        if (zoomingOut) {
          if (layer is MarkerClusterNode && layer.children.length > 1) {
            count += 1 + layer.children.length;
          }
        } else if (layer is MarkerNode) {
          final parent = layer.parent;
          if (parent != null && parent.zoom == _previousZoom) {
            count++;
          }
        } else if (layer is MarkerClusterNode) {
          final parent = layer.parent;
          if (parent != null && parent.point != layer.point) {
            count++;
          }
        }
      },
    );

    return count;
  }

  void _collectSkippedZoomOutMarkers(LatLngBounds recursionBounds) {
    _clusterManager.recursivelyFromTopClusterLevel(
      _currentZoom,
      widget.options.disableClusteringAtZoom,
      recursionBounds,
      (MarkerOrClusterNode layer) {
        if (layer is! MarkerClusterNode || layer.children.length <= 1) {
          return;
        }
        final projected = _mapCalculator.project(layer.point);
        if (!widget.mapCamera.pixelBounds.overlaps(
          layer.pixelBoundsFrom(projected),
        )) {
          return;
        }
        for (final child in layer.children) {
          if (child is MarkerNode) {
            (_zoomOutMarkersAccum ??= []).add(child.marker);
          }
        }
      },
    );
  }

  CameraFit _cameraFitForCluster(
    MarkerClusterNode cluster, {
    double minZoom = 0,
    double? maxZoom,
  }) {
    final opt = widget.options;
    if (opt.inside) {
      return CameraFit.insideBounds(
        bounds: cluster.bounds,
        padding: opt.padding,
        minZoom: minZoom,
        maxZoom: maxZoom,
        forceIntegerZoomLevel: opt.forceIntegerZoomLevel,
      );
    }
    return CameraFit.bounds(
      bounds: cluster.bounds,
      padding: opt.padding,
      minZoom: minZoom,
      maxZoom: maxZoom,
      forceIntegerZoomLevel: opt.forceIntegerZoomLevel,
    );
  }

  VoidCallback _onClusterTap(MarkerClusterNode cluster) {
    return () async {
      if (_animating) return;

      widget.options.onClusterTap?.call(cluster);

      if (!widget.options.zoomToBoundsOnClick) {
        if (_shouldSpiderfy(cluster)) {
          if (spiderfyCluster != null) {
            if (spiderfyCluster == cluster) {
              _unspiderfy();
              return;
            } else {
              await _unspiderfy();
            }
          }
          _spiderfy(cluster);
        }
        return;
      }

      final center = widget.mapCamera.center;
      final opt = widget.options;
      MapCamera dest = _cameraFitForCluster(
        cluster,
        maxZoom: opt.maxZoom,
      ).fit(widget.mapCamera);

      // check if children can un-cluster
      final cannotDivide = cluster.markers.every((marker) =>
              marker.parent!.zoom == _maxZoom &&
              marker.parent == cluster.markers.first.parent) ||
          (dest.zoom == _currentZoom && _currentZoom == opt.maxZoom);

      if (cannotDivide) {
        // Re-fit at the final zoom so padding (pixel offsets) is applied to
        // the camera that will actually be shown. Reusing the original
        // dest.center after changing zoom drops part of an asymmetric offset.
        final finalZoom = _currentZoom.toDouble();
        dest = _cameraFitForCluster(
          cluster,
          minZoom: finalZoom,
          maxZoom: finalZoom,
        ).fit(widget.mapCamera);

        if (spiderfyCluster != null) {
          if (spiderfyCluster == cluster) {
            _unspiderfy();
            return;
          } else {
            await _unspiderfy();
          }
        }
      }

      if (dest.zoom > _currentZoom && !cannotDivide) {
        _showPolygon(cluster.markers.map((m) => m.point).toList());
      }

      final latTween =
          Tween<double>(begin: center.latitude, end: dest.center.latitude);
      final lonTween =
          Tween<double>(begin: center.longitude, end: dest.center.longitude);
      final zoomTween =
          Tween<double>(begin: widget.mapCamera.zoom, end: dest.zoom);

      final isAlreadyFit = latTween.begin == latTween.end &&
          lonTween.begin == lonTween.end &&
          zoomTween.begin == zoomTween.end;

      if (isAlreadyFit) {
        if (cannotDivide && _shouldSpiderfy(cluster)) {
          _spiderfy(cluster);
        }
        return;
      }

      final animation = CurvedAnimation(
          parent: _fitBoundController,
          curve: widget.options.animationsOptions.fitBoundCurves);

      final listener = _centerMarkerListener(animation, latTween, lonTween,
          zoomTween: zoomTween);

      _detachFitBoundListener();
      _fitBoundListener = listener;
      _fitBoundController.addListener(listener);

      _fitBoundController.forward().then((_) {
        if (!mounted) return;
        _detachFitBoundListener();
        _fitBoundController.reset();

        if (cannotDivide && _shouldSpiderfy(cluster)) {
          _spiderfy(cluster);
        }
      });
    };
  }

  VoidCallback _onMarkerTap(MarkerNode marker) {
    return () {
      if (_animating) return;

      if (widget.options.popupOptions != null) {
        final popupOptions = widget.options.popupOptions!;
        final popupState = PopupState.maybeOf(context, listen: false);
        if (popupState != null) {
          popupOptions.markerTapBehavior.apply(
            PopupSpec.wrap(marker.marker),
            popupState,
            popupOptions.popupController,
          );
        }
      }

      widget.options.onMarkerTap?.call(marker.marker);

      if (!widget.options.centerMarkerOnClick) return;

      final center = widget.mapCamera.center;
      final latTween =
          Tween<double>(begin: center.latitude, end: marker.point.latitude);
      final lonTween =
          Tween<double>(begin: center.longitude, end: marker.point.longitude);

      final Animation<double> animation = CurvedAnimation(
        parent: _centerMarkerController,
        curve: widget.options.animationsOptions.centerMarkerCurves,
      );

      final listener = _centerMarkerListener(animation, latTween, lonTween);
      _detachCenterMarkerListener();
      _centerMarkerListenerCallback = listener;
      _centerMarkerController.addListener(listener);
      _centerMarkerController.forward().then((_) {
        if (!mounted) return;
        _detachCenterMarkerListener();
        _centerMarkerController.reset();
      });
    };
  }

  VoidCallback? _onMarkerDoubleTap(MarkerNode marker) {
    if (widget.options.onMarkerDoubleTap == null) return null;

    return () {
      if (_animating) return;

      widget.options.onMarkerDoubleTap?.call(marker.marker);
    };
  }

  VoidCallback _centerMarkerListener(
    Animation<double> animation,
    Tween<double> latTween,
    Tween<double> lonTween, {
    Tween<double>? zoomTween,
  }) {
    return () {
      widget.mapController.move(
        LatLng(latTween.evaluate(animation), lonTween.evaluate(animation)),
        zoomTween?.evaluate(animation) ?? widget.mapCamera.zoom,
      );
    };
  }

  void _showPolygon(List<LatLng> points) {
    if (widget.options.showPolygon) {
      setState(() {
        _polygon = PolygonLayer(polygons: [
          Polygon(
            points: QuickHull.getConvexHull(points),
            borderStrokeWidth: widget.options.polygonOptions.borderStrokeWidth,
            color: widget.options.polygonOptions.color,
            borderColor: widget.options.polygonOptions.borderColor,
            pattern: widget.options.polygonOptions.pattern,
          ),
        ]);
      });
    }
  }

  void _hidePolygon() {
    if (widget.options.showPolygon) {
      setState(() {
        _polygon = null;
      });
    }
  }

  List<Offset?> _generatePointSpiderfy(int count, Offset center) {
    if (widget.options.spiderfyShapePositions != null) {
      return widget.options.spiderfyShapePositions!(count, center);
    }
    if (count >= widget.options.circleSpiralSwitchover) {
      return Spiderfy.spiral(
        widget.options.spiderfySpiralDistanceMultiplier,
        count,
        center,
      );
    }

    return Spiderfy.circle(widget.options.spiderfyCircleRadius, count, center);
  }
}

// Builds LatLngBounds that extended upon the given bounds by a given "factor".
LatLngBounds _extendBounds(LatLngBounds bounds, double stickonFactor) {
  final sw = bounds.southWest;
  final ne = bounds.northEast;
  final height = (sw.latitude - ne.latitude).abs() * stickonFactor;
  final width = (sw.longitude - ne.longitude).abs() * stickonFactor;

  // Clamp rather than wrap around. This function is used in the context of
  // drawing things onto a map. Since the map renderer does't wrap maps itself,
  // we also shouldn't wrap around the bounding boxes.
  final point1 = LatLng((bounds.south - height).clamp(-90, 90),
      (bounds.west - width).clamp(-180, 180));
  final point2 = LatLng((bounds.north + height).clamp(-90, 90),
      (bounds.east + width).clamp(-180, 180));

  return LatLngBounds(point1, point2);
}
