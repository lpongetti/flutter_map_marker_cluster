# Flutter Map Marker Cluster

[![pub package](https://img.shields.io/pub/v/flutter_map_marker_cluster.svg)](https://pub.dev/packages/flutter_map_marker_cluster)

A Dart implementation of Leaflet.markercluster for Flutter apps.
This is a plugin for the [flutter_map](https://github.com/fleaflet/flutter_map) package.

<div style="text-align: center"><table><tr>
  <td style="text-align: center">
  <a href="https://github.com/lpongetti/flutter_map_marker_cluster/blob/master/example.gif">
    <img src="https://github.com/lpongetti/flutter_map_marker_cluster/blob/master/example.gif" width="200"/></a>
</td>
</tr></table></div>

## Compatibility

`flutter_map_marker_cluster` 8.4.4 requires:

- Flutter `>=3.27.0`
- Dart `>=3.6.0`
- `flutter_map` `>=8.3.0 <9.0.0`
- `latlong2` `>=0.9.1 <0.11.0`

`flutter_map` 8.4.0 requires Flutter `>=3.41.0`. On older SDKs, including Flutter 3.38, pub resolves `flutter_map` 8.3.x, which this package supports.

## Usage

Add `flutter_map` and `flutter_map_marker_cluster` to your pubspec:

```yaml
dependencies:
  flutter_map: ^8.3.0
  flutter_map_marker_cluster: ^8.4.4
```

Use `MarkerClusterLayerWidget` in the `FlutterMap` `children` list and configure it with `MarkerClusterLayerOptions`.

```dart
@override
Widget build(BuildContext context) {
  return Scaffold(
    appBar: AppBar(title: const Text('Clustering Many Markers Page')),
    drawer: buildDrawer(context, ClusteringManyMarkersPage.route),
    body: FlutterMap(
      options: MapOptions(
        initialCenter: LatLng((maxLatLng.latitude + minLatLng.latitude) / 2,
            (maxLatLng.longitude + minLatLng.longitude) / 2),
        initialZoom: 6,
        maxZoom: 15,
      ),
      children: <Widget>[
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.example.app',
        ),
        MarkerClusterLayerWidget(
          options: MarkerClusterLayerOptions(
            maxClusterRadius: 45,
            size: const Size(40, 40),
            alignment: Alignment.center,
            padding: const EdgeInsets.all(50),
            maxZoom: 15,
            markers: markers,
            animationsOptions: const AnimationsOptions(
              maxAnimatedZoomMarkers: 80,
            ),
            builder: (context, markers) {
              return Container(
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    color: Colors.blue),
                child: Center(
                  child: Text(
                    markers.length.toString(),
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    ),
  );
}
```

`animationsOptions.maxAnimatedZoomMarkers` skips the zoom expand/collapse animation when too many nodes would animate. The default is `80`. Set it to `0` to always animate. Cluster builders can keep using `markers.length`; the list is a lightweight view over the cluster markers.

Keep `computeSize` stable across rebuilds, for example as a State method. An inline closure changes identity every build and reclusters the markers each time.

Other options added in the 8.4 line:

- `useBarycenter`: place the cluster icon at the average of the marker coordinates instead of the bounds center.
- `disableSpiderfyAboveMarkerCount`: skip spiderfy when a cluster has more markers than this value. `0` keeps spiderfy unlimited.
- `inside`: fit the cluster with `CameraFit.insideBounds` instead of `CameraFit.bounds`.

### Run the example

See the `example/` folder for a working example app. The first page is a playground for marker count, clustering, spiderfy, popups, and animation options.

## Supporting Me

A donation through my Ko-Fi page would be infinitely appreciated:
[![ko-fi](https://ko-fi.com/img/githubbutton_sm.svg)](https://ko-fi.com/lorenzopongetti)

but, if you can't or won't, a star on GitHub and a like on pub.dev would also go a long way!

Every donation gives me fuel to continue my open-source projects and lets me know that I'm doing a good job.
