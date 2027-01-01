
import 'dart:convert';

import 'package:avaremp/data/user_database_helper.dart';
import 'package:avaremp/destination/airway.dart';
import 'package:avaremp/data/main_database_helper.dart';
import 'package:avaremp/utils/geo_calculations.dart';
import 'package:avaremp/plan/passage.dart';
import 'package:avaremp/plan/route_generator.dart';
import 'package:avaremp/storage.dart';
import 'package:avaremp/plan/best_cruise_altitude.dart';
import 'package:avaremp/plan/waypoint.dart';
import 'package:flutter/cupertino.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'dart:math';

import 'package:avaremp/destination/destination.dart';
import 'package:avaremp/destination/destination_calculations.dart';
import 'package:avaremp/io/gps.dart';

class PlanRoute {

  // all segments
  final List<Waypoint> _waypoints = [];
  List<LatLng> _pointsPassed = [];
  List<LatLng> _pointsCurrent = [];
  List<LatLng> _pointsNext = [];
  List<LatLng> _pointsNextHighResolution = [];
  List<LatLng> _pointsAllHighResolution = [];
  List<double> _pathPassedAltitudes = [];
  List<double> _pathCurrentAltitudes = [];
  List<double> _pathNextLineAltitudes = [];
  List<double> _pathNextAltitudes = [];
  List<double> _pathAllAltitudes = [];
  Waypoint? _current; // current one we are flying to
  String name;
  final change = ValueNotifier<int>(0);
  int _altitude = 3000;

  /// Planned altitude in feet. Notifying keeps the 3D path at the new level.
  int get altitude => _altitude;
  set altitude(int value) {
    if (_altitude == value) {
      return;
    }
    _altitude = value;
    change.value++;
  }
  int fore = 6;
  Passage? _passage;
  List<Destination> _allDestinations = [];
  List<Destination> _nextDestinations = [];

  DestinationCalculations? totalCalculations;

  /// Altitudes chosen along the route, with climb and descent between them.
  CruiseProfile? cruiseProfile;

  ProfileFlight? flight;

  int get length => _waypoints.length;
  bool get isNotEmpty => _waypoints.isNotEmpty;

  void _procedureAdjust(Waypoint waypoint) {
    waypoint.currentDestinationIndex = 0; // on change to airway, reset it
    waypoint.destinationsOnRoute = [];
    if (waypoint.planDestination is! ProcedureDestination) {
      return;
    }
    List<Destination> points = [];

    ProcedureDestination procedure = waypoint.planDestination as ProcedureDestination;

    // procedure
    for(Destination d in procedure.points) {
      Destination n = Destination(locationID: procedure.locationID,
          type: d.type,
          facilityName: d.facilityName,
          coordinate: d.coordinate);
      n.secondaryName = d.locationID;
      points.add(n);
    }

    if(points.isNotEmpty) {
      waypoint.destinationsOnRoute = points;
    }

  }

  void _airwayAdjust(Waypoint waypoint) {

    waypoint.currentDestinationIndex = 0; // on change to airway, reset it
    waypoint.destinationsOnRoute = [];
    if (waypoint.planDestination is! AirwayDestination) {
      return;
    }
    List<Destination> points = [];

    // adjust airways, nothing to do when airway is not in the middle of points
    int index = _waypoints.indexOf(waypoint);
    AirwayDestination airway = waypoint.planDestination as AirwayDestination;

    if(index > 0 && index < _waypoints.length - 1) {
      // replace the airway with the new airway with the right points
      points = Airway.find(
          _waypoints[index - 1].destination,
          airway,
          _waypoints[index + 1].destination);
    }

    if(points.isNotEmpty) {
      waypoint.destinationsOnRoute = points;
    }
  }

  // expand a list of waypoints with airways and return destinations in them
  // do not use it for current route as some on it may have passed and some may not
  List<Destination> _expand(List<Waypoint> waypoints) {
    List<Destination> destinationsExpanded = [];
    for(int index = 0; index < waypoints.length; index++) {
      Destination destination = waypoints[index].destination;
      // expand airways
      if(Destination.isAirway(destination.type) || Destination.isProcedure(destination.type)) {
        // skip empty airways
        if(waypoints[index].destinationsOnRoute.isEmpty) {
          continue;
        }
        destinationsExpanded.addAll(waypoints[index].destinationsOnRoute);
      }
      else {
        destinationsExpanded.add(destination);
      }
    }
    return destinationsExpanded;
  }

