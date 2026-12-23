import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:avaremp/utils/app_log.dart';
import 'package:avaremp/data/main_database_helper.dart';
import 'package:avaremp/data/weather_database_helper.dart';
import 'package:avaremp/destination/destination.dart';
import 'package:avaremp/utils/geo_calculations.dart';
import 'package:avaremp/storage.dart';
import 'package:avaremp/weather/weather_cache.dart';
import 'package:avaremp/weather/gfa_winds.dart';
import 'package:avaremp/weather/winds_aloft.dart';
import 'package:latlong2/latlong.dart';

import 'metar.dart';
import 'weather.dart';

enum _WindsAloftProduct {
  conUsLow06H,
  alaskaLow06H,
  hawaiiLow06H,
  pacificLow06H,
  conUsLow12H,
  alaskaLow12H,
  hawaiiLow12H,
  pacificLow12H,
  conUsLow24H,
  alaskaLow24H,
  hawaiiLow24H,
  pacificLow24H,
}

class WindsCache extends WeatherCache {

  WindsCache(super.urls, super.dbCall);

  static (double?, double?) getWindsAt(LatLng coordinate, double altitude, int fore) {
    double? ws;
    double? wd;
    String foreString = fore.toString().padLeft(2, "0"); // stations has fore in the name
    String? station = WindsCache.locateNearestStation(coordinate);
    var ww = Storage().winds.get("$station${foreString}H");
    (wd, ws) = WindsCache.getWindAtAltitude(altitude, ww == null ? null : ww as WindsAloft);
    return (wd, ws);
  }

  static String? getWindsAtAll(LatLng coordinate, int fore) {
    String foreString = fore.toString().padLeft(2, "0"); // stations has fore in the name
    String? station = WindsCache.locateNearestStation(coordinate);
    var ww = Storage().winds.get("$station${foreString}H");
    if(ww != null) {
      String winds = (ww as WindsAloft).toList().join("\n");
      return winds;
    }
    return null;
  }

  /// The forecast changes hourly at most, so do not refetch the winds more often than this.
  /// Entries stay valid this long.
  static const int _refreshMin = 30;

  /// The GFA model run held for each forecast hour, so an unchanged run is not downloaded again.
  final Map<int, String> _runs = {};

  @override
  Future<List<Uint8List>> fetch() async {
    // fixed urls: the FD text feed that is still published (Pacific territories)
    final List<Uint8List> responses = await super.fetch();
    try {
      final List<(String, double, double)> stations = [
        for(final MapEntry<String, LatLng> e in _stationMap.entries) (e.key, e.value.latitude, e.value.longitude),
      ];
      responses.addAll(await GfaWinds.fetch(stations, Map<int, String>.of(_runs)));
    }
    catch(e) {
      AppLog.logMessage("WINDS: GFA download failed: $e");
    }
    return responses;
  }

