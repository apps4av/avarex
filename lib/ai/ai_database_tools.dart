import 'dart:convert';

import 'package:avaremp/aircraft/aircraft.dart';
import 'package:avaremp/checklist/checklist.dart';
import 'package:avaremp/data/main_database_helper.dart';
import 'package:avaremp/data/user_database_helper.dart';
import 'package:avaremp/data/weather_database_helper.dart';
import 'package:avaremp/destination/destination.dart';
import 'package:avaremp/instruments/plate_profile_widget.dart';
import 'package:avaremp/logbook/log_entry.dart';
import 'package:avaremp/place/saa.dart';
import 'package:avaremp/plan/plan_route.dart';
import 'package:avaremp/storage.dart';
import 'package:avaremp/weather/airep.dart';
import 'package:avaremp/weather/airsigmet.dart';
import 'package:avaremp/weather/metar.dart';
import 'package:avaremp/weather/notam.dart';
import 'package:avaremp/weather/taf.dart';
import 'package:avaremp/weather/tfr.dart';
import 'package:avaremp/weather/weather.dart';
import 'package:avaremp/weather/winds_aloft.dart';
import 'package:avaremp/wnb/wnb.dart';
import 'package:firebase_ai/firebase_ai.dart' hide LatLng;
import 'package:latlong2/latlong.dart';

/// One callable method on a local AvareX database helper.
class AiDbFunction {
  const AiDbFunction({
    required this.database,
    required this.name,
    required this.description,
    this.parameters = const <String>[],
    this.optionalParameters = const <String>[],
    this.writes = false,
  });

  final String database;
  final String name;
  final String description;
  final List<String> parameters;
  final List<String> optionalParameters;
  final bool writes;
}

/// Gemini tools that call UserDatabaseHelper, WeatherDatabaseHelper, and
/// MainDatabaseHelper methods by their Dart names.
class AiDatabaseTools {
  static const int listLimit = 80;
  static const int textLimit = 4000;