  // connect d0 to d1, modify d1, last destination of d0 goes as first of d1
  void _connect(List<Destination> d0, List<Destination> d1) {
    if (d0.isEmpty) {
      return;
    }
    d1.insert(0, d0[d0.length - 1]);
  }

  List<LatLng> _makePathPoints(List<Destination> path, {bool fine = false, List<double>? altitudes, bool slope = false}) {
    GeoCalculations calc = GeoCalculations();
    List<LatLng> points = [];
    altitudes?.clear();
    if(path.length < 2) {
      return [];
    }
    final double Function(int leg, int sample, int fullCount, LatLng point)? altitudeAt =
        altitudes == null ? null : PlanAltitudes(this).along(path, slope);
    // geo segments
    for(int index = 0; index < path.length - 1; index++) {
      LatLng destination1 = path[index].coordinate;
      LatLng destination2 = path[index + 1].coordinate;
      List<LatLng> routeIntermediate;
      // 1 mile segments if fine points
      routeIntermediate = fine ? calc.findPoints(destination1, destination2, 1) : calc.findPoints(destination1, destination2);
      // Skip first point of subsequent legs to avoid duplicates at waypoint junctions.
      // findPoints includes both endpoints, so consecutive legs would have the shared
      // waypoint appearing twice, causing bearing calculations to return 0 (undefined).
      final int fullCount = routeIntermediate.length;
      if(index > 0 && routeIntermediate.isNotEmpty) {
        routeIntermediate = routeIntermediate.sublist(1);
      }
      for(int point = 0; point < routeIntermediate.length; point++) {
        points.add(routeIntermediate[point]);
        if(altitudeAt != null) {
          final int sample = index > 0 ? point + 1 : point;
          altitudes!.add(altitudeAt(index, sample, fullCount, routeIntermediate[point]));
        }
      }
    }
    return points;
  }