  @override
  Future<void> parse(List<Uint8List> data, [String? argument]) async {
    if(data.isEmpty) {
      return;
    }

    List<WindsAloft> winds = [];
    final Set<String> stillCurrent = {}; // like "06H": the GFA run held is the newest

    for(Uint8List datum in data)
    {
      if(GfaWinds.isGfa(datum)) {
        _takeForecast(datum, winds, stillCurrent);
        continue;
      }
      String dataString;
      try {
        dataString = utf8.decode(datum);
      }
      catch(e) {
        Storage().setException("WINDS: unable to decode data.");
        continue;
      }

      List<String> lines = dataString.split('\n');

      bool start = false;
      // parse winds, first check if a new download is needed
      _WindsAloftProduct? p = _getWindsAloftProductType(lines);
      RegExp exp2 = RegExp("FT.*39000|FT.*18000|FT.*24000|.*9000    12000   18000.*"); //CWAO observations do not start with "FT"
      for (String line in lines) {
        line = line.trim();
        RegExpMatch? match = exp2.firstMatch(line);
        if(match != null) {
          start = true;
          continue;
        }
        if(!start) {
          continue;
        }

        // find fore in winds. Stations are suffixes with 06H 12H or 24H for 6 12 and 24 hour forecasts
        String fore = p.toString().substring(p.toString().length - 3);

        //Low altitude winds aloft parsing -- these cases can assume that no previous entry with the same station name exists
        if(p == _WindsAloftProduct.conUsLow06H || p == _WindsAloftProduct.alaskaLow06H || p == _WindsAloftProduct.conUsLow12H || p == _WindsAloftProduct.alaskaLow12H || p == _WindsAloftProduct.conUsLow24H || p == _WindsAloftProduct.alaskaLow24H) {
          if(line.length < 69) {
            continue; // too short to be valid
          }
          try {
            String station = line.substring(0, 3).trim();
            String k3 = line.substring(4, 8).trim();
            String k6 = line.substring(9, 16).trim();
            String k9 = line.substring(17, 24).trim();
            String k12 = line.substring(25, 32).trim();
            String k18 = line.substring(33, 40).trim();
            String k24 = line.substring(41, 48).trim();
            String k30 = line.substring(49, 55).trim();
            String k34 = line.substring(56, 62).trim();
            String k39 = line.substring(63, 69).trim();
            LatLng? coordinate = _stationMap[station];
            if(coordinate == null) {
              continue; // not recognized need this
            }
            WindsAloft w = WindsAloft("$station$fore",
                DateTime.now().toUtc().add(const Duration(minutes: _refreshMin)),
                DateTime.now().toUtc(),
                Weather.sourceInternet, "", k3, k6, k9, k12, k18, k24, k30, k34, k39);
            winds.add(w);
          }
          catch (e) {
            AppLog.logMessage("Error parsing low altitude winds aloft line: $line");
          }
        }
        else if(p == _WindsAloftProduct.pacificLow06H || p == _WindsAloftProduct.hawaiiLow06H || p == _WindsAloftProduct.pacificLow12H || p == _WindsAloftProduct.hawaiiLow12H || p == _WindsAloftProduct.pacificLow24H || p == _WindsAloftProduct.hawaiiLow24H) {
          if(line.length < 71) {
            continue; // too short to be valid
          }
          try {
            String station = line.substring(0, 3).trim();
            String k3 = line.substring(19, 23).trim();
            String k6 = line.substring(24, 31).trim();
            String k9 = line.substring(32, 39).trim();
            String k12 = line.substring(40, 47).trim();
            String k18 = line.substring(56, 63).trim();
            String k24 = line.substring(64, 71).trim();
            LatLng? coordinate = _stationMap[station];
            if(coordinate == null) {
              continue; // not recognized need this
            }
            WindsAloft w = WindsAloft("$station$fore",
                DateTime.now().toUtc().add(const Duration(minutes: _refreshMin)),
                DateTime.now().toUtc(),
                Weather.sourceInternet, "", k3, k6, k9, k12, k18, k24, '', '', '');
            winds.add(w);
          }
          catch (e) {
            AppLog.logMessage("Error parsing low altitude winds aloft line: $line");
          }
        }
      }
    }

    if(winds.isEmpty && stillCurrent.isEmpty) {
      return; // nothing usable came back, keep what is cached
    }

    // The table is replaced as a whole, so carry over stations that were not
    // refreshed this time (a forecast hour that failed to download). Of two
    // reports for a station the later one wins, and that is the GFA one.
    final Map<String, WindsAloft> merged = {for(final WindsAloft w in winds) w.station: w};
    final DateTime expires = DateTime.now().toUtc().add(const Duration(minutes: _refreshMin));
    for(Weather old in getAll()) {
      if(old is! WindsAloft || merged.containsKey(old.station)) {
        continue;
      }
      if(old.source == Weather.sourceInternet && stillCurrent.any((String fore) => old.station.endsWith(fore))) {
        merged[old.station] = WindsAloft(old.station, expires, old.received, old.source,
            old.w0k, old.w3k, old.w6k, old.w9k, old.w12k, old.w18k, old.w24k, old.w30k, old.w34k, old.w39k);
      }
      else {
        merged[old.station] = old;
      }
    }
    await _correctWindsWithMetar(merged.values.toList());
    await WeatherDatabaseHelper.db.addWindsAlofts(merged.values.toList());
  }