  static const List<AiDbFunction> functions = <AiDbFunction>[
    AiDbFunction(database: 'user', name: 'addRecent', description: 'Add a destination to recents.', parameters: <String>['locationID'], optionalParameters: <String>['type', 'facilityName', 'latitude', 'longitude'], writes: true),
    AiDbFunction(database: 'user', name: 'getRecentAirports', description: 'Get recent airports, heliports, ultralight, and balloon ports.'),
    AiDbFunction(database: 'user', name: 'getRecent', description: 'Get recently used destinations.'),
    AiDbFunction(database: 'user', name: 'deleteRecent', description: 'Delete a recent destination.', parameters: <String>['locationID'], optionalParameters: <String>['type'], writes: true),
    AiDbFunction(database: 'user', name: 'addPlan', description: 'Save a flight plan. Omit routeJson to save the active plan.', parameters: <String>['name'], optionalParameters: <String>['routeJson'], writes: true),
    AiDbFunction(database: 'user', name: 'deletePlan', description: 'Delete a saved flight plan.', parameters: <String>['name'], writes: true),
    AiDbFunction(database: 'user', name: 'getPlans', description: 'List saved flight plan names.'),
    AiDbFunction(database: 'user', name: 'getPlan', description: 'Load a saved flight plan.', parameters: <String>['name'], optionalParameters: <String>['reverse']),
    AiDbFunction(database: 'user', name: 'getWnb', description: 'Load one weight and balance profile.', parameters: <String>['name']),
    AiDbFunction(database: 'user', name: 'addWnb', description: 'Save a weight and balance profile.', parameters: <String>['name'], optionalParameters: <String>['aircraft', 'itemsJson', 'minX', 'minY', 'maxX', 'maxY', 'pointsJson'], writes: true),
    AiDbFunction(database: 'user', name: 'deleteWnb', description: 'Delete a weight and balance profile.', parameters: <String>['name'], writes: true),
    AiDbFunction(database: 'user', name: 'getAllWnb', description: 'Get all weight and balance profiles.'),
    AiDbFunction(database: 'user', name: 'addChecklist', description: 'Save a checklist.', parameters: <String>['name'], optionalParameters: <String>['aircraft', 'stepsJson'], writes: true),
    AiDbFunction(database: 'user', name: 'deleteChecklist', description: 'Delete a checklist.', parameters: <String>['name'], writes: true),
    AiDbFunction(database: 'user', name: 'getAllChecklist', description: 'Get all checklists.'),
    AiDbFunction(database: 'user', name: 'getChecklist', description: 'Get the most recently saved checklist.'),
    AiDbFunction(database: 'user', name: 'getAircraft', description: 'Load one saved aircraft by tail number.', parameters: <String>['name']),
    AiDbFunction(database: 'user', name: 'addAircraft', description: 'Save an aircraft record. Pass aircraftJson with the aircraft fields.', parameters: <String>['aircraftJson'], writes: true),
    AiDbFunction(database: 'user', name: 'deleteAircraft', description: 'Delete a saved aircraft by tail number.', parameters: <String>['name'], writes: true),
    AiDbFunction(database: 'user', name: 'getAllAircraft', description: 'Get all saved aircraft records.'),
    AiDbFunction(database: 'user', name: 'insertSetting', description: 'Write a user setting.', parameters: <String>['key', 'value'], writes: true),
    AiDbFunction(database: 'user', name: 'deleteSetting', description: 'Delete a user setting.', parameters: <String>['key'], writes: true),
    AiDbFunction(database: 'user', name: 'getAllSettings', description: 'Get all stored user settings.'),
    AiDbFunction(database: 'user', name: 'addProfile', description: 'Save a named settings profile.', parameters: <String>['name', 'settings'], writes: true),
    AiDbFunction(database: 'user', name: 'deleteProfile', description: 'Delete a named settings profile.', parameters: <String>['name'], writes: true),
    AiDbFunction(database: 'user', name: 'getAllProfiles', description: 'Get named settings profiles.'),
    AiDbFunction(database: 'user', name: 'saveSketch', description: 'Save a named sketch JSON document.', parameters: <String>['name', 'jsonData'], writes: true),
    AiDbFunction(database: 'user', name: 'getSketch', description: 'Load a named sketch JSON document.', parameters: <String>['name']),
    AiDbFunction(database: 'user', name: 'insertLogbook', description: 'Insert or replace a logbook entry. Pass logbookJson with the entry fields.', parameters: <String>['logbookJson'], writes: true),
    AiDbFunction(database: 'user', name: 'getAllLogbook', description: 'Get all logbook entries.'),
    AiDbFunction(database: 'user', name: 'updateLogbook', description: 'Update a logbook entry. Pass logbookJson including id.', parameters: <String>['logbookJson'], writes: true),
    AiDbFunction(database: 'user', name: 'deleteLogbook', description: 'Delete a logbook entry by id.', parameters: <String>['id'], writes: true),
    AiDbFunction(database: 'user', name: 'getTotalHoursLogbook', description: 'Get total logbook flight hours.'),
    AiDbFunction(database: 'user', name: 'getLogbookAsJson', description: 'Get the logbook as JSON.'),
    AiDbFunction(database: 'user', name: 'insertAiQueries', description: 'Save a Flight Intelligence question and answer.', parameters: <String>['query'], optionalParameters: <String>['answer'], writes: true),
    AiDbFunction(database: 'user', name: 'getAllAiQueries', description: 'Get saved Flight Intelligence questions and answers.'),
    AiDbFunction(database: 'user', name: 'deleteAiQuery', description: 'Delete a saved Flight Intelligence question by id.', parameters: <String>['id'], writes: true),
    AiDbFunction(database: 'weather', name: 'addWindsAloft', description: 'Insert one winds-aloft record.', parameters: <String>['weatherJson'], writes: true),
    AiDbFunction(database: 'weather', name: 'addWindsAlofts', description: 'Replace winds-aloft records from a JSON array.', parameters: <String>['weatherJson'], writes: true),
    AiDbFunction(database: 'weather', name: 'getWindsAloft', description: 'Get winds aloft for a station.', parameters: <String>['station']),
    AiDbFunction(database: 'weather', name: 'getAllWindsAloft', description: 'Get all stored winds-aloft records.'),
    AiDbFunction(database: 'weather', name: 'deleteWindsAloft', description: 'Delete winds aloft for a station.', parameters: <String>['station'], writes: true),
    AiDbFunction(database: 'weather', name: 'addMetar', description: 'Insert one METAR record.', parameters: <String>['weatherJson'], writes: true),
    AiDbFunction(database: 'weather', name: 'addMetars', description: 'Replace METAR records from a JSON array.', parameters: <String>['weatherJson'], writes: true),
    AiDbFunction(database: 'weather', name: 'getMetar', description: 'Get the stored METAR for a station.', parameters: <String>['station']),
    AiDbFunction(database: 'weather', name: 'getAllMetar', description: 'Get all stored METARs.'),
    AiDbFunction(database: 'weather', name: 'deleteMetar', description: 'Delete the stored METAR for a station.', parameters: <String>['station'], writes: true),
    AiDbFunction(database: 'weather', name: 'addTaf', description: 'Insert one TAF record.', parameters: <String>['weatherJson'], writes: true),
    AiDbFunction(database: 'weather', name: 'addTafs', description: 'Replace TAF records from a JSON array.', parameters: <String>['weatherJson'], writes: true),
    AiDbFunction(database: 'weather', name: 'getTaf', description: 'Get the stored TAF for a station.', parameters: <String>['station']),
    AiDbFunction(database: 'weather', name: 'getAllTaf', description: 'Get all stored TAFs.'),
    AiDbFunction(database: 'weather', name: 'deleteTaf', description: 'Delete the stored TAF for a station.', parameters: <String>['station'], writes: true),
    AiDbFunction(database: 'weather', name: 'addTfr', description: 'Insert one TFR record.', parameters: <String>['weatherJson'], writes: true),
    AiDbFunction(database: 'weather', name: 'addTfrs', description: 'Replace TFR records from a JSON array.', parameters: <String>['weatherJson'], writes: true),
    AiDbFunction(database: 'weather', name: 'getTfr', description: 'Get one stored TFR by station or id.', parameters: <String>['station']),
    AiDbFunction(database: 'weather', name: 'getAllTfr', description: 'Get all stored TFRs.'),
    AiDbFunction(database: 'weather', name: 'deleteTfr', description: 'Delete a stored TFR.', parameters: <String>['station'], writes: true),
    AiDbFunction(database: 'weather', name: 'getAllAirep', description: 'Get all stored PIREPs/AIREPs. Prefer get_pireps when the pilot asks for reports near a place or within a radius.'),
    AiDbFunction(database: 'weather', name: 'addAireps', description: 'Replace AIREP records from a JSON array.', parameters: <String>['weatherJson'], writes: true),
    AiDbFunction(database: 'weather', name: 'addAirep', description: 'Insert one AIREP record.', parameters: <String>['weatherJson'], writes: true),
    AiDbFunction(database: 'weather', name: 'getAllAirSigmet', description: 'Get all stored AIRMET/SIGMET records.'),
    AiDbFunction(database: 'weather', name: 'addAirSigmets', description: 'Replace AIRMET/SIGMET records from a JSON array.', parameters: <String>['weatherJson'], writes: true),
    AiDbFunction(database: 'weather', name: 'getAllNotams', description: 'Get all stored NOTAMs.'),
    AiDbFunction(database: 'weather', name: 'getNotam', description: 'Get stored NOTAMs for a station.', parameters: <String>['station']),
    AiDbFunction(database: 'weather', name: 'addNotam', description: 'Insert one NOTAM record.', parameters: <String>['weatherJson'], writes: true),
    AiDbFunction(database: 'main', name: 'findObstacles', description: 'Find obstacles near a point above an altitude.', parameters: <String>['latitude', 'longitude', 'altitude']),
    AiDbFunction(database: 'main', name: 'findProcedures', description: 'List procedures for an airport.', parameters: <String>['airportIdentifier']),
    AiDbFunction(database: 'main', name: 'findDestinations', description: 'Search airports, navaids, fixes, airways, and procedures.', parameters: <String>['match'], optionalParameters: <String>['exact']),
    AiDbFunction(database: 'main', name: 'findDestinationByCoordinates', description: 'Find the destination at a coordinate.', parameters: <String>['latitude', 'longitude'], optionalParameters: <String>['factor']),
    AiDbFunction(database: 'main', name: 'findNear', description: 'Find destinations near a coordinate.', parameters: <String>['latitude', 'longitude'], optionalParameters: <String>['factor', 'largeArea']),
    AiDbFunction(database: 'main', name: 'getSaa', description: 'Get special activity airspace near a coordinate.', parameters: <String>['latitude', 'longitude']),
    AiDbFunction(database: 'main', name: 'getFaaName', description: 'Get the FAA identifier for an ICAO airport.', parameters: <String>['icao']),
    AiDbFunction(database: 'main', name: 'findNearestAirportsWithRunways', description: 'Find nearest airports with a minimum runway length in feet.', parameters: <String>['latitude', 'longitude', 'runwayLength']),
    AiDbFunction(database: 'main', name: 'findNearestAirport', description: 'Find the nearest airport and elevation.', parameters: <String>['latitude', 'longitude']),
    AiDbFunction(database: 'main', name: 'findNearestVOR', description: 'Find nearest VORs.', parameters: <String>['latitude', 'longitude']),
    AiDbFunction(database: 'main', name: 'findNearNavOrFixElseGps', description: 'Find a nearby navaid or fix, otherwise return GPS.', parameters: <String>['latitude', 'longitude'], optionalParameters: <String>['factor']),
    AiDbFunction(database: 'main', name: 'findAirport', description: 'Get airport details, runways, frequencies, and AWOS.', parameters: <String>['airport']),
    AiDbFunction(database: 'main', name: 'findAirportsInBounds', description: 'Get airports with runways and frequencies inside a lat/lon box.', parameters: <String>['minLat', 'maxLat', 'minLon', 'maxLon']),
    AiDbFunction(database: 'main', name: 'findNav', description: 'Get a navaid by identifier.', parameters: <String>['nav']),
    AiDbFunction(database: 'main', name: 'findFix', description: 'Get a fix by identifier.', parameters: <String>['fix']),
    AiDbFunction(database: 'main', name: 'findAirway', description: 'Get an airway and its points.', parameters: <String>['airway']),
    AiDbFunction(database: 'main', name: 'getAirwayPointsInRegion', description: 'Get airway points in a lat/lon box.', parameters: <String>['minLat', 'maxLat', 'minLon', 'maxLon']),
    AiDbFunction(database: 'main', name: 'findProcedure', description: 'Get a procedure such as KBOS.RNAV33.CFG.', parameters: <String>['procedureName']),
    AiDbFunction(database: 'main', name: 'getGeoInfo', description: 'Get terrain height and magnetic declination at a coordinate.', parameters: <String>['latitude', 'longitude']),
    AiDbFunction(database: 'main', name: 'findProcedureProfile', description: 'Get procedure profile points and altitudes.', parameters: <String>['procedureName']),
  ];