  void _update(bool changeInPath) {
    if (changeInPath) {
      cruiseProfile = null;
    }
    flight = null;

    if(_waypoints.isNotEmpty) {
      _current ??= _waypoints[0];
    }

    if(_waypoints.isEmpty) {
      _pointsPassed = [];
      _pointsCurrent = [];
      _pointsNextHighResolution = [];
      _pointsAllHighResolution = [];
      _pathPassedAltitudes = [];
      _pathCurrentAltitudes = [];
      _pathNextLineAltitudes = [];
      _pathNextAltitudes = [];
      _pathAllAltitudes = [];
      _pointsNext = [];
      _allDestinations = [];
      _nextDestinations = [];
      totalCalculations = null;
      change.value++;
      return;
    }

    // On change in path, adjust airway
    if(changeInPath) {
      applyEndpointFieldElevations();
      for (int index = 0; index < _waypoints.length; index++) {
        Destination destination = _waypoints[index].destination;
        if (Destination.isAirway(destination.type)) {
          _airwayAdjust(_waypoints[index]); // add all airways
        }
        else if (Destination.isProcedure(destination.type)) {
          _procedureAdjust(_waypoints[index]); // add all airways
        }
      }
    }

    int cIndex = _current == null ? 0 : _waypoints.indexOf(_current!);
    List<Waypoint> waypointsPassed = cIndex == 0 ? [] : _waypoints.sublist(0, cIndex);
    Waypoint current = _waypoints[cIndex];
    List<Waypoint> waypointsNext = cIndex == (_waypoints.length - 1) ? [] : _waypoints.sublist(cIndex + 1, _waypoints.length);

    // passed
    List<Destination> destinationsPassed = _expand(waypointsPassed);
    // next
    List<Destination> destinationsNext = _expand(waypointsNext);
    // current
    List<Destination> destinationsCurrent = [];
    Destination destination = current.destination;
    if(Destination.isAirway(destination.type) || Destination.isProcedure(destination.type)) {
      destinationsPassed.addAll(current.getDestinationsPassed());
      destinationsNext.insertAll(0, current.getDestinationsNext());
      destinationsCurrent.addAll(current.getDestinationsCurrent());
    }
    else {
      destinationsCurrent.add(current.destination);
    }

    // everything in plan needs to be calculated in plan
    _allDestinations = [];
    _nextDestinations = [];
    _allDestinations.addAll(destinationsPassed);
    _allDestinations.addAll(destinationsCurrent);
    _allDestinations.addAll(destinationsNext);
    _nextDestinations.addAll(destinationsNext);
    flight = PlanAltitudes(this).profileFlight();

    // calculate plan
    final int activeIndex = destinationsPassed.length; // the point being flown to
    if(_allDestinations.isNotEmpty) {
      DestinationCalculations? first;
      if(activeIndex == 0) {
        // no planned leg leads to the first point, so measure it from GPS
        final FlownLeg direct = PlanAltitudes(this).directLeg(_allDestinations[0]);
        first = DestinationCalculations(
          Destination.fromLatLng(Gps.toLatLng(Storage().position)),
          _allDestinations[0],
          direct.tas,
          direct.gph,
          direct.altitude);
        first.calculateTo();
      }
      _allDestinations[0].calculations = first;
    }
    for(int index = 0; index < _allDestinations.length - 1; index++) {
      DestinationCalculations calc;
      // calculate total from current position to active route
      final bool active = index + 1 == activeIndex;
      final FlownLeg flown = PlanAltitudes(this).flownLeg(
          index, _allDestinations[index + 1], active);
      if(active) {
        calc = DestinationCalculations(
          Destination.fromLatLng(Gps.toLatLng(Storage().position)),
          _allDestinations[index + 1],
          flown.tas,
          flown.gph,
          flown.altitude);
      }
      else {
        calc = DestinationCalculations(
            _allDestinations[index], _allDestinations[index + 1],
            flown.tas,
            flown.gph,
            flown.altitude
        );
      }
      calc.calculateTo();
      // the profile measures along the planned line, so the active leg keeps the GPS result
      if (!active && flown.timeSeconds != null) {
        calc.time = flown.timeSeconds!;
        calc.fuel = flown.fuelGal!;
        calc.distance = flown.distanceNm!;
        if (flown.groundSpeed != null) {
          calc.groundSpeed = flown.groundSpeed!;
        }
      }
      _allDestinations[index + 1].calculations = calc;
    }

    // calculate passage
    Passage? p = _passage;
    if(null == p && _current != null) {
      p = Passage(_current!.destination.coordinate);
      _passage = p;
    }
    if(null != p) {
      if (p.update(Gps.toLatLng(Storage().position))) {
        // passed
        advance();
        _passage = null;
      }
    }

    //make connections to paths
    _connect(destinationsPassed, destinationsCurrent); // current now has last passed
    _connect(destinationsCurrent, destinationsNext); // next has now current

    // do total calculations
    double speed = 0;
    double distance = 0;
    double time = 0;
    double fuel = 0;
    double total = 0;

    if(destinationsNext.isEmpty) {
      // last leg
      if(_allDestinations.isNotEmpty) {
        totalCalculations = _allDestinations[_allDestinations.length - 1].calculations;
      }
      else {
        totalCalculations = null;
      }
    }
    // sum
    else {
      totalCalculations = null;
      for (int index = 0; index < destinationsNext.length; index++) {
        if (destinationsNext[index].calculations != null) {
          total++;
          // a copy, so the sums do not overwrite that leg's row
          totalCalculations ??= destinationsNext[index].calculations!.copy();
          speed += destinationsNext[index].calculations!.groundSpeed;
          distance += destinationsNext[index].calculations!.distance;
          time += destinationsNext[index].calculations!.time;
          fuel += destinationsNext[index].calculations!.fuel;
        }
      }
      if(totalCalculations != null) {
        totalCalculations!.groundSpeed = total == 0 ? speed : speed / total; // div by 0
        totalCalculations!.distance = distance;
        totalCalculations!.time = time;
        totalCalculations!.fuel = fuel;
        totalCalculations!.course = _current != null && _current!.destination.calculations != null ? _current!.destination.calculations!.course : 0;
      }
    }

    // make paths
    _pointsPassed = _makePathPoints(destinationsPassed, altitudes: _pathPassedAltitudes, slope: true);
    _pointsNext = _makePathPoints(destinationsNext, altitudes: _pathNextLineAltitudes, slope: true);
    _pointsCurrent = _makePathPoints(destinationsCurrent, altitudes: _pathCurrentAltitudes, slope: true);
    _pointsNextHighResolution = _makePathPoints(destinationsNext, altitudes: _pathNextAltitudes, fine: true);
    _pointsAllHighResolution = _makePathPoints(_allDestinations, altitudes: _pathAllAltitudes, fine: true);

    change.value++;
  }

