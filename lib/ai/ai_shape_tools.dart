import 'dart:convert';
import 'dart:math';

import 'package:avaremp/storage.dart';
import 'package:avaremp/utils/path_utils.dart';
import 'package:firebase_ai/firebase_ai.dart' hide LatLng;
import 'package:universal_io/io.dart';

/// Gemini tools that write GeoJSON shape files the app can load.
class AiShapeTools {
  static const int circlePoints = 36;

  static List<AutoFunctionDeclaration> declarations() {
    return <AutoFunctionDeclaration>[
      AutoFunctionDeclaration(
        name: 'create_shape_file',
        description:
            'Create a GeoJSON shape file in Documents after the pilot allows modifications. The pilot can load it from MAP Menu Documents. Pass shapesJson as a JSON array of point, polygon, or circle shapes, or pass a full GeoJSON FeatureCollection in geoJson.',
        parameters: <String, Schema>{
          'name': Schema.string(description: 'File name, with or without .geojson.'),
          'shapesJson': Schema.string(
              description:
                  'JSON array of shapes. Point: {type:point,name,latitude,longitude}. Polygon: {type:polygon,name,coordinates:[[lon,lat],...]}. Circle: {type:circle,name,latitude,longitude,radiusNm}.'),
          'geoJson': Schema.string(description: 'Optional full GeoJSON Feature, FeatureCollection, or geometry.'),
        },
        optionalParameters: const <String>['shapesJson', 'geoJson'],
        callable: createShapeFile,
      ),
      AutoFunctionDeclaration(
        name: 'list_shape_files',
        description: 'List GeoJSON shape files stored in Documents.',
        parameters: const <String, Schema>{},
        callable: (_) => listShapeFiles(),
      ),
    ];
  }

  static Future<Map<String, Object?>> createShapeFile(Map<String, Object?> args) async {
    final String name = fileName(stringArg(args, 'name'));
    if (name.isEmpty) {
      return <String, Object?>{'error': 'name is required.'};
    }
    try {
      final String geoJson = stringArg(args, 'geoJson');
      final String shapesJson = stringArg(args, 'shapesJson');
      final String content = geoJson.isNotEmpty ? normalizeGeoJson(geoJson) : geoJsonFromShapes(shapesJson);
      final String path = PathUtils.getFilePath(Storage().dataDir, name);
      await File(path).writeAsString(content);
      return <String, Object?>{
        'saved': true,
        'name': name,
        'path': path,
        'loadFrom': 'MAP → Menu → Documents. Tap the .geojson file, then turn on the GeoJSON map layer.',
      };
    } catch (e) {
      return <String, Object?>{'error': 'Shape file create failed: $e'};
    }
  }

  static Future<Map<String, Object?>> listShapeFiles() async {
    try {
      return <String, Object?>{'files': await shapeFileNames()};
    } catch (e) {
      return <String, Object?>{'error': 'Shape file list failed: $e'};
    }
  }

  static Future<List<String>> shapeFileNames() async {
    final List<String> paths = await PathUtils.getDocumentsNames(Storage().dataDir);
    return paths.where(PathUtils.isJSONFile).map(PathUtils.filename).toList();
  }

  static String geoJsonFromShapes(String shapesJson) {
    if (shapesJson.trim().isEmpty) {
      throw ArgumentError('shapesJson or geoJson is required.');
    }
    final Object? decoded = jsonDecode(shapesJson);
    if (decoded is! List) {
      throw ArgumentError('shapesJson must be a JSON array.');
    }
    final List<Map<String, Object?>> features = <Map<String, Object?>>[];
    for (final Object? item in decoded) {
      if (item is! Map) {
        continue;
      }
      features.add(featureFromShape(Map<String, Object?>.from(item)));
    }
    if (features.isEmpty) {
      throw ArgumentError('No shapes were provided.');
    }
    return jsonEncode(<String, Object?>{
      'type': 'FeatureCollection',
      'features': features,
    });
  }

  static String normalizeGeoJson(String geoJson) {
    final Object? decoded = jsonDecode(geoJson);
    if (decoded is! Map) {
      throw ArgumentError('geoJson must be a JSON object.');
    }
    final Map<String, Object?> map = Map<String, Object?>.from(decoded);
    final String type = (map['type'] ?? '').toString();
    if (type == 'FeatureCollection' || type == 'Feature') {
      return jsonEncode(map);
    }
    return jsonEncode(<String, Object?>{
      'type': 'Feature',
      'properties': <String, Object?>{},
      'geometry': map,
    });
  }