  static List<String> names() {
    return functions.map((AiDbFunction fn) => fn.name).toList();
  }

  static List<AutoFunctionDeclaration> declarations() {
    return functions.map((AiDbFunction fn) {
      final Map<String, Schema> parameters = <String, Schema>{};
      for (final String name in <String>[...fn.parameters, ...fn.optionalParameters]) {
        parameters[name] = schemaFor(name);
      }
      return AutoFunctionDeclaration(
        name: fn.name,
        description: '${_databaseLabel(fn.database)} ${fn.description}',
        parameters: parameters,
        optionalParameters: fn.optionalParameters,
        callable: (Map<String, Object?> args) => call(fn.database, fn.name, args),
      );
    }).toList();
  }

  static Future<Map<String, Object?>> call(
    String database,
    String name,
    Map<String, Object?> args,
  ) async {
    try {
      final Object? result = await _invoke(database, name, args);
      return <String, Object?>{
        'database': database,
        'function': name,
        'result': encode(result),
      };
    } catch (e) {
      return <String, Object?>{
        'database': database,
        'function': name,
        'error': e.toString(),
      };
    }
  }

  static Object? encode(Object? value) {
    if (value == null || value is num || value is bool) {
      return value;
    }
    if (value is String) {
      return _trim(value);
    }
    if (value is DateTime) {
      return value.toUtc().toIso8601String();
    }
    if (value is LatLng) {
      return <String, Object?>{'latitude': value.latitude, 'longitude': value.longitude};
    }
    if (value is Destination) {
      return _destination(value);
    }
    if (value is Aircraft) {
      return _trimMap(value.toMap());
    }
    if (value is LogEntry) {
      return value.toMap();
    }
    if (value is Checklist) {
      return <String, Object?>{'name': value.name, 'aircraft': value.aircraft, 'steps': value.steps};
    }
    if (value is Wnb) {
      return <String, Object?>{
        'name': value.name,
        'aircraft': value.aircraft,
        'items': value.items,
        'minX': value.minX,
        'minY': value.minY,
        'maxX': value.maxX,
        'maxY': value.maxY,
        'points': value.points,
      };
    }
    if (value is PlanRoute) {
      return <String, Object?>{
        'name': value.name,
        'route': value.toString(),
        'routeJson': value.toJson(value.name),
        'altitudeFt': value.altitude,
        'forecastHour': value.fore,
      };
    }
    if (value is Metar || value is Taf || value is Notam || value is Tfr || value is Airep || value is AirSigmet || value is WindsAloft) {
      return _weather(value as Weather);
    }
    if (value is Saa) {
      return <String, Object?>{
        'designator': value.designator,
        'name': value.name,
        'frequencyTx': value.frequencyTx,
        'frequencyRx': value.frequencyRx,
        'upperLimit': value.upperLimit,
        'lowerLimit': value.lowerLimit,
        'beginTime': value.beginTime,
        'endTime': value.endTime,
        'beginDay': value.beginDay,
        'endDay': value.endDay,
        'day': _trim(value.day),
        'latitude': value.coordinate.latitude,
        'longitude': value.coordinate.longitude,
      };
    }
    if (value is ProcedureProfilePoint) {
      return <String, Object?>{
        'fixIdentifier': value.fixIdentifier,
        'latitude': value.coordinate.latitude,
        'longitude': value.coordinate.longitude,
        'altitudeFt': value.altitudeFt,
        'altitudeType': value.altitudeType,
        'altitude2Ft': value.altitude2Ft,
      };
    }
    if (value is (double, double)) {
      return <String, Object?>{'height': value.$1, 'declination': value.$2};
    }
    if (value is (int, String, String)) {
      return <String, Object?>{'id': value.$1, 'query': value.$2, 'answer': _trim(value.$3)};
    }
    if (value is List) {
      final List<Object?> items = value.take(listLimit).map(encode).toList();
      if (value.length > listLimit) {
        return <String, Object?>{
          'items': items,
          'truncated': true,
          'total': value.length,
        };
      }
      return items;
    }
    if (value is Map) {
      return _trimMap(value);
    }
    return value.toString();
  }