  bool applyEndpointFieldElevations() => PlanAltitudes(this).applyEndpointFieldElevations();

  int rowAltitude(Waypoint waypoint, [int? fixIndex]) =>
      PlanAltitudes(this).rowAltitude(waypoint, fixIndex);

  bool isArrivalAirport(Waypoint waypoint) => PlanAltitudes(this).isArrivalAirport(waypoint);

  void setLegAltitude(Waypoint waypoint, int? fixIndex, int value) =>
      PlanAltitudes(this).setLegAltitude(waypoint, fixIndex, value);

  void clearLegAltitude(Waypoint waypoint, int? fixIndex) =>
      PlanAltitudes(this).clearLegAltitude(waypoint, fixIndex);

  String altitudeSignature() => PlanAltitudes(this).altitudeSignature();

  List<PlanLegTarget> cruiseLegs() => PlanAltitudes(this).cruiseLegs();

  void advance() {
    if(_current != null) {
      if(Destination.isAirway(_current!.destination.type) || Destination.isProcedure(_current!.destination.type)) {
        if(_current!.currentDestinationIndex < _current!.destinationsOnRoute.length - 1) {
          // flying on airway and not done
          _current!.currentDestinationIndex++;
          update();
          return;
        }
      }
      int index = _waypoints.indexOf(_current!);
      index++;
      if (index < _waypoints.length) {
        _setCurrent(_waypoints[index]);
      }
      update();
    }
  }

  void back() {
    if(_current != null) {
      if(Destination.isAirway(_current!.destination.type) || Destination.isProcedure(_current!.destination.type)) {
        if(_current!.currentDestinationIndex > 0) {
          // flying on airway and not first point
          _current!.currentDestinationIndex--;
          update();
          return;
        }
      }
      int index = _waypoints.indexOf(_current!);
      index--;
      if (index > -1) {
        _setCurrent(_waypoints[index]);
      }
      update();
    }
  }

  Destination? getPreviousDestination() {
    if(_current != null) {
      if(Destination.isAirway(_current!.destination.type) || Destination.isProcedure(_current!.destination.type)) {
        if(_current!.currentDestinationIndex > 0) {
          // flying on airway and not first point
          return _current!.destinationsOnRoute[_current!.currentDestinationIndex - 1];
        }
      }
      int index = _waypoints.indexOf(_current!);
      index--;
      if (index > -1) {
        return _waypoints[index].destination;
      }
    }
    return null;
  }

  void update() {
    _update(false);
  }

  Waypoint removeWaypointAt(int index) {
    Waypoint waypoint = _waypoints.removeAt(index);
    _setCurrent((waypoint == _current) ? null : _current); // clear next its removed
    _update(true);
    return(waypoint);
  }

  void addDirectTo(Waypoint waypoint) {
    UserDatabaseHelper.db.addRecent(waypoint.destination);
    addWaypoint(waypoint);
    _setCurrent(_waypoints[_waypoints.indexOf(waypoint)]); // go here
    _update(true);
  }

  void addWaypoint(Waypoint waypoint) {
    UserDatabaseHelper.db.addRecent(waypoint.destination);
    _waypoints.add(waypoint);
    _update(true);
  }

