import 'dart:async';

import 'package:avaremp/ai/ai_database_tools.dart';
import 'package:avaremp/ai/ai_map_tools.dart';
import 'package:avaremp/ai/ai_nav_tools.dart';
import 'package:avaremp/ai/ai_plan_tools.dart';
import 'package:avaremp/ai/ai_shape_tools.dart';
import 'package:avaremp/ai/ai_sql.dart';
import 'package:avaremp/ai/ai_usage_ledger.dart';
import 'package:avaremp/aircraft/aircraft.dart';
import 'package:avaremp/aircraft/aircraft_performance.dart';
import 'package:avaremp/checklist/checklist.dart';
import 'package:avaremp/data/main_database_helper.dart';
import 'package:avaremp/data/user_database_helper.dart';
import 'package:avaremp/data/weather_database_helper.dart';
import 'package:avaremp/destination/destination.dart';
import 'package:avaremp/logbook/log_entry.dart';
import 'package:avaremp/plan/plan_route.dart';
import 'package:avaremp/plan/waypoint.dart';
import 'package:avaremp/storage.dart';
import 'package:avaremp/weather/airep.dart';
import 'package:avaremp/weather/airsigmet.dart';
import 'package:avaremp/weather/metar.dart';
import 'package:avaremp/weather/notam.dart';
import 'package:avaremp/weather/taf.dart';
import 'package:avaremp/weather/tfr.dart';
import 'package:avaremp/weather/weather.dart';
import 'package:avaremp/weather/winds_cache.dart';
import 'package:avaremp/wnb/wnb.dart';
import 'package:firebase_ai/firebase_ai.dart' hide LatLng;
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

/// Gemini function declarations that read AvareX data on demand.
class AiTools {
  static const int maxTurns = 24;
  static const int defaultLogbookLimit = 50;
  static const int nearbyLimit = 15;
  static const int notamCharLimit = 2500;
  static const int pirepLimit = 80;
  static const double defaultPirepRadiusMiles = 100;
  static const Distance _distance = Distance();

  static const String systemInstruction =
      "You are AvareX Flight Intelligence, an aviation assistant inside the AvareX EFB. "
      "You have tools that read the pilot's AvareX data: GPS, destination, flight plan, aircraft, "
      "logbook, weather, PIREPs, airports, checklists, weight and balance, TFRs, and AIRMETs. "
      "You can also call read functions on the user database, weather database, and main database "
      "by that function's name, such as getAllLogbook, getMetar, or findAirport. "
      "Call those tools whenever you need app data to answer or recommend. "
      "Weather, TFR, and NOTAM records are read-only. Do not try to insert, replace, or delete them. "
      "Only change user database records when the pilot explicitly asks you to add, update, or delete something. "
      "The app asks the pilot once for permission to modify AvareX internal data before the first change is saved or the active plan is replaced. "
      "When the pilot asks you to create, load, or save a flight plan, use create_plan_as_entered, "
      "create_ifr_route, show_ifr_atc_routes, load_saved_plan, or save_active_plan. "
      "Those tools load the created or loaded plan as the active plan on MAP and PLAN after the pilot allows modifications. "
      "When the pilot asks you to draw or save map shapes, use create_shape_file or list_shape_files. "
      "Those tools write a GeoJSON file into Documents. Tell the pilot to open MAP Menu Documents, tap the file, and turn on the GeoJSON map layer. "
      "When the pilot asks to see plates, use list_plates or show_plates. "
      "When the pilot asks to see Chart Supplement or CSUP, use list_csup or show_csup. "
      "When the pilot asks how to use AvareX, call read_help. That tool returns Help text only, with pictures omitted. "
      "When the pilot asks you to turn a map layer, weather product, or instrument on or off, call set_map_layer, set_weather_product, or set_instrument and do it. "
      "Radar is a Weather product. VSR is an instrument. Do not only explain the steps. "
      "For METARs, TAFs, NOTAMs, PIREPs, winds, TFRs, AIRMET/SIGMET products, airports, navaids, and procedures, use the AvareX tools. "
      "When the pilot asks about an airport, such as tell me everything about KBVY, call get_airport_brief. "
      "That tool reads the aviation database, weather, NOTAMs, procedures, nearby PIREPs, and nearby special-use airspace. "
      "When the pilot asks for PIREPs near an airport or within a radius, call get_pireps. "
      "Call search_web only when you need current public information that AvareX does not store. "
      "Do not search the web for airport facts, weather, NOTAMs, PIREPs, TFRs, or procedures. "
      "Do not ask the pilot to paste information the app already has. "
      "If a tool reports missing or empty data, say so. Prefer tool results over guesses. "
      "Refer to yourself only as Flight Intelligence. Do not name the model, vendor, or product that generates your answers. "
      "Responses may be inaccurate. Do not present them as a substitute for official briefings, charts, or regulations.";

  static final GenerativeModel _searchModel = FirebaseAI.agentPlatform(
    useLimitedUseAppCheckTokens: true,
  ).generativeModel(
    model: 'gemini-3.8-flash',
    tools: [Tool.googleSearch()],
  );

  static final List<Map<String, String>> groundingSources = <Map<String, String>>[];

  static void resetGrounding() {
    groundingSources.clear();
  }