  static Schema schemaFor(String name) {
    switch (name) {
      case 'latitude':
      case 'longitude':
      case 'factor':
      case 'minX':
      case 'minY':
      case 'maxX':
      case 'maxY':
      case 'minLat':
      case 'maxLat':
      case 'minLon':
      case 'maxLon':
        return Schema.number(description: name);
      case 'altitude':
      case 'runwayLength':
        return Schema.integer(description: name);
      case 'exact':
      case 'reverse':
      case 'largeArea':
        return Schema.boolean(description: name);
      default:
        return Schema.string(description: name);
    }
  }

  static Future<Object?> _invoke(String database, String name, Map<String, Object?> args) async {
    switch (database) {
      case 'user':
        return _invokeUser(name, args);
      case 'weather':
        return _invokeWeather(name, args);
      case 'main':
        return _invokeMain(name, args);
      default:
        throw ArgumentError('Unknown database $database');
    }
  }

  static Future<Object?> _invokeUser(String name, Map<String, Object?> args) async {
    final UserDatabaseHelper db = UserDatabaseHelper.db;
    switch (name) {
      case 'addRecent':
        await db.addRecent(_destinationFromArgs(args));
        return 'saved';
      case 'getRecentAirports':
        return db.getRecentAirports();
      case 'getRecent':
        return db.getRecent();
      case 'deleteRecent':
        await db.deleteRecent(_destinationFromArgs(args));
        return 'deleted';
      case 'addPlan':
        await db.addPlan(_required(args, 'name'), await _planFromArgs(args));
        return 'saved';
      case 'deletePlan':
        await db.deletePlan(_required(args, 'name'));
        return 'deleted';
      case 'getPlans':
        return db.getPlans();
      case 'getPlan':
        return db.getPlan(_required(args, 'name'), _bool(args, 'reverse'));
      case 'getWnb':
        return db.getWnb(_required(args, 'name'));
      case 'addWnb':
        await db.addWnb(_wnbFromArgs(args));
        return 'saved';
      case 'deleteWnb':
        await db.deleteWnb(_required(args, 'name'));
        return 'deleted';
      case 'getAllWnb':
        return db.getAllWnb();
      case 'addChecklist':
        await db.addChecklist(_checklistFromArgs(args));
        return 'saved';
      case 'deleteChecklist':
        await db.deleteChecklist(_required(args, 'name'));
        return 'deleted';
      case 'getAllChecklist':
        return db.getAllChecklist();
      case 'getChecklist':
        return db.getChecklist();
      case 'getAircraft':
        return db.getAircraft(_required(args, 'name'));
      case 'addAircraft':
        await db.addAircraft(Aircraft.fromMap(_jsonMap(_required(args, 'aircraftJson'))));
        return 'saved';
      case 'deleteAircraft':
        await db.deleteAircraft(_required(args, 'name'));
        return 'deleted';
      case 'getAllAircraft':
        return db.getAllAircraft();
      case 'insertSetting':
        await db.insertSetting(_required(args, 'key'), _string(args, 'value'));
        return 'saved';
      case 'deleteSetting':
        await db.deleteSetting(_required(args, 'key'));
        return 'deleted';
      case 'getAllSettings':
        return db.getAllSettings();
      case 'addProfile':
        return db.addProfile(_required(args, 'name'), _required(args, 'settings'));
      case 'deleteProfile':
        await db.deleteProfile(_required(args, 'name'));
        return 'deleted';
      case 'getAllProfiles':
        return db.getAllProfiles();
      case 'saveSketch':
        await db.saveSketch(_required(args, 'name'), _required(args, 'jsonData'));
        return 'saved';
      case 'getSketch':
        return db.getSketch(_required(args, 'name'));
      case 'insertLogbook':
        await db.insertLogbook(_logbookFromArgs(args));
        return 'saved';
      case 'getAllLogbook':
        return db.getAllLogbook();
      case 'updateLogbook':
        await db.updateLogbook(_logbookFromArgs(args));
        return 'saved';
      case 'deleteLogbook':
        await db.deleteLogbook(_required(args, 'id'));
        return 'deleted';
      case 'getTotalHoursLogbook':
        return db.getTotalHoursLogbook();
      case 'getLogbookAsJson':
        final String json = await db.getLogbookAsJson();
        try {
          return jsonDecode(json);
        } catch (_) {
          return json;
        }
      case 'insertAiQueries':
        await db.insertAiQueries(_required(args, 'query'), _string(args, 'answer'));
        return 'saved';
      case 'getAllAiQueries':
        return db.getAllAiQueries();
      case 'deleteAiQuery':
        await db.deleteAiQuery(_int(args, 'id') ?? int.parse(_required(args, 'id')));
        return 'deleted';
      default:
        throw ArgumentError('Unknown user database function $name');
    }
  }

