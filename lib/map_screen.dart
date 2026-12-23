import 'dart:async';
import 'package:avaremp/utils/elevation_tile_provider.dart';
import 'package:avaremp/utils/image_utils.dart';
import 'package:avaremp/utils/mbtiles_layer.dart';
import 'package:avaremp/utils/path_utils.dart';
import 'package:avaremp/utils/unit_conversion.dart';
import 'package:avaremp/utils/toast.dart';
import 'package:avaremp/cap/cap_grid_layer.dart';
import 'package:avaremp/weather/ceiling_layer.dart';
import 'package:avaremp/weather/wind_vector_layer.dart';
import 'package:universal_io/io.dart';
import 'dart:ui' as ui;
import 'package:auto_size_text/auto_size_text.dart';
import 'package:avaremp/utils/app_log.dart';
import 'package:avaremp/destination/airport.dart';
import 'package:avaremp/documents_screen.dart';
import 'package:avaremp/gdl90/nexrad_cache.dart';
import 'package:avaremp/gdl90/traffic_cache.dart';
import 'package:avaremp/utils/compass_rose.dart';
import 'package:avaremp/utils/geo_calculations.dart';
import 'package:avaremp/data/database_replace.dart';
import 'package:avaremp/data/main_database_helper.dart';
import 'package:avaremp/io/gps_recorder.dart';
import 'package:avaremp/instruments/cdi_vdi.dart';
import 'package:avaremp/instruments/instrument_list.dart';
import 'package:avaremp/instruments/pfd_painter.dart';
import 'package:avaremp/plan/hold.dart';
import 'package:avaremp/services/login_screen.dart';
import 'package:avaremp/storage.dart';
import 'package:avaremp/weather/airep.dart';
import 'package:avaremp/weather/airsigmet.dart';
import 'package:avaremp/weather/game_tfr.dart';
import 'package:avaremp/weather/taf.dart';
import 'package:avaremp/weather/tfr.dart';
import 'package:avaremp/widgets/border_icon.dart';
import 'package:avaremp/widgets/warnings_widget.dart';
import 'package:avaremp/weather/weather.dart';
import 'package:avaremp/weather/weather_cams.dart';
import 'package:avaremp/weather/weather_cams_screen.dart';
import 'package:avaremp/weather/winds_aloft.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_marker_cluster/flutter_map_marker_cluster.dart';
import 'package:geolocator/geolocator.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:toastification/toastification.dart';
import 'package:avaremp/profile/profile_screen.dart';
import 'chart/chart.dart';
import 'chart/region_download_bar.dart';
import 'constants.dart';
import 'package:avaremp/destination/destination.dart';
import 'chart/download_screen.dart';
import 'io/gps.dart';
import 'weather/metar.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});
  @override
  State<StatefulWidget> createState() => MapScreenState();
}

class MapScreenState extends State<MapScreen> {

  static const double iconRadius = 18;
  // The map stays mounted while Plate is showing.
  static MapScreenState? _active;
  bool _visible = true;

  final List<String> _charts = DownloadScreenState.getCategories();
  LatLng? _previousPosition;
  bool _interacting = false;
  bool _rubberBanding = false;
  // Crosses for the nearest chart places while a waypoint is being dragged.
  final ValueNotifier<List<Destination>> _rubberBandPlaces = ValueNotifier(const []);
  int _rubberBandQuery = 0;
  DateTime _rubberBandQueriedAt = DateTime.fromMillisecondsSinceEpoch(0);
  LatLng? _rubberBandQueryPoint;
  final Ruler _ruler = Ruler();
  final MBTilesLayerManager _mbtilesManager = MBTilesLayerManager();
  // False while a database download is swapping nasr.mbtiles, so the tile
  // layer is gone before its on-disk cache is deleted.
  bool _vectorTilesReady = true;
  int _vectorReload = 0;
  String _type = Storage().settings.getChartType();
  int _maxZoom = ChartCategory.chartTypeToZoom(Storage().settings.getChartType());
  final MapController _controller = MapController();
  // get layers and states from settings
  final List<String> _layers = Storage().settings.getLayers();
  final List<double> _layersOpacity = Storage().settings.getLayersOpacity();
  final List<String> _weatherProducts = Storage().settings.getWeatherProducts();
  final List<double> _weatherProductsOpacity = Storage().settings.getWeatherProductsOpacity();
  final int _disableClusteringAtZoom = 10;
  final int _maxClusterRadius = 160;
  bool _northUp = Storage().settings.getNorthUp();
  int _profileGeneration = 0;
  final GeoCalculations _calculations = GeoCalculations();
  final CeilingLayer _ceilingLayer = CeilingLayer();
  final CapGridLayer _capGridLayer = CapGridLayer();
  final ValueNotifier<(List<LatLng>, List<String>)> _tapeNotifier = ValueNotifier<(List<LatLng>, List<String>)>(([],[]));
  ElevationTileProvider elevationTileProvider = ElevationTileProvider();
  int _cacheBustElevation = 0;
  // memoization for the distance circles and the to-waypoint great-circle path,
  // which otherwise recompute trig every second even when nothing has changed
  String? _circlesKey;
  PolylineLayer? _circlesLayer;
  String? _toWaypointKey;
  List<LatLng> _toWaypointPath = const [];

  static final List<String> _mesonets = [
    "https://mesonet.agron.iastate.edu/cache/tile.py/1.0.0/nexrad-n0q-900913-m40m/{z}/{x}/{y}.png",
    "https://mesonet.agron.iastate.edu/cache/tile.py/1.0.0/nexrad-n0q-900913-m30m/{z}/{x}/{y}.png",
    "https://mesonet.agron.iastate.edu/cache/tile.py/1.0.0/nexrad-n0q-900913-m20m/{z}/{x}/{y}.png",
    "https://mesonet.agron.iastate.edu/cache/tile.py/1.0.0/nexrad-n0q-900913-m10m/{z}/{x}/{y}.png",
    "https://mesonet.agron.iastate.edu/cache/tile.py/1.0.0/nexrad-n0q-900913/{z}/{x}/{y}.png"
  ];

  TileLayer _nexradLayer = TileLayer(
    maxNativeZoom: 5,
    keepBuffer: 1, // hold fewer off-screen tiles decoded in memory
    urlTemplate: _mesonets[0],
    userAgentPackageName: 'com.apps4av.avarex',
    tileProvider: NetworkTileProvider(),
  );

  final TileLayer _topoLayer = TileLayer(
    maxNativeZoom: 16,
    keepBuffer: 1, // hold fewer off-screen tiles decoded in memory
    userAgentPackageName: 'com.apps4av.avarex',
    urlTemplate: "https://basemap.nationalmap.gov/arcgis/rest/services/USGSTopo/MapServer/WMTS/tile/1.0.0/USGSTopo/default/default028mm/{z}/{y}/{x}.png",
    tileProvider: MapNetworkTileProvider()
  );

  static Future<void> showDestination(BuildContext context, List<Destination> destinations) async {
    await Navigator.pushNamed(context, "/popup", arguments: destinations);
  }

  void _metarListen() {
    _metarCluster = null;
    _rebuildIfVisible();
  }

  void _tafListen() {
    _tafCluster = null;
    _rebuildIfVisible();
  }

  void _airepListen() {
    _airepCluster = null;
    _rebuildIfVisible();
  }

  void _airSigmetListen() {
    _airSigmetCluster = null;
    _airSigmetLayer = null;
    _rebuildIfVisible();
  }

  void _tfrListen() {
    _tfrCluster = null;
    _tfrLayer = null;
    _rebuildIfVisible();
  }

  void _geoJsonListen() {
    _geojsonCluster = null;
    _geoJsonLayer = null;
    _rebuildIfVisible();
  }

  UiImageProvider? _plateImageProvider;

  /// One provider per plate image, so rebuilds hand the Image widget the same
  /// provider instead of a new one each time.
  UiImageProvider _plateProvider(ui.Image image) {
    final UiImageProvider? current = _plateImageProvider;
    if (current != null && identical(current.image, image)) {
      return current;
    }
    return _plateImageProvider = UiImageProvider(image);
  }

  // Weather still updates while Plate is up. Skip the rebuild until the map
  // is on screen again.
  void _rebuildIfVisible() {
    if (_visible && mounted) {
      setState(() {});
    }
  }

  /// Called when the map tab is shown or covered. While covered, GPS moves and
  /// weather rebuilds wait. Coming back leaves the chart where it was.
  static void setVisible(bool visible) {
    _active?._setVisible(visible);
  }

  void _setVisible(bool visible) {
    if (_visible == visible) {
      return;
    }
    _visible = visible;
    if (!mounted) {
      return;
    }
    if (visible) {
      // Drop GPS deltas from while this tab was covered, so the chart does not
      // jump by the distance flown on Plate.
      _previousPosition = Gps.toLatLng(Storage().position);
    }
    setState(() {});
  }

  @override
  void initState() {
    _active = this;
    // move with airplane but do not hold the map
    Storage().gpsChange.addListener(_gpsListen);
    Storage().northUpChange.addListener(_onNorthUp);
    Storage().metar.change.addListener(_metarListen);
    Storage().taf.change.addListener(_tafListen);
    Storage().airep.change.addListener(_airepListen);
    Storage().airSigmet.change.addListener(_airSigmetListen);
    Storage().tfr.change.addListener(_tfrListen);
    Storage().geoParser.change.addListener(_geoJsonListen);
    DatabaseReplace.addReleaser(_releaseFilesForReplace);
    DatabaseReplace.resumed.addListener(_onChartDownload);
    _mbtilesManager.loadMBTiles(MBTilesLayerManager.nasrPath);

    super.initState();
  }

  // A finished download may have added or replaced the Vector Map file.
  void _onChartDownload() {
    _reloadVectorMap();
  }

  // Drop the tile layer before its file is replaced. Windows cannot replace
  // nasr.mbtiles while this map still has it open.
  Future<void> _releaseFilesForReplace() async {
    _vectorTilesReady = false;
    if (mounted) {
      setState(() {});
    }
    await WidgetsBinding.instance.endOfFrame;
    _mbtilesManager.close();
  }

