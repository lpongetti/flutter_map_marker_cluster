// ignore_for_file: deprecated_member_use
import 'dart:math';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_marker_cluster/flutter_map_marker_cluster.dart';
import 'package:flutter_map_marker_cluster_example/drawer.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter/material.dart';

class ClusteringPage extends StatefulWidget {
  static const String route = 'clusteringPage';

  const ClusteringPage({super.key});

  @override
  State<ClusteringPage> createState() => _ClusteringPageState();
}

enum _MarkerDistribution { mixed, spread, stacked }

class _ClusteringPageState extends State<ClusteringPage> {
  static const _london = LatLng(51.5, -0.09);
  static const _paris = LatLng(49.8566, 3.3522);
  static const _minLat = 48.8;
  static const _maxLat = 52.0;
  static const _minLng = -1.0;
  static const _maxLng = 4.2;

  final PopupController _popupController = PopupController();
  final MapController _mapController = MapController();
  final _markerCountController = TextEditingController(text: '20');
  final _random = Random(7);
  final _events = <String>[];

  late List<Marker> _markers;
  var _nextMarkerId = 0;
  var _distribution = _MarkerDistribution.mixed;
  var _settingsOpen = true;

  // Clustering
  var _maxClusterRadius = 80.0;
  var _disableClusteringAtZoom = 20.0;
  var _clusterSize = 40.0;
  var _useBarycenter = false;
  var _rotate = true;
  var _computeSize = false;
  Alignment _clusterAlignment = Alignment.center;

  // Tap / spiderfy
  var _zoomToBoundsOnClick = true;
  var _centerMarkerOnClick = true;
  var _spiderfyCluster = true;
  var _disableSpiderfyAboveMarkerCount = 0.0;
  var _spiderfyCircleRadius = 40.0;
  var _spiderfySpiralDistanceMultiplier = 1.0;
  var _circleSpiralSwitchover = 9.0;
  var _customSpiderfyShape = false;
  var _showPolygon = true;
  var _inside = false;
  var _forceIntegerZoomLevel = false;
  var _maxZoom = 17.0;
  var _paddingAll = 50.0;
  var _paddingBottomExtra = 0.0;

  // Popups / markers
  var _popupsEnabled = true;
  var _popupSnap = PopupSnap.markerTop;
  var _popupOnHover = false;
  var _popupToggleMultiple = false;
  var _markerRotate = false;
  var _markerChildBehavior = false;
  var _markerSize = 30.0;
  Alignment _markerAlignment = Alignment.center;

  // Animations
  var _zoomAnimationMs = 500.0;
  var _fitBoundMs = 500.0;
  var _spiderfyMs = 500.0;
  var _centerMarkerMs = 500.0;
  var _maxAnimatedZoomMarkers = 80.0;

  @override
  void initState() {
    super.initState();
    _markers = _generateMarkers(20);
  }