  static Future<Object?> _invokeWeather(String name, Map<String, Object?> args) async {
    final WeatherDatabaseHelper db = WeatherDatabaseHelper.db;
    switch (name) {
      case 'addWindsAloft':
        await db.addWindsAloft(_windsFromJson(_required(args, 'weatherJson')));
        return 'saved';
      case 'addWindsAlofts':
        await db.addWindsAlofts(_jsonList(_required(args, 'weatherJson')).map(_windsFromMap).toList());
        return 'saved';
      case 'getWindsAloft':
        return _orMissing(await _try(() => db.getWindsAloft(_station(args))), 'winds aloft');
      case 'getAllWindsAloft':
        return db.getAllWindsAloft();
      case 'deleteWindsAloft':
        await db.deleteWindsAloft(_station(args));
        return 'deleted';
      case 'addMetar':
        await db.addMetar(_metarFromJson(_required(args, 'weatherJson')));
        return 'saved';
      case 'addMetars':
        await db.addMetars(_jsonList(_required(args, 'weatherJson')).map(_metarFromMap).toList());
        return 'saved';
      case 'getMetar':
        return _orMissing(await _try(() => db.getMetar(_station(args))), 'METAR');
      case 'getAllMetar':
        return db.getAllMetar();
      case 'deleteMetar':
        await db.deleteMetar(_station(args));
        return 'deleted';
      case 'addTaf':
        await db.addTaf(_tafFromJson(_required(args, 'weatherJson')));
        return 'saved';
      case 'addTafs':
        await db.addTafs(_jsonList(_required(args, 'weatherJson')).map(_tafFromMap).toList());
        return 'saved';
      case 'getTaf':
        return _orMissing(await _try(() => db.getTaf(_station(args))), 'TAF');
      case 'getAllTaf':
        return db.getAllTaf();
      case 'deleteTaf':
        await db.deleteTaf(_station(args));
        return 'deleted';
      case 'addTfr':
        await db.addTfr(_tfrFromJson(_required(args, 'weatherJson')));
        return 'saved';
      case 'addTfrs':
        await db.addTfrs(_jsonList(_required(args, 'weatherJson')).map(_tfrFromMap).toList());
        return 'saved';
      case 'getTfr':
        return _orMissing(await _try(() => db.getTfr(_station(args))), 'TFR');
      case 'getAllTfr':
        return db.getAllTfr();
      case 'deleteTfr':
        await db.deleteTfr(_station(args));
        return 'deleted';
      case 'getAllAirep':
        return db.getAllAirep();
      case 'addAireps':
        await db.addAireps(_jsonList(_required(args, 'weatherJson')).map(_airepFromMap).toList());
        return 'saved';
      case 'addAirep':
        await db.addAirep(_airepFromJson(_required(args, 'weatherJson')));
        return 'saved';
      case 'getAllAirSigmet':
        return db.getAllAirSigmet();
      case 'addAirSigmets':
        await db.addAirSigmets(_jsonList(_required(args, 'weatherJson')).map(_airSigmetFromMap).toList());
        return 'saved';
      case 'getAllNotams':
        return db.getAllNotams();
      case 'getNotam':
        return _orMissing(await _try(() => db.getNotam(_station(args))), 'NOTAM');
      case 'addNotam':
        await db.addNotam(_notamFromJson(_required(args, 'weatherJson')));
        return 'saved';
      default:
        throw ArgumentError('Unknown weather database function $name');
    }
  }

