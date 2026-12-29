import 'dart:convert';

import 'package:avaremp/ai/ai_sql.dart';
import 'package:avaremp/data/main_database_helper.dart';
import 'package:avaremp/data/user_database_helper.dart';
import 'package:avaremp/plan/plan_lmfs.dart';
import 'package:avaremp/plan/plan_route.dart';
import 'package:avaremp/storage.dart';
import 'package:firebase_ai/firebase_ai.dart' hide LatLng;

/// Gemini tools that create, load, and save AvareX flight plans.
class AiPlanTools {
  static List<AutoFunctionDeclaration> declarations() {
    return <AutoFunctionDeclaration>[
      AutoFunctionDeclaration(
        name: 'create_plan_as_entered',
        description:
            'Create a flight plan from a space-separated route, the same as PLAN Create As Entered, and load it as the active plan after the pilot allows modifications. Example route: KBOS V123 KHPN.',
        parameters: <String, Schema>{
          'route': Schema.string(description: 'Space-separated waypoints, airways, or procedures.'),
          'name': Schema.string(description: 'Optional plan name. Default New Plan.'),
          'altitudeFt': Schema.integer(description: 'Optional plan altitude in feet.'),
        },
        optionalParameters: const <String>['name', 'altitudeFt'],
        callable: createPlanAsEntered,
      ),
      AutoFunctionDeclaration(
        name: 'create_ifr_route',
        description:
            'Create an IFR plan between two airports with the offline airway generator, the same as PLAN Create IFR Route, and load it as the active plan after the pilot allows modifications. Set lowAltitudeOnly true for Create IFR LA Route.',
        parameters: <String, Schema>{
          'departure': Schema.string(description: 'Departure airport, for example KBOS.'),
          'destination': Schema.string(description: 'Destination airport, for example KJFK.'),
          'name': Schema.string(description: 'Optional plan name. Default New Plan.'),
          'altitudeFt': Schema.integer(description: 'Optional plan altitude in feet.'),
          'lowAltitudeOnly': Schema.boolean(description: 'True to use only Victor and RNAV T airways.'),
        },
        optionalParameters: const <String>['name', 'altitudeFt', 'lowAltitudeOnly'],
        callable: createIfrRoute,
      ),
      AutoFunctionDeclaration(
        name: 'show_ifr_atc_routes',
        description:
            'Show recently cleared IFR ATC routes between two airports from 1800wxbrief, the same as PLAN Show IFR ATC Routes.',
        parameters: <String, Schema>{
          'departure': Schema.string(description: 'Departure airport, for example KBOS.'),
          'destination': Schema.string(description: 'Destination airport, for example KJFK.'),
        },
        callable: showIfrAtcRoutes,
      ),
      AutoFunctionDeclaration(
        name: 'load_saved_plan',
        description: 'Load a saved flight plan as the active plan after the pilot allows modifications. Set reverse true to load it reversed.',
        parameters: <String, Schema>{
          'name': Schema.string(description: 'Saved plan name.'),
          'reverse': Schema.boolean(description: 'True to load the plan in reverse order.'),
        },
        optionalParameters: const <String>['reverse'],
        callable: loadSavedPlan,
      ),
      AutoFunctionDeclaration(
        name: 'save_active_plan',
        description: 'Save the active flight plan under a name after the pilot allows modifications, the same as PLAN Load & Save.',
        parameters: <String, Schema>{
          'name': Schema.string(description: 'Optional plan name. Defaults to the active plan name.'),
        },
        optionalParameters: const <String>['name'],
        callable: saveActivePlan,
      ),
    ];
  }

  static List<String> routeTokens(String route) {
    return route
        .trim()
        .toUpperCase()
        .split(RegExp(r'\s+'))
        .where((String token) => token.isNotEmpty)
        .toList();
  }

  /// Doubles quotes in each route token before concatenated aviation lookups.
  static String sqlRoute(String route) {
    return route.split(' ').map(AiSql.literal).join(' ');
  }

