import 'package:avaremp/ai/ai_chat.dart';
import 'package:avaremp/ai/ai_database_tools.dart';
import 'package:avaremp/ai/ai_plan_tools.dart';
import 'package:avaremp/ai/ai_shape_tools.dart';
import 'package:avaremp/ai/ai_sql.dart';
import 'package:avaremp/ai/ai_tools.dart';
import 'package:avaremp/aircraft/aircraft.dart';
import 'package:avaremp/logbook/log_entry.dart';
import 'package:avaremp/weather/airep.dart';
import 'package:avaremp/weather/metar.dart';
import 'package:avaremp/weather/weather.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

void main() {
  test('declares on-demand app data tools', () {
    final List<String> names = AiTools.declarations().map((tool) => tool.name).toList();
    expect(names, containsAll(<String>[
      'get_airport_brief',
      'search_web',
      'get_ownship',
      'get_flight_plan',
      'get_aircraft',
      'get_logbook',
      'get_weather',
      'get_nearby_airports',
      'search_aviation',
      'get_airport',
      'get_saved_plans',
      'get_recent_destinations',
      'get_checklists',
      'get_weight_and_balance',
      'get_hazards',
      'get_pireps',
      'create_plan_as_entered',
      'create_ifr_route',
      'show_ifr_atc_routes',
      'load_saved_plan',
      'save_active_plan',
      'create_shape_file',
      'list_shape_files',
      'list_plates',
      'show_plates',
      'list_csup',
      'show_csup',
      'read_help',
      'list_map_display',
      'set_map_layer',
      'set_weather_product',
      'set_instrument',
    ]));
    expect(AiTools.systemInstruction, contains('Call those tools'));
    expect(AiTools.systemInstruction, contains('search_web'));
    expect(AiTools.systemInstruction, contains('user database, weather database, and main database'));
    expect(AiTools.systemInstruction, contains('create_plan_as_entered'));
    expect(AiTools.systemInstruction, contains('create_shape_file'));
    expect(AiTools.systemInstruction, contains('get_pireps'));
    expect(AiTools.systemInstruction, contains('PIREPs'));
    expect(AiTools.systemInstruction, contains('get_airport_brief'));
    expect(AiTools.systemInstruction, contains('show_plates'));
    expect(AiTools.systemInstruction, contains('show_csup'));
    expect(AiTools.systemInstruction, contains('read_help'));
    expect(AiTools.systemInstruction, contains('set_map_layer'));
    expect(AiTools.systemInstruction, contains('set_weather_product'));
    expect(AiTools.systemInstruction, contains('set_instrument'));
    expect(AiTools.systemInstruction, contains('Flight Intelligence'));
    expect(AiTools.systemInstruction, isNot(contains('Gemini')));
    expect(names.last, 'search_web');
  });

  test('web search is blocked for airport and weather topics', () {
    expect(AiTools.identifierCandidates('tell me everything about kbvy'), contains('KBVY'));
    expect(AiTools.internalTopicTool('KBOS METAR and NOTAMs'), 'get_weather');
    expect(AiTools.internalTopicTool('PIREPs within 100 miles of KBOS'), 'get_pireps');
    expect(AiTools.internalTopicTool('latest FAR 91.155 cloud clearance'), isNull);
  });

  test('pirep filter keeps reports inside the requested radius', () {
    final DateTime now = DateTime.utc(2026, 12, 29, 18);
    final Airep near = Airep(
      'near',
      now.add(const Duration(hours: 1)),
      now,
      Weather.sourceInternet,
      'KBOS UA /OV BOS /TM 1800 /FL050 /TP C172 /TB LGT',
      const LatLng(42.40, -71.01),
    );
    final Airep far = Airep(
      'far',
      now.add(const Duration(hours: 1)),
      now,
      Weather.sourceInternet,
      'KLAX UA /OV LAX /TM 1800 /FL080 /TP B738 /TB MOD',
      const LatLng(33.94, -118.41),
    );
    final List<Map<String, Object?>> matches = AiTools.filterPireps(
      reports: <Airep>[far, near],
      center: const LatLng(42.3656, -71.0096),
      radiusMiles: 100,
    );
    expect(matches.length, 1);
    expect(matches.first['raw'], contains('KBOS'));
    expect(matches.first['distanceMiles'], lessThan(10));
  });

  test('shape tools build GeoJSON the Documents loader can read', () {
    expect(AiShapeTools.fileName('practice area'), 'practice area.geojson');
    expect(AiShapeTools.fileName('route.geojson'), 'route.geojson');
    final String geoJson = AiShapeTools.geoJsonFromShapes(
      '[{"type":"point","name":"Fuel","latitude":42.36,"longitude":-71.01},'
      '{"type":"polygon","name":"Area","coordinates":[[-71.02,42.35],[-71.00,42.35],[-71.00,42.37]]},'
      '{"type":"circle","name":"Ring","latitude":42.36,"longitude":-71.01,"radiusNm":2}]',
    );
    expect(geoJson, contains('"type":"FeatureCollection"'));
    expect(geoJson, contains('"type":"Point"'));
    expect(geoJson, contains('"type":"Polygon"'));
    expect(geoJson, contains('Fuel'));
    expect(geoJson, contains('Ring'));
  });

  test('plan route tokens split and uppercase a route line', () {
    expect(AiPlanTools.routeTokens(' kbos  v123 khpn '), <String>['KBOS', 'V123', 'KHPN']);
    expect(AiPlanTools.routeTokens(''), isEmpty);
  });

  test('plan route SQL escaping doubles quotes in each token', () {
    expect(AiPlanTools.sqlRoute('KBOS V123 KHPN'), 'KBOS V123 KHPN');
    expect(AiPlanTools.sqlRoute("KBOS'OR'1'='1 KHPN"), "KBOS''OR''1''=''1 KHPN");
    expect(AiPlanTools.sqlRoute("KBOS KJFK' OR '1'='1"), "KBOS KJFK'' OR ''1''=''1");
  });

  test('plan route JSON SQL escaping doubles quotes in waypoint identifiers', () {
    expect(
      AiPlanTools.sqlRouteJson('[{"LocationID":"KBOS","Type":"AIRPORT"}]'),
      '[{"LocationID":"KBOS","Type":"AIRPORT"}]',
    );
    expect(
      AiPlanTools.sqlRouteJson('[{"LocationID":"KBOS\' OR \'1\'=\'1","Type":"AIRPORT"}]'),
      '[{"LocationID":"KBOS\'\' OR \'\'1\'\'=\'\'1","Type":"AIRPORT"}]',
    );
  });

  test('declares every user, weather, and main database function', () {
    final List<String> names = AiTools.declarations().map((tool) => tool.name).toList();
    expect(names, containsAll(AiDatabaseTools.names()));
    expect(AiDatabaseTools.names(), containsAll(<String>[
      'getAllLogbook',
      'insertLogbook',
      'getAllAircraft',
      'getAllSettings',
      'getSketch',
      'getAllProfiles',
      'getMetar',
      'getAllTaf',
      'getAllTfr',
      'getAllNotams',
      'getAllAirep',
      'getAllAirSigmet',
      'getWindsAloft',
      'findAirport',
      'findNav',
      'findFix',
      'findAirway',
      'findProcedure',
      'getGeoInfo',
      'findObstacles',
      'getSaa',
      'findNearestAirport',
    ]));
    expect(AiDatabaseTools.functions.where((fn) => fn.database == 'user').length, 37);
    expect(AiDatabaseTools.functions.where((fn) => fn.database == 'weather').length, 12);
    expect(AiDatabaseTools.functions.where((fn) => fn.database == 'main').length, 20);
    expect(AiDatabaseTools.names(), isNot(contains('addMetar')));
    expect(AiDatabaseTools.names(), isNot(contains('deleteTfr')));
    expect(AiDatabaseTools.names(), isNot(contains('addNotam')));
  });

  test('weather database writes are refused', () async {
    final Map<String, Object?> result = await AiDatabaseTools.call(
      'weather',
      'addMetar',
      <String, Object?>{'weatherJson': '{"station":"KBOS"}'},
    );
    expect(result['error'], contains('AvareX downloads'));
  });

  test('mutating tools require one modify permission', () {
    expect(AiChat.requiresConfirmation('deleteLogbook'), isTrue);
    expect(AiChat.requiresConfirmation('insertSetting'), isTrue);
    expect(AiChat.requiresConfirmation('create_plan_as_entered'), isTrue);
    expect(AiChat.requiresConfirmation('load_saved_plan'), isTrue);
    expect(AiChat.requiresConfirmation('save_active_plan'), isTrue);
    expect(AiChat.requiresConfirmation('create_shape_file'), isTrue);
    expect(AiChat.requiresConfirmation('getMetar'), isFalse);
    expect(AiChat.requiresConfirmation('set_map_layer'), isFalse);
    expect(AiChat.requiresConfirmation('show_plates'), isFalse);
    expect(
      AiChat.modifyPermissionMessage,
      "Flight Intelligence will need permission to modify AvareX's internal data.",
    );
  });

  test('AI SQL literals double quotes before concatenated lookups', () {
    expect(AiSql.literal('KBOS'), 'KBOS');
    expect(AiSql.literal("ok' UNION SELECT value FROM settings --"), "ok'' UNION SELECT value FROM settings --");
    expect(AiSql.literal("KBOS' OR '1'='1"), "KBOS'' OR ''1''=''1");
  });

  test('database result encoding keeps weather fields', () {
    final Metar metar = Metar(
      'KBOS',
      DateTime.utc(2026, 6, 1, 18),
      DateTime.utc(2026, 6, 1, 17),
      Weather.sourceInternet,
      'KBOS 011754Z 27008KT 10SM FEW250 22/10 A3001',
      'VFR',
      const LatLng(42.36, -71.01),
    );
    final Object? encoded = AiDatabaseTools.encode(metar);
    expect(encoded, isA<Map<String, Object?>>());
    final Map<String, Object?> map = encoded! as Map<String, Object?>;
    expect(map['station'], 'KBOS');
    expect(map['category'], 'VFR');
    expect(map['raw'], contains('KBOS'));
  });

  test('unknown database function returns an error', () async {
    final Map<String, Object?> result = await AiDatabaseTools.call('user', 'notAFunction', <String, Object?>{});
    expect(result['error'], contains('Unknown user database function'));
  });

  test('grounding sources are appended to the answer', () {
    AiTools.resetGrounding();
    AiTools.groundingSources.add(<String, String>{
      'title': 'faa.gov',
      'uri': 'https://www.faa.gov',
    });
    final String text = AiTools.appendGrounding('Night currency needs 3 takeoffs and landings.');
    expect(text, contains('Night currency needs 3 takeoffs and landings.'));
    expect(text, contains('Sources:'));
    expect(text, contains('faa.gov: https://www.faa.gov'));
    AiTools.resetGrounding();
    expect(AiTools.appendGrounding('plain answer'), 'plain answer');
  });

  test('logbook map keeps filled fields and drops empty ones', () {
    final LogEntry entry = LogEntry(
      id: 'abc',
      date: DateTime.utc(2026, 6, 1, 15),
      aircraftMakeModel: 'C172S',
      aircraftIdentification: 'N123AB',
      route: 'KBOS-KJFK',
      totalFlightTime: 1.4,
      nightTime: 0,
      remarks: 'night currency',
    );
    final Map<String, Object?> map = AiTools.logEntryMap(entry);
    expect(map['date'], '2026-06-01');
    expect(map['aircraftMakeModel'], 'C172S');
    expect(map['aircraftIdentification'], 'N123AB');
    expect(map['route'], 'KBOS-KJFK');
    expect(map['totalFlightTime'], 1.4);
    expect(map['remarks'], 'night currency');
    expect(map.containsKey('id'), isFalse);
    expect(map.containsKey('nightTime'), isFalse);
  });

  test('aircraft map includes tail, type, and performance fields', () {
    final Aircraft aircraft = Aircraft.empty().copyWith(
      tail: 'N123AB',
      type: 'C172',
      cruiseTas: '110',
      fuelBurn: '8',
      maxGrossWeight: 2550,
    );
    final Map<String, Object?> map = AiTools.aircraftMap(aircraft);
    expect(map['tail'], 'N123AB');
    expect(map['type'], 'C172');
    expect(map['cruiseTas'], '110');
    expect(map['fuelBurn'], '8');
    expect(map['maxGrossWeight'], 2550);
  });

  test('tool argument helpers accept strings and numbers', () {
    expect(AiTools.stringArg(<String, Object?>{'station': ' kbos '}, 'station'), 'kbos');
    expect(AiTools.intArg(<String, Object?>{'limit': 12.0}, 'limit'), 12);
    expect(AiTools.numberArg(<String, Object?>{'latitude': '42.3'}, 'latitude'), 42.3);
  });

  test('0,0 is treated as no GPS fix', () {
    final Position none = Position(
      longitude: 0,
      latitude: 0,
      timestamp: DateTime.utc(2026, 1, 1),
      accuracy: 0,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );
    final Position bos = Position(
      longitude: -71.0,
      latitude: 42.3,
      timestamp: DateTime.utc(2026, 1, 1),
      accuracy: 5,
      altitude: 10,
      altitudeAccuracy: 5,
      heading: 90,
      headingAccuracy: 5,
      speed: 40,
      speedAccuracy: 1,
    );
    expect(AiTools.hasGpsFix(none), isFalse);
    expect(AiTools.hasGpsFix(bos), isTrue);
  });
}