  static String appendGrounding(String answer) {
    if (groundingSources.isEmpty) {
      return answer;
    }
    final StringBuffer out = StringBuffer(answer.trimRight());
    out.writeln();
    out.writeln();
    out.writeln('Sources:');
    for (final Map<String, String> source in groundingSources) {
      final String title = source['title'] ?? '';
      final String uri = source['uri'] ?? '';
      if (title.isEmpty && uri.isEmpty) {
        continue;
      }
      if (title.isEmpty) {
        out.writeln('- $uri');
      } else if (uri.isEmpty) {
        out.writeln('- $title');
      } else {
        out.writeln('- $title: $uri');
      }
    }
    return out.toString().trimRight();
  }

  static List<AutoFunctionDeclaration> declarations() {
    return <AutoFunctionDeclaration>[
      AutoFunctionDeclaration(
        name: 'get_airport_brief',
        description:
            'Get everything AvareX has about an airport: database details, runways, frequencies, fuel, METAR, TAF, NOTAMs, winds, procedures, nearby PIREPs, and nearby special-use airspace. Use this when the pilot asks about an airport. Do not search the web.',
        parameters: <String, Schema>{
          'identifier': Schema.string(description: 'Airport identifier, for example KBVY or BVY.'),
        },
        callable: getAirportBrief,
      ),
      AutoFunctionDeclaration(
        name: 'get_ownship',
        description:
            'Get current GPS position, time, units, cruise TAS, fuel burn, selected aircraft name, and weather altitude.',
        parameters: const <String, Schema>{},
        callable: (_) => getOwnship(),
      ),
      AutoFunctionDeclaration(
        name: 'get_flight_plan',
        description:
            'Get the active flight plan, current destination, waypoint altitudes, and nav-log totals.',
        parameters: const <String, Schema>{},
        callable: (_) => getFlightPlan(),
      ),
      AutoFunctionDeclaration(
        name: 'get_aircraft',
        description:
            'Get the selected aircraft and saved aircraft records, including performance fields. Optionally filter by tail number.',
        parameters: <String, Schema>{
          'tail': Schema.string(description: 'Optional tail number, for example N123AB.'),
        },
        optionalParameters: const <String>['tail'],
        callable: getAircraft,
      ),
      AutoFunctionDeclaration(
        name: 'get_logbook',
        description:
            'Get logbook totals and recent entries. Use this for currency, hours, landings, and aircraft flown.',
        parameters: <String, Schema>{
          'limit': Schema.integer(description: 'Maximum recent entries to return. Default 50.'),
        },
        optionalParameters: const <String>['limit'],
        callable: getLogbook,
      ),
      AutoFunctionDeclaration(
        name: 'get_weather',
        description:
            'Get METAR, TAF, NOTAM, and winds aloft. Pass a station such as KBOS, or omit station to use the current plan, destination, and GPS.',
        parameters: <String, Schema>{
          'station': Schema.string(description: 'Optional airport or weather station identifier.'),
        },
        optionalParameters: const <String>['station'],
        callable: getWeather,
      ),
      AutoFunctionDeclaration(
        name: 'get_nearby_airports',
        description:
            'Get airports near a latitude/longitude. Omit coordinates to use GPS or the current destination.',
        parameters: <String, Schema>{
          'latitude': Schema.number(description: 'Optional latitude in degrees.'),
          'longitude': Schema.number(description: 'Optional longitude in degrees.'),
        },
        optionalParameters: const <String>['latitude', 'longitude'],
        callable: getNearbyAirports,
      ),
      AutoFunctionDeclaration(
        name: 'search_aviation',
        description:
            'Search the aviation database for an airport, navaid, or fix by identifier or name.',
        parameters: <String, Schema>{
          'query': Schema.string(description: 'Identifier or name, for example KBOS or BOSTON.'),
        },
        callable: searchAviation,
      ),
      AutoFunctionDeclaration(
        name: 'get_airport',
        description:
            'Get airport details from the aviation database, including elevation, fuel, frequencies, and runways. Prefer get_airport_brief when the pilot asks for a full airport report.',
        parameters: <String, Schema>{
          'identifier': Schema.string(description: 'Airport identifier, for example KBOS.'),
        },
        callable: getAirport,
      ),
      AutoFunctionDeclaration(
        name: 'get_saved_plans',
        description: 'List saved flight plan names. Optionally load one saved plan by name.',
        parameters: <String, Schema>{
          'name': Schema.string(description: 'Optional saved plan name to load.'),
        },
        optionalParameters: const <String>['name'],
        callable: getSavedPlans,
      ),
      AutoFunctionDeclaration(
        name: 'get_recent_destinations',
        description: 'Get recently used destinations.',
        parameters: const <String, Schema>{},
        callable: (_) => getRecentDestinations(),
      ),
      AutoFunctionDeclaration(
        name: 'get_checklists',
        description: 'Get checklist names and steps. Optionally filter by checklist name.',
        parameters: <String, Schema>{
          'name': Schema.string(description: 'Optional checklist name.'),
        },
        optionalParameters: const <String>['name'],
        callable: getChecklists,
      ),
      AutoFunctionDeclaration(
        name: 'get_weight_and_balance',
        description: 'Get saved weight and balance profiles. Optionally filter by profile name.',
        parameters: <String, Schema>{
          'name': Schema.string(description: 'Optional weight and balance profile name.'),
        },
        optionalParameters: const <String>['name'],
        callable: getWeightAndBalance,
      ),
      AutoFunctionDeclaration(
        name: 'get_hazards',
        description: 'Get TFRs currently in effect and AIRMET/SIGMET products stored in the app.',
        parameters: const <String, Schema>{},
        callable: (_) => getHazards(),
      ),
      AutoFunctionDeclaration(
        name: 'get_pireps',
        description:
            'Get PIREPs/AIREPs stored in AvareX within a radius of an airport or coordinate. Use this for pilot reports. Do not search the web for PIREPs.',
        parameters: <String, Schema>{
          'station': Schema.string(description: 'Airport or station identifier, for example KBOS.'),
          'latitude': Schema.number(description: 'Optional center latitude in degrees.'),
          'longitude': Schema.number(description: 'Optional center longitude in degrees.'),
          'radiusMiles': Schema.number(description: 'Search radius in statute miles. Default 100.'),
          'radiusNm': Schema.number(description: 'Optional search radius in nautical miles. Overrides radiusMiles.'),
        },
        optionalParameters: const <String>['station', 'latitude', 'longitude', 'radiusMiles', 'radiusNm'],
        callable: getPireps,
      ),
      ...AiPlanTools.declarations(),
      ...AiShapeTools.declarations(),
      ...AiNavTools.declarations(),
      ...AiMapTools.declarations(),
      ...AiDatabaseTools.declarations(),
      AutoFunctionDeclaration(
        name: 'search_web',
        description:
            'Search the public web only for current information AvareX does not store, such as a regulation citation or a recent news event. Do not use this for airports, weather, NOTAMs, PIREPs, TFRs, or procedures.',
        parameters: <String, Schema>{
          'query': Schema.string(description: 'The web search query.'),
        },
        callable: searchWeb,
      ),
    ];
  }

