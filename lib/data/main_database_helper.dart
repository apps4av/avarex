import 'dart:async';
import 'package:avaremp/instruments/plate_profile_widget.dart';
import 'package:universal_io/io.dart';
import 'dart:math';
import 'package:avaremp/utils/app_log.dart';
import 'package:avaremp/utils/geo_calculations.dart';
import 'package:avaremp/storage.dart';
import 'package:latlong2/latlong.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import 'package:avaremp/destination/destination.dart';
import 'package:avaremp/place/saa.dart';

import 'db_general.dart';

class MainDatabaseHelper {
  MainDatabaseHelper._();

  static final MainDatabaseHelper _db = MainDatabaseHelper._();

  static MainDatabaseHelper get db => _db;
  static Database? _database;

  static const String _limit = "20"; // limit results

  // True while main.db is being replaced/removed on disk (DatabasesX
  // download/delete). Nobody may open the file during that time: a connection
  // opened on a half written database (or one that picks up the old database's
  // -wal/-journal file) is how main.db gets corrupted.
  static bool _replacing = false;
  static Future<Database>? _opening;
  static int _generation = 0; // bumped on every invalidateConnection()
  // Cached sqlite_master lookup for findNear. Remove with [_hasNearIndexes]
  // once every installed main.db has the lat/lon indexes.
  static bool? _nearIndexes;
  // Cached sqlite_master lookup for cifp. Remove with [_hasCifpIndex]
  // once every installed main.db has idx_cifp_loc.
  static bool? _cifpIndex;

  Future<Database?> get database async {
    if (_replacing) {
      return null; // callers already treat a null database as "no data"
    }
    final Database? existing = _database;
    if (existing != null) {
      return existing;
    }
    // Share one in-flight open so invalidateConnection() can wait for it.
    final int generation = _generation;
    final Future<Database> opening = _opening ??= _initDB();
    try {
      final Database db = await opening;
      if (_replacing || generation != _generation) {
        return null; // invalidated while opening; the connection was closed
      }
      _database = db;
      return db;
    }
    finally {
      if (identical(_opening, opening)) {
        _opening = null;
      }
    }
  }

  Future<Database> _initDB() async {
    Directory documentsDirectory = Directory(Storage().dataDir);
    String path = join(documentsDirectory.path, "main.db");
    return await openDatabase(path, onOpen: (db) {});
  }

  /// True when this main.db contains idx_airports_arp, idx_nav_arp, and
  /// idx_fix_arp (added in apps4av/data x/importother.sql).
  ///
  /// Temporary. Databases from before that cycle have no such indexes, and
  /// [findNear] falls back to the full-table query for them. When those files
  /// are gone, delete this method, [_nearIndexes], and both [_nearIndexes]
  /// clears in [invalidateConnection].
  static Future<bool> _hasNearIndexes(Database db) async {
    final bool? known = _nearIndexes;
    if (known != null) {
      return known;
    }
    final List<Map<String, Object?>> rows = await DbGeneral.query(db,
        "SELECT name FROM sqlite_master WHERE type = 'index' AND name IN ('idx_airports_arp', 'idx_nav_arp', 'idx_fix_arp')");
    final Set<String> names = {
      for (final Map<String, Object?> row in rows)
        if (row['name'] is String) row['name'] as String,
    };
    final bool ready = names.contains('idx_airports_arp') &&
        names.contains('idx_nav_arp') &&
        names.contains('idx_fix_arp');
    _nearIndexes = ready;
    return ready;
  }

  /// True when this main.db contains idx_cifp_loc on cifp(LocationID)
  /// (added in apps4av/data x/importother.sql).
  ///
  /// Temporary. Older files have no such index, and the cifp queries fall
  /// back to the old trim() query in the else branch. When those files are
  /// gone, delete this method, [_cifpIndex], both [_cifpIndex] clears in
  /// [invalidateConnection], and the else branch in findProcedures,
  /// findDestinations, findProcedure, and findProcedureProfile.
  static Future<bool> _hasCifpIndex(Database db) async {
    final bool? known = _cifpIndex;
    if (known != null) {
      return known;
    }
    final List<Map<String, Object?>> rows = await DbGeneral.query(db,
        "SELECT name FROM sqlite_master WHERE type = 'index' AND name = 'idx_cifp_loc'");
    final bool ready = rows.isNotEmpty;
    _cifpIndex = ready;
    return ready;
  }