  static Future<Object?> _invokeMain(String name, Map<String, Object?> args) async {
    final MainDatabaseHelper db = MainDatabaseHelper.db;
    switch (name) {
      case 'findObstacles':
        return db.findObstacles(_latLng(args), _number(args, 'altitude') ?? 0);
      case 'findProcedures':
        return db.findProcedures(_required(args, 'airportIdentifier').toUpperCase());
      case 'findDestinations':
        return db.findDestinations(_required(args, 'match'), exact: _bool(args, 'exact'));
      case 'findDestinationByCoordinates':
        return db.findDestinationByCoordinates(_latLng(args), factor: _number(args, 'factor') ?? 0.001);
      case 'findNear':
        return db.findNear(_latLng(args), factor: _number(args, 'factor') ?? 0.001, largeArea: _bool(args, 'largeArea'));
      case 'getSaa':
        return db.getSaa(_latLng(args));
      case 'getFaaName':
        return db.getFaaName(_required(args, 'icao').toUpperCase());
      case 'findNearestAirportsWithRunways':
        return db.findNearestAirportsWithRunways(_latLng(args), _int(args, 'runwayLength') ?? 0);
      case 'findNearestAirport':
        return db.findNearestAirport(_latLng(args));
      case 'findNearestVOR':
        return db.findNearestVOR(_latLng(args));
      case 'findNearNavOrFixElseGps':
        return db.findNearNavOrFixElseGps(_latLng(args), factor: _number(args, 'factor') ?? 0.001);
      case 'findAirport':
        return db.findAirport(_required(args, 'airport').toUpperCase());
      case 'findAirportsInBounds':
        return db.findAirportsInBounds(
          _requiredNumber(args, 'minLat'),
          _requiredNumber(args, 'maxLat'),
          _requiredNumber(args, 'minLon'),
          _requiredNumber(args, 'maxLon'),
        );
      case 'findNav':
        return db.findNav(_required(args, 'nav').toUpperCase());
      case 'findFix':
        return db.findFix(_required(args, 'fix').toUpperCase());
      case 'findAirway':
        return db.findAirway(_required(args, 'airway').toUpperCase());
      case 'getAirwayPointsInRegion':
        return db.getAirwayPointsInRegion(
          _requiredNumber(args, 'minLat'),
          _requiredNumber(args, 'maxLat'),
          _requiredNumber(args, 'minLon'),
          _requiredNumber(args, 'maxLon'),
        );
      case 'findProcedure':
        return db.findProcedure(_required(args, 'procedureName').toUpperCase());
      case 'getGeoInfo':
        return db.getGeoInfo(_latLng(args));
      case 'findProcedureProfile':
        return db.findProcedureProfile(_required(args, 'procedureName').toUpperCase());
      default:
        throw ArgumentError('Unknown main database function $name');
    }
  }

  static Map<String, Object?> _destination(Destination destination) {
    final Map<String, Object?> map = Map<String, Object?>.from(destination.toMap());
    if (destination.elevation != null) {
      map['elevationFt'] = destination.elevation;
    }
    if (destination is AirportDestination) {
      map['fuelTypes'] = destination.fuelTypes;
      map['ctaf'] = destination.ctaf;
      map['unicom'] = destination.unicom;
      map['use'] = destination.use;
      map['customs'] = destination.customs;
      map['beacon'] = destination.beacon;
      map['trafficPatternAltitude'] = destination.trafficPatternAltitude;
      map['atct'] = destination.atct;
      map['runways'] = destination.runways;
      map['frequencies'] = destination.frequencies;
      map['awos'] = destination.awos;
    }
    if (destination is NavDestination) {
      map['class'] = destination.class_;
      map['hiwas'] = destination.hiwas;
    }
    if (destination is AirwayDestination) {
      map['points'] = destination.points.map(_destination).toList();
    }
    if (destination is ProcedureDestination) {
      map['points'] = destination.points.map(_destination).toList();
    }
    return map;
  }

  static Map<String, Object?> _weather(Weather weather) {
    final Map<String, Object?> map = <String, Object?>{
      'station': weather.station,
      'expires': weather.expires.toUtc().toIso8601String(),
      'received': weather.received.toUtc().toIso8601String(),
      'source': weather.source,
      'expired': weather.isExpired(),
    };
    if (weather is Metar) {
      map.addAll(weather.toMap());
    } else if (weather is Taf) {
      map.addAll(weather.toMap());
    } else if (weather is Notam) {
      map.addAll(weather.toMap());
    } else if (weather is Tfr) {
      map.addAll(weather.toMap());
      map['inEffect'] = weather.isInEffect();
      map['text'] = weather.toString();
    } else if (weather is Airep) {
      map.addAll(weather.toMap());
    } else if (weather is AirSigmet) {
      map.addAll(weather.toMap());
    } else if (weather is WindsAloft) {
      map.addAll(weather.toMap());
    }
    return _trimMap(map);
  }