  static Map<int, int> profileAltitudesForFixes(
    List<String> fixIds,
    List<({String fix, double? altitudeFt})> points,
  ) => PlanAltitudes.profileAltitudesForFixes(fixIds, points);

  void applyProcedureProfileAltitudes(
    String procedureName,
    List<({String fix, double? altitudeFt})> points,
  ) => PlanAltitudes(this).applyProcedureProfileAltitudes(procedureName, points);

  void moveWaypoint(int from, int to) {
    Waypoint waypoint = _waypoints.removeAt(from);
    _waypoints.insert(to, waypoint);
    _update(true);
  }

  void setCurrentWaypointWithWaypoint(Waypoint waypoint) {
    _setCurrent(_waypoints[_waypoints.indexOf(waypoint)]);
    update();
  }

  void setCurrentWaypoint(int index) {
    if(_waypoints.isNotEmpty) {
      _setCurrent(_waypoints[index]);
    }
    update();
  }

  // Restore the sub-index within the current waypoint's airway/procedure. Used
  // when reloading a saved plan so we resume on the exact leg we were flying.
  void setCurrentWaypointDestinationIndex(int index) {
    if(_current != null && index >= 0 && index < _current!.destinationsOnRoute.length) {
      _current!.currentDestinationIndex = index;
      update();
    }
  }

  void setCurrentWaypointFromDestinationIndex(int index) {
    if(_allDestinations.length > index) {
      Destination d = _allDestinations[index];
      setCurrentWaypointFromDestination(d);
    }
  }

  Waypoint getWaypointAt(int index) {
    return _waypoints[index];
  }

  List<LatLng> getPathPassed() {
    return _pointsPassed;
  }

  List<double> getPathPassedAltitudes() {
    return _pathPassedAltitudes;
  }

  List<LatLng> getPathCurrent() {
    return _pointsCurrent;
  }

  List<double> getPathCurrentAltitudes() {
    return _pathCurrentAltitudes;
  }

  List<LatLng> getPathNext() {
    return _pointsNext;
  }

  /// Cruise altitude for each point of [getPathNext], level on a leg and stepping at the next fix.
  List<double> getPathNextLineAltitudes() {
    return _pathNextLineAltitudes;
  }

  List<LatLng> getPathNextHighResolution() {
    return _pointsNextHighResolution;
  }

  /// Cruise altitude in feet for each point of [getPathNextHighResolution].
  /// Each leg holds the altitude from the plan, then steps at the next waypoint.
  List<double> getPathNextAltitudes() {
    return _pathNextAltitudes;
  }

  /// High-resolution path from the first plan point to the last.
  List<LatLng> getPathAllHighResolution() {
    return _pointsAllHighResolution;
  }

  /// Cruise altitude in feet for each point of [getPathAllHighResolution].
  List<double> getPathAllAltitudes() {
    return _pathAllAltitudes;
  }

  List<Destination> getNextDestinations() {
    return _nextDestinations;
  }

  List<Destination> getAllDestinations() {
    return _allDestinations;
  }

  List<LatLng> getPathFromLocation(Position position) {
    Destination? destination = getCurrentWaypoint()?.destination;
    if(destination == null) {
      return [];
    }
    LatLng destination1 = LatLng(position.latitude, position.longitude);
    LatLng destination2 = destination.coordinate;
    List<LatLng> points = GeoCalculations().findPoints(destination1, destination2);
    return points;
  }

  Waypoint? getCurrentWaypoint() {
    // if no route then destination
    return _current;
  }

  // set waypoint based on destination object
  void setCurrentWaypointFromDestination(Destination d) {
    for(Waypoint w in _waypoints) {
      if(Destination.isAirway(w.destination.type) || Destination.isProcedure(w.destination.type)) {
        int index = w.destinationsOnRoute.indexOf(d);
        if(index >= 0) {
          _setCurrent(w);
          w.currentDestinationIndex = index;
          return;
        }
      }
      else {
        if (w.destination == d) {
          _setCurrent(w);
          return;
        }
      }
    }
  }