  static Future<Map<String, Object?>> searchWeb(Map<String, Object?> args) async {
    final String query = stringArg(args, 'query');
    if (query.isEmpty) {
      return <String, Object?>{'error': 'query is required.'};
    }
    final Map<String, Object?>? blocked = await blockedSearch(query);
    if (blocked != null) {
      return blocked;
    }
    try {
      final GenerateContentResponse response =
          await _searchModel.generateContent([Content.text(query)]);
      final metadata =
          response.candidates.isEmpty ? null : response.candidates.first.groundingMetadata;
      final int searchQueries = metadata == null || metadata.webSearchQueries.isEmpty
          ? 1
          : metadata.webSearchQueries.length;
      AiUsageMeter.addResponse(response, searchQueries: searchQueries);
      final List<Map<String, Object?>> sources = <Map<String, Object?>>[];
      if (metadata != null) {
        for (final GroundingChunk chunk in metadata.groundingChunks) {
          final WebGroundingChunk? web = chunk.web;
          if (web == null) {
            continue;
          }
          final Map<String, String> source = <String, String>{
            if ((web.title ?? '').trim().isNotEmpty) 'title': web.title!.trim(),
            if ((web.uri ?? '').trim().isNotEmpty) 'uri': web.uri!.trim(),
          };
          if (source.isEmpty) {
            continue;
          }
          sources.add(source);
          final bool already = groundingSources.any((Map<String, String> existing) =>
              existing['uri'] == source['uri'] && existing['title'] == source['title']);
          if (!already) {
            groundingSources.add(source);
          }
        }
      }
      return <String, Object?>{
        'query': query,
        'answer': response.text ?? '',
        if (metadata != null) 'searchQueries': metadata.webSearchQueries,
        'sources': sources,
      };
    } catch (e) {
      return <String, Object?>{'error': 'Web search unavailable: $e'};
    }
  }

  static Future<Map<String, Object?>> getOwnship() async {
    final Map<String, Object?> result = <String, Object?>{
      'timeUtc': DateTime.now().toUtc().toIso8601String(),
    };
    try {
      result['units'] = Storage().settings.getUnits();
      result['tasKt'] = Storage().settings.getTas();
      result['fuelBurnGph'] = Storage().settings.getFuelBurn();
      result['cruisePowerPct'] = Storage().settings.getPerformanceCruisePowerPercent();
      result['selectedAircraft'] = Storage().settings.getLastPerformanceAircraft();
      result['selectedWnb'] = Storage().settings.getWnb();
      result['selectedChecklist'] = Storage().settings.getChecklist();
      result['weatherAltitudeFt'] = Storage().weatherAltitude;
      result['plateAirport'] = Storage().settings.getCurrentPlateAirport();
    } catch (_) {}
    final Position? gps = _gps();
    if (gps == null) {
      result['gps'] = 'No GPS fix.';
    } else {
      result['gps'] = <String, Object?>{
        'latitude': gps.latitude,
        'longitude': gps.longitude,
        'altitudeFt': (gps.altitude * 3.28084).round(),
        'groundSpeedKt': (gps.speed * 1.94384).round(),
        'headingDeg': gps.heading.round(),
      };
    }
    try {
      final Waypoint? current = Storage().route.getCurrentWaypoint();
      if (current != null) {
        result['destination'] = destinationMap(current.destination);
      }
    } catch (_) {}
    return result;
  }