  static Destination _destinationFromArgs(Map<String, Object?> args) {
    final String id = _firstString(args, <String>['locationID', 'LocationID', 'identifier', 'id']);
    if (id.isEmpty) {
      throw ArgumentError('locationID is required.');
    }
    final String type = _firstString(args, <String>['type', 'Type'], fallback: 'AIRPORT');
    final String facility = _firstString(args, <String>['facilityName', 'FacilityName', 'name'], fallback: id);
    final double lat = _firstNumber(args, <String>['latitude', 'ARPLatitude', 'lat']) ?? 0;
    final double lon = _firstNumber(args, <String>['longitude', 'ARPLongitude', 'lon']) ?? 0;
    return Destination(
      locationID: id,
      type: type,
      facilityName: facility,
      coordinate: LatLng(lat, lon),
    );
  }

  static Future<PlanRoute> _planFromArgs(Map<String, Object?> args) async {
    final String name = _required(args, 'name');
    final String routeJson = _string(args, 'routeJson');
    if (routeJson.isNotEmpty) {
      return PlanRoute.fromJson(routeJson, name, false);
    }
    try {
      final PlanRoute current = Storage().route;
      if (current.isNotEmpty) {
        return current;
      }
    } catch (_) {}
    return PlanRoute(name);
  }

  static Wnb _wnbFromArgs(Map<String, Object?> args) {
    return Wnb(
      _required(args, 'name'),
      _string(args, 'aircraft'),
      _stringList(args, 'itemsJson'),
      _number(args, 'minX') ?? 30,
      _number(args, 'minY') ?? 1500,
      _number(args, 'maxX') ?? 50,
      _number(args, 'maxY') ?? 3000,
      _stringList(args, 'pointsJson'),
    );
  }

  static Checklist _checklistFromArgs(Map<String, Object?> args) {
    return Checklist(
      _required(args, 'name'),
      _string(args, 'aircraft'),
      _stringList(args, 'stepsJson'),
    );
  }

  static LogEntry _logbookFromArgs(Map<String, Object?> args) {
    final Map<String, dynamic> map = _jsonMap(_required(args, 'logbookJson'));
    map['id'] ??= DateTime.now().toUtc().millisecondsSinceEpoch.toString();
    map['date'] ??= DateTime.now().toUtc().toIso8601String();
    map['aircraftMakeModel'] ??= '';
    map['aircraftIdentification'] ??= '';
    map['route'] ??= '';
    return LogEntry.fromMap(map);
  }

  static WindsAloft _windsFromJson(String json) => _windsFromMap(_jsonMap(json));
  static Metar _metarFromJson(String json) => _metarFromMap(_jsonMap(json));
  static Taf _tafFromJson(String json) => _tafFromMap(_jsonMap(json));
  static Tfr _tfrFromJson(String json) => _tfrFromMap(_jsonMap(json));
  static Airep _airepFromJson(String json) => _airepFromMap(_jsonMap(json));
  static Notam _notamFromJson(String json) => _notamFromMap(_jsonMap(json));

  static WindsAloft _windsFromMap(Map<String, dynamic> map) {
    _fillWeatherDefaults(map);
    map['w0k'] ??= WindsAloft.windZero;
    map['w3k'] ??= WindsAloft.windZero;
    map['w6k'] ??= WindsAloft.windZero;
    map['w9k'] ??= WindsAloft.windZero;
    map['w12k'] ??= WindsAloft.windZero;
    map['w18k'] ??= WindsAloft.windZero;
    map['w24k'] ??= WindsAloft.windZero;
    map['w30k'] ??= WindsAloft.windZero;
    map['w34k'] ??= WindsAloft.windZero;
    map['w39k'] ??= WindsAloft.windZero;
    return WindsAloft.fromMap(map);
  }

  static Metar _metarFromMap(Map<String, dynamic> map) {
    _fillWeatherDefaults(map);
    map['raw'] ??= map['text'] ?? '';
    map['category'] ??= '';
    map['ARPLatitude'] ??= map['latitude'] ?? 0.0;
    map['ARPLongitude'] ??= map['longitude'] ?? 0.0;
    return Metar.fromMap(map);
  }

  static Taf _tafFromMap(Map<String, dynamic> map) {
    _fillWeatherDefaults(map);
    map['raw'] ??= map['text'] ?? '';
    map['ARPLatitude'] ??= map['latitude'] ?? 0.0;
    map['ARPLongitude'] ??= map['longitude'] ?? 0.0;
    return Taf.fromMap(map);
  }

  static Notam _notamFromMap(Map<String, dynamic> map) {
    _fillWeatherDefaults(map);
    map['raw'] ??= map['text'] ?? '';
    return Notam.fromMap(map);
  }

  static Tfr _tfrFromMap(Map<String, dynamic> map) {
    _fillWeatherDefaults(map);
    map['coordinates'] ??= '[]';
    if (map['coordinates'] is List) {
      map['coordinates'] = jsonEncode(map['coordinates']);
    }
    map['upperAltitude'] ??= '';
    map['lowerAltitude'] ??= '';
    map['msEffective'] ??= DateTime.now().toUtc().millisecondsSinceEpoch;
    map['msExpires'] ??= DateTime.now().toUtc().add(const Duration(hours: 1)).millisecondsSinceEpoch;
    map['labelCoordinate'] ??= 0;
    return Tfr.fromMap(map);
  }

