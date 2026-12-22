## [8.4.4] - 22/12/2026

- fix: draw the cluster polygon once; it was nested in a second `MobileLayerTransformer`
- fix: invalidate projection cache and rebuild clusters when CRS or map min/max zoom changes
- fix: apply updated animation durations without recreating the layer
- fix: unspiderfy outside `build()`, and allow taps on the first frames
- fix: remove fit/center animation listeners on dispose
- perf: draw each parent cluster once during zoom-in animations
- perf: skip zoom clustering animation above `maxAnimatedZoomMarkers`
- perf: cache CRS projections across pan and fractional zoom
- perf: reuse a single projection for culling and marker placement
- perf: use `FadeTransition` instead of `Opacity` for cluster animations
- perf: skip per-insert cluster recalculation while loading markers
- feat: expose `MarkerClusterNode.markerCount` and a lightweight cluster marker list
- docs: `computeSize` should stay stable across rebuilds
- chore: restore `package:flutter/material.dart` and lower the Flutter floor to `>=3.27.0`
- chore: allow `flutter_map` `>=8.3.0 <9.0.0` and `latlong2` `>=0.9.1 <0.11.0` so older Flutter SDKs can resolve compatible dependencies

## [8.4.3] - 22/12/2026

- fix: recompute cluster tap center with padding at the final zoom when the cluster cannot divide (#253)

## [8.4.2] - 18/12/2026

- feat: add `disableSpiderfyAboveMarkerCount` to skip spiderfy on large clusters (#233)

## [8.4.1] - 18/12/2026

- feat: add `useBarycenter` option to place cluster icons at marker average (#249)

## [8.4.0] - 18/12/2026

- fix: null-check cluster parent during zoom-in animation (#250)
- fix: avoid zoom animation cascade that freezes the map on rapid pinch (#245)
- fix: call onMarkerHoverEnter/Exit independently of onMarkerTap
- fix: cancel delayed hover popup timer on exit/dispose
- fix: fire onMarkersClustered / hide popups once per zoom-out, not every rebuild
- fix: enable hover MouseRegion when hover callbacks are set (not only popup-on-hover)
- fix: null-check PopupState on marker tap without PopupScope
- fix: match spiderfy cluster by identity
- fix: wire `inside` option to CameraFit.insideBounds
- fix: rebuild clusters when clustering options change; clear spiderfy/polygon
- chore: support flutter_map 8.4 (Marker.useDimensionsInMeters)
- chore: migrate imports to material_ui
- chore: raise Flutter SDK floor to >=3.47.0 for material_ui
- docs: update README MapOptions to initialCenter/initialZoom

## [8.2.2] - 23/09/2025

- Merge pull request #239 from MaximeRougieux/master
- fix: marker layers culling mechanism (by @MaximeRougieux)
- test: add pixelBounds test for MarkerNode and MarkerClusterNode (by @MaximeRougieux)
- chore: updates version to 8.2.2 and dependencies (flutter_map, flutter_map_marker_popup)

## [8.1.0] - 31/03/2025

- chore: updates version to 8.1.0 and flutter_map to 8.1.1

## [8.0.0] - 28/02/2025

- Merge pull request #230 from enricostrijks/master
- Merge pull request #231 from karolgajda-techsquare/patch-1
- fix(flutter_map): make flutter_map v8 possible (by @enricostrijks)
- fix(bounds): Small calculation bound issue (by @enricostrijks)
- Fix typo in `marker_cluster_layer_options.dart` (by @karolgajda-techsquare)
- chore: removes unnecessary `dart:math` imports

## [1.4.0] - 19/09/2024

- Merge pull request #220 from lemiha/master
- Merge pull request #217 from ChargeHorizons/master

## [1.3.6] - 06/05/2024

- Merge pull request #212 from Railway-Engineering-Solutions/master

## [1.3.5] - 10/03/2024

- Merge pull request #209 from ReinisSprogis/master
- Merge pull request #208 from pgebert/master
- Merge pull request #203 from eshfield/patch-1

## [1.3.4] - 05/12/2023

- Merge pull request #201 from tratteo/master

## [1.3.3] - 13/11/2023

- Merge pull request #198 from mdanics/master
- Merge pull request #199 from mdanics/spiderfy_ontop

## [1.3.2] - 08/11/2023

- Merge pull request #197 from tratteo/master
- Merge pull request #196 from ignatz/master

## [1.3.1] - 27/10/2023

- Fix cluster rotation
- Merge pull request #194 from shrijanRegmi/master
- Merge pull request #192 from marselisborgit/master
- Merge pull request #182 from starshipcoder/dev-rebuild-issue

## [1.3.0] - 11/10/2023

- Merge pull request #188 from altotunchitoo:flutter_map-6
- Merge pull request #184 from shrijanRegmi/master

## [1.2.0] - 07/09/2023

- Merge pull request #175 from enricostrijks/master
- Merge pull request #173 from andreystavitsky/master

## [1.1.1] - 31/05/2023

- Merge pull request #162 from proformance/fix_marker_ontap
- Merge pull request #164 from nploi/upgrade_flutter_map_v4

## [1.1.0] - 15/03/2023

- Merge pull request #159 from ignatz/null-safe_latlngbounds
- Merge pull request #156 from abdulmeLINK/master
- Merge pull request #154 from philipgiuliani/patch-1
- Merge pull request #152 from ignatz/master

## [1.0.2] - 10/02/2023

- Merge pull request #148 from ignatz/fast_traversal

## [1.0.1] - 11/10/2022

- Merge pull request #141 from hahrot/patch-1

## [0.5.4] - 15/08/2022

- Wait unspiderfy before to spiderfy another cluster

## [0.5.3] - 12/08/2022

- Fix lint errors

## [0.5.2] - 12/08/2022

- Merge pull request #132 from aytunch/null-check-bug
- Merge pull request #110 from Feynallein/master

## [0.5.1] - 11/08/2022

- Merge pull request #130 from RicardoRB/master
- Merge pull request #125 from appsup-dart/flicker-issue
- Merge pull request #112 from thoKling/master

## [0.5.0] - 28/06/2022

- #120 Bump flutter map 1.0.0

## [0.4.4] - 29/11/2021

- Center cluster when spiderfy. Spiderfy when press cluster and current zoom is equal to fitBoundsOptions max zoom

## [0.4.3] - 04/11/2021

- Fix #98: Loose marker alignment after upgrading library

## [0.4.2] - 25/10/2021

- #94 Support Marker rotate, rotateOrigin and rotateAlignment options

## [0.4.1] - 23/09/2021

- Upgrade to flutter_map_marker_popup v2.0.0 which now supports showing multiple
  popups at once. The default behaviour when using popups remains single-popup
  but some breaking changes in PopupController were required:

  - hidePopups -> hideAllPopups
  - hidePopupIfShowingFor -> hidePopupsOnlyFor
  - showPopup -> showPopupsOnlyFor

  If you wish to show multiple popups at once you will want to change the
  default MarkerTapBehavior, see the documentation in PopupMarkerLayerOptions.

## [0.4.0] - 21/06/2021

- Null safety update

## [0.3.5] - 27/05/2021

- Fix deprecate warning
- Added marker_cluster_layer_widget

## [0.3.4] - 02/03/2021

- #65 Ensure cluster is split when tapping it
- Upgrade flutter_map_marker_popup

## [0.3.3] - 25/01/2021

- Upgraded flutter_map

## [0.3.2] - 25/01/2021

- Added key so that states are preserved when map moves

## [0.3.1] - 31/08/2020

- Removed extras property to marker
- Added disableClusteringAtZoom property to MarkerClusterLayerOptions

## [0.3.0] - 25/08/2020

- Added extras property to marker

## [0.2.9] - 25/08/2020

- Upgraded flutter_map to 0.10.1+1

## [0.2.8] - 29/04/2019

- Added marker popup
- Added marker onClusterTap option
- Upgraded flutter_map to 0.9.0

## [0.2.7] - 08/02/2019

- Update support for latest flutter_map and add support for AndroidX #27

## [0.2.6] - 08/02/2019

- updated flutter_map

## [0.2.5] - 18/11/2019

- added animationsoptions
- #24 Add optional onTap callback for Markers

## [0.2.4] - 18/11/2019

- added analysis_options.yaml
- fix warnings

## [0.2.0] - 26/06/2019

- fix positions
- spiderfyCircleDistanceMultiplier to spiderfyCircleRadius

## [0.1.6] - 26/06/2019

- fix circle spiferfy
- splitted spiderfyDistanceMultiplier to spiderfyCircleDistanceMultiplier and spiderfySpiralDistanceMultiplier
- added to gesturedetector behavior opaque
- spiderfy marker animation starts to cluster point
- added anchorpos to cluster in example

## [0.1.5] - 20/06/2019

- setState issue fixed ( #4 setState not supported )
- added example with marker that change position

## [0.1.4] - 17/06/2019

- MarkerClusterGroupPlugin to MarkerClusterPlugin
- MarkerClusterGroupLayerOptions to MarkerClusterLayerOptions
- maxZoom and minZoom not required ( #2 MapOptions.minZoom required )
- refresh when change markers ( #4 setState not supported )
- fix when spiderfy

## [0.1.3] - 07/06/2019

- flutter_map version 0.5.5+2
- options added anchorPos
- removed removeOutsideVisibleBound

## [0.1.2] - 07/06/2019

- added option showPolygon
- polygon line are all cluster's markers and not cluster's child

## [0.1.1] - 06/06/2019

- polygon under clusters and markers

## [0.1.0] - 06/06/2019

- added some tests and configurated travis ci

## [0.0.1] - 06/06/2019

- inital release