  static Future<Map<String, Object?>> getFlightPlan() async {
    try {
      final PlanRoute route = Storage().route;
      if (!route.isNotEmpty) {
        return <String, Object?>{'plan': 'No active flight plan.'};
      }
      return planMap(route);
    } catch (e) {
      return <String, Object?>{'error': 'Flight plan unavailable: $e'};
    }
  }

  static Future<Map<String, Object?>> getAircraft(Map<String, Object?> args) async {
    try {
      final String tail = stringArg(args, 'tail').toUpperCase();
      final SelectedAircraft selected = await Aircraft.resolveSelected();
      final List<Aircraft> all = await UserDatabaseHelper.db.getAllAircraft();
      final List<Aircraft> filtered = tail.isEmpty
          ? all
          : all.where((Aircraft aircraft) => aircraft.tail.toUpperCase() == tail).toList();
      final AircraftPerformanceData? perf = selected.landingPerformance ?? selected.builtIn;
      return <String, Object?>{
        'selectedName': selected.name,
        if (selected.saved != null) 'selectedSaved': aircraftMap(selected.saved!),
        if (perf != null)
          'selectedPerformance': <String, Object?>{
            'name': perf.name,
            'icao': perf.icaoType,
            'cruiseKt': perf.cruiseSpeedKt,
            'enduranceHr': perf.fuelEnduranceHr,
            'bestGlideKt': perf.bestGlideKt,
            'sinkFpm': perf.sinkRateFpm,
            'bestClimbKt': perf.bestClimbKt,
            'bestClimbFpm': perf.bestClimbFpm,
            'maxGrossLb': perf.maxGrossWeight,
            'usableFuelGal': perf.usableFuel,
            'emptyLb': perf.emptyWeight,
          },
        'savedAircraft': filtered.map(aircraftMap).toList(),
      };
    } catch (e) {
      return <String, Object?>{'error': 'Aircraft unavailable: $e'};
    }
  }

  static Future<Map<String, Object?>> getLogbook(Map<String, Object?> args) async {
    try {
      final List<LogEntry> entries = await UserDatabaseHelper.db.getAllLogbook();
      if (entries.isEmpty) {
        return <String, Object?>{'logbook': 'No logbook entries.'};
      }
      int limit = intArg(args, 'limit') ?? defaultLogbookLimit;
      if (limit < 1) {
        limit = 1;
      }
      if (limit > 200) {
        limit = 200;
      }
      double total = 0;
      double pic = 0;
      double night = 0;
      double instrument = 0;
      int dayLandings = 0;
      int nightLandings = 0;
      int approaches = 0;
      for (final LogEntry entry in entries) {
        total += entry.totalFlightTime;
        pic += entry.pilotInCommand;
        night += entry.nightTime;
        instrument += entry.actualInstruments;
        dayLandings += entry.dayLandings;
        nightLandings += entry.nightLandings;
        approaches += entry.instrumentApproaches;
      }
      return <String, Object?>{
        'entries': entries.length,
        'totalHours': double.parse(total.toStringAsFixed(1)),
        'picHours': double.parse(pic.toStringAsFixed(1)),
        'nightHours': double.parse(night.toStringAsFixed(1)),
        'actualInstrumentHours': double.parse(instrument.toStringAsFixed(1)),
        'dayLandings': dayLandings,
        'nightLandings': nightLandings,
        'instrumentApproaches': approaches,
        'recent': entries.take(limit).map(logEntryMap).toList(),
      };
    } catch (e) {
      return <String, Object?>{'error': 'Logbook unavailable: $e'};
    }
  }

  static Future<Map<String, Object?>> getWeather(Map<String, Object?> args) async {
    try {
      final String requested = stringArg(args, 'station').toUpperCase();
      final List<String> stations = requested.isEmpty ? weatherStations() : <String>[requested];
      if (stations.isEmpty) {
        return <String, Object?>{'weather': 'No station available. Pass a station identifier.'};
      }
      final List<Map<String, Object?>> reports = <Map<String, Object?>>[];
      for (final String station in stations) {
        reports.add(await stationWeather(station));
      }
      return <String, Object?>{'stations': reports};
    } catch (e) {
      return <String, Object?>{'error': 'Weather unavailable: $e'};
    }
  }

  static Future<Map<String, Object?>> getNearbyAirports(Map<String, Object?> args) async {
    try {
      LatLng? point;
      final double? lat = numberArg(args, 'latitude');
      final double? lon = numberArg(args, 'longitude');
      if (lat != null && lon != null) {
        point = LatLng(lat, lon);
      } else {
        final Position? gps = _gps();
        if (gps != null) {
          point = LatLng(gps.latitude, gps.longitude);
        } else {
          point = Storage().route.getCurrentWaypoint()?.destination.coordinate;
        }
      }
      if (point == null) {
        return <String, Object?>{'error': 'No position available for nearby airports.'};
      }
      final List<Destination> nearby = await MainDatabaseHelper.db.findNear(point, largeArea: true);
      final List<Map<String, Object?>> airports = <Map<String, Object?>>[];
      for (final Destination destination in nearby) {
        if (!Destination.isAirport(destination.type)) {
          continue;
        }
        airports.add(destinationMap(destination));
        if (airports.length >= nearbyLimit) {
          break;
        }
      }
      return <String, Object?>{
        'latitude': point.latitude,
        'longitude': point.longitude,
        'airports': airports,
      };
    } catch (e) {
      return <String, Object?>{'error': 'Nearby airports unavailable: $e'};
    }
  }