  Waypoint? getLastWaypoint() {
    // if no route then destination
    if(_current != null) {
      int index = _waypoints.indexOf(_current!) - 1;
      if(index >= 0) {
        return _waypoints[index];
      }
    }
    return null;
  }

  bool isCurrent(int index) {
    if(_current == null) {
      return false;
    }
    return _waypoints.indexOf(_current!) == index;
  }

  int get currentWaypointIndex {
    if(_current == null) {
      return -1;
    }
    return _waypoints.indexOf(_current!);
  }

  // convert route to json
  String toJson(String name) {
    return jsonEncode(_savedMaps());
  }

  static Future<Waypoint> _waypointFromMap(Map<String, dynamic> map) async {
    Destination expanded = await DestinationFactory.make(Destination.fromMap(map));
    Waypoint waypoint = Waypoint(expanded);
    waypoint.readAltitudes(map);
    return waypoint;
  }

  List<Map<String, Object?>> _savedMaps() {
    final List<Map<String, Object?>> maps = _waypoints.map(_savedWaypointMap).toList();
    if (maps.isNotEmpty && cruiseProfile != null) {
      maps.first['_cruiseProfile'] = cruiseProfile!.toJson();
    }
    return maps;
  }

  Map<String, Object?> _savedWaypointMap(Waypoint waypoint, {bool plan = false}) {
    final Destination destination = plan ? waypoint.planDestination : waypoint.destination;
    final Map<String, Object?> map = Map<String, Object?>.from(destination.toMap());
    waypoint.writeAltitudes(map);
    return map;
  }

  // default constructor creates empty route
  PlanRoute(this.name);

  // clear all waypoints from this plan
  void clear() {
    name = "New Plan";
    _setCurrent(null);
    _waypoints.clear();
    _update(true);
  }

  // copy a plan into this
  void copyFrom(PlanRoute other) {
    name = other.name;
    _setCurrent(null);
    _waypoints.removeRange(0, _waypoints.length);
    for(Waypoint w in other._waypoints) {
      addWaypoint(w);
    }
    cruiseProfile = other.cruiseProfile;
    update();
  }

  // convert json to Route
  static Future<PlanRoute> fromJson(String json, String name, bool reverse) async {
    PlanRoute route = PlanRoute(name);
    List<dynamic> decoded = jsonDecode(json);
    List<Map<String, dynamic>> maps = [];
    for (dynamic entry in decoded) {
      if (entry is Map) {
        maps.add(Map<String, dynamic>.from(entry));
      }
    }
    if(reverse) {
      maps = maps.reversed.toList();
    }
    CruiseProfile? profile;
    for (Map<String, dynamic> map in maps) {
      final Object? raw = map['_cruiseProfile'];
      if (!reverse && raw is Map) {
        profile = CruiseProfile.tryParse(Map<String, dynamic>.from(raw));
      }
      route.addWaypoint(await _waypointFromMap(map));
    }
    route.cruiseProfile = profile;
    if (profile != null) {
      route.update();
    }
    return route;
  }

  // Plan received from another AvareX device. Airways and procedures stay the
  // airway or procedure. The active waypoint, and the fix inside it, are set
  // after the route is expanded.
  static Future<PlanRoute> fromLink(String json, String name, int waypointIndex, int destinationIndex) async {
    PlanRoute route = PlanRoute(name.isEmpty ? "New Plan" : name);
    List<dynamic> decoded = jsonDecode(json);
    for (dynamic entry in decoded) {
      if (entry is! Map) {
        continue;
      }
      Map<String, dynamic> map = Map<String, dynamic>.from(entry);
      Object? lat = map["ARPLatitude"];
      Object? lon = map["ARPLongitude"];
      if (lat is num) {
        map["ARPLatitude"] = lat.toDouble();
      }
      if (lon is num) {
        map["ARPLongitude"] = lon.toDouble();
      }
      route.addWaypoint(await _waypointFromMap(map));
    }
    if (waypointIndex >= 0 && waypointIndex < route.length) {
      route.setCurrentWaypoint(waypointIndex);
      route.setCurrentWaypointDestinationIndex(destinationIndex);
    }
    return route;
  }