  /// Doubles quotes in each waypoint LocationID before concatenated lookups.
  static String sqlRouteJson(String routeJson) {
    final Object? decoded = jsonDecode(routeJson);
    if (decoded is! List) {
      return routeJson;
    }
    final List<Object?> escaped = <Object?>[];
    for (final Object? entry in decoded) {
      if (entry is Map) {
        final Map<String, Object?> map = Map<String, Object?>.from(entry);
        final Object? id = map['LocationID'];
        if (id is String) {
          map['LocationID'] = AiSql.literal(id);
        }
        escaped.add(map);
      } else {
        escaped.add(entry);
      }
    }
    return jsonEncode(escaped);
  }

  /// Loads a saved plan after doubling quotes in stored waypoint identifiers.
  static Future<PlanRoute> loadSavedPlanRoute(String name, bool reverse) async {
    final db = await UserDatabaseHelper.db.database;
    if (db == null) {
      throw StateError('User database is unavailable.');
    }
    final List<Map<String, Object?>> maps = await db.query(
      'plan',
      where: 'name = ?',
      whereArgs: <Object?>[name],
    );
    if (maps.isEmpty) {
      throw StateError('Saved plan $name was not found.');
    }
    final String routeJson = maps[0]['route'] as String;
    final String planName = maps[0]['name'] as String;
    return PlanRoute.fromJson(sqlRouteJson(routeJson), planName, reverse);
  }

  static Future<Map<String, Object?>> createPlanAsEntered(Map<String, Object?> args) async {
    final String route = stringArg(args, 'route').toUpperCase();
    if (routeTokens(route).isEmpty) {
      return <String, Object?>{'error': 'route is required.'};
    }
    try {
      final List<String> skipped = await missingTokens(route);
      final String name = planName(args);
      final PlanRoute created = await PlanRoute.fromLine(name, sqlRoute(route));
      if (!created.isNotEmpty) {
        return <String, Object?>{
          'error': 'No waypoints could be created from that route.',
          'skipped': skipped,
        };
      }
      activate(created, route, intArg(args, 'altitudeFt'));
      return <String, Object?>{
        'created': true,
        'active': true,
        if (skipped.isNotEmpty) 'skipped': skipped,
        'plan': planSummary(Storage().route),
      };
    } catch (e) {
      return <String, Object?>{'error': 'Plan create failed: $e'};
    }
  }

  static Future<Map<String, Object?>> createIfrRoute(Map<String, Object?> args) async {
    final String departure = stringArg(args, 'departure').toUpperCase();
    final String destination = stringArg(args, 'destination').toUpperCase();
    if (departure.isEmpty || destination.isEmpty) {
      return <String, Object?>{'error': 'departure and destination are required.'};
    }
    try {
      final String route = '$departure $destination';
      final String name = planName(args);
      final int altitude = intArg(args, 'altitudeFt') ?? currentAltitude();
      final bool lowAltitudeOnly = boolArg(args, 'lowAltitudeOnly');
      final PlanRoute created = await PlanRoute.fromPreferred(
        name,
        sqlRoute(route),
        altitude.toString(),
        altitude.toString(),
        lowAltitudeOnly: lowAltitudeOnly,
      );
      if (!created.isNotEmpty) {
        return <String, Object?>{'error': 'No IFR route could be generated for $route.'};
      }
      activate(created, route, altitude);
      return <String, Object?>{
        'created': true,
        'active': true,
        'lowAltitudeOnly': lowAltitudeOnly,
        'plan': planSummary(Storage().route),
      };
    } catch (e) {
      return <String, Object?>{'error': 'IFR plan create failed: $e'};
    }
  }