  Future<void> _reloadVectorMap() async {
    final int token = ++_vectorReload;
    final int epoch = _mbtilesManager.epoch;
    await _mbtilesManager.loadMBTiles(MBTilesLayerManager.nasrPath);
    if (!mounted || token != _vectorReload || epoch == _mbtilesManager.epoch) {
      return;
    }
    // Take the layer down first so it cannot rewrite tiles we are about to delete.
    _vectorTilesReady = false;
    if (mounted) {
      setState(() {});
    }
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted || token != _vectorReload) {
      return;
    }
    await MBTilesLayerManager.clearTileCache();
    if (!mounted || token != _vectorReload) {
      return;
    }
    _vectorTilesReady = true;
    setState(() {});
  }

  @override
  void dispose() {
    if (identical(_active, this)) {
      _active = null;
    }
    // save ptz when we switch out
    Storage().gpsChange.removeListener(_gpsListen);
    Storage().northUpChange.removeListener(_onNorthUp);
    Storage().metar.change.removeListener(_metarListen);
    Storage().taf.change.removeListener(_tafListen);
    Storage().airep.change.removeListener(_airepListen);
    Storage().airSigmet.change.removeListener(_airSigmetListen);
    Storage().tfr.change.removeListener(_tfrListen);
    Storage().geoParser.change.removeListener(_geoJsonListen);
    DatabaseReplace.removeReleaser(_releaseFilesForReplace);
    DatabaseReplace.resumed.removeListener(_onChartDownload);
    _previousPosition = null;
    _rubberBandQuery++;
    _rubberBandPlaces.dispose();
    _mbtilesManager.close();
    super.dispose();
  }

  /// Nearest chart places around the finger, drawn while rubber banding.
  void _queryRubberBandPlaces(LatLng point) {
    final DateTime now = DateTime.now();
    final LatLng? previous = _rubberBandQueryPoint;
    final bool recent = now.difference(_rubberBandQueriedAt).inMilliseconds < 150;
    if (recent && previous != null) {
      final double moved = (point.latitude - previous.latitude).abs() +
          (point.longitude - previous.longitude).abs();
      if (moved < 0.02) {
        return;
      }
    }
    _rubberBandQueriedAt = now;
    _rubberBandQueryPoint = point;
    final int query = ++_rubberBandQuery;
    MainDatabaseHelper.db.findNear(point, largeArea: true).then((List<Destination> places) {
      if (!mounted || query != _rubberBandQuery || !_rubberBanding) {
        return;
      }
      final List<Destination> next = [
        for (final Destination place in places)
          if (place.type != Destination.typeGps) place,
      ];
      final List<Destination> shown = _rubberBandPlaces.value;
      if (shown.length == next.length) {
        bool same = true;
        for (int i = 0; i < shown.length; i++) {
          if (shown[i].locationID != next[i].locationID || shown[i].type != next[i].type) {
            same = false;
            break;
          }
        }
        if (same) {
          return;
        }
      }
      _rubberBandPlaces.value = next;
    });
  }

  void _clearRubberBandPlaces() {
    _rubberBandQuery++;
    _rubberBandQueryPoint = null;
    _rubberBandQueriedAt = DateTime.fromMillisecondsSinceEpoch(0);
    if (_rubberBandPlaces.value.isEmpty) {
      return;
    }
    _rubberBandPlaces.value = const [];
  }

  // for measuring tape
  void _handleEvent(MapEvent mapEvent) {
    // The tape markers are only consumed by the Tape layer. Skip the trig loop
    // entirely (it otherwise runs on every pan/zoom frame) when Tape is off,
    // including when its parent Nav layer is off.
    final int tapeIndex = _layers.indexOf('Tape');
    final int navIndex = _layers.indexOf('Nav');
    if (tapeIndex < 0 || _layersOpacity[tapeIndex] <= 0 ||
        navIndex < 0 || _layersOpacity[navIndex] <= 0) {
      return;
    }
    LatLng center = Gps.toLatLng(Storage().gpsChange.value);
    LatLng topCenter = _controller.camera.screenOffsetToLatLng(Offset(Constants.screenWidth(context) / 2, Constants.screenHeightForInstruments(context) + iconRadius));
    String centralDistance = _calculations.calculateDistance(center, topCenter).round().toString();
    LatLng topLeft = _controller.camera.screenOffsetToLatLng(Offset(iconRadius, 0));
    LatLng bottomLeft = _controller.camera.screenOffsetToLatLng(Offset(iconRadius, Constants.screenHeight(context)));
    double ticksInLatitude = ((topLeft.latitude - bottomLeft.latitude)).round() / 6;
    if(ticksInLatitude < 0.1) {
      ticksInLatitude = 0.1; // avoid busy loop
    }
    // run a loop to find markers
    List<LatLng> llVertical = [];
    List<String> distanceVertical = [];
    for (double latitude = center.latitude; latitude < topLeft.latitude; latitude += ticksInLatitude) {
      if (latitude > topLeft.latitude || latitude < bottomLeft.latitude) {
        continue; // outside of view area
      }
      double avgLon = (bottomLeft.longitude + topLeft.longitude) / 2;
      LatLng ll = LatLng(latitude, avgLon);
      double d = _calculations.calculateDistance(LatLng(center.latitude, avgLon), ll);
      distanceVertical.add(d.round().toString());
      llVertical.add(ll);
    }
    for (double latitude = center.latitude; latitude > bottomLeft.latitude; latitude -= ticksInLatitude) {
      if (latitude > topLeft.latitude || latitude < bottomLeft.latitude) {
        continue; // outside of view area
      }
      double avgLon = (bottomLeft.longitude + topLeft.longitude) / 2;
      LatLng ll = LatLng(latitude, avgLon);
      double d = _calculations.calculateDistance(LatLng(center.latitude, avgLon), ll);
      distanceVertical.add(d.round().toString());
      llVertical.add(ll);
    }
    _tapeNotifier.value = (llVertical + [topCenter], distanceVertical + [centralDistance]);
  }

  // this pans camera on move
  void _gpsListen() {
    if (!_visible) {
      return;
    }
    final LatLng cur = Gps.toLatLng(Storage().position);
    _previousPosition ??= cur;
    try {
      LatLng diff = LatLng(cur.latitude - _previousPosition!.latitude,
          cur.longitude - _previousPosition!.longitude);
      LatLng now = _controller.camera.center;
      LatLng next = LatLng(
          now.latitude + diff.latitude, now.longitude + diff.longitude);
      if (!_interacting) { // do not move when user is moving map
        _controller.moveAndRotate(next, _controller.camera.zoom,
            _northUp ? 0 : -Storage().position.heading);
      }
    }
    catch (e) {
      AppLog.logMessage("MapScreen: GPS listen error $e");
    } // adding to lat lon is dangerous

    _previousPosition = Gps.toLatLng(Storage().position);

    // evict tiles if needed
    if(elevationTileProvider.evict()) {
      setState(() {
        _cacheBustElevation++;
      });
    }
  }

  // North-up keeps the chart fixed; track-up rotates it to the aircraft heading.
  void _onNorthUp() {
    if (!mounted) {
      return;
    }
    final bool northUp = Storage().settings.getNorthUp();
    setState(() {
      _northUp = northUp;
    });
    try {
      _controller.moveAndRotate(
        _controller.camera.center,
        _controller.camera.zoom,
        northUp ? 0 : -Storage().position.heading,
      );
    }
    catch (e) {
      AppLog.logMessage("MapScreen: orientation toggle error $e");
    }
  }

  PolylineLayer? _tfrLayer;
  PolylineLayer _makeTfrLayer() {
    List<Weather> weather = Storage().tfr.getAll();
    List<Tfr> tfrs = weather.map((e) => e as Tfr).toList();
    _tfrLayer ??= PolylineLayer(
      polylines: [
        for (Tfr tfr in tfrs)
          if(tfr.isRelevant())
          // route
            Polyline(
              strokeWidth: 4,
              points: tfr.coordinates, // red if in effect, orange if in future
              color: tfr.isInEffect() ? Constants.tfrColor : Constants.tfrColorFuture,
            ),
      ],
    );

    return _tfrLayer!;
  }

  PolylineLayer? _airSigmetLayer;
  PolylineLayer _makeAirSigmetLayer() {
    List<Weather> weather = Storage().airSigmet.getAll();
    List<AirSigmet> airSigmet = weather.map((e) => e as AirSigmet).toList();
    _airSigmetLayer ??= PolylineLayer(
      polylines: [
        // route
        for(AirSigmet a in airSigmet)
          if(a.showShape)
            Polyline(
              borderStrokeWidth: 1,
              borderColor: Colors.white,
              strokeWidth: 2,
              points: a.coordinates,
              color: a.getColor(),
            ),
      ],
    );

    return _airSigmetLayer!;
  }

  PolygonLayer? _geoJsonLayer;
  PolygonLayer _makeGeoJsonLayer() {
    _geoJsonLayer ??= PolygonLayer(polygons: Storage().geoParser.polygons);
    return _geoJsonLayer!;
  }

  MarkerClusterLayerWidget makeCluster(List<Marker> markers) {
    return MarkerClusterLayerWidget(
      options: MarkerClusterLayerOptions(
          showPolygon: false,
          spiderfyCluster: false,
          maxClusterRadius: _maxClusterRadius,
          disableClusteringAtZoom: _disableClusteringAtZoom,
          markers: markers,
          animationsOptions: const AnimationsOptions(
            zoom: Duration.zero,
            fitBound: Duration.zero,
            centerMarker: Duration.zero,
            spiderfy: Duration.zero,          ),
          builder: (context, m) {
            return Container(color: Colors.transparent,);
          },
        )
    );
  }

  // this should not rebuild till weather is updated
  MarkerClusterLayerWidget? _metarCluster;
  MarkerClusterLayerWidget _makeMetarCluster() {
    List<Weather> weather = Storage().metar.getAll();
    List<Metar> metars = weather.map((e) => e as Metar).toList();
    _metarCluster ??= makeCluster([
            for(Metar m in metars)
              Marker(point: m.coordinate,
                  alignment: Alignment.topRight,
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        Toast.showToast(context, m.toString(), m.getIcon(), 30, translate: true);
                      });
                    },
                    child: m.getIcon(),
                  )
              )
          ],
        );
    return _metarCluster!;
  }

  // this should not rebuild till weather is updated
  MarkerClusterLayerWidget? _tafCluster;
  MarkerClusterLayerWidget _makeTafCluster() {
    List<Weather> weather = Storage().taf.getAll();
    List<Taf> tafs = weather.map((e) => e as Taf).toList();
    _tafCluster ??= makeCluster([
      for(Taf t in tafs)
        Marker(point: t.coordinate,
            width: 32,
            height: 32,
            alignment: Alignment.bottomRight,
            child: GestureDetector(
              onTap: () {
                setState(() {
                  Toast.showToast(context, t.toString(), t.getIcon(), 30, translate: true);
                });
              },
              child: t.getIcon(),))
    ]);
    return _tafCluster!;
  }

  // this should not rebuild till weather is updated
  MarkerClusterLayerWidget? _airepCluster;
  MarkerClusterLayerWidget _makeAirepCluster() {
    List<Weather> weather = Storage().airep.getAll();
    List<Airep> aireps = weather.map((e) => e as Airep).toList();
    _airepCluster ??= makeCluster([
            for(Airep a in aireps)
              Marker(point: a.coordinates,
                  alignment: Alignment.bottomLeft,
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        Toast.showToast(context, a.toString(), const Icon(Icons.person, color: Colors.black,), 30, translate: true);
                      });
                    },
                    child: const BorderIcon(Icons.person),))
          ],
    );

    return _airepCluster!;
  }

  // this should not rebuild till weather is updated
  MarkerClusterLayerWidget? _airSigmetCluster;
  MarkerClusterLayerWidget _makeAirSigmetCluster() {
    List<Weather> weather = Storage().airSigmet.getAll();
    List<AirSigmet> airSigmet = weather.map((e) => e as AirSigmet).toList();
    _airSigmetCluster ??= makeCluster([
            for(AirSigmet a in airSigmet)
              if(a.coordinates.isNotEmpty)
                Marker(
                    point: a.coordinates[0],
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          Toast.showToast(context, "${a.toString()}\n** Long press to show/hide the covered area **", Icon(Icons.ac_unit_rounded,color: a.getColor()), 30);
                        });
                      },
                      onLongPress: () {
                        setState(() {
                          _airSigmetLayer = null; // rebuild layer with visible shapes
                          a.showShape = !a.showShape;
                        });
                      },
                      child: Icon(Icons.ac_unit_rounded,
                          color: a.getColor()
                      )

                    )

                )
          ],
        );

    return _airSigmetCluster!;
  }

  MarkerClusterLayerWidget? _tfrCluster;
  MarkerClusterLayerWidget _makeTfrCluster() {
    List<Weather> weather = Storage().tfr.getAll();
    List<Tfr> tfrs = weather.map((e) => e as Tfr).toList();
    _tfrCluster ??= makeCluster([
            for(Tfr t in tfrs)
              if(t.coordinates.isNotEmpty)
                Marker(point: t.coordinates[t.getLabelCoordinate()],
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          Toast.showToast(context, t.toString(), Icon(MdiIcons.clockAlert, color: Colors.black,), 30);
                        });
                      },
                      child: const BorderIcon(MdiIcons.clockAlert),))
          ],
        );
    return _tfrCluster!;
  }

  // FAA weather camera sites. The list is fetched the first time the layer is
  // on; the markers are built once it arrives.
  MarkerClusterLayerWidget? _camCluster;
  bool _camsLoading = false;
  DateTime? _camsFailed;

  void _loadCams() {
    if (_camsLoading || !WeatherCams.available) {
      return;
    }
    final DateTime? failed = _camsFailed;
    if (failed != null && DateTime.now().difference(failed) < const Duration(minutes: 1)) {
      return; // do not hammer the service while it is down
    }
    _camsLoading = true;
    WeatherCams.loadSites().then((_) {
      _camsFailed = null;
      _camCluster = null;
    }).catchError((Object e) {
      _camsFailed = DateTime.now();
      AppLog.logMessage("Weather cams unavailable: $e");
    }).whenComplete(() {
      _camsLoading = false;
      _rebuildIfVisible();
    });
  }

  Widget? _makeCamCluster() {
    final List<WeatherCamSite>? sites = WeatherCams.cachedSites;
    if (sites == null) {
      _loadCams();
      return null;
    }
    _camCluster ??= makeCluster([
      for (final WeatherCamSite s in sites)
        Marker(
          point: s.coordinate,
          alignment: Alignment.center,
          child: GestureDetector(
            onTap: () => WeatherCamsScreen.open(context, s),
            child: BorderIcon(
              Icons.videocam,
              color: s.inMaintenance ? Colors.grey : Colors.black,
            ),
          ),
        ),
    ]);
    return _camCluster;
  }

  MarkerClusterLayerWidget? _geojsonCluster;
  MarkerClusterLayerWidget _makeGeoJsonCluster() {
    _geojsonCluster ??= makeCluster(Storage().geoParser.markers);

    return _geojsonCluster!;
  }


  @override
  Widget build(BuildContext context) {

    double opacity = 1.0;

    bool showAltitudeSlider = false;

    _maxZoom = ChartCategory.chartTypeToZoom(_type);
    // this is called many times on the map so we need to be efficient.
    Storage().cachedTrafficLayerOn = _layersOpacity[_layers.indexOf("Traffic")] > 0;
    // Obstacles / Tape / Circles / CAP Grid hang off Nav, like the weather
    // products hang off Weather, so they are scaled by the Nav opacity.
    final double navOpacity = _layersOpacity[_layers.indexOf('Nav')];

    //add layers
    final List<Widget> layers = [];
    final bool invertColors = Storage().settings.isInvertColors();

    final TileLayer chartLayer = TileLayer(
        tms: true,
        maxNativeZoom: _maxZoom,
        keepBuffer: 1, // hold fewer off-screen tiles decoded in memory
        tileProvider: ChartTileProvider(),
        urlTemplate: "${Storage().dataDir}/tiles/"
          "${ChartCategory.chartTypeToIndex(_type)}/"
          "{z}/{x}/{y}."
          "${ChartCategory.chartTypeToExtension(_type)}"
    );

    final TileLayer elevationLayer = TileLayer(
        tms: true,
        maxNativeZoom: _maxZoom,
        keepBuffer: 1, // hold fewer off-screen tiles decoded in memory
        tileProvider: elevationTileProvider,
        urlTemplate: "${Storage().dataDir}/tiles/"
          "${ChartCategory.chartTypeToIndex(ChartCategory.elevation)}/"
          "{z}/{x}/{y}."
          "${ChartCategory.chartTypeToExtension(ChartCategory.elevation)}?$_cacheBustElevation"
    );

    // start from known location
    final MapOptions opts = MapOptions(
      initialCenter: LatLng(Storage().settings.getCenterLatitude(),
          Storage().settings.getCenterLongitude()),
      initialZoom: Storage().settings.getZoom(),
      minZoom: 2,
      // this is less crazy
      maxZoom: 20,
      // max for USGS
      interactionOptions: InteractionOptions(flags: _northUp
          ? InteractiveFlag.all & (~InteractiveFlag.doubleTapDragZoom) & (~InteractiveFlag.rotate)
          : InteractiveFlag.all & (~InteractiveFlag.doubleTapDragZoom)),
      // no rotation in track up
      initialRotation: Storage().settings.getRotation(),
      backgroundColor: Storage().settings.isLightMode() ? Constants.mapBackgroundColorLight: Constants.mapBackgroundColorDark,
      onLongPress: (tap, point) async {
        if(_ruler.isMeasuring()) {
          _ruler.setPoint(point); // on long press when measuring, set ruler point
        }
        else { // otherwise show destination screen
          List<Destination> items = await MainDatabaseHelper.db.findNear(point);
          setState(() {
            showDestination(this.context, items);
          });
        }
      },
      onMapEvent: (MapEvent mapEvent) {
        if(mapEvent is MapEventLongPress) {
          // dismiss all dialogs
          Toastification().dismissAll();
        }
        if(mapEvent is MapEventTap) {
          // dismiss all dialogs
          Toastification().dismissAll();
        }
        if (mapEvent is MapEventMoveStart) {
          // do something
          _interacting = true;
          Toastification().dismissAll();
        }
        if (mapEvent is MapEventMoveEnd) {
          // save location for next start
          Storage().settings.setCenterLongitude(_controller.camera.center.longitude);
          Storage().settings.setCenterLatitude(_controller.camera.center.latitude);
          Storage().settings.setZoom(_controller.camera.zoom);
          Storage().settings.setRotation(_controller.camera.rotation);
          _interacting = false;
        }
        _handleEvent(mapEvent);
      },
    );

    int lIndex = _layers.indexOf('Topo');
    opacity = _layersOpacity[lIndex];
    if (opacity > 0) {
      layers.add(Opacity(opacity: opacity, child: Constants.invertIfNeeded(_topoLayer, invertColors)));
    }
    lIndex = _layers.indexOf('Chart');
    opacity = _layersOpacity[lIndex];
    if (opacity > 0) {
      layers.add(Opacity(opacity: opacity, child: Constants.invertIfNeeded(chartLayer, invertColors)));
    }

    // MBTiles vector/raster map layer
    lIndex = _layers.indexOf('Vector Map');
    opacity = _layersOpacity[lIndex];
    if (opacity > 0 && _vectorTilesReady && _mbtilesManager.isLoaded) {
      layers.addAll(_mbtilesManager.buildVectorMapLayers(
        opacity: opacity,
        airportDbPath: PathUtils.getFilePath(Storage().dataDir, 'main.db'),
      ));
    }

    lIndex = _layers.indexOf('CAP Grid');
    opacity = navOpacity * _layersOpacity[lIndex];
    if (opacity > 0) {
      layers.add(
        IgnorePointer(
          child: Opacity(
            opacity: opacity,
            child: ValueListenableBuilder<int>(
              valueListenable: Storage().timeChange,
              builder: (context, value, _) {
                LatLng center = _controller.camera.center;
                double zoom = _controller.camera.zoom;
                var (polylineLayer, _) = _capGridLayer.build(
                  center: center,
                  zoom: zoom,
                  theme: Theme.of(context),
                );
                return polylineLayer;
              },
            ),
          ),
        ),
      );

      layers.add(
        IgnorePointer(
          child: Opacity(
            opacity: opacity,
            child: ValueListenableBuilder<int>(
              valueListenable: Storage().timeChange,
              builder: (context, value, _) {
                LatLng center = _controller.camera.center;
                double zoom = _controller.camera.zoom;
                var (_, markerLayer) = _capGridLayer.build(
                  center: center,
                  zoom: zoom,
                  theme: Theme.of(context),
                );
                return markerLayer;
              },
            ),
          ),
        ),
      );
    }

    lIndex = _layers.indexOf('Elevation');
    opacity = _layersOpacity[lIndex];
    if (opacity > 0) {
      layers.add(Opacity(opacity: opacity, child: elevationLayer));
    }

    // Custom shapes
    lIndex = _layers.indexOf('GeoJSON');
    opacity = _layersOpacity[lIndex];
    if (opacity > 0) {
      layers.add(Opacity(opacity: opacity, child: _makeGeoJsonLayer()));

      layers.add(Opacity(opacity: opacity, child: _makeGeoJsonCluster()));
    }

    // Radar, Ceiling, and Wind Vectors are selected from the Weather sub-list
    // in the layer selector, not as separate map layers.

    lIndex = _layers.indexOf('Weather');
    opacity = _layersOpacity[lIndex];
    if (opacity > 0) {
      final bool needsAltitude = _weatherProductOn("ADS-B Cloud Tops") ||
          _weatherProductOn("ADS-B Icing") ||
          _weatherProductOn("ADS-B Turbulence") ||
          _weatherProductOn("Ceiling") ||
          _weatherProductOn("Wind Vectors");
      if (needsAltitude) {
        showAltitudeSlider = true;
      }

      // Internet radar (Iowa Mesonet).
      if (_weatherProductOn("Radar")) {
        final double productOpacity = opacity * _weatherProductOpacity("Radar");
        layers.add(Opacity(opacity: productOpacity,
          child: ValueListenableBuilder<int>(
            valueListenable: Storage().timeRadarChange,
            builder: (context, value, _) {
              int index = value % (_mesonets.length * 2);
              if(index > _mesonets.length - 1) {
                index = _mesonets.length - 1;
              }
              _nexradLayer = TileLayer(
                userAgentPackageName: 'com.apps4av.avarex',
                maxNativeZoom: 5,
                keepBuffer: 1,
                urlTemplate: _mesonets[index],
                tileProvider: NetworkTileProvider(),
              );
              return _nexradLayer;
            },
          )));

        layers.add(
          IgnorePointer(child: Opacity(opacity: productOpacity, child: Align(alignment: Alignment.topLeft,
            // top-left of the map, above the instruments
            child: Padding(padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              child: ValueListenableBuilder<int>(
                valueListenable: Storage().timeRadarChange,
                builder: (context, value, _) => _radarTimeline((value % (_mesonets.length * 2)).clamp(0, _mesonets.length - 1)),
              ),
            ),
          ))),
        );
      }

      // ADS-B NEXRAD.
      if (_weatherProductOn("ADS-B Radar")) {
        final double productOpacity = opacity * _weatherProductOpacity("ADS-B Radar");
        layers.add(
          IgnorePointer(child: Opacity(opacity: productOpacity, child: ValueListenableBuilder<int>(
            valueListenable: Storage().timeChange,
            builder: (context, value, _) {
              final bool conus = _controller.camera.zoom < 7;
              final List<NexradImage> images = conus
                  ? Storage().nexradCache.getNexradConus()
                  : Storage().nexradCache.getNexrad();
              return OverlayImageLayer(
                overlayImages: images
                    .where((e) => e.getProvider() != null)
                    .map((e) => OverlayImage(
                          imageProvider: e.getProvider()!,
                          bounds: e.getBounds(),
                        ))
                    .toList(),
              );
            },
          ))),
        );
      }

      // FIS-B block products (any combination).
      for (final String name in const [
        "ADS-B Cloud Tops",
        "ADS-B Icing",
        "ADS-B Turbulence",
        "ADS-B Lightning",
      ]) {
        if (!_weatherProductOn(name)) {
          continue;
        }
        final double productOpacity = opacity * _weatherProductOpacity(name);
        final String kind = switch (name) {
          "ADS-B Cloud Tops" => "cloudTops",
          "ADS-B Icing" => "icing",
          "ADS-B Turbulence" => "turbulence",
          _ => "lightning",
        };
        layers.add(
          IgnorePointer(child: Opacity(opacity: productOpacity, child: ValueListenableBuilder<int>(
            valueListenable: Storage().timeChange,
            builder: (context, value, _) {
              final int altFt = Storage().weatherAltitude;
              final List<NexradImage> images = kind == "lightning"
                  ? Storage().fisBlockCache.get("lightning")
                  : Storage().fisBlockCache.get(kind, altitudeFt: altFt);
              return OverlayImageLayer(
                overlayImages: images
                    .where((e) => e.getProvider() != null)
                    .map((e) => OverlayImage(
                          imageProvider: e.getProvider()!,
                          bounds: e.getBounds(),
                        ))
                    .toList(),
              );
            },
          ))),
        );
      }

      if (_weatherProductOn("Ceiling")) {
        final double productOpacity = opacity * _weatherProductOpacity("Ceiling");
        layers.add(
          IgnorePointer(
            child: Opacity(
              opacity: productOpacity,
              child: ListenableBuilder(
                listenable: Listenable.merge([
                  Storage().metar.change,
                  _ceilingLayer.change,
                ]),
                builder: (context, _) {
                  final List<Metar> metars =
                      Storage().metar.getAll().map((e) => e as Metar).toList();
                  return _ceilingLayer.build(
                    altitudeFt: Storage().weatherAltitude,
                    metarRevision: Storage().metar.change.value,
                    current: Gps.toLatLng(Storage().position),
                    metars: metars,
                  );
                },
              ),
            ),
          ),
        );
      }

      if (_weatherProductOn("Wind Vectors")) {
        final double productOpacity = opacity * _weatherProductOpacity("Wind Vectors");
        layers.add(
          IgnorePointer(
            child: Opacity(
              opacity: productOpacity,
              child: WindVectorLayer(
                mapController: _controller,
              ),
            ),
          ),
        );
      }

      layers.add(Opacity(opacity: opacity, child: _makeMetarCluster()));

      layers.add(Opacity(opacity: opacity, child: _makeTafCluster()));

      layers.add(Opacity(opacity: opacity, child: _makeAirepCluster()));

      layers.add(Opacity(opacity: opacity, child: _makeAirSigmetLayer()));

      layers.add(Opacity(opacity: opacity, child: _makeAirSigmetCluster()));

    }

    lIndex = _layers.indexOf('TFR');
    opacity = _layersOpacity[lIndex];
    if (opacity > 0) {
      layers.add(IgnorePointer(child: Opacity(opacity: opacity, child: _makeTfrLayer())));

      layers.add(Opacity(opacity: opacity, child: _makeTfrCluster()));
    }

    lIndex = _layers.indexOf(GameTfr.layerName);
    if (lIndex >= 0) {
      opacity = _layersOpacity[lIndex];
      if (opacity > 0) {
        layers.add(GameTfr.buildLayer(opacity: opacity));
        layers.add(GameTfr.buildCluster(context, opacity: opacity));
      }
    }

    lIndex = _layers.indexOf(WeatherCams.layerName);
    if (lIndex >= 0) {
      opacity = _layersOpacity[lIndex];
      if (opacity > 0) {
        final Widget? cams = _makeCamCluster();
        if (cams != null) {
          layers.add(Opacity(opacity: opacity, child: cams));
        }
      }
    }

    lIndex = _layers.indexOf('Plate');
    opacity = _layersOpacity[lIndex];
    if (opacity > 0) {
      layers.add( // plate layer; invert the plate image only, same as the plate screen
        IgnorePointer(child: Opacity(opacity: opacity, child: Constants.invertIfNeeded(ValueListenableBuilder<int>(
            valueListenable: Storage().plateChange,
            builder: (context, value, _) {
              return OverlayImageLayer(
                overlayImages: [
                  if(Storage().imagePlate != null &&
                      Storage().bottomRightPlate != null &&
                      Storage().topLeftPlate != null)
                    OverlayImage(
                      bounds: LatLngBounds(
                          Storage().topLeftPlate!,
                          Storage().bottomRightPlate!
                      ),
                      imageProvider: _plateProvider(Storage().imagePlate!),
                      // Keep the last frame up while the image is reloaded.
                      gaplessPlayback: true,
                    ),
                ],
              );
            }
        ), invertColors),
      )));
    }

    lIndex = _layers.indexOf('Traffic');
    opacity = _layersOpacity[lIndex];
    if (opacity > 0) {
      layers.add(
        // traffic 1-minute projection lines (drawn underneath the dots)
          IgnorePointer(child: Opacity(opacity: opacity, child: ValueListenableBuilder<int>(
            valueListenable: Storage().trafficChange,
            builder: (context, value, _) {
              return PolylineLayer(
                polylines: Storage().trafficCache.getTraffic()
                  .where((t) => t.message.airborne && t.message.velocity > 0)
                  .map((t) {
                    final Color lineColor = t.isThreat
                        ? Constants.trafficColorAlert
                        : Constants.trafficColor;
                    return Polyline(
                      points: [t.getCoordinates(), t.getOneMinuteProjection()],
                      color: lineColor,
                      // Thick black casing so the cyan or red trend line stays
                      // visible on a chart. borderStrokeWidth is the extra
                      // width split across both sides of the stroke.
                      borderColor: Colors.black,
                      borderStrokeWidth: 8,
                      strokeWidth: 4,
                    );
                  }).toList(),
              );
            },
          ),
        )),
      );
      layers.add(
        // traffic layer (red threat circles blink; other traffic stays steady)
        Opacity(opacity: opacity, child: ValueListenableBuilder<int>(
          valueListenable: Storage().trafficChange,
          builder: (context, value, _) {
            double angle = _northUp ? 0 : Storage().position.heading;
            return TrafficOutlineBlink(child: MarkerLayer(
              markers:
              Storage().trafficCache.getTraffic().map((e) {
                return Marker( // dot is centered at the traffic position; labels offset to the right
                  point: e.getCoordinates(),
                  width: Traffic.iconWidth,
                  height: Traffic.iconHeight,
                  alignment: Alignment.center,
                  child: Transform.rotate(
                    angle: angle * pi / 180,
                    child: e.getIcon(onTap: () {
                      setState(() {
                        Toast.showToast(context, e.toString(), null, 30);
                      });
                    }),
                  ),
                );
              }).toList(),
            ));
          },
        )),
      );
    }

    lIndex = _layers.indexOf('Tracks');
    opacity = _layersOpacity[lIndex];
    if (opacity > 0) {
      layers.add( // tracks layer
          IgnorePointer(child: Opacity(opacity: opacity, child: ValueListenableBuilder<Position>(
          valueListenable: Storage().gpsChange,
          builder: (context, value, _) {
            List<LatLng> path = Storage().tracks.getPoints();
            return PolylineLayer(
              polylines: [
                Polyline(
                  strokeWidth: 4,
                  points: path,
                  borderColor: Colors.white,
                  borderStrokeWidth: 1,
                  color: Constants.tracksColor,
                ),
              ],
            );
          },
        ),
      )));
    }

    lIndex = _layers.indexOf('Circles');
    opacity = navOpacity * _layersOpacity[lIndex];
    if(opacity > 0) {

      layers.add( // circle layer
        IgnorePointer(child: Opacity(opacity: opacity, child: ValueListenableBuilder<Position>(
            valueListenable: Storage().gpsChange,
            builder: (context, value, _) {
              // Inputs to the circles are position and the glide profile
              // (carried by area.change). Recompute the trig only when one of
              // those actually changes.
              final String key = "${value.latitude.toStringAsFixed(5)},"
                  "${value.longitude.toStringAsFixed(5)},"
                  "${Storage().area.change.value}";
              if (_circlesKey != key || _circlesLayer == null) {
                _circlesKey = key;
                final LatLng center = Gps.toLatLng(value);
                final GeoCalculations geo = GeoCalculations();
                _circlesLayer = PolylineLayer(
                  polylines: [
                    // 10 nm circle + magnetic compass ticks
                    Polyline(
                      points: geo.calculateCircle(center, 10),
                      color: Constants.distanceCircleColor,
                      strokeWidth: 3,
                      borderColor: Colors.white,
                      borderStrokeWidth: 4,
                    ),
                    ...CompassRose.ticks(center, Storage().area.variation),
                    // 5 nm circle
                    Polyline(
                      points: geo.calculateCircle(center, 5),
                      color: Constants.distanceCircleColor,
                      strokeWidth: 3,
                      borderColor: Colors.white,
                      borderStrokeWidth: 4,
                    ),
                    // 2 nm circle
                    Polyline(
                      points: geo.calculateCircle(center, 2),
                      color: Constants.distanceCircleColor,
                      strokeWidth: 3,
                      borderColor: Colors.white,
                      borderStrokeWidth: 4,
                    ),
                    Polyline(
                      points: Storage().area.glideProfile.getGlideCircle(),
                      color: Constants.glideCircleColor,
                      strokeWidth: 3,
                      borderColor: Constants.glideCircleHaloColor,
                      borderStrokeWidth: 4, // halo, 2 px either side of the ring
                    ),
                  ],
                );
              }
              return _circlesLayer!;
            },
          ),
          )
      ));

      layers.add( // circle layer labels
          IgnorePointer(child: Opacity(opacity: opacity, child: ValueListenableBuilder<Position>(
            valueListenable: Storage().gpsChange,
            builder: (context, value, _) {
              final LatLng center = Gps.toLatLng(value);
              final double labelAngle = _northUp ? 0 : Storage().position.heading * pi / 180;
              final double minuteNm = GeoCalculations.convertSpeed(value.speed) / 60;
              return MarkerLayer(
                markers: [
                  ...CompassRose.labelMarkers(
                      center, Storage().area.variation, labelAngle),
                  if(minuteNm > 0) Marker(point: GeoCalculations().calculateOffset(
                      center, minuteNm, value.heading),
                      width: 36, height: 36, alignment: Alignment.center,
                      child: Transform.rotate(
                          angle: value.heading * pi / 180, child:
                      const BorderIcon(Icons.navigation, color: Constants.minuteIconColor))),
                  Marker(point: GeoCalculations().calculateOffset(
                      center, 5, -30),
                      child: Transform.rotate(
                          angle: labelAngle, child:
                      CircleAvatar(
                          backgroundColor: Constants.bottomNavBarBackgroundColor,
                          child: const Text("5", style: TextStyle(fontSize: 14,
                            color: Colors.white,),)))),
                  Marker(point: GeoCalculations().calculateOffset(
                      center, 2, -30),
                      child: Transform.rotate(
                          angle: labelAngle, child:
                      CircleAvatar(
                          backgroundColor: Constants.bottomNavBarBackgroundColor,
                          child: const Text("2", style: TextStyle(fontSize: 14,
                            color: Colors.white,),)))),
                ],
              );
            },
          ),
          )));
    }

    lIndex = _layers.indexOf('Tape');
    opacity = navOpacity * _layersOpacity[lIndex];
    if(opacity > 0) {
      layers.add( // tape
          IgnorePointer(child: Opacity(opacity: opacity, child: ValueListenableBuilder<(List<LatLng>, List<String>)>(
            valueListenable: _tapeNotifier,
            builder: (context, value, _) {
              return MarkerLayer(
                  markers: [
                    for(int index = 0; index < value.$1.length; index++)
                      Marker(point: value.$1[index], width: 32, alignment: Alignment.center,
                          child: Container(width: 32,
                              decoration: BoxDecoration(borderRadius: const BorderRadius.all(Radius.circular(12)), color: Theme.of(context).cardColor.withValues(alpha: 0.8)),
                              child: SizedBox(width: 32, child: FittedBox(
                                  child: Padding(padding: const EdgeInsets.all(3),
                                      child:Text(value.$2[index], style: const TextStyle(fontWeight: FontWeight.w600),)))
                              ))
                      ),
                  ]
              );
            },
          ),
          )));
      }


      lIndex = _layers.indexOf('Obstacles');
      opacity = navOpacity * _layersOpacity[lIndex];
      if (opacity > 0) {
        //obstacles
        layers.add(
            Opacity(opacity: opacity, child: ValueListenableBuilder<int>(
                valueListenable: Storage().area.change,
                builder: (context, value, _) {
                  return MarkerLayer(markers: [
                    for(LatLng ll in Storage().area.obstacles)
                      Marker(point: ll,
                        child: Transform.rotate(angle: _northUp ? 0 : Storage().position.heading * pi / 180,
                          child: const Icon(Icons.square, color: Colors.red, size: 20,)))
                  ]);
                })
            )
        );
    }

    lIndex = _layers.indexOf('Nav');
    opacity = _layersOpacity[lIndex];
    if (opacity > 0) {
        layers.add( // route layer
          IgnorePointer(child: Opacity(opacity: opacity, child: ValueListenableBuilder<int>(
          valueListenable: Storage().route.change,
          builder: (context, value, _) {
            // we draw runways here.
            List<MapRunway> runways = [];
            if(Storage().route.getCurrentWaypoint() != null) {
              Destination destination = Storage().route.getCurrentWaypoint()!.destination;
              if(destination is AirportDestination) {
                runways = Airport.getRunwaysForMap(destination);
              }
            }
            return PolylineLayer(
              polylines: [
                // route
                if(Storage().route.getPathPassed().isNotEmpty)
                Polyline(
                    borderStrokeWidth: 1,
                    borderColor: Constants.planBorderColor,
                    strokeWidth: 6,
                    points: Storage().route.getPathPassed(),
                    color: Constants.planPassedColor,
                ),
                if(Storage().route.getPathCurrent().isNotEmpty)
                Polyline(
                  borderStrokeWidth: 2,
                  borderColor: Constants.planBorderColor,
                  strokeWidth: 4,
                  strokeCap: StrokeCap.round,
                  points: Storage().route.getPathCurrent(),
                  color: Constants.planCurrentColor,
                ),
                if(Storage().route.getPathNext().isNotEmpty)
                Polyline(
                    borderStrokeWidth: 1,
                    borderColor: Constants.planBorderColor,
                    strokeWidth: 6,
                    points: Storage().route.getPathNext(),
                    color: Constants.planNextColor,
                ),
                for(MapRunway r in runways)
                  Polyline(
                    borderStrokeWidth: 1,
                    borderColor: Constants.planBorderColor,
                    strokeWidth: 4,
                    points: [r.start, r.end, r.endNotch],
                    color: Constants.runwayMapColor,
                  ),
              ],
            );
          },
        ),
      )));

      layers.add( // route layer for runway numbers
        IgnorePointer(child: Opacity(opacity: opacity, child: ValueListenableBuilder<int>(
          valueListenable: Storage().route.change,
          builder: (context, value, _) {
            // we draw runways here.
            List<MapRunway> runways = [];
            if(Storage().route.getCurrentWaypoint() != null) {
              Destination destination = Storage().route.getCurrentWaypoint()!.destination;
              if(destination is AirportDestination) {
                runways = Airport.getRunwaysForMap(destination);
              }
            }
            return MarkerLayer(
              markers: [
                for(MapRunway r in runways)
                  Marker(point: r.end,
                      width: 34,
                      child: Transform.rotate(angle: _northUp ? 0 : Storage().position.heading * pi / 180, child: CircleAvatar(backgroundColor: r.best ? Colors.green : Colors.purple, child:Text(r.name, style: const TextStyle(fontSize: 14, color: Colors.white, ),)))),
              ],
            );
          },
        ),
      )));

      layers.add( // brown track layer for airplane to waypoint (OBS when set)
        IgnorePointer(child: Opacity(opacity: opacity, child: AnimatedBuilder(
          animation: Listenable.merge([Storage().timeChange, Storage().pfdChange]),
          builder: (context, _) {
            // Recompute when ownship, active waypoint, or OBS course changes.
            final Position p = Storage().position;
            final double? obs = Storage().pfdData.obs;
            final String key = "${p.latitude.toStringAsFixed(5)},"
                "${p.longitude.toStringAsFixed(5)},"
                "${Storage().route.change.value},"
                "${obs?.toStringAsFixed(1) ?? ""}";
            if (_toWaypointKey != key) {
              _toWaypointKey = key;
              _toWaypointPath = obs != null
                  ? Cdi.obsPath()
                  : Storage().route.getPathFromLocation(p);
            }
            final List<LatLng> path = _toWaypointPath;
            return PolylineLayer(
              polylines: [
                if(path.isNotEmpty)
                Polyline(
                  strokeWidth: 4,
                  points: path,
                  borderStrokeWidth: 2,
                  borderColor: Constants.planBorderColor,
                  color: Constants.trackColor,
                ),
              ],
            );
          },
        ),
      )));

      layers.add( // route layer for waypoints
        Opacity(opacity: opacity, child: ValueListenableBuilder<int>(
          valueListenable: Storage().route.change,
          builder: (context, value, _) {
            List<Destination> destinations = Storage().route.getAllDestinations();
            return MarkerLayer(
              markers: [
                for(int index = 0; index < destinations.length; index++) // plan route
                  Marker(alignment: Alignment.center, point: destinations[index].coordinate,
                    child: Transform.rotate(angle: _northUp ? 0 : Storage().position.heading * pi / 180,
                      child: CircleAvatar(backgroundColor: Constants.waypointBackgroundColor,
                        child: (Storage().settings.isRubberBanding()) ? // when rubber banding, show red/white
                          GestureDetector(
                              onLongPressMoveUpdate: (details) {
                                if(!Storage().settings.isRubberBanding()) {
                                  return;
                                }
                                if(_rubberBanding) { // start rubber banding
                                  LatLng l = _controller.camera.screenOffsetToLatLng(Offset(details.globalPosition.dx, details.globalPosition.dy));
                                  Storage().route.replaceDestination(index, l);
                                  _queryRubberBandPlaces(l);
                                }
                             },
                              onLongPressCancel: () {
                                _rubberBanding = false;
                                _clearRubberBandPlaces();
                              },
                              onLongPressStart: (details) {
                                if(!Storage().settings.isRubberBanding()) {
                                  return;
                                }
                                _rubberBanding = true;
                                _queryRubberBandPlaces(_controller.camera.screenOffsetToLatLng(Offset(details.globalPosition.dx, details.globalPosition.dy)));
                              },
                              onLongPressEnd: (details) {
                                if(!Storage().settings.isRubberBanding()) {
                                  return;
                                }
                                _rubberBanding = false;
                                LatLng l = _controller.camera.screenOffsetToLatLng(Offset(details.globalPosition.dx, details.globalPosition.dy));
                                Storage().route.replaceDestinationFromDb(index, l);
                                Storage().rubberBandChange.value++;
                                _clearRubberBandPlaces();
                              },
                              child: DestinationFactory.getIcon(destinations[index].type, _rubberBanding ? Colors.red : Colors.white)) :
                          GestureDetector(
                              onTap: () {
                                setState(() {
                                  Storage().route.setCurrentWaypointFromDestinationIndex(index);
                                });
                              },
                              child: DestinationFactory.getIcon(destinations[index].type, _rubberBanding ? Colors.red : Colors.white))
                      )
                    )
                  ),
                for(int index = 0; index < destinations.length; index++) // plan route
                  Marker(alignment: Alignment.bottomRight, point: destinations[index].coordinate, width: 64,
                      child: Transform.rotate(angle: _northUp ? 0 : Storage().position.heading * pi / 180,
                        child: (Storage().settings.isRubberBanding()) ? // when rubber banding, show red/white
                          GestureDetector(
                              onLongPressMoveUpdate: (details) {
                                if(!Storage().settings.isRubberBanding()) {
                                  return;
                                }
                                if(_rubberBanding) { // start rubber banding
                                  LatLng l = _controller.camera.screenOffsetToLatLng(Offset(details.globalPosition.dx, details.globalPosition.dy));
                                  Storage().route.replaceDestination(index, l);
                                  _queryRubberBandPlaces(l);
                                }
                              },
                              onLongPressCancel: () {
                                if(!Storage().settings.isRubberBanding()) {
                                  return;
                                }
                                _rubberBanding = false;
                                _clearRubberBandPlaces();
                              },
                              onLongPressStart: (details) {
                                if(!Storage().settings.isRubberBanding()) {
                                  return;
                                }
                                _rubberBanding = true;
                                _queryRubberBandPlaces(_controller.camera.screenOffsetToLatLng(Offset(details.globalPosition.dx, details.globalPosition.dy)));
                              },
                              onLongPressEnd: (details) {
                                if(!Storage().settings.isRubberBanding()) {
                                  return;
                                }
                                _rubberBanding = false;
                                LatLng l = _controller.camera.screenOffsetToLatLng(Offset(details.globalPosition.dx, details.globalPosition.dy));
                                Storage().route.replaceDestinationFromDb(index, l);
                                Storage().rubberBandChange.value++;
                                _clearRubberBandPlaces();
                              },
                              onTap: () {
                                setState(() {
                                  Storage().route.setCurrentWaypointFromDestinationIndex(index);
                                });
                            },
                            // do not clobber screen with sexagesimal
                            child: AutoSizeText(destinations[index].type != Destination.typeGps ? destinations[index].locationID : destinations[index].facilityName, style: TextStyle(color: Colors.white, backgroundColor: _rubberBanding ? Colors.red : Constants.planCurrentColor.withAlpha(160)), minFontSize: 1,)) :
                        GestureDetector(
                            onTap: () {
                              setState(() {
                                Storage().route.setCurrentWaypointFromDestinationIndex(index);
                              });
                            },
                            // do not clobber screen with sexagesimal
                            child: AutoSizeText(destinations[index].type != Destination.typeGps ? destinations[index].locationID : destinations[index].facilityName, style: TextStyle(color: Colors.white, backgroundColor: _rubberBanding ? Colors.red : Constants.planCurrentColor.withAlpha(160)), minFontSize: 1,))
                      )
                  )
              ],
            );
          },
        ),
      ));

      layers.add( // nearest places while a waypoint is dragged
        IgnorePointer(child: ValueListenableBuilder<List<Destination>>(
          valueListenable: _rubberBandPlaces,
          builder: (context, places, _) {
            return MarkerLayer(
              markers: [
                for (final Destination place in places)
                  Marker(
                    point: place.coordinate,
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    child: Transform.rotate(
                      angle: _northUp ? 0 : Storage().position.heading * pi / 180,
                      child: const CustomPaint(painter: _RubberBandCrossPainter()),
                    ),
                  ),
              ],
            );
          },
        )),
      );

      layers.add(
        // aircraft layer
        // dont want this layer to be touchable so we ignore pointer so it does not get in the way of map interaction
        IgnorePointer(child: Opacity(opacity: opacity, child: ValueListenableBuilder<int>(
          valueListenable: Storage().planeIconChange,
          builder: (context, _, __) {
            return ValueListenableBuilder<Position>(
              valueListenable: Storage().gpsChange,
              builder: (context, value, _) {
                LatLng current = LatLng(value.latitude, value.longitude);
                double? ws;
                double? wd;
                (wd, ws) = Storage().area.getWind(GeoCalculations.convertAltitude(value.altitude));
                return MarkerLayer(
                  markers: [
                    Marker( // our position and heading to destination
                        width: 48,
                        height: (Constants.screenWidth(context) +
                            Constants.screenHeight(context)) / 2,
                        point: current,
                        child: Transform.rotate(angle: value.heading * pi / 180,
                            child: CustomPaint(painter: Plane(Storage().imagePlane)),
                        ),
                    ),
                    if (wd != null && ws != null)
                      Marker( // our position and heading to destination
                          width: 64,
                          height: 64,
                          point: current,
                          child: CustomPaint(painter: WindBarbPainter(ws, wd)),
                      ),
                    Marker( // variation
                        width: 48,
                        height: 48,
                        point: current,
                        child: CustomPaint(painter: NorthPainter(Storage().area.variation)),
                    ),
                  ],
                );
              },
            );
          },
        ),
      )));

    } // all nav layers

    layers.addAll(_holdLayers());

    // Ruler — always present at full opacity. Previous code reused the
    // surrounding `opacity` variable (last set by the Nav layer above), so
    // hiding the Nav layer would also hide the ruler.
    // Connecting line first so the markers/labels render on top of it.
    layers.add(
      IgnorePointer(child: ValueListenableBuilder<int>(
        valueListenable: _ruler.change,
        builder: (context, value, _) {
          final List<LatLng> points = _ruler.getPoints();
          return PolylineLayer(
            polylines: [
              if (points.length >= 2)
                Polyline(
                  points: points,
                  strokeWidth: 3,
                  color: Colors.black,
                  borderStrokeWidth: 1,
                  borderColor: Colors.white,
                ),
            ],
          );
        },
      )),
    );
    layers.add(
      IgnorePointer(child: ValueListenableBuilder<int>(
        valueListenable: _ruler.change,
        builder: (context, value, _) {
          List<(int, int)> calculations = _ruler.getDistanceBearing();
          List<LatLng> points = _ruler.getPoints();
          return MarkerLayer(
            markers: [
              for(LatLng point in points)
                Marker(point: point, child: const Icon(Icons.add, color: Colors.black,)),
              for(int calculationN = 0; calculationN < calculations.length; calculationN++)
                Marker(alignment: Alignment.bottomRight, point: points[calculationN + 1], width: 128, child: Text("${calculations[calculationN].$1.toString()}/${calculations[calculationN].$2.toString()}\u00b0", style: TextStyle(backgroundColor: Theme.of(context).cardColor.withValues(alpha: 0.6)),))
            ],
          );
        },
      )),
    );

    final FlutterMap map = FlutterMap(
      mapController: _controller,
      options: opts,
      children: layers,
    );

    // for PFD, calculate heights
    double width;
    double height;
    if(Constants.isPortrait(context)) {
      height = Constants.screenHeight(context) / 3;
      width = height * 0.7;
    }
    else {
      height = Constants.screenHeight(context) * 3 / 5;
      width = height * 0.7;
    }

    return Scaffold(
        endDrawer: Padding(padding: EdgeInsets.fromLTRB(0, Constants.screenHeight(context) / 8, 0, Constants.screenHeight(context) / 10),
            child: ValueListenableBuilder<bool>(
                valueListenable: Storage().warningChange,
                builder: (context, value, _) {
                  return WarningsWidget(gpsNotPermitted: Storage().gpsNotPermitted,
                    gpsDisabled: Storage().gpsDisabled, chartsMissing: Storage().chartsMissing,
                    dataExpired: Storage().dataExpired,
                    signed: Storage().settings.isSigned(),
                    gpsNoLock: Storage().gpsNoLock, exceptions: Storage().getExceptions());
                }
            )
        ),
        endDrawerEnableOpenDragGesture: false,
        body: Stack(
            children: [
              RepaintBoundary(child: map), // map
              if(_layersOpacity[_layers.indexOf('PFD')] > 0)
                Positioned(
                    top: Constants.screenHeightForInstruments(context),
                    child:Align(
                        alignment: Alignment.topLeft,
                        child: SizedBox(
                            width:width,
                            height: height,
                            child: ClipRRect(
                                borderRadius: const BorderRadius.only( bottomRight: Radius.zero),
                                child:Opacity(opacity: _layersOpacity[_layers.indexOf('PFD')],
                                    child:RepaintBoundary(child: PfdView(
                                        height: height,
                                        width: width,
                                    )))
                            )
                        )
                    )
                ),
              Positioned.fill(child: RepaintBoundary(child: InstrumentList(key: ValueKey<int>(_profileGeneration), active: _visible))),
              // warn
              Positioned(
                child: Align(
                    alignment: Alignment.topRight,
                    child: Padding(
                        padding: EdgeInsets.fromLTRB(0, Constants.screenHeightForInstruments(context) + 5, 5, 5),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.end, children:[
                          if(Constants.shouldShowProServices) IconButton(icon: CircleAvatar(child: Icon(MdiIcons.accountTieHat)), onPressed: () { LoginScreenState.showPaywall(context, '/ai');}),
                          ValueListenableBuilder<bool>(
                            valueListenable: Storage().warningChange,
                            builder: (context, value, _) {
                              return WarningsButtonWidget(warning: value);
                            }
                          ),
                        ])
                    )

                ),
              ),
              Positioned(
                  child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                          padding: EdgeInsets.fromLTRB(5, 5, 5, Constants.bottomPaddingSize(context)),
                          // same box height as the icon row on the right so the labels line up with the circle buttons
                          child: SizedBox(height: Constants.bottomRowHeight, child: Center(child: TextButton(
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.all(5.0),
                              textStyle: const TextStyle(fontSize: Constants.bottomLabelSize),
                              minimumSize: const Size(Constants.bottomButtonWidth, Constants.bottomButtonHeight),
                              backgroundColor: Theme.of(context).scaffoldBackgroundColor.withValues(alpha: 0.7),
                              side: Constants.buttonSide(context),
                            ),
                            onPressed: () {
                              Position p = Storage().position;
                              LatLng l = LatLng(p.latitude, p.longitude);
                              if(_northUp) {
                                // do not change zoom on center
                                _controller.moveAndRotate(l, _controller.camera.zoom, 0);// rotate to heading on center on track up
                              }
                              else {
                                _controller.moveAndRotate(l, _controller.camera.zoom, -p.heading);
                              }
                            },
                            onLongPress: () {
                              Position p = Storage().position;
                              LatLng l = LatLng(p.latitude, p.longitude);
                              if(_northUp) {
                                // do not change zoom on center
                                _controller.moveAndRotate(l, _maxZoom.toDouble(), 0);// rotate to heading on center on track up
                              }
                              else {
                                _controller.moveAndRotate(l, _maxZoom.toDouble(), -p.heading);
                              }
                            },
                            child: const Text("Center"),
                          )))
                      )
                  )
              ),
              // First-start download, above Menu.
              Positioned(
                left: Constants.bottomMenuLeft,
                bottom: Constants.bottomPaddingSize(context) + Constants.bottomRowHeight + 4,
                child: const RegionDownloadBar(),
              ),
              // menus
              Positioned(
                  child: Align(
                      alignment: Alignment.bottomLeft,
                      child: Padding(
                          padding: EdgeInsets.fromLTRB(Constants.bottomMenuLeft, 0, 0, Constants.bottomPaddingSize(context)),
                          // same box height as the icon row on the right so the labels line up with the circle buttons
                          child: SizedBox(height: Constants.bottomRowHeight, child: Row(children:[
                            // menu
                            TextButton(
                              onPressed: () {
                                if(Storage().settings.shouldShowReview() && Constants.shouldShouldReview) {
                                  showDialog(context: context, builder: (BuildContext context) {
                                    return AlertDialog(
                                      title: const Text('Review AvareX?'),
                                      content: const Text("Hey Aviator! Loved using AvareX? We would love a quick review."),
                                      actions: <Widget>[
                                        TextButton(
                                          child: const Text('Yes'),
                                          onPressed: () {
                                            Navigator.of(context).pop();
                                            final InAppReview inAppReview = InAppReview.instance;
                                            inAppReview.openStoreListing(microsoftStoreId: Constants.microsoftId, appStoreId: Constants.appleId);
                                            Storage().settings.doneReview();
                                          },
                                        ),
                                        TextButton(
                                          child: const Text('Never'),
                                          onPressed: () {
                                            Navigator.of(context).pop();
                                            Storage().settings.doneReview();
                                          },
                                        ),
                                        TextButton(
                                          child: const Text('Later'),
                                          onPressed: () {
                                            Navigator.of(context).pop();
                                          },
                                        ),
                                      ],
                                    );
                                  });
                                }
                                else {
                                  Scaffold.of(context).openDrawer();
                                }
                              },
                              style: TextButton.styleFrom(
                                textStyle: const TextStyle(fontSize: Constants.bottomLabelSize),
                                minimumSize: const Size(Constants.bottomButtonWidth, Constants.bottomButtonHeight),
                                backgroundColor: Theme.of(context).scaffoldBackgroundColor.withValues(alpha: 0.7),
                                side: Constants.buttonSide(context),
                              ),
                              child: const Text("Menu"),
                            ),
                          ]))
                      )
                  )
              ),

              // altitude slider, centered above the Layers button
              if(showAltitudeSlider)
                Positioned(
                  right: 0,
                  bottom: Constants.bottomPaddingSize(context) + Constants.bottomRowHeight + 8,
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    // current weather altitude
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: Constants.buttonDecoration(context, Theme.of(context).cardColor.withValues(alpha: 0.8), radius: 12),
                      child: Text(Storage.weatherAltitudeLabel(Storage().weatherAltitude), style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface)),
                    ),
                    RotatedBox(quarterTurns: -1, child:
                      SizedBox(width: 192, height: 64, child:
                        SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            // Indicator grows with the altitude label.
                            valueIndicatorShape: const RectangularSliderValueIndicatorShape(),
                            valueIndicatorColor: Theme.of(context).colorScheme.primary,
                            valueIndicatorTextStyle: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context).colorScheme.onPrimary,
                            ),
                          ),
                          child: Slider(
                            label: Storage.weatherAltitudeLabel(Storage().weatherAltitude),
                            max: 30000,
                            min: 0,
                            divisions: 30,
                            value: Storage().weatherAltitude.toDouble(),
                            onChanged: (double value) {
                              setState(() {
                                Storage().weatherAltitude = value.toInt();
                              });
                            },
                          ),
                        ),
                      ),
                    ),
                  ]),
                ),

              Positioned(
                  child: Align(
                      alignment: Alignment.bottomRight,
                      child: Padding(
                          padding: EdgeInsets.fromLTRB(0, 0, Constants.bottomRightInset, Constants.bottomPaddingSize(context)),
                          child: SingleChildScrollView(scrollDirection: Axis.horizontal, child:
                              Row(mainAxisAlignment: MainAxisAlignment.end,
                                children:[
                                  IconButton(
                                      tooltip: "Map settings",
                                      padding: const EdgeInsets.all(Constants.bottomIconPadding),
                                      icon: _circleButton(Icons.settings),
                                      onPressed: () => _showSettingSelector(context)),

                                  IconButton(
                                    tooltip: "Select the chart type",
                                    padding: const EdgeInsets.all(Constants.bottomIconPadding),
                                      icon: _circleButton(Icons.map),
                                    onPressed: () => _showChartSelector(context),
                                  ),

                                  IconButton(
                                    tooltip: "Select the layers to show on the Map screen",
                                    padding: const EdgeInsets.all(Constants.bottomIconPadding),
                                      icon: _circleButton(Icons.layers),
                                    onPressed: () => _showLayerSelector(context),
                                  ),
                                ]
                              ),
                          )
                      )
                  )
              ),
            ]
        )
    );
  }

  // Radar loop position: UTC time of the first and last frame with one bar segment
  // per frame, the frame on screen highlighted and the earlier ones filled.
  Widget _radarTimeline(int frame) {
    // about 28px tall so it sits above the instruments
    final DateTime now = DateTime.now().toUtc();
    final int last = _mesonets.length - 1;
    String time(int f) {
      final DateTime t = now.subtract(Duration(minutes: (last - f) * 10));
      return "${t.hour.toString().padLeft(2, "0")}:${t.minute.toString().padLeft(2, "0")}Z";
    }
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final TextStyle small = TextStyle(fontSize: 12, color: scheme.onSurface);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: Constants.buttonDecoration(context, Theme.of(context).cardColor.withValues(alpha: 0.8), radius: 12),
      // Scale the bars and times down together when the row is wider than the map.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(time(0), style: small),
          const SizedBox(width: 6),
          for (int f = 0; f <= last; f++)
            Container(
              width: 20,
              height: f == frame ? 8 : 5,
              margin: const EdgeInsets.symmetric(horizontal: 1.5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                color: f == frame ? scheme.primary : (f < frame ? scheme.primary.withValues(alpha: 0.45) : scheme.onSurface.withValues(alpha: 0.2)),
              ),
            ),
          const SizedBox(width: 6),
          Text(time(last), style: small),
        ]),
      ),
    );
  }

  // outlined round icon for the bottom right buttons
  Widget _circleButton(IconData icon) {
    return Container(
      width: Constants.bottomIconCircle,
      height: Constants.bottomIconCircle,
      decoration: Constants.buttonDecoration(context, Theme.of(context).scaffoldBackgroundColor.withValues(alpha: 0.7)),
      child: Icon(icon, color: Theme.of(context).colorScheme.onSurface),
    );
  }

  List<_MapSetting> _buildSettings() {
    final bool alerts = Storage().settings.isAudibleAlertsEnabled();
    final bool measuring = _ruler.isMeasuring();
    final bool rubberBanding = Storage().settings.isRubberBanding();
    final bool invertColors = Storage().settings.isInvertColors();
    final bool day = Storage().settings.isLightMode();
    final bool imperial = Storage().settings.getUnits() == "Imperial";
    return [
      _MapSetting(
        icon: MdiIcons.mathCompass,
        label: measuring ? "Measure Distance On" : "Measure Distance Off",
        isOn: measuring,
        onTap: () {
          setState(() {
            _ruler.init();
            if (!measuring) {
              _ruler.startMeasure();
            }
          });
        },
      ),
      _MapSetting(
        icon: MdiIcons.arrowDecisionOutline,
        label: rubberBanding ? "Rubber Banding On" : "Rubber Banding Off",
        isOn: rubberBanding,
        onTap: () {
          setState(() {
            Storage().settings.setRubberBanding(!rubberBanding);
          });
        },
      ),
      _MapSetting(
        icon: alerts ? Icons.volume_up : Icons.volume_off,
        label: alerts ? "Audible Alerts On" : "Audible Alerts Off",
        isOn: alerts,
        onTap: () {
          setState(() {
            Storage().settings.setAudibleAlertsEnabled(!alerts);
          });
        },
      ),
      _MapSetting(
        icon: _northUp ? MdiIcons.navigation : MdiIcons.arrowUpThinCircleOutline,
        label: _northUp ? "North Up" : "Track Up",
        isOn: !_northUp,
        onTap: () {
          Storage().toggleNorthUp();
        },
      ),
      _MapSetting(
        icon: Icons.invert_colors,
        label: invertColors ? "Night Charts On" : "Night Charts Off",
        isOn: invertColors,
        onTap: () {
          setState(() {
            Storage().settings.setInvertColors(!invertColors);
          });
        },
      ),
      _MapSetting(
        icon: day ? Icons.light_mode : Icons.dark_mode,
        label: day ? "Light Theme" : "Dark Theme",
        isOn: day,
        onTap: () {
          final bool light = !day;
          Storage().settings.setLightMode(light);
          Storage().themeNotifier.value = light ? ThemeData.light() : ThemeData.dark();
          setState(() {});
        },
      ),
      _MapSetting(
        icon: Icons.straighten,
        label: imperial ? "Statute Miles / MPH" : "Nautical Miles / Knots",
        isOn: imperial,
        onTap: () {
          Storage().settings.setUnits(imperial ? "Maritime" : "Imperial");
          Storage().units = UnitConversion(Storage().settings.getUnits());
          setState(() {});
        },
      ),
    ];
  }

  void refresh() {
    if (!mounted) {
      return;
    }
    setState(() {
      _layers
        ..clear()
        ..addAll(Storage().settings.getLayers());
      _layersOpacity
        ..clear()
        ..addAll(Storage().settings.getLayersOpacity());
      _weatherProducts
        ..clear()
        ..addAll(Storage().settings.getWeatherProducts());
      _weatherProductsOpacity
        ..clear()
        ..addAll(Storage().settings.getWeatherProductsOpacity());
      _type = Storage().settings.getChartType();
      _maxZoom = ChartCategory.chartTypeToZoom(_type);
      _profileGeneration++;
    });
    Storage().trafficCache.changeArea(Storage().settings.getTrafficPuckSize());
  }

  void _showSettingSelector(BuildContext context) {
    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        barrierDismissible: true,
        barrierColor: Colors.black26,
        pageBuilder: (_, __, ___) => _SettingSelectorOverlay(
          buildSettings: _buildSettings,
          onProfileApplied: refresh,
        ),
      ),
    );
  }

  IconData _getChartIcon(String chartType) {
    if (chartType.contains("Sectional")) return MdiIcons.mapOutline;
    if (chartType.contains("IFR Low")) return MdiIcons.airplaneLanding;
    if (chartType.contains("IFR High")) return MdiIcons.airplane;
    if (chartType.contains("IFR Area")) return MdiIcons.mapMarkerRadius;
    if (chartType.contains("Helicopter")) return MdiIcons.helicopter;
    if (chartType.contains("TAC")) return MdiIcons.cityVariantOutline;
    if (chartType.contains("Flyway")) return MdiIcons.roadVariant;
    if (chartType.contains("Caribbean")) return MdiIcons.island;
    if (chartType.contains("Atlantic")) return MdiIcons.waves;
    if (chartType.contains("Pacific")) return MdiIcons.waves;
    return Icons.map;
  }

  void _showChartSelector(BuildContext context) {
    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        barrierDismissible: true,
        barrierColor: Colors.black26,
        pageBuilder: (context, _, __) => _ChartSelectorOverlay(
          charts: _charts,
          currentType: _type,
          getChartIcon: _getChartIcon,
          onSelect: (chart) {
            setState(() {
              _type = chart;
              Storage().settings.setChartType(chart);
            });
          },
        ),
      ),
    );
  }

  static const Set<String> _adsbWeatherProducts = {
    "ADS-B Radar",
    "ADS-B Cloud Tops",
    "ADS-B Icing",
    "ADS-B Turbulence",
    "ADS-B Lightning",
  };

  double _weatherProductOpacity(String name) {
    final int index = _weatherProducts.indexOf(name);
    if (index < 0 || index >= _weatherProductsOpacity.length) {
      return 0;
    }
    return _weatherProductsOpacity[index];
  }

  bool _weatherProductOn(String name) => _weatherProductOpacity(name) > 0;

  IconData _weatherProductIcon(String name) {
    if (_adsbWeatherProducts.contains(name)) {
      return Icons.settings_input_antenna;
    }
    switch (name) {
      case "Radar":
        return MdiIcons.radar;
      case "Ceiling":
        return MdiIcons.weatherCloudy;
      case "Wind Vectors":
        return MdiIcons.weatherWindy;
      default:
        return Icons.language;
    }
  }

  IconData _getLayerIcon(String layer) {
    switch (layer) {
      case "Chart": return Icons.map;
      case "Topo": return MdiIcons.terrain;
      case "Vector Map": return MdiIcons.vectorPolyline;
      case "Radar": return MdiIcons.radar;
      case "Weather": return Icons.cloud;
      case "TFR": return MdiIcons.clockAlert;
      case "Game TFR": return MdiIcons.stadium;
      case "Cameras": return Icons.videocam;
      case "Traffic": return MdiIcons.airplaneTakeoff;
      case "Nav": return MdiIcons.navigation;
      case "Plate": return MdiIcons.fileDocument;
      case "PFD": return MdiIcons.airplaneCog;
      case "Instruments": return Icons.speed;
      case "Tracks": return MdiIcons.mapMarkerPath;
      case "Circles": return MdiIcons.circleDouble;
      case "Tape": return MdiIcons.ruler;
      case "Obstacles": return MdiIcons.alertBox;
      case "GeoJSON": return MdiIcons.mapMarkerMultiple;
      case "CAP Grid": return MdiIcons.grid;
      case "Elevation": return MdiIcons.elevator;
      case "Ceiling": return MdiIcons.weatherCloudy;
      case "Wind Vectors": return MdiIcons.weatherWindy;
      default: return Icons.layers;
    }
  }

  void _showLayerSelector(BuildContext context) {
    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        barrierDismissible: true,
        barrierColor: Colors.black26,
        pageBuilder: (context, _, __) => _LayerSelectorOverlay(
          layers: _layers,
          layersOpacity: _layersOpacity,
          getLayerIcon: _getLayerIcon,
          weatherProducts: _weatherProducts,
          weatherProductsOpacity: _weatherProductsOpacity,
          getProductIcon: _weatherProductIcon,
          onProductChange: (index, value) {
            setState(() {
              _weatherProductsOpacity[index] = value;
            });
            Storage().settings.setWeatherProductsOpacity(_weatherProductsOpacity);
          },
          trafficPuckSize: Storage().settings.getTrafficPuckSize(),
          onTrafficPuckChange: (size) {
            setState(() {
              Storage().settings.setTrafficPuckSize(size);
            });
            Storage().trafficCache.changeArea(size);
          },
          onLayerChange: (index, value) {
            double last = _layersOpacity[index];
            if (_layers[index] == "Tracks") {
              if (value == 0 && last > 0) {
                Storage().settings.setDocumentPage(DocumentsScreen.userDocuments);
                Storage().tracks.saveKml().then((status) {
                  Storage().tracks = GpsRecorder();
                  if (status != null) {
                    if(context.mounted) {
                      Toast.showToast(
                          context, "Track saved to Documents as $status.",
                          const Icon(Icons.info, color: Colors.black), 3);
                    }
                  } else {
                    if(context.mounted) {
                      Toast.showToast(
                          context, "Unable to save tracks due to error.",
                          const Icon(Icons.info, color: Colors.black), 3);
                    }
                  }
                });
              }
            }
            setState(() {
              _layersOpacity[index] = value;
            });
            Storage().settings.setLayersOpacity(_layersOpacity);
          },
        ),
      ),
    );
  }

  List<Widget> _holdLayers() {
    final Listenable listen = Listenable.merge([
      Storage().holdChange,
      Storage().gpsChange,
    ]);
    HoldShape? shape() {
      final HoldPattern? hold = Storage().hold;
      if (hold == null) {
        return null;
      }
      return buildHoldShape(
        hold: hold,
        aircraft: Gps.toLatLng(Storage().position),
        variation: Storage().area.variation,
      );
    }

    return [
      IgnorePointer(child: AnimatedBuilder(
        animation: listen,
        builder: (context, _) {
          final HoldShape? drawn = shape();
          if (drawn == null) {
            return const PolylineLayer<Never>(polylines: []);
          }
          final List<Polyline<Never>> lines = [
            Polyline<Never>(
              points: drawn.pattern,
              strokeWidth: 4,
              color: Constants.holdPatternColor,
              borderStrokeWidth: 2,
              borderColor: Constants.planBorderColor,
              strokeCap: StrokeCap.round,
            ),
          ];
          if (drawn.entry.length >= 2) {
            lines.add(Polyline<Never>(
              points: drawn.entry,
              strokeWidth: 4,
              color: Constants.holdEntryColor,
              borderStrokeWidth: 2,
              borderColor: Constants.planBorderColor,
              strokeCap: StrokeCap.round,
            ));
          }
          return PolylineLayer<Never>(polylines: lines);
        },
      )),
      IgnorePointer(child: AnimatedBuilder(
        animation: listen,
        builder: (context, _) {
          final HoldPattern? hold = Storage().hold;
          final HoldShape? drawn = shape();
          if (hold == null || drawn == null) {
            return const MarkerLayer(markers: []);
          }
          return MarkerLayer(
            markers: [
              Marker(
                point: drawn.entryPoint,
                width: 16,
                height: 16,
                alignment: Alignment.center,
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Constants.holdEntryColor,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
              ),
              for (final HoldArrow arrow in drawn.turnArrows)
                _holdArrow(arrow, Colors.white),
              for (final HoldArrow arrow in drawn.entryArrows)
                _holdArrow(arrow, Colors.white),
            ],
          );
        },
      )),
    ];
  }

  Marker _holdArrow(HoldArrow arrow, Color color) {
    return Marker(
      point: arrow.at,
      width: 22,
      height: 22,
      alignment: Alignment.center,
      child: Transform.rotate(
        angle: arrow.trueCourse * pi / 180,
        child: Icon(
          Icons.arrow_upward,
          size: 18,
          color: color,
          shadows: const [Shadow(color: Colors.black, blurRadius: 2)],
        ),
      ),
    );
  }

  // set it in settings so map can show it
  static void showOnMap(LatLng coordinate) {
    final double zoom = ChartCategory.chartTypeToZoom(Storage().settings.getChartType()).toDouble();
    Storage().settings.setCenterLongitude(coordinate.longitude);
    Storage().settings.setCenterLatitude(coordinate.latitude);
    Storage().settings.setZoom(zoom);
    try {
      _active?._controller.move(coordinate, zoom);
    }
    catch (e) {
      // map is not ready; the saved center is used next time it is built
    }
  }
}