  // convert json to Route
  static Future<PlanRoute> fromLine(String name, String line) async {
    PlanRoute route = PlanRoute(name);
    List<String> split = line.split(" ");

    for (String s in split) {
      if(s.isEmpty) { // skip empty spaces
        continue;
      }
      List<Destination> destinations = await MainDatabaseHelper.db.findDestinations(s, exact: true);
      if(destinations.isEmpty) {
        continue;
      }
      Destination expanded = await DestinationFactory.make(destinations[0]);
      Waypoint w = Waypoint(expanded);
      route.addWaypoint(w);
    }
    return route;
  }

  // Build a route between two airports (enter "DEPART DEST").
  //
  // rfinder.asalink.net is no longer usable (commercial use prohibited), so this
  // uses a built-in offline route generator that routes over the airway network:
  // it joins near the departure, follows airways, and leaves near the destination,
  // emitting the result as a list of waypoints. When [lowAltitudeOnly] is true only
  // Victor and RNAV T airways are used; otherwise the full airway network is used.
  static Future<PlanRoute> fromPreferred(String name, String line, String minAltitude, String maxAltitude, {bool lowAltitudeOnly = false}) async {
    PlanRoute route = PlanRoute(name);
    List<String> split = line.trim().split(RegExp(r"\s+"));

    if(split.length < 2) {
      // source and dest must be present
      return route;
    }

    List<Destination>? destinations = await RouteGenerator(lowAltitudeOnly: lowAltitudeOnly).generate(split[0], split[1]);

    if(destinations == null || destinations.isEmpty) {
      return route;
    }

    // The generator already resolved each waypoint to the exact nav/fix at its
    // coordinate, so build the plan directly. Re-parsing identifiers here would be
    // ambiguous (some fix ids collide with airport city names) and could tear the
    // route apart with huge direct legs to far-away airports.
    for (Destination d in destinations) {
      Destination expanded = await DestinationFactory.make(d);
      route.addWaypoint(Waypoint(expanded));
    }
    return route;
  }

  bool isOnPath(LatLng point) {
    List<LatLng> path = getPathNext() + getPathCurrent() + getPathPassed();
    // given line with equation ax + by + c = 0, distance from point (x0, y0) is abs(ax0 + by0 + c) / sqrt(a^2 + b^2)
    for(int index = 0; index < path.length - 1; index++) {
      LatLng p1 = path[index];
      LatLng p2 = path[index + 1];
      double a = p2.latitude - p1.latitude;
      double b = p1.longitude - p2.longitude;
      double c = p1.latitude * (p2.longitude - p1.longitude) - p1.longitude * (p2.latitude - p1.latitude);
      if(a == 0 && b == 0) {
        continue;
      }
      double dist = ((a * point.longitude + b * point.latitude + c) / sqrt(a * a + b * b)).abs();
      if(dist < 0.01) {
        // on path or close enough
        return true;
      }
    }
    return false;
  }

  @override
  String toString() {
    return _waypoints.map((e) => e.destination.locationID).toList().join(" ");
  }

  double _quickDistance(LatLng ll0, LatLng ll1) {
    // there are equal comparisons on float so round to 5 digits
    return double.parse(((ll0.latitude - ll1.latitude) * (ll0.latitude - ll1.latitude) +
        (ll0.longitude - ll1.longitude) * (ll0.longitude - ll1.longitude)).toStringAsFixed(5));
  }