  /// Search square in degrees. Longitude is widened by 1/cos(latitude) so each
  /// side covers about the same ground distance.
  (double, double, double, double) _nearBounds(LatLng point, double factor) {
    final double latRadius = sqrt(factor);
    double cosLat = cos(point.latitude * pi / 180.0).abs();
    if (cosLat < 0.01) {
      cosLat = 0.01;
    }
    final double lonRadius = latRadius / cosLat;
    return (
      point.latitude - latRadius,
      point.latitude + latRadius,
      point.longitude - lonRadius,
      point.longitude + lonRadius,
    );
  }

  /// Call before main.db is replaced or removed on disk. Closes the connection
  /// and keeps it closed (queries return no data) until [endReplace].
  static Future<void> beginReplace() async {
    _replacing = true;
    await invalidateConnection();
  }

  /// Call after main.db was replaced or removed; the next query reopens it.
  static Future<void> endReplace() async {
    await invalidateConnection();
    _replacing = false;
  }

  /// Close the cached connection after [main.db] was replaced or removed on disk
  /// (e.g. DatabasesX download/delete) so the next open uses the new file.
  static Future<void> invalidateConnection() async {
    _generation++;
    _nearIndexes = null; // remove with _hasNearIndexes
    _cifpIndex = null; // remove with _hasCifpIndex
    // an open that is still in flight would otherwise be cached afterwards
    final Future<Database>? opening = _opening;
    if (opening != null) {
      try {
        final Database db = await opening;
        await db.close();
      }
      catch (_) {}
      _opening = null;
    }
    final db = _database;
    _database = null;
    if (db != null) {
      try {
        await db.close();
      }
      catch (_) {}
    }
    // A check that finished while this connection was closing belongs to the
    // file just closed. Remove these clears with _hasNearIndexes and _hasCifpIndex.
    _nearIndexes = null;
    _cifpIndex = null;
  }

  Future<List<LatLng>> findObstacles(LatLng point, double altitude) async {
    final db = await database;
    if (db != null) {
      String qry = "select ARPLatitude, ARPLongitude, Height from obs where (Height > ${altitude - 200}) and (ARPLatitude > ${point.latitude - 0.4}) and (ARPLatitude < ${point.latitude + 0.4}) and (ARPLongitude > ${point.longitude - 0.4}) and (ARPLongitude < ${point.longitude + 0.4})";
      List<Map<String, Object?>> maps = await DbGeneral.query(db, qry);
      return List.generate(maps.length, (i) {
        return LatLng(maps[i]['ARPLatitude'] as double, maps[i]['ARPLongitude'] as double);
      });
    }
    return [];

  }

  Future<List<String>> findProcedures(String airportIdentifier) async {
    final db = await database;
    if (db != null) {
      // The LocationID query needs idx_cifp_loc. Until every installed main.db
      // has it, a file without the index uses the old query in the else branch.
      // Delete that branch, [_hasCifpIndex], [_cifpIndex], and the [_cifpIndex]
      // clears in [invalidateConnection] once those databases are gone. This
      // method then always runs the LocationID query.
      String qry;
      if (await _hasCifpIndex(db)) {
        qry = "select distinct LocationID, procedure, ifix from cifp where"
            " LocationID = '$airportIdentifier'";
      }
      else {
        // Old query for main.db files that predate idx_cifp_loc. Remove this
        // branch together with _hasCifpIndex.
        qry = "select distinct LocationID, procedure, ifix from cifp where"
            " trim(LocationID) = '$airportIdentifier'";
      }
      return DbGeneral.query(db, qry).then((maps) {
        return List.generate(maps.length, (i) {
          String id = (maps[i]['procedure'] as String).trim();
          String transition = (maps[i]['ifix'] as String).trim();
          return "$airportIdentifier.$id${transition.isEmpty ? '' : '.'}$transition"; // transition is optional
        });
      });
    }
    return Future.value([]);
  }