/// Plus-sign drawn at each nearby place while rubber banding.
class _RubberBandCrossPainter extends CustomPainter {
  const _RubberBandCrossPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final Paint outline = Paint()
      ..color = Colors.white
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    final Paint mark = Paint()
      ..color = Colors.black
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    final double cx = size.width / 2;
    final double cy = size.height / 2;
    const double arm = 14;
    for (final Paint paint in [outline, mark]) {
      canvas.drawLine(Offset(cx - arm, cy), Offset(cx + arm, cy), paint);
      canvas.drawLine(Offset(cx, cy - arm), Offset(cx, cy + arm), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class Plane extends CustomPainter {
  final ui.Image? image;

  Plane(this.image);

  final _paintCenter = Paint()
    ..style = PaintingStyle.fill
    ..strokeWidth = 6
    ..strokeCap = StrokeCap.square
    ..color = Constants.planeColor;

  @override
  void paint(Canvas canvas, Size size) {
    final ui.Image? img = image;
    if (img == null) {
      return;
    }
    paintImage(canvas: canvas, rect:
      Rect.fromLTWH(0, size.height / 2 - size.width / 2, size.width, size.width), image: img);
    _paintCenter.shader = ui.Gradient.linear(Offset(size.width / 2, size.height / 2 - size.width * 3 / 4), Offset(size.width / 2, 0), [Colors.red, Colors.white]);
    canvas.drawLine(Offset(size.width / 2, size.height / 2 - size.width * 3 / 4), Offset(size.width / 2, 0), _paintCenter);
    _paintCenter.shader = null;
  }

  @override
  bool shouldRepaint(Plane oldDelegate) => !identical(oldDelegate.image, image);
}

// for scale measurement
class Ruler {

  List<Destination> _points = [];
  bool _measuring = false;
  final change = ValueNotifier<int>(0);
  final GeoCalculations geo = GeoCalculations();

  void init() {
    _points = [];
    _measuring = false;
    change.value++;
  }

  void setPoint(LatLng position) {
    if(!_measuring) {
      return;
    }

    _points.add(Destination.fromLatLng(position));
    change.value++;
  }

  List<LatLng> getPoints() {
    return _points.map((e) => e.coordinate).toList();
  }

  List<(int, int)> getDistanceBearing() {
    List<(int, int)> ret = [];
    if(_points.length < 2) {
      return ret;
    }
    for(int i = 0; i < _points.length - 1; i++) {
      double variation = _points[i].geoVariation?? 0;
      double bearing = GeoCalculations.getMagneticHeading(geo.calculateBearing(_points[i].coordinate, _points[i + 1].coordinate), variation);
      double distance = geo.calculateDistance(_points[i].coordinate, _points[i + 1].coordinate);
      ret.add((distance.round(), bearing.round()));
    }

    return ret;
  }

  Color color() {
    if(_measuring) {
      return Colors.red;
    }
    return Colors.white;
  }

  void startMeasure() {
    _measuring = true;
  }

  bool isMeasuring() {
    return _measuring;
  }

}

class MapNetworkTileProvider extends TileProvider {
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) {
    String url = getTileUrl(coordinates, options);
    return CachedNetworkImageProvider(url, cacheManager: FileCacheManager().mapCacheManager);
  }
}

// custom tile provider
class ChartTileProvider extends TileProvider {
  static const AssetImage assetImage = AssetImage("assets/images/512.png");

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) {
    // get rid of annoying tile name error problem by providing a transparent tile
    File f = File(getTileUrl(coordinates, options));
    if(f.existsSync()) {
      // get rid of annoying tile name error problem by providing a transparent tile
      return FileImage(f);
    }

    // get file to download message in tile missing
    String name = Chart.getChartRegion(coordinates.x, coordinates.y, coordinates.z);
    if(name.isEmpty) {
      return assetImage;
    }
    return AssetImage("assets/images/dl_$name.png");
  }
}

class _MapSetting {
  final IconData icon;
  final String label;
  final bool isOn;
  final VoidCallback onTap;