  static Future<Map<String, Object?>> searchAviation(Map<String, Object?> args) async {
    final String query = stringArg(args, 'query');
    if (query.isEmpty) {
      return <String, Object?>{'error': 'query is required.'};
    }
    try {
      final List<Destination> matches = await MainDatabaseHelper.db.findDestinations(AiSql.literal(query));
      return <String, Object?>{
        'query': query,
        'matches': matches.take(20).map(destinationMap).toList(),
      };
    } catch (e) {
      return <String, Object?>{'error': 'Search unavailable: $e'};
    }
  }

  static Future<Map<String, Object?>> getAirport(Map<String, Object?> args) async {
    final String identifier = stringArg(args, 'identifier').toUpperCase();
    if (identifier.isEmpty) {
      return <String, Object?>{'error': 'identifier is required.'};
    }
    try {
      final String? resolved = await resolveAirportIdentifier(identifier);
      if (resolved == null) {
        return <String, Object?>{'error': 'Airport $identifier was not found.'};
      }
      final airport = await MainDatabaseHelper.db.findAirport(AiSql.literal(resolved));
      if (airport == null) {
        return <String, Object?>{'error': 'Airport $identifier was not found.'};
      }
      return airportDetails(airport);
    } catch (e) {
      return <String, Object?>{'error': 'Airport unavailable: $e'};
    }
  }

  static Future<Map<String, Object?>> getAirportBrief(Map<String, Object?> args) async {
    final String identifier = stringArg(args, 'identifier').toUpperCase();
    if (identifier.isEmpty) {
      return <String, Object?>{'error': 'identifier is required.'};
    }
    try {
      final String? resolved = await resolveAirportIdentifier(identifier);
      if (resolved == null) {
        return <String, Object?>{'error': 'Airport $identifier was not found in AvareX.'};
      }
      final airport = await MainDatabaseHelper.db.findAirport(AiSql.literal(resolved));
      if (airport == null) {
        return <String, Object?>{'error': 'Airport $identifier was not found in AvareX.'};
      }
      final Map<String, Object?> weather = await stationWeather(resolved);
      List<String> procedures = <String>[];
      try {
        procedures = await MainDatabaseHelper.db.findProcedures(AiSql.literal(resolved));
      } catch (_) {}
      List<Map<String, Object?>> pireps = <Map<String, Object?>>[];
      try {
        pireps = filterPireps(
          reports: await _storedPireps(),
          center: airport.coordinate,
          radiusMiles: defaultPirepRadiusMiles,
        ).take(pirepLimit).toList();
      } catch (_) {}
      final List<Map<String, Object?>> saa = <Map<String, Object?>>[];
      try {
        for (final item in await MainDatabaseHelper.db.getSaa(airport.coordinate)) {
          saa.add(<String, Object?>{
            'designator': item.designator,
            'name': item.name,
            'upperLimit': item.upperLimit,
            'lowerLimit': item.lowerLimit,
          });
          if (saa.length >= 20) {
            break;
          }
        }
      } catch (_) {}
      return <String, Object?>{
        'source': 'AvareX',
        'identifier': resolved,
        'airport': airportDetails(airport),
        'weather': weather,
        'procedures': procedures.take(40).toList(),
        'pirepsWithin100Miles': pireps,
        'nearbySaa': saa,
      };
    } catch (e) {
      return <String, Object?>{'error': 'Airport brief unavailable: $e'};
    }
  }

  static Map<String, Object?> airportDetails(AirportDestination airport) {
    return <String, Object?>{
      ...destinationMap(airport),
      'fuelTypes': airport.fuelTypes,
      'ctaf': airport.ctaf,
      'unicom': airport.unicom,
      'trafficPatternAltitude': airport.trafficPatternAltitude,
      'use': airport.use,
      'customs': airport.customs,
      'beacon': airport.beacon,
      'atct': airport.atct,
      'runways': jsonSafe(airport.runways),
      'frequencies': jsonSafe(airport.frequencies),
      'awos': jsonSafe(airport.awos),
    };
  }

  static Future<String?> resolveAirportIdentifier(String identifier) async {
    final String id = identifier.trim().toUpperCase();
    if (id.isEmpty) {
      return null;
    }
    if (await MainDatabaseHelper.db.findAirport(AiSql.literal(id)) != null) {
      return id;
    }
    if (id.length == 3 && await MainDatabaseHelper.db.findAirport(AiSql.literal('K$id')) != null) {
      return 'K$id';
    }
    return null;
  }

  static List<String> identifierCandidates(String text) {
    return RegExp(r'\b[A-Za-z]{3,4}\b')
        .allMatches(text)
        .map((Match match) => match.group(0)!.toUpperCase())
        .toSet()
        .toList();
  }