  // for rubber banding
  void insertWaypoint(Waypoint waypoint) {
    UserDatabaseHelper.db.addRecent(waypoint.destination);

    // in the middle
    if(Storage().planSearch) {
      int at = Storage().planInsertIndex ?? (currentWaypointIndex + 1);
      if(at < 0) {
        at = 0;
      }
      if(at > _waypoints.length) {
        at = _waypoints.length;
      }
      _waypoints.insert(at, waypoint);
      _update(true);
      return;
    }

    if(Destination.isAirway(waypoint.destination.type) || Destination.isProcedure(waypoint.destination.type) || _waypoints.isEmpty) {
      addWaypoint(waypoint); // airways cannot be added in the middle. that's confusing
      return;
    }
    else {
      // take all waypoints then two at a time, create path in between them, then find to which point in the
      // path the new waypoint is closest, then insert it there
      int selected = 0;
      double min = double.infinity;
      LatLng ll = waypoint.destination.coordinate;
      for(int index = 0; index < _waypoints.length - 1; index++) {
        Destination d0 = _waypoints[index].destination;
        Destination d1 = _waypoints[index + 1].destination;
        List<LatLng> path = _makePathPoints([d0, d1], fine: true);
        for(int index0 = 0; index0 < path.length; index0++) {
          double dist = _quickDistance(path[index0], ll);
          if(dist < min) {
            min = dist;
            selected = index;
          }
        }
      }

      Destination d0 = _waypoints[0].destination;
      Destination d1 = _waypoints[_waypoints.length - 1].destination;
      // if closets to first, insert at beginning, if closest to end, at at end, else in the middle
      double dist0 = _quickDistance(d0.coordinate, ll);
      double dist1 = _quickDistance(d1.coordinate, ll);
      if(dist0 <= min) {
        _waypoints.insert(0, waypoint);
      }
      else if(dist1 <= min) {
        _waypoints.add(waypoint);
      }
      else {
        _waypoints.insert(selected + 1, waypoint);
      }
      _setCurrent(_waypoints[0]);
      _update(true);
    }
  }


  // for rubber banding
  void replaceDestination(int index, LatLng ll) {
    if(index >= 0 && index < _allDestinations.length) {
      if(Destination.isAirway(_allDestinations[index].type) || Destination.isProcedure(_allDestinations[index].type)) {
        return;
      }
      for(int d = 0; d < _waypoints.length; d++) {
        if(_waypoints[d].destination == _allDestinations[index]) {
          _waypoints[d] = Waypoint(Destination.fromLatLng(ll));
        }
      }
      _setCurrent(_waypoints[0]);
      _update(true);
    }
  }


  // also for rubber banding
  void replaceDestinationFromDb(int index, LatLng ll) {
    if(index >= 0 && index < _allDestinations.length) {
      if(Destination.isAirway(_allDestinations[index].type) || Destination.isProcedure(_allDestinations[index].type)) {
        return;
      }
      MainDatabaseHelper.db.findNear(ll, factor: 0.0001).then((onValue) { // snap but not too far
        if(Destination.isAirport(onValue[0].type)) {
          MainDatabaseHelper.db.findAirport(onValue[0].locationID).then((airport) {
            for(int d = 0; d < _waypoints.length; d++) {
              if(_waypoints[d].destination == _allDestinations[index]) {
                _waypoints[d] = Waypoint(airport!);
              }
            }
            _setCurrent(_waypoints[0]);
            _update(true);
            return;
          });
        }
        else {
          for(int d = 0; d < _waypoints.length; d++) {
            if(_waypoints[d].destination == _allDestinations[index]) {
              _waypoints[d] = Waypoint(onValue[0]);
              _setCurrent(_waypoints[0]);
              _update(true);
              return;
            }
          }
        }
      });
    }
  }


  void _setCurrent(Waypoint? w) {
    _current = w;
    _passage = null;
  }

  // convert route to json
  Map<String, Object?> toMap(String name) {
    return {'name' : name, 'route' : toJson(name)};
  }

  // convert json to Route
  static Future<PlanRoute> fromMap(Map<String, Object?> maps, bool reverse) async {
    return fromJson(maps['route'] as String, maps['name'] as String, reverse);
  }

  /// `id|type` of each waypoint as entered, one per line.
  String get linkPointKey {
    return _waypoints.map((Waypoint w) =>
        "${w.planDestination.locationID}|${w.planDestination.type}").join("\n");
  }

  /// JSON array of the plan as entered. Airways and procedures stay the
  /// airway or procedure, not the fix currently being flown.
  String toLinkJson() {
    List<Map<String, Object?>> maps = _waypoints.map((Waypoint w) => _savedWaypointMap(w, plan: true)).toList();
    return jsonEncode(maps);
  }

}