  /// Station winds from the GFA download, or word that the ones held are still the newest.
  void _takeForecast(Uint8List datum, List<WindsAloft> winds, Set<String> stillCurrent) {
    try {
      final Map<String, dynamic> json = jsonDecode(utf8.decode(datum)) as Map<String, dynamic>;
      final int fore = json["fore"] as int;
      final String foreKey = "${fore.toString().padLeft(2, "0")}H";
      if(json["gfa"] != 1) {
        stillCurrent.add(foreKey);
        return;
      }
      final DateTime now = DateTime.now().toUtc();
      final DateTime expires = now.add(const Duration(minutes: _refreshMin));
      final Map<String, dynamic> stations = json["s"] as Map<String, dynamic>;
      for(final MapEntry<String, dynamic> e in stations.entries) {
        final LatLng? coordinate = _stationMap[e.key];
        final List<String> k = (e.value as List<dynamic>).cast<String>();
        if(coordinate == null || k.length < 9) {
          continue;
        }
        winds.add(WindsAloft("${e.key}$foreKey", expires, now, Weather.sourceInternet,
            "", k[0], k[1], k[2], k[3], k[4], k[5], k[6], k[7], k[8]));
      }
      _runs[fore] = json["run"] as String;
    }
    catch(e) {
      AppLog.logMessage("WINDS: bad GFA winds: $e");
    }
  }

  static _WindsAloftProduct? _getWindsAloftProductType(List<String> lines) {
    //we need to include the issuing organization (KWNO/CWAO) because low/high Canada broadcasts are disambiguated by issuer
    //(other broadcasts are disambiguated by product number, e.g. FBUS31 (low) FBUS37 (high))
    RegExp conUsLowKey06H    = RegExp("FBUS31 KWNO.*");
    RegExp alaskaLowKey06H   = RegExp("FBAK31 KWNO.*");
    RegExp pacificLowKey06H  = RegExp("FBOC31 KWNO.*");
    RegExp hawaiiLowKey06H   = RegExp("FBHW31 KWNO.*");
    RegExp conUsLowKey12H    = RegExp("FBUS33 KWNO.*");
    RegExp alaskaLowKey12H   = RegExp("FBAK33 KWNO.*");
    RegExp pacificLowKey12H  = RegExp("FBOC33 KWNO.*");
    RegExp hawaiiLowKey12H   = RegExp("FBHW33 KWNO.*");
    RegExp conUsLowKey24H    = RegExp("FBUS35 KWNO.*");
    RegExp alaskaLowKey24H   = RegExp("FBAK35 KWNO.*");
    RegExp pacificLowKey24H  = RegExp("FBOC35 KWNO.*");
    RegExp hawaiiLowKey24H   = RegExp("FBHW35 KWNO.*");

    for (String line in lines) {
      try {
        line = line.trim();

        if (conUsLowKey06H.firstMatch(line) != null) {
          return _WindsAloftProduct.conUsLow06H;
        }
        else if (alaskaLowKey06H.firstMatch(line) != null) {
          return _WindsAloftProduct.alaskaLow06H;
        }
        else if (pacificLowKey06H.firstMatch(line) != null) {
          return _WindsAloftProduct.pacificLow06H;
        }
        else if (hawaiiLowKey06H.firstMatch(line) != null) {
          return _WindsAloftProduct.hawaiiLow06H;
        }

        else if (conUsLowKey12H.firstMatch(line) != null) {
          return _WindsAloftProduct.conUsLow12H;
        }
        else if (alaskaLowKey12H.firstMatch(line) != null) {
          return _WindsAloftProduct.alaskaLow12H;
        }
        else if (pacificLowKey12H.firstMatch(line) != null) {
          return _WindsAloftProduct.pacificLow12H;
        }
        else if (hawaiiLowKey12H.firstMatch(line) != null) {
          return _WindsAloftProduct.hawaiiLow12H;
        }

        else if (conUsLowKey24H.firstMatch(line) != null) {
          return _WindsAloftProduct.conUsLow24H;
        }
        else if (alaskaLowKey24H.firstMatch(line) != null) {
          return _WindsAloftProduct.alaskaLow24H;
        }
        else if (pacificLowKey24H.firstMatch(line) != null) {
          return _WindsAloftProduct.pacificLow24H;
        }
        else if (hawaiiLowKey24H.firstMatch(line) != null) {
          return _WindsAloftProduct.hawaiiLow24H;
        }

      }
      catch (e) {
        AppLog.logMessage("Error determining winds aloft product type from line: $line");
      }
    }
    return null;
  }