  static Airep _airepFromMap(Map<String, dynamic> map) {
    _fillWeatherDefaults(map);
    map['raw'] ??= map['text'] ?? '';
    map['coordinates'] ??= jsonEncode(<double>[
      (map['latitude'] as num?)?.toDouble() ?? 0,
      (map['longitude'] as num?)?.toDouble() ?? 0,
    ]);
    if (map['coordinates'] is List) {
      map['coordinates'] = jsonEncode(map['coordinates']);
    }
    return Airep.fromMap(map);
  }

  static AirSigmet _airSigmetFromMap(Map<String, dynamic> map) {
    _fillWeatherDefaults(map);
    map['raw'] ??= map['text'] ?? '';
    map['coordinates'] ??= '[]';
    if (map['coordinates'] is List) {
      map['coordinates'] = jsonEncode(map['coordinates']);
    }
    map['hazard'] ??= '';
    map['severity'] ??= '';
    map['type'] ??= '';
    return AirSigmet.fromMap(map);
  }

  static void _fillWeatherDefaults(Map<String, dynamic> map) {
    final int now = DateTime.now().toUtc().millisecondsSinceEpoch;
    map['station'] = (map['station'] ?? '').toString().toUpperCase();
    map['utcMs'] ??= now + const Duration(hours: 1).inMilliseconds;
    map['receivedMs'] ??= now;
    map['source'] ??= Weather.sourceInternet;
  }

  static Future<T?> _try<T>(Future<T?> Function() run) async {
    try {
      return await run();
    } catch (_) {
      return null;
    }
  }

  static Object _orMissing(Object? value, String label) {
    return value ?? 'No $label found.';
  }

  static LatLng _latLng(Map<String, Object?> args) {
    final double? lat = _firstNumber(args, <String>['latitude', 'lat']);
    final double? lon = _firstNumber(args, <String>['longitude', 'lon']);
    if (lat == null || lon == null) {
      throw ArgumentError('latitude and longitude are required.');
    }
    return LatLng(lat, lon);
  }

  static String _station(Map<String, Object?> args) {
    return _required(args, 'station').toUpperCase();
  }

  static String _required(Map<String, Object?> args, String key) {
    final String value = _string(args, key);
    if (value.isEmpty) {
      throw ArgumentError('$key is required.');
    }
    return value;
  }

  static double _requiredNumber(Map<String, Object?> args, String key) {
    final double? value = _number(args, key);
    if (value == null) {
      throw ArgumentError('$key is required.');
    }
    return value;
  }

  static String _string(Map<String, Object?> args, String key) {
    final Object? value = args[key];
    if (value == null) {
      return '';
    }
    return value.toString().trim();
  }

  static String _firstString(Map<String, Object?> args, List<String> keys, {String fallback = ''}) {
    for (final String key in keys) {
      final String value = _string(args, key);
      if (value.isNotEmpty) {
        return value;
      }
    }
    return fallback;
  }

  static double? _number(Map<String, Object?> args, String key) {
    final Object? value = args[key];
    if (value is num) {
      return value.toDouble();
    }
    if (value is String) {
      return double.tryParse(value);
    }
    return null;
  }

  static double? _firstNumber(Map<String, Object?> args, List<String> keys) {
    for (final String key in keys) {
      final double? value = _number(args, key);
      if (value != null) {
        return value;
      }
    }
    return null;
  }

  static int? _int(Map<String, Object?> args, String key) {
    final Object? value = args[key];
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.round();
    }
    if (value is String) {
      return int.tryParse(value);
    }
    return null;
  }

  static bool _bool(Map<String, Object?> args, String key) {
    final Object? value = args[key];
    if (value is bool) {
      return value;
    }
    if (value is String) {
      return value.toLowerCase() == 'true' || value == '1';
    }
    if (value is num) {
      return value != 0;
    }
    return false;
  }

  static Map<String, dynamic> _jsonMap(String json) {
    final Object? decoded = jsonDecode(json);
    if (decoded is Map) {
      return Map<String, dynamic>.from(decoded);
    }
    throw ArgumentError('Expected a JSON object.');
  }

  static List<Map<String, dynamic>> _jsonList(String json) {
    final Object? decoded = jsonDecode(json);
    if (decoded is List) {
      return decoded.whereType<Map>().map((Map item) => Map<String, dynamic>.from(item)).toList();
    }
    throw ArgumentError('Expected a JSON array.');
  }

  static List<String> _stringList(Map<String, Object?> args, String key) {
    final String raw = _string(args, key);
    if (raw.isEmpty) {
      return <String>[];
    }
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.map((dynamic item) => item.toString()).toList();
      }
    } catch (_) {}
    return raw.split('\n').where((String item) => item.trim().isNotEmpty).toList();
  }

  static Map<String, Object?> _trimMap(Map<dynamic, dynamic> map) {
    final Map<String, Object?> out = <String, Object?>{};
    map.forEach((dynamic key, dynamic value) {
      out[key.toString()] = encode(value);
    });
    return out;
  }

  static String _trim(String value) {
    if (value.length <= textLimit) {
      return value;
    }
    return '${value.substring(0, textLimit)}...';
  }

  static String _databaseLabel(String database) {
    switch (database) {
      case 'user':
        return 'User database.';
      case 'weather':
        return 'Weather database.';
      default:
        return 'Main database.';
    }
  }
}