  const _MapSetting({
    required this.icon,
    required this.label,
    required this.isOn,
    required this.onTap,
  });
}

class _SettingSelectorOverlay extends StatefulWidget {
  final List<_MapSetting> Function() buildSettings;
  final VoidCallback onProfileApplied;

  const _SettingSelectorOverlay({required this.buildSettings, required this.onProfileApplied});

  @override
  State<_SettingSelectorOverlay> createState() => _SettingSelectorOverlayState();
}

class _SettingSelectorOverlayState extends State<_SettingSelectorOverlay> {

  @override
  Widget build(BuildContext context) {
    final List<_MapSetting> settings = widget.buildSettings();
    return Align(
      alignment: Alignment.centerRight,
      child: Padding(
        padding: EdgeInsets.only(
          right: 8,
          top: Constants.screenHeightForInstruments(context) + 50,
          bottom: Constants.bottomPaddingSize(context) + 60,
        ),
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: 280,
            constraints: BoxConstraints(
              maxHeight: Constants.screenHeight(context) * 0.6,
            ),
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor.withAlpha(240),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(50),
                  blurRadius: 12,
                  offset: const Offset(-2, 2),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer.withAlpha(100),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.settings, size: 24, color: Theme.of(context).colorScheme.primary),
                      const SizedBox(width: 12),
                      Text(
                        "Map Settings",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Icon(Icons.close, size: 24, color: Theme.of(context).colorScheme.outline),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    shrinkWrap: true,
                    itemCount: settings.length + 1,
                    itemBuilder: (context, index) {
                      // profiles first, then a divider, then the settings
                      if (index == 0) {
                        return ProfileToolsList(onApplied: widget.onProfileApplied);
                      }
                      final _MapSetting setting = settings[index - 1];
                      return InkWell(
                        onTap: () {
                          setting.onTap();
                          setState(() {}); // refresh the on/off state of the settings
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: setting.isOn
                                ? Theme.of(context).colorScheme.primaryContainer.withAlpha(150)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                setting.icon,
                                size: 24,
                                color: setting.isOn
                                    ? Theme.of(context).colorScheme.primary
                                    : Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  setting.label,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: setting.isOn ? FontWeight.w600 : FontWeight.normal,
                                    color: setting.isOn
                                        ? Theme.of(context).colorScheme.primary
                                        : Theme.of(context).colorScheme.onSurface,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ChartSelectorOverlay extends StatelessWidget {
  final List<String> charts;
  final String currentType;
  final IconData Function(String) getChartIcon;
  final void Function(String) onSelect;

  const _ChartSelectorOverlay({
    required this.charts,
    required this.currentType,
    required this.getChartIcon,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: Padding(
        padding: EdgeInsets.only(
          right: 8,
          top: Constants.screenHeightForInstruments(context) + 50,
          bottom: Constants.bottomPaddingSize(context) + 60,
        ),
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: 280,
            constraints: BoxConstraints(
              maxHeight: Constants.screenHeight(context) * 0.6,
            ),
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor.withAlpha(240),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(50),
                  blurRadius: 12,
                  offset: const Offset(-2, 2),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer.withAlpha(100),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.map, size: 24, color: Theme.of(context).colorScheme.primary),
                      const SizedBox(width: 12),
                      Text(
                        "Chart Type",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Icon(Icons.close, size: 24, color: Theme.of(context).colorScheme.outline),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    shrinkWrap: true,
                    itemCount: charts.length,
                    itemBuilder: (context, index) {
                      final isSelected = charts[index] == currentType;
                      return InkWell(
                        onTap: () {
                          onSelect(charts[index]);
                          Navigator.pop(context);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? Theme.of(context).colorScheme.primaryContainer.withAlpha(150)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                getChartIcon(charts[index]),
                                size: 24,
                                color: isSelected
                                    ? Theme.of(context).colorScheme.primary
                                    : Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  charts[index],
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                                    color: isSelected
                                        ? Theme.of(context).colorScheme.primary
                                        : Theme.of(context).colorScheme.onSurface,
                                  ),
                                ),
                              ),
                              if (isSelected)
                                Icon(
                                  Icons.check_circle,
                                  size: 22,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LayerSelectorOverlay extends StatefulWidget {
  final List<String> layers;
  final List<double> layersOpacity;
  final IconData Function(String) getLayerIcon;
  final void Function(int, double) onLayerChange;
  final List<String> weatherProducts;
  final List<double> weatherProductsOpacity;
  final IconData Function(String) getProductIcon;
  final void Function(int, double) onProductChange;
  final String trafficPuckSize;
  final void Function(String) onTrafficPuckChange;

  const _LayerSelectorOverlay({
    required this.layers,
    required this.layersOpacity,
    required this.getLayerIcon,
    required this.onLayerChange,
    required this.weatherProducts,
    required this.weatherProductsOpacity,
    required this.getProductIcon,
    required this.onProductChange,
    required this.trafficPuckSize,
    required this.onTrafficPuckChange,
  });

  @override
  State<_LayerSelectorOverlay> createState() => _LayerSelectorOverlayState();
}

class _LayerSelectorOverlayState extends State<_LayerSelectorOverlay> {
  late List<double> _localOpacity;
  late List<double> _localProductOpacity;
  late String _puck;

  // layers that are listed under a parent layer rather than on their own
  static const List<String> _weatherSubLayers = ["Radar", "Ceiling", "Wind Vectors"];
  static const List<String> _navSubLayers = ["Obstacles", "Tape", "Circles", "CAP Grid"];

  // traffic volume choices, shown under the Traffic layer
  static const Map<String, String> _puckSizes = {
    "S": "20 aircraft, 3000 ft, 10 NM",
    "M": "200 aircraft, 6000 ft, 50 NM",
    "L": "1000 aircraft, 30000 ft, 500 NM",
  };

  @override
  void initState() {
    super.initState();
    _localOpacity = List.from(widget.layersOpacity);
    _localProductOpacity = List.from(widget.weatherProductsOpacity);
    _puck = widget.trafficPuckSize;
  }

  // one icon / label / opacity slider line, used for layers and for the
  // weather products nested under the Weather layer
  Widget _opacityRow({
    required IconData icon,
    required String label,
    required double value,
    required void Function(double) onChanged,
    double indent = 0,
  }) {
    final bool isOn = value > 0;
    void toggle() => onChanged(isOn ? 0.0 : 1.0);
    return Padding(
      padding: EdgeInsets.only(left: 10 + indent, right: 10, top: 3, bottom: 3),
      child: Row(
        children: [
          GestureDetector(
            onTap: toggle,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isOn
                    ? Theme.of(context).colorScheme.primaryContainer
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                size: 22,
                color: isOn
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.outline,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: GestureDetector(
              onTap: toggle,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: isOn ? FontWeight.w600 : FontWeight.normal,
                  color: isOn
                      ? Theme.of(context).colorScheme.onSurface
                      : Theme.of(context).colorScheme.outline,
                ),
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: SliderTheme(
              data: SliderThemeData(
                trackHeight: 4,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                activeTrackColor: Theme.of(context).colorScheme.primary,
                inactiveTrackColor: Theme.of(context).colorScheme.outline.withAlpha(40),
                thumbColor: Theme.of(context).colorScheme.primary,
              ),
              child: Slider(
                min: 0,
                max: 1,
                divisions: 4,
                value: value,
                onChanged: onChanged,
              ),
            ),
          ),
          SizedBox(
            width: 40,
            child: Text(
              "${(value * 100).round()}%",
              style: TextStyle(
                fontSize: 14,
                color: Theme.of(context).colorScheme.outline,
              ),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  // traffic volume S / M / L, nested under the Traffic layer
  Widget _trafficVolumeRow(double indent) {
    return Padding(
      padding: EdgeInsets.only(left: 10 + indent, right: 10, top: 3, bottom: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              "Volume",
              style: TextStyle(
                fontSize: 15,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          for (final MapEntry<String, String> size in _puckSizes.entries)
            Tooltip(
              message: "${size.key}: ${size.value}",
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    _puck = size.key;
                  });
                  widget.onTrafficPuckChange(size.key);
                },
                child: Container(
                  width: 38,
                  margin: const EdgeInsets.only(left: 6),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: _puck == size.key
                        ? Theme.of(context).colorScheme.primaryContainer
                        : Colors.transparent,
                    border: Border.all(
                      color: _puck == size.key
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context).colorScheme.outline.withAlpha(80),
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    size.key,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: _puck == size.key ? FontWeight.w700 : FontWeight.normal,
                      color: _puck == size.key
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context).colorScheme.outline,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: Padding(
        padding: EdgeInsets.only(
          right: 8,
          top: Constants.screenHeightForInstruments(context) + 50,
          bottom: Constants.bottomPaddingSize(context) + 60,
        ),
        child: Material(
          color: Colors.transparent,
          child: Container(
            // wider than the other overlays to fit the indented sub-lists
            width: (Constants.screenWidth(context) - 24).clamp(0.0, 380.0),
            constraints: BoxConstraints(
              maxHeight: Constants.screenHeight(context) * 0.7,
            ),
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor.withAlpha(240),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(50),
                  blurRadius: 12,
                  offset: const Offset(-2, 2),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer.withAlpha(100),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.layers, size: 24, color: Theme.of(context).colorScheme.primary),
                      const SizedBox(width: 12),
                      Text(
                        "Map Layers",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Icon(Icons.close, size: 24, color: Theme.of(context).colorScheme.outline),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: Builder(
                    builder: (context) {
                      final List<Widget> rows = [];
                      for (int i = 0; i < widget.layers.length; i++) {
                        final String name = widget.layers[i];
                        // these are listed indented under their parent layer instead
                        if (_weatherSubLayers.contains(name) || _navSubLayers.contains(name)) {
                          continue;
                        }
                        final int index = i;
                        rows.add(_opacityRow(
                          icon: widget.getLayerIcon(name),
                          label: name,
                          value: _localOpacity[index],
                          onChanged: (value) {
                            setState(() {
                              _localOpacity[index] = value;
                            });
                            widget.onLayerChange(index, value);
                          },
                        ));
                        if (name == "Weather" && _localOpacity[index] > 0) {
                          for (int p = 0; p < widget.weatherProducts.length && p < _localProductOpacity.length; p++) {
                            final int productIndex = p;
                            rows.add(_opacityRow(
                              icon: widget.getProductIcon(widget.weatherProducts[p]),
                              label: widget.weatherProducts[p],
                              value: _localProductOpacity[productIndex],
                              indent: 26,
                              onChanged: (value) {
                                setState(() {
                                  _localProductOpacity[productIndex] = value;
                                });
                                widget.onProductChange(productIndex, value);
                              },
                            ));
                          }
                        }
                        if (name == "Traffic" && _localOpacity[index] > 0) {
                          rows.add(_trafficVolumeRow(26));
                        }
                        if (name == "Instruments" && _localOpacity[index] > 0) {
                          rows.add(const InstrumentLayerControls());
                        }
                        if (name == "Nav" && _localOpacity[index] > 0) {
                          for (final String subName in _navSubLayers) {
                            final int subIndex = widget.layers.indexOf(subName);
                            if (subIndex < 0) {
                              continue;
                            }
                            rows.add(_opacityRow(
                              icon: widget.getLayerIcon(subName),
                              label: subName,
                              value: _localOpacity[subIndex],
                              indent: 26,
                              onChanged: (value) {
                                setState(() {
                                  _localOpacity[subIndex] = value;
                                });
                                widget.onLayerChange(subIndex, value);
                              },
                            ));
                          }
                        }
                      }
                      return ListView(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        shrinkWrap: true,
                        children: rows,
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