  static Map<int, List<MapEntry<String, LatLng>>>? _stationGrid;

  static int _stationCell(int latitudeCell, int longitudeCell) =>
      latitudeCell * 1000 + longitudeCell;

  static Map<int, List<MapEntry<String, LatLng>>> _stationsByCell() {
    final Map<int, List<MapEntry<String, LatLng>>>? grid = _stationGrid;
    if (grid != null) {
      return grid;
    }
    final Map<int, List<MapEntry<String, LatLng>>> built = {};
    for (final MapEntry<String, LatLng> entry in _stationMap.entries) {
      final int latitudeCell = entry.value.latitude.floor();
      final int longitudeCell = entry.value.longitude.floor();
      built
          .putIfAbsent(_stationCell(latitudeCell, longitudeCell), () => [])
          .add(entry);
    }
    return _stationGrid = built;
  }

  /// Nearest winds-aloft stations, closest first, inside [maxNm].
  static List<({String id, LatLng at})> stationsNear(LatLng location, {int count = 3, double maxNm = 350}) {
    final ranked = <({String id, LatLng at, double nm})>[];
    for (final MapEntry<String, LatLng> entry in _stationMap.entries) {
      final double nm = _nmApart(location, entry.value);
      if (nm <= maxNm) {
        ranked.add((id: entry.key, at: entry.value, nm: nm));
      }
    }
    ranked.sort((a, b) => a.nm.compareTo(b.nm));
    final int take = count < ranked.length ? count : ranked.length;
    return [
      for (int i = 0; i < take; i++) (id: ranked[i].id, at: ranked[i].at),
    ];
  }

  static double _nmApart(LatLng a, LatLng b) {
    final double cosLat = math.cos(((a.latitude + b.latitude) / 2) * math.pi / 180).abs().clamp(0.2, 1.0);
    final double east = (b.longitude - a.longitude) * 60.0 * cosLat;
    final double north = (b.latitude - a.latitude) * 60.0;
    return math.sqrt(east * east + north * north);
  }

  /// Nearest winds-aloft station. Cells are one degree. The square grows until
  /// the nearest station inside it is closer than the square's edge, so a
  /// station outside that square cannot be closer.
  static String? locateNearestStation(LatLng location) {
    final GeoCalculations geo = GeoCalculations();
    final Map<int, List<MapEntry<String, LatLng>>> grid = _stationsByCell();
    final int latitudeCell = location.latitude.floor();
    final int longitudeCell = location.longitude.floor();
    double distanceMin = double.maxFinite;
    String? station;
    for (int radius = 1; radius <= 40; radius++) {
      for (int dLat = -radius; dLat <= radius; dLat++) {
        for (int dLon = -radius; dLon <= radius; dLon++) {
          if (radius > 1 && dLat.abs() < radius && dLon.abs() < radius) {
            continue;
          }
          final List<MapEntry<String, LatLng>>? nearby =
              grid[_stationCell(latitudeCell + dLat, longitudeCell + dLon)];
          if (nearby == null) {
            continue;
          }
          for (final MapEntry<String, LatLng> entry in nearby) {
            final double distance = geo.calculateDistance(entry.value, location);
            if (distance < distanceMin) {
              distanceMin = distance;
              station = entry.key;
            }
          }
        }
      }
      // One degree of longitude is about 10 nm at 80° latitude.
      if (station != null && distanceMin <= radius * 10.0) {
        return station;
      }
    }
    return station;
  }

  // dir, speed
  static (double?, double?) getWindAtAltitude(double altitude, WindsAloft? w) {
    // find distance
    if(w == null) {
      return(null, null);
    }
    return(w.getWindAtAltitude(altitude));
  }

  static final Map<String, double> _metarElevation = {};