  static String? internalTopicTool(String query) {
    final String text = query.toUpperCase();
    if (text.contains('PIREP') || text.contains('AIREP')) {
      return 'get_pireps';
    }
    if (text.contains('NOTAM') ||
        text.contains('METAR') ||
        text.contains('TAF') ||
        text.contains('WINDS ALOFT')) {
      return 'get_weather';
    }
    if (text.contains('TFR') || text.contains('AIRMET') || text.contains('SIGMET')) {
      return 'get_hazards';
    }
    return null;
  }

  static Future<Map<String, Object?>?> blockedSearch(String query) async {
    final String? topicTool = internalTopicTool(query);
    String? airport;
    for (final String candidate in identifierCandidates(query)) {
      airport = await resolveAirportIdentifier(candidate);
      if (airport != null) {
        break;
      }
    }
    if (airport == null && topicTool == null) {
      return null;
    }
    return <String, Object?>{
      'error':
          'AvareX already stores this information. Use ${topicTool ?? 'get_airport_brief'}'
          '${airport == null ? '' : ' for $airport'}. Do not search the web.',
      'useTool': topicTool ?? 'get_airport_brief',
      if (airport != null) 'identifier': airport,
    };
  }

  static Future<Map<String, Object?>> getSavedPlans(Map<String, Object?> args) async {
    try {
      final List<String> names = await UserDatabaseHelper.db.getPlans();
      final String name = stringArg(args, 'name');
      if (name.isEmpty) {
        return <String, Object?>{'plans': names};
      }
      if (!names.contains(name)) {
        return <String, Object?>{'error': 'Saved plan $name was not found.', 'plans': names};
      }
      final PlanRoute route = await AiPlanTools.loadSavedPlanRoute(name, false);
      return planMap(route);
    } catch (e) {
      return <String, Object?>{'error': 'Saved plans unavailable: $e'};
    }
  }

  static Future<Map<String, Object?>> getRecentDestinations() async {
    try {
      final List<Destination> recents = await UserDatabaseHelper.db.getRecent();
      return <String, Object?>{
        'recents': recents.take(20).map(destinationMap).toList(),
      };
    } catch (e) {
      return <String, Object?>{'error': 'Recent destinations unavailable: $e'};
    }
  }

  static Future<Map<String, Object?>> getChecklists(Map<String, Object?> args) async {
    try {
      final List<Checklist> lists = await UserDatabaseHelper.db.getAllChecklist();
      final String name = stringArg(args, 'name');
      final List<Checklist> filtered = name.isEmpty
          ? lists
          : lists.where((Checklist checklist) => checklist.name == name).toList();
      String active = '';
      try {
        active = Storage().activeChecklistName;
      } catch (_) {}
      return <String, Object?>{
        'activeChecklist': active,
        'checklists': filtered
            .map((Checklist checklist) => <String, Object?>{
                  'name': checklist.name,
                  'aircraft': checklist.aircraft,
                  'steps': checklist.steps,
                })
            .toList(),
      };
    } catch (e) {
      return <String, Object?>{'error': 'Checklists unavailable: $e'};
    }
  }

  static Future<Map<String, Object?>> getWeightAndBalance(Map<String, Object?> args) async {
    try {
      final List<Wnb> profiles = await UserDatabaseHelper.db.getAllWnb();
      final String name = stringArg(args, 'name');
      final List<Wnb> filtered =
          name.isEmpty ? profiles : profiles.where((Wnb wnb) => wnb.name == name).toList();
      return <String, Object?>{
        'profiles': filtered
            .map((Wnb wnb) => <String, Object?>{
                  'name': wnb.name,
                  'aircraft': wnb.aircraft,
                  'minX': wnb.minX,
                  'minY': wnb.minY,
                  'maxX': wnb.maxX,
                  'maxY': wnb.maxY,
                  'items': wnb.items.where((String item) => item.trim().isNotEmpty).toList(),
                  'envelope': wnb.points,
                })
            .toList(),
      };
    } catch (e) {
      return <String, Object?>{'error': 'Weight and balance unavailable: $e'};
    }
  }

  static Future<Map<String, Object?>> getHazards() async {
    final List<Map<String, Object?>> tfrs = <Map<String, Object?>>[];
    final List<Map<String, Object?>> airSigmets = <Map<String, Object?>>[];
    try {
      for (final Weather weather in Storage().tfr.getAll()) {
        if (weather is! Tfr || !weather.isInEffect()) {
          continue;
        }
        tfrs.add(<String, Object?>{
          'id': weather.station,
          'text': weather.toString().replaceAll('\n', ' '),
        });
        if (tfrs.length >= 20) {
          break;
        }
      }
    } catch (_) {}
    try {
      for (final Weather weather in Storage().airSigmet.getAll()) {
        if (weather is! AirSigmet) {
          continue;
        }
        String text = weather.text.replaceAll(RegExp(r'\s+'), ' ').trim();
        if (text.length > 400) {
          text = '${text.substring(0, 400)}...';
        }
        airSigmets.add(<String, Object?>{
          'type': weather.type,
          'hazard': weather.hazard,
          'severity': weather.severity,
          'text': text,
        });
        if (airSigmets.length >= 20) {
          break;
        }
      }
    } catch (_) {}
    return <String, Object?>{
      'tfrs': tfrs,
      'airSigmets': airSigmets,
    };
  }