  // Use exact = true for exact match, otherwise for search use exact = false
  Future<List<Destination>> findDestinations(String match, {bool exact = false}) async {
    List<Map<String, dynamic>> maps = [];
    List<Map<String, dynamic>> mapsAirways = [];
    List<Map<String, dynamic>> mapsProcedures = [];
    String? airport;

    RegExp radial = RegExp(r"([A-Za-z0-9]{2,4})([0-9]{6})");
    if(radial.hasMatch(match)) {
      // radial
      RegExpMatch? m = radial.firstMatch(match);
      if(m != null) {
        String matchD = (m.group(1) as String).toUpperCase();
        String radial = m.group(2) as String;
        String angle = radial.substring(0, 3);
        String distance = radial.substring(3);
        final db = await database;
        if (db != null) {
          maps = await DbGeneral.query(db,
                  "      select Type, ARPLongitude, ARPLatitude from airports where LocationID='$matchD' "
                  "union select Type, ARPLongitude, ARPLatitude from nav      where LocationID='$matchD' and (Type != 'VOT')"
                  "union select Type, ARPLongitude, ARPLatitude from fix      where LocationID='$matchD' "
                  "limit 1"
          );
        }
        if(maps.isNotEmpty) {
          LatLng coordinate = LatLng(maps[0]['ARPLatitude'] as double, maps[0]['ARPLongitude'] as double);
          double variation = 0.0;
          (_, variation) = await getGeoInfo(coordinate);
          double angleD = double.parse(angle);
          double distanceD = double.parse(distance);
          LatLng nll = GeoCalculations().calculateOffset(coordinate, distanceD, GeoCalculations.getMagneticHeading(angleD, -variation));
          return [GpsDestination(locationID: Destination.toSexagesimal(nll), type: Destination.typeGps, facilityName: match, coordinate: nll)];
        }
      }
    }
    else if(match.startsWith("!") && match.endsWith("!")) {
      //address between ! and !
      String address = match.substring(1, match.length - 1);
      LatLng? coordinate = await Destination.findGpsCoordinateFromAddressLookup(address);
      if(coordinate != null) {
        return [GpsDestination(locationID: Destination.toSexagesimal(coordinate), type: Destination.typeGps, facilityName: address, coordinate: coordinate)];
      }
    }
    else if(match.contains(",") && match.length == Destination.toSexagesimal(const LatLng(0, 0)).length) {
      // parse sexagesimal coordinate
      LatLng coordinate = Destination.parseFromSexagesimalFullOrPartial(match);
      return [GpsDestination(locationID: Destination.toSexagesimal(coordinate), type: Destination.typeGps, facilityName: "", coordinate: coordinate)];
    }
    final db = await database;
    String eMatch = exact ? " = '$match'" : "like '$match%'";
    if (db != null) {
      maps = await DbGeneral.query(db,
        // combine airports, fix, nav that matches match word and return 3 columns to show in the find result
          "      select LocationID, FacilityName, Type, ARPLongitude, ARPLatitude from airports where ((LocationID $eMatch) or (UPPER(City) = '${match.toUpperCase()}')) "
          "union select LocationID, FacilityName, Type, ARPLongitude, ARPLatitude from nav      where (LocationID $eMatch) "
          "union select LocationID, FacilityName, Type, ARPLongitude, ARPLatitude from fix      where (LocationID $eMatch) "
          "order by Type asc limit $_limit"
      );
      mapsAirways = await DbGeneral.query(db,
          "select name, sequence, Longitude, Latitude from airways where name = '$match' COLLATE NOCASE "
              "order by cast(sequence as integer) asc limit 1"
      );

      // CIFP procedures all separated by .
      List<String> segments = match.split(".");
      if(segments.isNotEmpty) {
        airport = segments[0].toUpperCase();
        String qry;
        // idx_cifp_loc walks LocationID. The else branch is the old query.
        // Remove it with _hasCifpIndex.
        if (await _hasCifpIndex(db)) {
          String match = "";
          if(segments.length == 2) {
            match = exact ?
              " and procedure =    '${segments[1].toUpperCase()}'  and ifix = ''" :
              " and procedure like '${segments[1].toUpperCase()}%'";
          }
          else if(segments.length >= 3) {
            match = exact ?
              " and procedure =    '${segments[1].toUpperCase()}'  and ifix = '${segments[2].toUpperCase()}'" :
              " and procedure like '${segments[1].toUpperCase()}%' and ifix like '${segments[2].toUpperCase()}%'";
          }
          qry = "select distinct LocationID, procedure, ifix from cifp where"
            " LocationID = '$airport' $match";
        }
        else {
          // Old query for main.db files that predate idx_cifp_loc. Remove this
          // branch together with _hasCifpIndex.
          String match = "";
          if(segments.length == 2) {
            match = exact ?
              " and trim(procedure) =    '${segments[1].toUpperCase()}'  and trim(ifix) = ''" :
              " and trim(procedure) like '${segments[1].toUpperCase()}%'";
          }
          else if(segments.length >= 3) {
            match = exact ?
              " and trim(procedure) =    '${segments[1].toUpperCase()}'  and trim(ifix) = '${segments[2].toUpperCase()}'" :
              " and trim(procedure) like '${segments[1].toUpperCase()}%' and trim(ifix) like '${segments[2].toUpperCase()}%'";
          }
          qry = "select distinct LocationID, procedure, ifix from cifp where"
            " trim(LocationID) = '$airport' $match";
        }
        mapsProcedures = await DbGeneral.query(db, qry);
      }
    }

    List<Destination> ret = List.generate(maps.length, (i) {
      return Destination.fromMap(maps[i]);
    });

    if(mapsAirways.isNotEmpty) {
      Destination d = Destination(
          locationID: mapsAirways[0]['name'] as String,
          facilityName: mapsAirways[0]['name'] as String,
          type: Destination.typeAirway,
          coordinate: LatLng(mapsAirways[0]['Latitude'] as double, mapsAirways[0]['Longitude'] as double),
        );
      ret.add(d);
    }

    if(mapsProcedures.isNotEmpty && airport != null) {
      // find the airport for this
      Destination? da = await findAirport(airport);
      if(null != da) {
        // all procedures get airport coordinate, procedures always 3 segments airport.sid.transition
        List<Destination> d = List.generate(mapsProcedures.length, (i) {
          String lid = (mapsProcedures[i]['LocationID'] as String).trim();
          String transition = (mapsProcedures[i]['ifix'] as String).trim();
          String id = (mapsProcedures[i]['procedure'] as String).trim();
          String name = "$lid.$id${transition.isEmpty ? '' : '.'}$transition"; // transition is optional
          return Destination(locationID: name,
              facilityName: name,
              type: Destination.typeProcedure,
              coordinate: da.coordinate);
        });
        ret.addAll(d);
      }

    }

    return ret;
  }