  /// Find the nearest METAR, then the nearest airport to that METAR, and correct
  /// the winds-aloft level nearest that airport elevation with the METAR wind.
  static Future<void> correctWithNearestMetar(WindsAloft w, LatLng coordinate) async {
    final Metar? metar = Storage().metar.getClosestMetar(coordinate);
    if (metar == null) {
      return;
    }
    final String wind = encodeMetarWind(metar);
    if (wind.isEmpty) {
      return;
    }
    final double? elevation = await elevationAtMetar(metar);
    if (elevation == null) {
      return;
    }
    w.correctWindAtElevation(wind, elevation);
  }

  /// Elevation of the nearest airport to the METAR coordinates.
  static Future<double?> elevationAtMetar(Metar metar) async {
    final double? cached = _metarElevation[metar.station];
    if (cached != null) {
      return cached;
    }
    final Destination? airport = await MainDatabaseHelper.db.findNearestAirport(metar.coordinate);
    if (airport?.elevation == null) {
      return null;
    }
    _metarElevation[metar.station] = airport!.elevation!;
    return airport.elevation;
  }

  Future<void> _correctWindsWithMetar(List<WindsAloft> winds) async {
    for (final WindsAloft w in winds) {
      if (w.station.length < 4) {
        continue;
      }
      final LatLng? coordinate = _stationMap[w.station.substring(0, w.station.length - 3)];
      if (coordinate != null) {
        await correctWithNearestMetar(w, coordinate);
      }
    }
  }

  static String encodeMetarWind(Metar metar) {
    String encoded = "";
    String? wd;
    String? ws;
    (wd, ws) = Metar.getWind(metar.text);
    if (wd != null && ws != null) {
      try {
        int wdInt = int.parse(wd) ~/ 10;
        int wsInt = int.parse(ws);
        if (metar.text.contains("MPS")) {
          wsInt = (wsInt * 1.94384).round();
        }
        if (wsInt > 99) {
          wsInt = 99;
        }
        encoded = wdInt.toString().padLeft(2, "0") + wsInt.toString().padLeft(2, "0");
      }
      catch (e) {
        AppLog.logMessage("Error parsing wind from metar: ${metar.text}");
      }
    }
    return encoded;
  }