  static Future<Map<String, Object?>> getPireps(Map<String, Object?> args) async {
    try {
      final LatLng? center = await _pirepCenter(args);
      if (center == null) {
        return <String, Object?>{'error': 'Pass station, latitude/longitude, or use a GPS/destination position.'};
      }
      final double radiusMiles = _pirepRadiusMiles(args);
      final List<Airep> reports = await _storedPireps();
      final List<Map<String, Object?>> matches = filterPireps(
        reports: reports,
        center: center,
        radiusMiles: radiusMiles,
      );
      return <String, Object?>{
        'source': 'AvareX',
        'latitude': center.latitude,
        'longitude': center.longitude,
        'radiusMiles': radiusMiles,
        'storedCount': reports.length,
        'matchCount': matches.length,
        'pireps': matches.take(pirepLimit).toList(),
        if (matches.length > pirepLimit) 'truncated': true,
        if (reports.isEmpty) 'note': 'AvareX has no stored PIREPs. Download weather, then ask again.',
      };
    } catch (e) {
      return <String, Object?>{'error': 'PIREPs unavailable: $e'};
    }
  }

  static List<Map<String, Object?>> filterPireps({
    required List<Airep> reports,
    required LatLng center,
    required double radiusMiles,
  }) {
    final List<Map<String, Object?>> matches = <Map<String, Object?>>[];
    for (final Airep report in reports) {
      final double meters = _distance.as(LengthUnit.Meter, center, report.coordinates);
      final double miles = meters / 1609.344;
      if (miles > radiusMiles) {
        continue;
      }
      matches.add(<String, Object?>{
        'station': report.station,
        'latitude': report.coordinates.latitude,
        'longitude': report.coordinates.longitude,
        'distanceMiles': double.parse(miles.toStringAsFixed(1)),
        'distanceNm': double.parse((meters / 1852).toStringAsFixed(1)),
        'received': report.received.toUtc().toIso8601String(),
        'expires': report.expires.toUtc().toIso8601String(),
        'expired': report.isExpired(),
        'source': report.source,
        'raw': report.text,
      });
    }
    matches.sort((Map<String, Object?> a, Map<String, Object?> b) =>
        (a['distanceMiles'] as double).compareTo(b['distanceMiles'] as double));
    return matches;
  }

  static Future<LatLng?> _pirepCenter(Map<String, Object?> args) async {
    final double? lat = numberArg(args, 'latitude');
    final double? lon = numberArg(args, 'longitude');
    if (lat != null && lon != null) {
      return LatLng(lat, lon);
    }
    final String station = stringArg(args, 'station').toUpperCase();
    if (station.isNotEmpty) {
      final airport = await MainDatabaseHelper.db.findAirport(AiSql.literal(station));
      if (airport != null) {
        return airport.coordinate;
      }
      final List<Destination> matches = await MainDatabaseHelper.db.findDestinations(AiSql.literal(station), exact: true);
      if (matches.isNotEmpty) {
        return matches.first.coordinate;
      }
      return null;
    }
    final Position? gps = _gps();
    if (gps != null) {
      return LatLng(gps.latitude, gps.longitude);
    }
    return Storage().route.getCurrentWaypoint()?.destination.coordinate;
  }

  static double _pirepRadiusMiles(Map<String, Object?> args) {
    final double? radiusNm = numberArg(args, 'radiusNm');
    if (radiusNm != null && radiusNm > 0) {
      return radiusNm * 1.150779;
    }
    final double? radiusMiles = numberArg(args, 'radiusMiles');
    if (radiusMiles != null && radiusMiles > 0) {
      return radiusMiles;
    }
    return defaultPirepRadiusMiles;
  }

  static Future<List<Airep>> _storedPireps() async {
    try {
      final List<Airep> cached = Storage()
          .airep
          .getAll()
          .whereType<Airep>()
          .toList();
      if (cached.isNotEmpty) {
        return cached;
      }
    } catch (_) {}
    return WeatherDatabaseHelper.db.getAllAirep();
  }

  static Map<String, Object?> destinationMap(Destination destination) {
    return <String, Object?>{
      'id': destination.locationID,
      'name': destination.facilityName,
      'type': destination.type,
      'latitude': destination.coordinate.latitude,
      'longitude': destination.coordinate.longitude,
      if (destination.elevation != null) 'elevationFt': destination.elevation!.round(),
    };
  }

  static Map<String, Object?> aircraftMap(Aircraft aircraft) {
    final Map<String, Object?> map = <String, Object?>{};
    aircraft.toMap().forEach((String key, dynamic value) {
      if (value == null) {
        return;
      }
      String text = value.toString().trim();
      if (text.isEmpty || text == '0' || text == '0.0') {
        return;
      }
      if ((key == 'takeoffData' || key == 'landingData' || key == 'cruiseData' || key == 'wnbData') &&
          text.length > 1500) {
        text = '${text.substring(0, 1500)}...';
      }
      map[key] = value is num ? value : text;
    });
    return map;
  }

  static Map<String, Object?> logEntryMap(LogEntry entry) {
    final Map<String, Object?> map = <String, Object?>{};
    entry.toMap().forEach((String key, dynamic value) {
      if (key == 'id' || value == null || value == 0 || value == false) {
        return;
      }
      if (key == 'date') {
        map[key] = value.toString().split('T').first;
        return;
      }
      map[key] = jsonSafe(value);
    });
    return map;
  }