  Future<Destination> findDestinationByCoordinates(LatLng point, {double factor = 0.001}) async {

    final db = await database;
    if (db != null) {
      num corrFactor = pow(cos(point.latitude * pi / 180.0), 2);
      String asDistance = "((ARPLongitude - ${point
          .longitude}) * (ARPLongitude - ${point.longitude}) * ${corrFactor
          .toDouble()} + (ARPLatitude - ${point
          .latitude}) * (ARPLatitude - ${point.latitude}))";

      String qry =
          "      select LocationID, ARPLatitude, ARPLongitude, FacilityName, Type, $asDistance as distance from airports where distance < $factor "
          "union select LocationID, ARPLatitude, ARPLongitude, FacilityName, Type, $asDistance as distance from nav      where distance < $factor "
          "union select LocationID, ARPLatitude, ARPLongitude, FacilityName, Type, $asDistance as distance from fix      where distance < $factor "
          "order by distance asc limit 1";
      List<Map<String, dynamic>> maps = await DbGeneral.query(db, qry);
      if(maps.isNotEmpty) {
        return Destination.fromMap(maps[0]);
      }
    }
    // always add touch point of GPS, GPS is not a database type so prefix with _
    String gps = Destination.toSexagesimal(point);
    return(Destination(locationID: gps, type: Destination.typeGps, facilityName: Destination.typeGps, coordinate: point));
  }

  // largeArea widens the search from about 2 nm to about 10 nm.
  Future<List<Destination>> findNear(LatLng point, {double factor = 0.001, bool largeArea = false}) async {
    final db = await database;
    List<Destination> ret = [];
    if (db != null) {
      if (largeArea) {
        factor = 1 / 36; // (10 nm / 60 nm per degree) squared
      }
      num corrFactor = pow(cos(point.latitude * pi / 180.0), 2);
      String asDistance = "((ARPLongitude - ${point
          .longitude}) * (ARPLongitude - ${point.longitude}) * ${corrFactor
          .toDouble()} + (ARPLatitude - ${point
          .latitude}) * (ARPLatitude - ${point.latitude}))";
      // The square query needs idx_airports_arp, idx_nav_arp, and idx_fix_arp.
      // Until every installed main.db has them, a file without the indexes uses
      // the old full-table query in the else branch. Delete that branch,
      // [_hasNearIndexes], [_nearIndexes], and the [_nearIndexes] clears in
      // [invalidateConnection] once those databases are gone. This method then
      // always runs the square query.
      String qry;
      if (await _hasNearIndexes(db)) {
        final (double minLat, double maxLat, double minLon, double maxLon) = _nearBounds(point, factor);
        // distance is selected only so the rows can be sorted. The square is the search.
        String box = "ARPLatitude > $minLat and ARPLatitude < $maxLat and ARPLongitude > $minLon and ARPLongitude < $maxLon";
        qry =
            "      select LocationID, ARPLatitude, ARPLongitude, FacilityName, Type, $asDistance as distance from airports where $box and (Type = 'AIRPORT' or Type = 'SEAPLANE BAS') " // only what shows on chart
            "union all select LocationID, ARPLatitude, ARPLongitude, FacilityName, Type, $asDistance as distance from nav      where $box and (Type != 'VOT') "
            "union all select LocationID, ARPLatitude, ARPLongitude, FacilityName, Type, $asDistance as distance from fix      where $box "
            "order by Type asc, distance asc limit $_limit";
      }
      else {
        // Old query for main.db files that predate the lat/lon indexes. Remove
        // this branch together with _hasNearIndexes.
        qry =
            "      select LocationID, ARPLatitude, ARPLongitude, FacilityName, Type, $asDistance as distance from airports where distance < $factor and (Type = 'AIRPORT' or Type = 'SEAPLANE BAS') " // only what shows on chart
            "union select LocationID, ARPLatitude, ARPLongitude, FacilityName, Type, $asDistance as distance from nav      where distance < $factor and (Type != 'VOT') "
            "union select LocationID, ARPLatitude, ARPLongitude, FacilityName, Type, $asDistance as distance from fix      where distance < $factor "
            "order by Type asc, distance asc limit $_limit";
      }
      List<Map<String, dynamic>> maps = await DbGeneral.query(db, qry);

      ret = List.generate(maps.length, (i) {
        return Destination.fromMap(maps[i]);
      });
    }
    // always add touch point of GPS, GPS is not a database type so prefix with _
    String gps = Destination.toSexagesimal(point);
    ret.add(Destination(locationID: gps, type: Destination.typeGps, facilityName: Destination.typeGps, coordinate: point));
    return(ret);
  }

  Future<List<Saa>> getSaa(LatLng point) async {
    final db = await database;
    List<Saa> ret = [];
    if (db != null) {
      num corrFactor = pow(cos(point.latitude * pi / 180.0), 2);
      String asDistance = "((lon - ${point
          .longitude}) * (lon - ${point.longitude}) * ${corrFactor
          .toDouble()} + (lat - ${point
          .latitude}) * (lat - ${point.latitude}))";

      String qry = "select *, $asDistance as distance from saa where distance < 1 order by distance asc limit $_limit";
      List<Map<String, dynamic>> maps = await DbGeneral.query(db, qry);

      ret = List.generate(maps.length, (i) {
        return Saa.fromMap(maps[i]);
      });
    }
    return(ret);
  }

  Future<String> getFaaName(String icao) async {
    final db = await database;
    if (db != null) {
      String qry = "select FaaID from airports where LocationID = '$icao'";
      List<Map<String, dynamic>> maps = await DbGeneral.query(db, qry);
      if(maps.isNotEmpty) {
        return maps[0]['FaaID'] as String;
      }
    }
    return icao;
  }

  Future<List<Destination>> findNearestAirportsWithRunways(LatLng point, int runwayLength) async {
    final db = await database;
    List<Destination> ret = [];
    if (db != null) {
      num corrFactor = pow(cos(point.latitude * pi / 180.0), 2);
      String asDistance = "((ARPLongitude - ${point
          .longitude}) * (ARPLongitude - ${point.longitude}) * ${corrFactor
          .toDouble()} + (ARPLatitude - ${point
          .latitude}) * (ARPLatitude - ${point.latitude}))";

      String qry =
          "select airports.LocationID, airports.DLID, airports.FacilityName, airports.Type, airports.ARPLongitude, airports.ARPLatitude, airportrunways.Length, $asDistance as distance from airports "
          "left join airportrunways where "
          "airports.DLID = airportrunways.DLID and airports.Type='AIRPORT' and cast (airportrunways.Length as INTEGER) >= $runwayLength "
          "order by distance asc limit $_limit";
      List<Map<String, dynamic>> maps = await DbGeneral.query(db, qry);

      List<String> duplicates = [];
      // get rid of duplicates
      for(Map<String, dynamic> map in maps) {
        if(duplicates.contains(map['LocationID'])) {
          continue;
        }
        ret.add(Destination.fromMap(map));
        duplicates.add(map['LocationID']);
      }

    }
    return(ret);
  }

  /// Nearest airport and its field elevation.
  Future<Destination?> findNearestAirport(LatLng point) async {
    final db = await database;
    if (db != null) {
      num corrFactor = pow(cos(point.latitude * pi / 180.0), 2);
      String asDistance = "((ARPLongitude - ${point
          .longitude}) * (ARPLongitude - ${point.longitude}) * ${corrFactor
          .toDouble()} + (ARPLatitude - ${point
          .latitude}) * (ARPLatitude - ${point.latitude}))";
      final bool indexed = await _hasNearIndexes(db);
      for (final double factor in [1.0, 5.0]) {
        String where = "Type='AIRPORT' and distance < $factor";
        if (indexed) {
          where = "Type='AIRPORT' and ARPLatitude > ${point.latitude - factor} and ARPLatitude < ${point.latitude + factor} "
              "and ARPLongitude > ${point.longitude - factor} and ARPLongitude < ${point.longitude + factor}";
        }
        String qry =
            "select LocationID, FacilityName, Type, ARPLongitude, ARPLatitude, ARPElevation, $asDistance as distance from airports "
            "where $where order by distance asc limit 1";
        List<Map<String, dynamic>> maps = await DbGeneral.query(db, qry);
        if (maps.isNotEmpty) {
          return _airportWithElevation(maps[0]);
        }
      }
      String qry =
          "select LocationID, FacilityName, Type, ARPLongitude, ARPLatitude, ARPElevation, $asDistance as distance from airports "
          "where Type='AIRPORT' order by distance asc limit 1";
      List<Map<String, dynamic>> maps = await DbGeneral.query(db, qry);
      if (maps.isNotEmpty) {
        return _airportWithElevation(maps[0]);
      }
    }
    return null;
  }

  Destination _airportWithElevation(Map<String, dynamic> map) {
    Destination d = Destination.fromMap(map);
    try {
      d.elevation = double.parse(map['ARPElevation'].toString());
    }
    catch (e) {
      AppLog.logMessage("Error parsing elevation for nearest airport: $e");
      d.elevation = 0;
    }
    return d;
  }

  Future<List<NavDestination>> findNearestVOR(LatLng point) async {
    final db = await database;
    List<NavDestination> ret = [];
    if (db != null) {
      num corrFactor = pow(cos(point.latitude * pi / 180.0), 2);
      String asDistance = "((ARPLongitude - ${point
          .longitude}) * (ARPLongitude - ${point.longitude}) * ${corrFactor
          .toDouble()} + (ARPLatitude - ${point
          .latitude}) * (ARPLatitude - ${point.latitude}))";

      String qry = "select * from nav where (Type = 'VOR' or Type = 'VORTAC' or Type = 'VOR/DME') order by $asDistance asc limit 4";
      List<Map<String, dynamic>> maps = await DbGeneral.query(db, qry);

      // get rid of duplicates
      for(Map<String, dynamic> map in maps) {
        ret.add(NavDestination.fromMap(map));
      }
    }
    return(ret);
  }

  Future<Destination> findNearNavOrFixElseGps(LatLng point, {double factor = 0.001}) async {
    final db = await database;
    if (db != null) {
      num corrFactor = pow(cos(point.latitude * pi / 180.0), 2);
      String asDistance = "((ARPLongitude - ${point
          .longitude}) * (ARPLongitude - ${point.longitude}) * ${corrFactor
          .toDouble()} + (ARPLatitude - ${point
          .latitude}) * (ARPLatitude - ${point.latitude}))";

      String qry =
          "      select LocationID, ARPLatitude, ARPLongitude, FacilityName, Type, $asDistance as distance from nav      where distance < $factor "
          "union select LocationID, ARPLatitude, ARPLongitude, FacilityName, Type, $asDistance as distance from fix      where distance < $factor "
          "order by distance asc limit 1";
      List<Map<String, dynamic>> maps = await DbGeneral.query(db, qry);

      return Destination.fromMap(maps[0]);
    }
    // always add touch point of GPS, GPS is not a database type so prefix with _
    String gps = Destination.toSexagesimal(point);
    return Destination(locationID: gps, type: Destination.typeGps, facilityName: Destination.typeGps, coordinate: point);
  }

  Future<AirportDestination?> findAirport(String airport) async {
    List<Map<String, dynamic>> mapsAirports = [];
    List<Map<String, dynamic>> mapsFreq = [];
    List<Map<String, dynamic>> mapsRunways = [];
    List<Map<String, dynamic>> mapsAwos = [];
    final db = await database;
    if (db != null) {
      mapsAirports = await DbGeneral.query(db, "select * from airports       where LocationID = '$airport'");
      if(mapsAirports.isEmpty) {
        return null;
      }
      String dlid = mapsAirports[0]['DLID'] as String;
      mapsFreq = await DbGeneral.query(db,     "select * from airportfreq    where DLID = '$dlid'");
      mapsRunways = await DbGeneral.query(db,  "select * from airportrunways where DLID = '$dlid'");
      mapsAwos = await DbGeneral.query(db,     "select * from awos           where DLID = '$dlid'");
      return AirportDestination.fromMap(mapsAirports[0], mapsFreq, mapsAwos, mapsRunways);
    }

    return null;
  }

  /// Airports inside a latitude/longitude box with their runways, frequencies and
  /// AWOS, for the glide-range runway search. Three queries in all, not three per
  /// airport.
  Future<List<AirportDestination>> findAirportsInBounds(
      double minLat, double maxLat, double minLon, double maxLon) async {
    final List<AirportDestination> ret = [];
    final db = await database;
    if (db == null) {
      return ret;
    }
    final List<Map<String, dynamic>> airports = await DbGeneral.query(db,
        "select * from airports where Type = 'AIRPORT' and ARPLatitude > ? and ARPLatitude < ? and ARPLongitude > ? and ARPLongitude < ?",
        params: [minLat, maxLat, minLon, maxLon]);
    if (airports.isEmpty) {
      return ret;
    }
    final List<String> dlids = [];
    for (final Map<String, dynamic> a in airports) {
      final String id = (a['DLID'] ?? '').toString();
      if (id.isNotEmpty) {
        dlids.add(id);
      }
    }
    final Map<String, List<Map<String, dynamic>>> runways = {};
    final Map<String, List<Map<String, dynamic>>> freqs = {};
    // keep the number of bound parameters under the SQLite limit
    const int chunk = 500;
    for (int i = 0; i < dlids.length; i += chunk) {
      final List<String> part = dlids.sublist(i, min(i + chunk, dlids.length));
      final String marks = List.filled(part.length, '?').join(',');
      for (final Map<String, dynamic> r in await DbGeneral.query(db,
          "select * from airportrunways where DLID in ($marks)", params: part)) {
        runways.putIfAbsent((r['DLID'] ?? '').toString(), () => []).add(r);
      }
      for (final Map<String, dynamic> f in await DbGeneral.query(db,
          "select * from airportfreq where DLID in ($marks)", params: part)) {
        freqs.putIfAbsent((f['DLID'] ?? '').toString(), () => []).add(f);
      }
    }
    for (final Map<String, dynamic> a in airports) {
      final String id = (a['DLID'] ?? '').toString();
      try {
        ret.add(AirportDestination.fromMap(a, freqs[id] ?? [], [], runways[id] ?? []));
      } catch (_) {
        // skip an airport with unreadable fields
      }
    }
    return ret;
  }

  Future<NavDestination?> findNav(String nav) async {
    List<Map<String, dynamic>> maps = [];
    final db = await database;
    if (db != null) {
      maps = await DbGeneral.query(db, "select * from nav where LocationID = '$nav' limit 1");
    }
    if(maps.isEmpty) {
      return null;
    }

    return NavDestination.fromMap(maps[0]);
  }

  Future<FixDestination?> findFix(String fix) async {
    List<Map<String, dynamic>> maps = [];
    final db = await database;
    if (db != null) {
      maps = await DbGeneral.query(db, "select * from fix where LocationID = '$fix' limit 1");
    }
    if(maps.isEmpty) {
      return null;
    }

    return FixDestination.fromMap(maps[0]);
  }

  Future<AirwayDestination?> findAirway(String airway) async {
    List<Map<String, dynamic>> maps = [];
    final db = await database;
    if (db != null) {
      maps = await DbGeneral.query(db, "select name, sequence, Longitude, Latitude from airways where name = '$airway' COLLATE NOCASE "
          "order by cast(sequence as integer) asc");
    }
    if(maps.isEmpty) {
      return null;
    }

    return AirwayDestination.fromMap(maps[0]["name"], maps);
  }

  // Return all points (ordered by airway and sequence) of every airway that has at
  // least one point inside the given bounding box. The full airway is returned even
  // if only part of it lies in the box, so the airway stays contiguous for routing.
  Future<List<Map<String, Object?>>> getAirwayPointsInRegion(double minLat, double maxLat, double minLon, double maxLon) async {
    final db = await database;
    if (db == null) {
      return [];
    }
    String qry =
        "select name, sequence, Longitude, Latitude from airways where name in "
        "(select distinct name from airways where Latitude between $minLat and $maxLat and Longitude between $minLon and $maxLon) "
        "order by name, cast(sequence as integer) asc";
    return await DbGeneral.query(db, qry);
  }

  // procedure is same as airway as its a bunch of points
  Future<ProcedureDestination?> findProcedure(String procedureName) async {
    List<Map<String, dynamic>> maps = [];
    List<String> segments = procedureName.split(".");
    String? qry;
    if(segments.length < 2) {
      return null;
    }
    if(segments.length < 3) {
      segments.add("");
    }

    // sid/star/transition. idx_cifp_loc walks LocationID. The else branch is
    // the old query. Remove it with _hasCifpIndex.
    final db = await database;
    if (db != null && await _hasCifpIndex(db)) {
      qry = "select * from cifp where LocationID = '${segments[0].toUpperCase()}'"
          " and procedure = '${segments[1].toUpperCase()}'"
          " and ifix = '${segments[2].toUpperCase()}'"
          " order by sequence asc";
    }
    else {
      // Old query for main.db files that predate idx_cifp_loc. Remove this
      // branch together with _hasCifpIndex.
      qry = "select * from cifp where trim(LocationID) = '${segments[0].toUpperCase()}'"
          " and trim(procedure) = '${segments[1].toUpperCase()}'"
          " and trim(ifix) = '${segments[2].toUpperCase()}'"
          " order by trim(sequence) asc";
    }
    if (db != null) {
      maps = await DbGeneral.query(db, qry);
    }
    if(maps.isEmpty) {
      return null;
    }

    return ProcedureDestination.fromMap(procedureName, maps);
  }

  Future<(double, double)> getGeoInfo(LatLng ll) async {
    List<Map<String, dynamic>> maps = [];
    final db = await database;
    if (db != null) {
      maps = await DbGeneral.query(db, "select * from geo where Longitude = '${ll.longitude.round()}' and Latitude = '${ll.latitude.round()}' limit 1");
    }
    if(maps.isEmpty) {
      return (0.0, 0.0);
    }

    return (maps[0]['height'] as double, maps[0]['declination'] as double);

  }

  Future<List<ProcedureProfilePoint>> findProcedureProfile(String procedureName) async {

    double? toCoordinate(dynamic value) {
      if (value == null) {
        return null;
      }
      if (value is num) {
        return value.toDouble();
      }
      return double.tryParse(value.toString().trim());
    }

    double? parseAltitudeValue(String? raw) {
      if (raw == null) {
        return null;
      }
      final String trimmed = raw.trim();
      if (trimmed.isEmpty) {
        return null;
      }
      final bool isFlightLevel = trimmed.toUpperCase().contains("FL");
      final String digits = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
      if (digits.isEmpty) {
        return null;
      }
      final double? value = double.tryParse(digits);
      if (value == null) {
        return null;
      }
      return isFlightLevel ? value * 100 : value;
    }

    List<Map<String, dynamic>> maps = [];
    List<String> segments = procedureName.split(".");
    if (segments.length < 2) {
      return [];
    }
    if (segments.length < 3) {
      segments.add("");
    }

    // Same lookup as findProcedure. The else branch is the old query. Remove
    // it with _hasCifpIndex.
    final db = await database;
    String qry;
    if (db != null && await _hasCifpIndex(db)) {
      qry = "select * from cifp where LocationID = '${segments[0].toUpperCase()}'"
          " and procedure = '${segments[1].toUpperCase()}'"
          " and ifix = '${segments[2].toUpperCase()}'"
          " order by sequence asc";
    }
    else {
      // Old query for main.db files that predate idx_cifp_loc. Remove this
      // branch together with _hasCifpIndex.
      qry = "select * from cifp where trim(LocationID) = '${segments[0].toUpperCase()}'"
          " and trim(procedure) = '${segments[1].toUpperCase()}'"
          " and trim(ifix) = '${segments[2].toUpperCase()}'"
          " order by trim(sequence) asc";
    }
    if (db != null) {
      maps = await DbGeneral.query(db, qry);
    }
    if (maps.isEmpty) {
      return [];
    }

    List<ProcedureProfilePoint> points = [];
    String lastId = "";
    for (final m in maps) {
      String id = (m['fix'] as String).trim();
      if (id.isEmpty || id == lastId) {
        continue;
      }
      // Coordinates and altitude come straight from the cifp table row.
      final double? lat = toCoordinate(m['latitude']);
      final double? lon = toCoordinate(m['longitude']);
      if (lat == null || lon == null) {
        continue;
      }
      points.add(ProcedureProfilePoint(
        fixIdentifier: id,
        coordinate: LatLng(lat, lon),
        altitudeFt: parseAltitudeValue(m['altitude']?.toString()),
        altitudeType: (m['altitude_type'] ?? "").toString().trim(),
        altitude2Ft: parseAltitudeValue(m['altitude2']?.toString()),
      ));
      lastId = id;
    }

    return points;
  }
}