  static const Map<String, LatLng> _stationMap = {
    // US Stations
    "BHM": LatLng(33.55, -86.73333333333333),
    "HSV": LatLng(34.55, -86.76666666666667),
    "MGM": LatLng(32.21666666666667, -86.31666666666666),
    "MOB": LatLng(30.683333333333334, -88.23333333333333),
    "ADK": LatLng(51.93333333333333, -176.41666666666666),
    "ADQ": LatLng(57.766666666666666, -152.58333333333334),
    "AKN": LatLng(58.733333333333334, -156.75),
    "ANC": LatLng(61.233333333333334, -149.55),
    "ANN": LatLng(55.05, -131.61666666666667),
    "BET": LatLng(60.583333333333336, -161.58333333333334),
    "BRW": LatLng(71.28333333333333, -156.51666666666668),
    "BTI": LatLng(70.16666666666667, -143.91666666666666),
    "BTT": LatLng(66.9, -151.5),
    "CDB": LatLng(55.18333333333333, -162.36666666666667),
    "CZF": LatLng(61.78333333333333, -166.03333333333333),
    "EHM": LatLng(58.65, -162.06666666666666),
    "FAI": LatLng(64.71666666666667, -148.18333333333334),
    "FYU": LatLng(66.58333333333333, -145.08333333333334),
    "GAL": LatLng(64.73333333333333, -156.93333333333334),
    "GKN": LatLng(62.15, -145.45),
    "HOM": LatLng(59.65, -151.48333333333332),
    "JNU": LatLng(58.43333333333333, -134.68333333333334),
    "LUR": LatLng(68.88333333333334, -166.11666666666667),
    "MCG": LatLng(62.81666666666667, -155.4),
    "MDO": LatLng(59.5, -146.3),
    "OME": LatLng(64.61666666666666, -165.08333333333334),
    "ORT": LatLng(63.06666666666667, -142.06666666666666),
    "OTZ": LatLng(66.65, -162.9),
    "SNP": LatLng(57.15, -170.61666666666667),
    "TKA": LatLng(62.31666666666667, -150.1),
    "UNK": LatLng(63.88333333333333, -160.8),
    "YAK": LatLng(59.61666666666667, -139.5),
    "IKO": LatLng(52.95, -168.85),
    "AFM": LatLng(67.1, -157.85),
    "5AB": LatLng(52.416666666666664, 176.0),
    "5AC": LatLng(52.0, -135.0),
    "5AD": LatLng(54.0, -145.0),
    "5AE": LatLng(55.0, -155.0),
    "5AF": LatLng(56.0, -137.0),
    "5AG": LatLng(58.0, -142.0),
    "FSM": LatLng(35.38333333333333, -94.26666666666667),
    "LIT": LatLng(34.666666666666664, -92.16666666666667),
    "PHX": LatLng(33.416666666666664, -111.88333333333334),
    "PRC": LatLng(34.7, -112.46666666666667),
    "TUS": LatLng(32.11666666666667, -110.81666666666666),
    "BIH": LatLng(37.36666666666667, -118.35),
    "BLH": LatLng(33.583333333333336, -114.75),
    "FAT": LatLng(36.88333333333333, -119.8),
    "FOT": LatLng(40.666666666666664, -124.23333333333333),
    "ONT": LatLng(34.05, -117.6),
    "RBL": LatLng(40.083333333333336, -122.23333333333333),
    "SAC": LatLng(38.43333333333333, -121.55),
    "SAN": LatLng(32.733333333333334, -117.18333333333334),
    "SBA": LatLng(34.5, -119.76666666666667),
    "SFO": LatLng(37.61666666666667, -122.36666666666666),
    "SIY": LatLng(41.78333333333333, -122.45),
    "WJF": LatLng(34.733333333333334, -118.21666666666667),
    "ALS": LatLng(37.333333333333336, -105.8),
    "DEN": LatLng(39.8, -104.88333333333334),
    "GJT": LatLng(39.05, -108.78333333333333),
    "PUB": LatLng(38.28333333333333, -104.41666666666667),
    "BDL": LatLng(41.93333333333333, -72.68333333333334),
    "EYW": LatLng(24.583333333333332, -81.8),
    "JAX": LatLng(30.433333333333334, -81.55),
    "MIA": LatLng(25.95, -80.45),
    "MLB": LatLng(28.1, -80.63333333333334),
    "PFN": LatLng(30.2, -85.66666666666667),
    "PIE": LatLng(27.9, -82.68333333333334),
    "TLH": LatLng(30.55, -84.36666666666666),
    "ATL": LatLng(33.61666666666667, -84.43333333333334),
    "CSG": LatLng(32.6, -85.01666666666667),
    "SAV": LatLng(32.15, -81.1),
    "ITO": LatLng(19.716666666666665, -155.05),
    "HNL": LatLng(21.316666666666666, -157.91666666666666),
    "LIH": LatLng(21.983333333333334, -159.33333333333334),
    "OGG": LatLng(20.9, -156.43333333333334),
    "BOI": LatLng(43.56666666666667, -116.23333333333333),
    "LWS": LatLng(46.36666666666667, -116.86666666666666),
    "PIH": LatLng(42.86666666666667, -112.65),
    "JOT": LatLng(41.53333333333333, -88.31666666666666),
    "SPI": LatLng(39.833333333333336, -89.66666666666667),
    "EVV": LatLng(38.03333333333333, -87.51666666666667),
    "FWA": LatLng(40.96666666666667, -85.18333333333334),
    "IND": LatLng(39.8, -86.36666666666666),
    "BRL": LatLng(40.71666666666667, -90.91666666666667),
    "DBQ": LatLng(42.4, -90.7),
    "DSM": LatLng(41.43333333333333, -93.63333333333334),
    "MCW": LatLng(43.083333333333336, -93.31666666666666),
    "GCK": LatLng(37.916666666666664, -100.71666666666667),
    "GLD": LatLng(39.38333333333333, -101.68333333333334),
    "ICT": LatLng(37.71666666666667, -97.45),
    "SLN": LatLng(38.86666666666667, -97.61666666666666),
    "LOU": LatLng(38.1, -85.56666666666666),
    "LCH": LatLng(30.133333333333333, -93.1),
    "MSY": LatLng(30.016666666666666, -90.16666666666667),
    "SHV": LatLng(32.766666666666666, -93.8),
    "BGR": LatLng(44.833333333333336, -68.86666666666666),
    "CAR": LatLng(46.86666666666667, -68.01666666666667),
    "PWM": LatLng(43.63333333333333, -70.3),
    "EMI": LatLng(39.483333333333334, -76.96666666666667),
    "ACK": LatLng(41.266666666666666, -70.01666666666667),
    "BOS": LatLng(42.35, -70.98333333333333),
    "ECK": LatLng(43.25, -82.71666666666667),
    "MKG": LatLng(43.166666666666664, -86.03333333333333),
    "MQT": LatLng(46.516666666666666, -87.58333333333333),
    "SSM": LatLng(46.4, -84.3),
    "TVC": LatLng(44.666666666666664, -85.53333333333333),
    "AXN": LatLng(45.95, -95.21666666666667),
    "DLH": LatLng(46.8, -92.2),
    "INL": LatLng(48.55, -93.4),
    "MSP": LatLng(45.13333333333333, -93.36666666666666),
    "CGI": LatLng(37.21666666666667, -89.56666666666666),
    "COU": LatLng(38.8, -92.21666666666667),
    "MKC": LatLng(39.266666666666666, -94.58333333333333),
    "SGF": LatLng(37.35, -93.33333333333333),
    "STL": LatLng(38.85, -90.46666666666667),
    "JAN": LatLng(32.5, -90.16666666666667),
    "BIL": LatLng(45.8, -108.61666666666666),
    "DLN": LatLng(45.233333333333334, -112.53333333333333),
    "GPI": LatLng(48.2, -114.16666666666667),
    "GGW": LatLng(48.2, -106.61666666666666),
    "GTF": LatLng(47.45, -111.4),
    "MLS": LatLng(46.36666666666667, -105.95),
    "HAT": LatLng(35.266666666666666, -75.55),
    "ILM": LatLng(34.35, -77.86666666666666),
    "RDU": LatLng(35.86666666666667, -78.78333333333333),
    "DIK": LatLng(46.85, -102.76666666666667),
    "GFK": LatLng(47.95, -97.18333333333334),
    "MOT": LatLng(48.25, -101.28333333333333),
    "BFF": LatLng(41.88333333333333, -103.46666666666667),
    "GRI": LatLng(40.983333333333334, -98.3),
    "OMA": LatLng(41.166666666666664, -95.73333333333333),
    "ONL": LatLng(42.46666666666667, -98.68333333333334),
    "BML": LatLng(44.63333333333333, -71.18333333333334),
    "ACY": LatLng(39.45, -74.56666666666666),
    "ABQ": LatLng(35.03333333333333, -106.8),
    "FMN": LatLng(36.733333333333334, -108.08333333333333),
    "ROW": LatLng(33.333333333333336, -104.61666666666666),
    "TCC": LatLng(35.166666666666664, -103.58333333333333),
    "ZUN": LatLng(34.95, -109.15),
    "BAM": LatLng(40.56666666666667, -116.91666666666667),
    "ELY": LatLng(39.28333333333333, -114.83333333333333),
    "LAS": LatLng(36.06666666666667, -115.15),
    "RNO": LatLng(39.516666666666666, -119.65),
    "ALB": LatLng(42.733333333333334, -73.8),
    "BUF": LatLng(42.916666666666664, -78.63333333333334),
    "JFK": LatLng(40.61666666666667, -73.76666666666667),
    "PLB": LatLng(44.8, -73.4),
    "SYR": LatLng(43.15, -76.2),
    "CLE": LatLng(41.35, -82.15),
    "CMH": LatLng(39.983333333333334, -82.91666666666667),
    "CVG": LatLng(39.0, -84.7),
    "GAG": LatLng(36.333333333333336, -99.86666666666666),
    "OKC": LatLng(35.4, -97.63333333333334),
    "TUL": LatLng(36.18333333333333, -95.78333333333333),
    "AST": LatLng(46.15, -123.86666666666666),
    "IMB": LatLng(44.63333333333333, -119.7),
    "LKV": LatLng(42.483333333333334, -120.5),
    "OTH": LatLng(43.4, -124.16666666666667),
    "PDX": LatLng(45.733333333333334, -122.58333333333333),
    "RDM": LatLng(44.25, -121.3),
    "AGC": LatLng(40.266666666666666, -80.03333333333333),
    "AVP": LatLng(41.266666666666666, -75.68333333333334),
    "PSB": LatLng(40.9, -77.98333333333333),
    "CAE": LatLng(33.85, -81.05),
    "CHS": LatLng(32.88333333333333, -80.03333333333333),
    "FLO": LatLng(34.21666666666667, -79.65),
    "GSP": LatLng(34.88333333333333, -82.21666666666667),
    "ABR": LatLng(45.416666666666664, -98.36666666666666),
    "FSD": LatLng(43.63333333333333, -96.76666666666667),
    "PIR": LatLng(44.38333333333333, -100.15),
    "RAP": LatLng(43.96666666666667, -103.0),
    "BNA": LatLng(36.11666666666667, -86.66666666666667),
    "MEM": LatLng(35.05, -89.96666666666667),
    "TRI": LatLng(36.46666666666667, -82.4),
    "TYS": LatLng(35.9, -83.88333333333334),
    "ABI": LatLng(32.46666666666667, -99.85),
    "AMA": LatLng(35.28333333333333, -101.63333333333334),
    "BRO": LatLng(25.916666666666668, -97.36666666666666),
    "CLL": LatLng(30.6, -96.41666666666667),
    "CRP": LatLng(27.9, -97.43333333333334),
    "DAL": LatLng(32.833333333333336, -96.85),
    "DRT": LatLng(29.366666666666667, -100.91666666666667),
    "ELP": LatLng(31.8, -106.26666666666667),
    "HOU": LatLng(29.633333333333333, -95.26666666666667),
    "INK": LatLng(31.866666666666667, -103.23333333333333),
    "LBB": LatLng(33.7, -101.9),
    "LRD": LatLng(27.466666666666665, -99.41666666666667),
    "MRF": LatLng(30.283333333333335, -103.61666666666666),
    "PSX": LatLng(28.75, -96.3),
    "SAT": LatLng(28.633333333333333, -98.45),
    "SPS": LatLng(33.983333333333334, -98.58333333333333),
    "BCE": LatLng(37.68333333333333, -112.3),
    "SLC": LatLng(40.85, -111.96666666666667),
    "ORF": LatLng(36.88333333333333, -76.2),
    "RIC": LatLng(37.5, -77.31666666666666),
    "ROA": LatLng(37.333333333333336, -80.06666666666666),
    "GEG": LatLng(47.55, -117.61666666666666),
    "SEA": LatLng(47.43333333333333, -122.3),
    "YKM": LatLng(46.56666666666667, -120.43333333333334),
    "GRB": LatLng(44.55, -88.18333333333334),
    "LSE": LatLng(43.86666666666667, -91.25),
    "CRW": LatLng(38.333333333333336, -81.76666666666667),
    "EKN": LatLng(38.9, -80.08333333333333),
    "CZI": LatLng(43.983333333333334, -106.43333333333334),
    "LND": LatLng(42.8, -108.71666666666667),
    "MBW": LatLng(41.833333333333336, -106.0),
    "RKS": LatLng(41.583333333333336, -109.0),
    "2XG": LatLng(30.333333333333332, -78.5),
    "T01": LatLng(28.5, -93.5),
    "T06": LatLng(28.5, -91.0),
    "T07": LatLng(28.5, -88.0),
    "4J3": LatLng(28.5, -85.0),
    "H51": LatLng(26.5, -95.0),
    "H52": LatLng(26.0, -89.5),
    "H61": LatLng(26.5, -84.0),
    "JON": LatLng(16.733333333333334, -169.53333333333333),
    "MDY": LatLng(28.2, -177.38333333333333),
    "PPG": LatLng(-14.333333333333334, -170.71666666666667),
    "AWK": LatLng(19.283333333333335, 166.65),
    "GRO": LatLng(14.183333333333334, 145.23333333333332),
    "GSN": LatLng(15.116666666666667, 145.73333333333332),
    "TNI": LatLng(15.0, 145.61666666666667),
    "GUM": LatLng(13.483333333333333, 144.8),
    "LNY": LatLng(20 + 47 / 60, -156 - 57 / 60),
    "KOA": LatLng(19 + 44 / 60, -156 - 3 / 60),
  };
}