  static Future<Map<String, Object?>> showIfrAtcRoutes(Map<String, Object?> args) async {
    final String departure = stringArg(args, 'departure').toUpperCase();
    final String destination = stringArg(args, 'destination').toUpperCase();
    if (departure.isEmpty || destination.isEmpty) {
      return <String, Object?>{'error': 'departure and destination are required.'};
    }
    try {
      String email = '';
      try {
        email = Storage().settings.getEmail();
      } catch (_) {}
      if (email.isEmpty) {
        return <String, Object?>{'error': LmfsInterface.missingAccountMessage};
      }
      Storage().settings.setLastRouteEntry('$departure $destination');
      final LmfsInterface interface = LmfsInterface();
      final List<LmfsRoute> routes = await interface.getRoute(departure, destination);
      if (routes.isEmpty) {
        return <String, Object?>{
          'departure': departure,
          'destination': destination,
          'routes': <Object?>[],
          'error': interface.error.isEmpty ? 'No routes found.' : interface.error,
        };
      }
      return <String, Object?>{
        'departure': departure,
        'destination': destination,
        'routes': routes
            .map((LmfsRoute route) => <String, Object?>{
                  'route': route.route,
                  'count': route.count,
                  'lastDepartureTime': route.lastDepartureTime.toUtc().toIso8601String(),
                })
            .toList(),
      };
    } catch (e) {
      return <String, Object?>{'error': 'ATC routes unavailable: $e'};
    }
  }

  static Future<Map<String, Object?>> loadSavedPlan(Map<String, Object?> args) async {
    final String name = stringArg(args, 'name');
    if (name.isEmpty) {
      return <String, Object?>{'error': 'name is required.'};
    }
    try {
      final List<String> names = await UserDatabaseHelper.db.getPlans();
      if (!names.contains(name)) {
        return <String, Object?>{'error': 'Saved plan $name was not found.', 'plans': names};
      }
      final bool reverse = boolArg(args, 'reverse');
      final PlanRoute loaded = await loadSavedPlanRoute(name, reverse);
      activate(loaded, loaded.toString(), null);
      return <String, Object?>{
        'loaded': true,
        'active': true,
        'reverse': reverse,
        'plan': planSummary(Storage().route),
      };
    } catch (e) {
      return <String, Object?>{'error': 'Plan load failed: $e'};
    }
  }

  static Future<Map<String, Object?>> saveActivePlan(Map<String, Object?> args) async {
    try {
      final PlanRoute route = Storage().route;
      if (!route.isNotEmpty) {
        return <String, Object?>{'error': 'No active flight plan to save.'};
      }
      String name = stringArg(args, 'name');
      if (name.isEmpty) {
        name = route.name.trim().isEmpty ? 'New Plan' : route.name;
      }
      await UserDatabaseHelper.db.addPlan(name, route);
      route.name = name;
      return <String, Object?>{
        'saved': true,
        'name': name,
        'plan': planSummary(route),
      };
    } catch (e) {
      return <String, Object?>{'error': 'Plan save failed: $e'};
    }
  }

  static Future<List<String>> missingTokens(String route) async {
    final List<String> missing = <String>[];
    for (final String token in routeTokens(route)) {
      final destinations = await MainDatabaseHelper.db.findDestinations(AiSql.literal(token), exact: true);
      if (destinations.isEmpty) {
        missing.add(token);
      }
    }
    return missing;
  }

  static void activate(PlanRoute created, String routeEntry, int? altitudeFt) {
    Storage().route.copyFrom(created);
    Storage().route.setCurrentWaypoint(0);
    if (altitudeFt != null && altitudeFt > 0) {
      Storage().route.altitude = altitudeFt;
    }
    try {
      Storage().settings.setLastRouteEntry(routeEntry);
    } catch (_) {}
  }

  static String planName(Map<String, Object?> args) {
    final String name = stringArg(args, 'name');
    return name.isEmpty ? 'New Plan' : name;
  }

  static Map<String, Object?> planSummary(PlanRoute route) {
    return <String, Object?>{
      'name': route.name,
      'route': route.toString(),
      'altitudeFt': route.altitude,
      'waypointCount': route.length,
    };
  }

  static String stringArg(Map<String, Object?> args, String key) {
    final Object? value = args[key];
    if (value == null) {
      return '';
    }
    return value.toString().trim();
  }

  static int? intArg(Map<String, Object?> args, String key) {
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

  static int currentAltitude() {
    try {
      return Storage().route.altitude;
    } catch (_) {
      return 3000;
    }
  }

  static bool boolArg(Map<String, Object?> args, String key) {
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
}