  @override
  void dispose() {
    _markerCountController.dispose();
    _popupController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _log(String message) {
    setState(() {
      _events.insert(0, message);
      if (_events.length > 8) {
        _events.removeLast();
      }
    });
  }

  List<Marker> _generateMarkers(int count) {
    _nextMarkerId = 0;
    return [
      for (var i = 0; i < count; i++) _markerAt(_pointForIndex(i, count)),
    ];
  }

  LatLng _pointForIndex(int index, int count) {
    switch (_distribution) {
      case _MarkerDistribution.stacked:
        return _paris;
      case _MarkerDistribution.spread:
        return _randomPoint();
      case _MarkerDistribution.mixed:
        if (index == 0) return _london;
        if (index < (count / 2).ceil()) return _paris;
        return _randomPoint();
    }
  }

  LatLng _randomPoint() {
    return LatLng(
      _minLat + _random.nextDouble() * (_maxLat - _minLat),
      _minLng + _random.nextDouble() * (_maxLng - _minLng),
    );
  }

  Marker _markerAt(LatLng point) {
    final id = _nextMarkerId++;
    return Marker(
      key: ValueKey(id),
      point: point,
      width: _markerSize,
      height: _markerSize,
      alignment: _markerAlignment,
      rotate: _markerRotate,
      child: _markerChild(id),
    );
  }

  Widget _markerChild(int id) {
    if (_markerChildBehavior) {
      return IconButton(
        padding: EdgeInsets.zero,
        icon: const Icon(Icons.pin_drop, color: Colors.red),
        onPressed: () => _log('Marker child tap #$id'),
      );
    }
    return Icon(
      Icons.pin_drop,
      color: Colors.red.shade700,
      size: _markerSize,
    );
  }

  Size _computeClusterSize(List<Marker> markers) {
    final side = 28.0 + min(24.0, markers.length.toDouble());
    return Size(side, side);
  }

  void _replaceMarkers(List<Marker> markers) {
    setState(() {
      _markers = List<Marker>.from(markers);
    });
  }

  void _applyMarkerCount() {
    final parsed = int.tryParse(_markerCountController.text.trim());
    if (parsed == null || parsed < 1) {
      _log('Invalid marker count');
      return;
    }
    final count = parsed.clamp(1, 5000);
    _markerCountController.text = '$count';
    _replaceMarkers(_generateMarkers(count));
    _log('Generated $count markers (${_distribution.name})');
  }

  void _addOneMarker() {
    LatLng point;
    try {
      point = _mapController.camera.center;
    } catch (_) {
      point = _randomPoint();
    }
    _replaceMarkers([..._markers, _markerAt(point)]);
    _markerCountController.text = '${_markers.length}';
    _log('Added marker #${_nextMarkerId - 1}');
  }

  void _rebuildMarkerWidgets() {
    _replaceMarkers([
      for (final marker in _markers)
        Marker(
          key: marker.key,
          point: marker.point,
          width: _markerSize,
          height: _markerSize,
          alignment: _markerAlignment,
          rotate: _markerRotate,
          child: _markerChild(
            marker.key is ValueKey<int>
                ? (marker.key! as ValueKey<int>).value
                : 0,
          ),
        ),
    ]);
  }

  MarkerClusterLayerOptions _clusterOptions() {
    return MarkerClusterLayerOptions(
      markers: _markers,
      maxClusterRadius: _maxClusterRadius.round(),
      disableClusteringAtZoom: _disableClusteringAtZoom.round(),
      size: Size(_clusterSize, _clusterSize),
      computeSize: _computeSize ? _computeClusterSize : null,
      alignment: _clusterAlignment,
      useBarycenter: _useBarycenter,
      rotate: _rotate,
      zoomToBoundsOnClick: _zoomToBoundsOnClick,
      centerMarkerOnClick: _centerMarkerOnClick,
      spiderfyCluster: _spiderfyCluster,
      disableSpiderfyAboveMarkerCount: _disableSpiderfyAboveMarkerCount.round(),
      spiderfyCircleRadius: _spiderfyCircleRadius.round(),
      spiderfySpiralDistanceMultiplier:
          _spiderfySpiralDistanceMultiplier.round(),
      circleSpiralSwitchover: _circleSpiralSwitchover.round(),
      spiderfyShapePositions: _customSpiderfyShape
          ? (count, center) => [
                for (var i = 0; i < count; i++)
                  Offset(
                      center.dx + (i - (count - 1) / 2) * 36, center.dy - 48),
              ]
          : null,
      showPolygon: _showPolygon,
      polygonOptions: const PolygonOptions(
        borderColor: Colors.blueAccent,
        color: Colors.black12,
        borderStrokeWidth: 3,
      ),
      padding: EdgeInsets.fromLTRB(
        _paddingAll,
        _paddingAll,
        _paddingAll,
        _paddingAll + _paddingBottomExtra,
      ),
      maxZoom: _maxZoom,
      inside: _inside,
      forceIntegerZoomLevel: _forceIntegerZoomLevel,
      markerChildBehavior: _markerChildBehavior,
      animationsOptions: AnimationsOptions(
        zoom: Duration(milliseconds: _zoomAnimationMs.round()),
        fitBound: Duration(milliseconds: _fitBoundMs.round()),
        spiderfy: Duration(milliseconds: _spiderfyMs.round()),
        centerMarker: Duration(milliseconds: _centerMarkerMs.round()),
        maxAnimatedZoomMarkers: _maxAnimatedZoomMarkers.round(),
      ),
      popupOptions: _popupsEnabled
          ? PopupOptions(
              popupController: _popupController,
              popupSnap: _popupSnap,
              buildPopupOnHover: _popupOnHover,
              markerRotate: _markerRotate,
              markerTapBehavior: _popupToggleMultiple
                  ? MarkerTapBehavior.togglePopup()
                  : MarkerTapBehavior.togglePopupAndHideRest(),
              popupBuilder: (_, marker) => _MarkerPopup(marker: marker),
            )
          : null,
      onMarkerTap: (marker) => _log('Marker tap ${marker.point}'),
      onMarkerDoubleTap: (marker) => _log('Marker double tap ${marker.point}'),
      onMarkerHoverEnter: (marker) => _log('Hover enter ${marker.point}'),
      onMarkerHoverExit: (marker) => _log('Hover exit ${marker.point}'),
      onClusterTap: (cluster) =>
          _log('Cluster tap, ${cluster.markerCount} markers'),
      onMarkersClustered: (markers) =>
          _log('Clustered ${markers.length} markers'),
      builder: (context, markers) {
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: Colors.blue,
          ),
          child: Center(
            child: Text(
              markers.length.toString(),
              style: const TextStyle(color: Colors.white),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 980;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Clustering playground'),
        actions: [
          IconButton(
            tooltip: 'Reset view',
            onPressed: () => _mapController.move(_london, 5),
            icon: const Icon(Icons.my_location),
          ),
          if (!wide)
            IconButton(
              tooltip: 'Settings',
              onPressed: () => setState(() => _settingsOpen = !_settingsOpen),
              icon: Icon(_settingsOpen ? Icons.close : Icons.tune),
            ),
        ],
      ),
      drawer: buildDrawer(context, ClusteringPage.route),
      body: PopupScope(
        popupController: _popupController,
        child: wide
            ? Row(
                children: [
                  Expanded(child: _buildMapStack()),
                  SizedBox(width: 360, child: _buildSettingsPanel()),
                ],
              )
            : Column(
                children: [
                  Expanded(child: _buildMapStack()),
                  if (_settingsOpen)
                    SizedBox(height: 320, child: _buildSettingsPanel()),
                ],
              ),
      ),
    );
  }

  Widget _buildMapStack() {
    return Column(
      children: [
        Expanded(
          child: FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _london,
              initialZoom: 5,
              maxZoom: 18,
              onTap: (_, __) => _popupController.hideAllPopups(),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName:
                    'com.github.lpongetti.flutter_map_marker_cluster_example',
              ),
              MarkerClusterLayerWidget(
                options: _clusterOptions(),
              ),
            ],
          ),
        ),
        _buildMarkerBar(),
      ],
    );
  }

  Widget _buildMarkerBar() {
    return Material(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 110,
                  child: TextField(
                    controller: _markerCountController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Markers',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _applyMarkerCount(),
                  ),
                ),
                FilledButton(
                  onPressed: _applyMarkerCount,
                  child: const Text('Apply count'),
                ),
                FilledButton.tonalIcon(
                  onPressed: _addOneMarker,
                  icon: const Icon(Icons.add_location_alt),
                  label: const Text('Add 1'),
                ),
                FilledButton.tonalIcon(
                  onPressed: () {
                    try {
                      _mapController.rotate(
                        (_mapController.camera.rotation + 30) % 360,
                      );
                    } catch (_) {}
                  },
                  icon: const Icon(Icons.rotate_right),
                  label: const Text('Rotate map'),
                ),
                Text('${_markers.length} on map'),
                DropdownButton<_MarkerDistribution>(
                  value: _distribution,
                  items: const [
                    DropdownMenuItem(
                      value: _MarkerDistribution.mixed,
                      child: Text('Mixed'),
                    ),
                    DropdownMenuItem(
                      value: _MarkerDistribution.spread,
                      child: Text('Spread'),
                    ),
                    DropdownMenuItem(
                      value: _MarkerDistribution.stacked,
                      child: Text('Stacked'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => _distribution = value);
                    _applyMarkerCount();
                  },
                ),
              ],
            ),
            if (_events.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  _events.first,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsPanel() {
    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
        children: [
          _section('Clustering'),
          _slider(
            label: 'maxClusterRadius',
            value: _maxClusterRadius,
            min: 10,
            max: 200,
            onChanged: (v) => setState(() => _maxClusterRadius = v),
          ),
          _slider(
            label: 'disableClusteringAtZoom',
            value: _disableClusteringAtZoom,
            min: 1,
            max: 20,
            onChanged: (v) => setState(() => _disableClusteringAtZoom = v),
          ),
          _slider(
            label: 'cluster size',
            value: _clusterSize,
            min: 20,
            max: 80,
            onChanged: (v) => setState(() => _clusterSize = v),
          ),
          _switch('useBarycenter', _useBarycenter,
              (v) => setState(() => _useBarycenter = v)),
          _switch(
              'rotate clusters', _rotate, (v) => setState(() => _rotate = v)),
          _switch('computeSize from count', _computeSize,
              (v) => setState(() => _computeSize = v)),
          _alignmentDropdown(
            label: 'cluster alignment',
            value: _clusterAlignment,
            onChanged: (v) => setState(() => _clusterAlignment = v),
          ),
          _section('Cluster tap'),
          _switch('zoomToBoundsOnClick', _zoomToBoundsOnClick,
              (v) => setState(() => _zoomToBoundsOnClick = v)),
          _switch('showPolygon', _showPolygon,
              (v) => setState(() => _showPolygon = v)),
          _switch(
              'inside bounds fit', _inside, (v) => setState(() => _inside = v)),
          _switch('forceIntegerZoomLevel', _forceIntegerZoomLevel,
              (v) => setState(() => _forceIntegerZoomLevel = v)),
          _slider(
            label: 'maxZoom',
            value: _maxZoom,
            min: 10,
            max: 18,
            onChanged: (v) => setState(() => _maxZoom = v),
          ),
          _slider(
            label: 'padding',
            value: _paddingAll,
            min: 0,
            max: 120,
            onChanged: (v) => setState(() => _paddingAll = v),
          ),
          _slider(
            label: 'extra bottom padding',
            value: _paddingBottomExtra,
            min: 0,
            max: 280,
            onChanged: (v) => setState(() => _paddingBottomExtra = v),
          ),
          _section('Spiderfy'),
          _switch('spiderfyCluster', _spiderfyCluster,
              (v) => setState(() => _spiderfyCluster = v)),
          _slider(
            label: 'disableSpiderfyAboveMarkerCount',
            value: _disableSpiderfyAboveMarkerCount,
            min: 0,
            max: 40,
            onChanged: (v) =>
                setState(() => _disableSpiderfyAboveMarkerCount = v),
          ),
          _slider(
            label: 'spiderfyCircleRadius',
            value: _spiderfyCircleRadius,
            min: 10,
            max: 120,
            onChanged: (v) => setState(() => _spiderfyCircleRadius = v),
          ),
          _slider(
            label: 'spiralDistanceMultiplier',
            value: _spiderfySpiralDistanceMultiplier,
            min: 1,
            max: 5,
            onChanged: (v) =>
                setState(() => _spiderfySpiralDistanceMultiplier = v),
          ),
          _slider(
            label: 'circleSpiralSwitchover',
            value: _circleSpiralSwitchover,
            min: 0,
            max: 30,
            onChanged: (v) => setState(() => _circleSpiralSwitchover = v),
          ),
          _switch('custom spiderfy line', _customSpiderfyShape,
              (v) => setState(() => _customSpiderfyShape = v)),
          _section('Markers / popups'),
          _switch('centerMarkerOnClick', _centerMarkerOnClick,
              (v) => setState(() => _centerMarkerOnClick = v)),
          _switch('popups', _popupsEnabled,
              (v) => setState(() => _popupsEnabled = v)),
          _switch('popup on hover', _popupOnHover,
              (v) => setState(() => _popupOnHover = v)),
          _switch('toggle multiple popups', _popupToggleMultiple,
              (v) => setState(() => _popupToggleMultiple = v)),
          _switch('markerRotate', _markerRotate, (v) {
            setState(() => _markerRotate = v);
            _rebuildMarkerWidgets();
          }),
          _switch('markerChildBehavior', _markerChildBehavior, (v) {
            setState(() => _markerChildBehavior = v);
            _rebuildMarkerWidgets();
          }),
          _slider(
            label: 'marker size',
            value: _markerSize,
            min: 16,
            max: 56,
            onChanged: (v) {
              setState(() => _markerSize = v);
              _rebuildMarkerWidgets();
            },
          ),
          _alignmentDropdown(
            label: 'marker alignment',
            value: _markerAlignment,
            onChanged: (v) {
              setState(() => _markerAlignment = v);
              _rebuildMarkerWidgets();
            },
          ),
          InputDecorator(
            decoration: const InputDecoration(labelText: 'popupSnap'),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<PopupSnap>(
                isExpanded: true,
                value: _popupSnap,
                items: [
                  for (final snap in PopupSnap.values)
                    DropdownMenuItem(value: snap, child: Text(snap.name)),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _popupSnap = value);
                },
              ),
            ),
          ),
          _section('Animations'),
          _slider(
            label: 'zoom animation ms',
            value: _zoomAnimationMs,
            min: 0,
            max: 1500,
            onChanged: (v) => setState(() => _zoomAnimationMs = v),
          ),
          _slider(
            label: 'fitBound ms',
            value: _fitBoundMs,
            min: 0,
            max: 1500,
            onChanged: (v) => setState(() => _fitBoundMs = v),
          ),
          _slider(
            label: 'spiderfy ms',
            value: _spiderfyMs,
            min: 0,
            max: 1500,
            onChanged: (v) => setState(() => _spiderfyMs = v),
          ),
          _slider(
            label: 'centerMarker ms',
            value: _centerMarkerMs,
            min: 0,
            max: 1500,
            onChanged: (v) => setState(() => _centerMarkerMs = v),
          ),
          _slider(
            label: 'maxAnimatedZoomMarkers',
            value: _maxAnimatedZoomMarkers,
            min: 0,
            max: 300,
            onChanged: (v) => setState(() => _maxAnimatedZoomMarkers = v),
          ),
          _section('Events'),
          if (_events.isEmpty)
            const Text(
                'Interact with markers and clusters to populate this log.')
          else
            ..._events.map((event) => Text('• $event')),
        ],
      ),
    );
  }

  Widget _section(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 4),
      child: Text(title, style: Theme.of(context).textTheme.titleMedium),
    );
  }

  Widget _switch(String label, bool value, ValueChanged<bool> onChanged) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      value: value,
      onChanged: onChanged,
    );
  }

  Widget _slider({
    required String label,
    required double value,
    required double min,
    required double max,
    required ValueChanged<double> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$label: ${value.round()}'),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _alignmentDropdown({
    required String label,
    required Alignment value,
    required ValueChanged<Alignment> onChanged,
  }) {
    const alignments = <String, Alignment>{
      'center': Alignment.center,
      'topCenter': Alignment.topCenter,
      'bottomCenter': Alignment.bottomCenter,
      'centerLeft': Alignment.centerLeft,
      'centerRight': Alignment.centerRight,
    };
    final current = alignments.entries
        .firstWhere(
          (entry) => entry.value == value,
          orElse: () => alignments.entries.first,
        )
        .key;

    return InputDecorator(
      decoration: InputDecoration(labelText: label),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          value: current,
          items: [
            for (final key in alignments.keys)
              DropdownMenuItem(value: key, child: Text(key)),
          ],
          onChanged: (key) {
            if (key != null) onChanged(alignments[key]!);
          },
        ),
      ),
    );
  }
}

class _MarkerPopup extends StatelessWidget {
  final Marker marker;

  const _MarkerPopup({required this.marker});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Text(
          'Marker\n${marker.point.latitude.toStringAsFixed(4)}, '
          '${marker.point.longitude.toStringAsFixed(4)}',
        ),
      ),
    );
  }
}