  static Map<String, Object?> featureFromShape(Map<String, Object?> shape) {
    final String type = stringArg(shape, 'type').toLowerCase();
    final String name = stringArg(shape, 'name');
    switch (type) {
      case 'point':
        return feature(name, <String, Object?>{
          'type': 'Point',
          'coordinates': <double>[requiredNumber(shape, 'longitude'), requiredNumber(shape, 'latitude')],
        });
      case 'polygon':
        final List<List<double>> ring = closedRing(coordinates(shape, minPoints: 3));
        return feature(name, <String, Object?>{
          'type': 'Polygon',
          'coordinates': <Object?>[ring],
        });
      case 'circle':
        return feature(name, <String, Object?>{
          'type': 'Polygon',
          'coordinates': <Object?>[
            circleRing(
              requiredNumber(shape, 'latitude'),
              requiredNumber(shape, 'longitude'),
              requiredNumber(shape, 'radiusNm'),
            ),
          ],
        });
      default:
        throw ArgumentError('Unsupported shape type $type.');
    }
  }

  static Map<String, Object?> feature(String name, Map<String, Object?> geometry) {
    return <String, Object?>{
      'type': 'Feature',
      'properties': <String, Object?>{'name': name},
      'geometry': geometry,
    };
  }

  static List<List<double>> coordinates(Map<String, Object?> shape, {required int minPoints}) {
    final Object? raw = shape['coordinates'];
    if (raw is! List || raw.length < minPoints) {
      throw ArgumentError('coordinates needs at least $minPoints [longitude, latitude] points.');
    }
    final List<List<double>> points = <List<double>>[];
    for (final Object? item in raw) {
      if (item is List && item.length >= 2 && item[0] is num && item[1] is num) {
        points.add(<double>[(item[0] as num).toDouble(), (item[1] as num).toDouble()]);
      } else if (item is Map) {
        final Map<String, Object?> point = Map<String, Object?>.from(item);
        points.add(<double>[requiredNumber(point, 'longitude'), requiredNumber(point, 'latitude')]);
      } else {
        throw ArgumentError('Each coordinate must be [longitude, latitude].');
      }
    }
    return points;
  }

  static List<List<double>> closedRing(List<List<double>> points) {
    if (points.first[0] != points.last[0] || points.first[1] != points.last[1]) {
      return <List<double>>[...points, points.first];
    }
    return points;
  }

  static List<List<double>> circleRing(double latitude, double longitude, double radiusNm) {
    if (radiusNm <= 0) {
      throw ArgumentError('radiusNm must be greater than 0.');
    }
    final List<List<double>> ring = <List<double>>[];
    final double latRad = latitude * pi / 180;
    final double dLat = radiusNm / 60.0;
    final double cosLat = cos(latRad).abs() < 0.01 ? 0.01 : cos(latRad);
    final double dLon = radiusNm / (60.0 * cosLat);
    for (int i = 0; i <= circlePoints; i++) {
      final double angle = 2 * pi * i / circlePoints;
      ring.add(<double>[
        longitude + dLon * sin(angle),
        latitude + dLat * cos(angle),
      ]);
    }
    return ring;
  }

  static String fileName(String name) {
    String cleaned = name.trim().replaceAll(RegExp(r'[\\/]+'), '_');
    if (cleaned.isEmpty) {
      return '';
    }
    if (!cleaned.toLowerCase().endsWith('.geojson')) {
      cleaned = '$cleaned.geojson';
    }
    return cleaned;
  }

  static String stringArg(Map<String, Object?> args, String key) {
    final Object? value = args[key];
    if (value == null) {
      return '';
    }
    return value.toString().trim();
  }

  static double requiredNumber(Map<String, Object?> args, String key) {
    final Object? value = args[key];
    if (value is num) {
      return value.toDouble();
    }
    if (value is String) {
      final double? parsed = double.tryParse(value);
      if (parsed != null) {
        return parsed;
      }
    }
    throw ArgumentError('$key is required.');
  }
}