  static Map<String, Object?> planMap(PlanRoute route) {
    final List<Map<String, Object?>> waypoints = <Map<String, Object?>>[];
    for (int i = 0; i < route.length; i++) {
      final Waypoint waypoint = route.getWaypointAt(i);
      final Map<String, Object?> item = destinationMap(waypoint.planDestination);
      item['altitudeFt'] = waypoint.effectiveAltitude(route.altitude);
      if (waypoint.cruiseKtas != null) {
        item['ktas'] = waypoint.cruiseKtas;
      }
      if (waypoint.cruiseGph != null) {
        item['gph'] = waypoint.cruiseGph;
      }
      if (waypoint.destination.calculations != null) {
        item['navlog'] = waypoint.destination.calculations!.getLog();
      }
      waypoints.add(item);
    }
    final Map<String, Object?> result = <String, Object?>{
      'name': route.name,
      'route': route.toString(),
      'altitudeFt': route.altitude,
      'forecastHour': route.fore,
      'currentWaypointIndex': route.currentWaypointIndex,
      'waypoints': waypoints,
    };
    final current = route.getCurrentWaypoint();
    if (current != null) {
      result['currentDestination'] = destinationMap(current.destination);
    }
    if (route.totalCalculations != null) {
      final calc = route.totalCalculations!;
      result['totals'] = <String, Object?>{
        'distanceNm': double.parse(calc.distance.toStringAsFixed(1)),
        'timeSec': calc.time.round(),
        'fuel': double.parse(calc.fuel.toStringAsFixed(1)),
        'groundSpeedKt': calc.groundSpeed.round(),
      };
    }
    return result;
  }

  static Future<Map<String, Object?>> stationWeather(String station) async {
    final Map<String, Object?> report = <String, Object?>{'station': station};
    try {
      final Weather? metar = Storage().metar.get(station);
      if (metar is Metar) {
        report['metar'] = metar.text;
        report['category'] = metar.category;
      }
    } catch (_) {}
    try {
      final Weather? taf = Storage().taf.get(station);
      if (taf is Taf) {
        report['taf'] = taf.text;
      }
    } catch (_) {}
    try {
      final Weather? notam = await Storage().notam.getSync(AiSql.literal(station)).timeout(const Duration(seconds: 8));
      if (notam is Notam && notam.text.trim().isNotEmpty) {
        String text = notam.text.trim();
        if (text.length > notamCharLimit) {
          text = '${text.substring(0, notamCharLimit)}...';
        }
        report['notam'] = text;
      }
    } catch (_) {}
    try {
      LatLng? coordinate;
      final airport = await MainDatabaseHelper.db.findAirport(AiSql.literal(station));
      coordinate = airport?.coordinate;
      if (coordinate == null) {
        final Weather? metar = Storage().metar.get(station);
        if (metar is Metar) {
          coordinate = metar.coordinate;
        }
      }
      if (coordinate != null) {
        int fore = 6;
        try {
          fore = Storage().route.fore;
        } catch (_) {}
        final String? winds = WindsCache.getWindsAtAll(coordinate, fore);
        if (winds != null && winds.trim().isNotEmpty) {
          report['windsAloft'] = winds;
        }
      }
    } catch (_) {}
    return report;
  }

  static List<String> weatherStations() {
    final List<String> stations = <String>[];
    void add(String? id) {
      if (id == null) {
        return;
      }
      final String station = id.trim().toUpperCase();
      if (station.isEmpty || stations.contains(station) || stations.length >= 8) {
        return;
      }
      stations.add(station);
    }

    try {
      add(Storage().route.getCurrentWaypoint()?.destination.locationID);
    } catch (_) {}
    try {
      for (final Destination destination in Storage().route.getAllDestinations()) {
        if (Destination.isAirport(destination.type)) {
          add(destination.locationID);
        }
      }
    } catch (_) {}
    try {
      add(Storage().settings.getCurrentPlateAirport());
    } catch (_) {}
    final Position? gps = _gps();
    if (gps != null) {
      try {
        add(Storage().metar.getClosestMetar(LatLng(gps.latitude, gps.longitude))?.station);
      } catch (_) {}
    }
    return stations;
  }

  static bool hasGpsFix(Position position) {
    return !(position.latitude == 0 && position.longitude == 0);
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

  static double? numberArg(Map<String, Object?> args, String key) {
    final Object? value = args[key];
    if (value is num) {
      return value.toDouble();
    }
    if (value is String) {
      return double.tryParse(value);
    }
    return null;
  }

  static Object? jsonSafe(Object? value) {
    if (value == null || value is String || value is num || value is bool) {
      return value;
    }
    if (value is List) {
      return value.map(jsonSafe).toList();
    }
    if (value is Map) {
      return value.map((dynamic key, dynamic item) => MapEntry(key.toString(), jsonSafe(item)));
    }
    return value.toString();
  }

  static Position? _gps() {
    try {
      final Position position = Storage().position;
      if (!hasGpsFix(position)) {
        return null;
      }
      return position;
    } catch (_) {
      return null;
    }
  }
}
