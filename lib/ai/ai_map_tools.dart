import 'package:avaremp/ai/ai_nav_tools.dart';
import 'package:avaremp/ai/ai_tools.dart';
import 'package:avaremp/instruments/instrument_list.dart';
import 'package:avaremp/map_screen.dart';
import 'package:avaremp/storage.dart';
import 'package:firebase_ai/firebase_ai.dart' hide LatLng;

/// Gemini tools that change map layers, weather products, and instruments.
class AiMapTools {
  static const Map<String, String> layerAliases = <String, String>{
    'WEATHER': 'Weather',
    'WEATHER LAYER': 'Weather',
    'INSTRUMENT': 'Instruments',
    'INSTRUMENTS': 'Instruments',
    'TRAFFIC': 'Traffic',
    'TFR': 'TFR',
    'PLATE': 'Plate',
    'ELEVATION': 'Elevation',
    'GEOJSON': 'GeoJSON',
    'PFD': 'PFD',
  };

  static const Map<String, String> productAliases = <String, String>{
    'RADAR': 'Radar',
    'RADAR LAYER': 'Radar',
    'NEXRAD': 'Radar',
    'INTERNET RADAR': 'Radar',
    'WEATHER RADAR': 'Radar',
    'CEILING': 'Ceiling',
    'WIND': 'Wind Vectors',
    'WINDS': 'Wind Vectors',
    'WIND VECTORS': 'Wind Vectors',
    'ADSB RADAR': 'ADS-B Radar',
    'ADS-B RADAR': 'ADS-B Radar',
    'ADS B RADAR': 'ADS-B Radar',
  };

  static List<AutoFunctionDeclaration> declarations() {
    return <AutoFunctionDeclaration>[
      AutoFunctionDeclaration(
        name: 'list_map_display',
        description:
            'List map layers, weather products under Weather, and instruments, with whether each is on.',
        parameters: const <String, Schema>{},
        callable: (_) => listMapDisplay(),
      ),
      AutoFunctionDeclaration(
        name: 'set_map_layer',
        description:
            'Turn a MAP layer on or off, such as Weather, Traffic, TFR, or Instruments. Use this when the pilot asks to turn a layer on or off. Do not only explain how.',
        parameters: <String, Schema>{
          'name': Schema.string(description: 'Layer name, for example Weather or Instruments.'),
          'on': Schema.boolean(description: 'True to turn the layer on, false to turn it off. Default true.'),
        },
        optionalParameters: const <String>['on'],
        callable: setMapLayer,
      ),
      AutoFunctionDeclaration(
        name: 'set_weather_product',
        description:
            'Turn a Weather product on or off, such as Radar, Ceiling, Wind Vectors, or ADS-B Radar. Turning a product on also turns the Weather layer on. Do not only explain how.',
        parameters: <String, Schema>{
          'name': Schema.string(description: 'Weather product name, for example Radar.'),
          'on': Schema.boolean(description: 'True to turn the product on, false to turn it off. Default true.'),
        },
        optionalParameters: const <String>['on'],
        callable: setWeatherProduct,
      ),
      AutoFunctionDeclaration(
        name: 'set_instrument',
        description:
            'Show or hide a map instrument, such as VSR, ALT, or GS. Showing an instrument also turns the Instruments layer on. Do not only explain how.',
        parameters: <String, Schema>{
          'name': Schema.string(description: 'Instrument code or name, for example VSR or Vertical Speed Required.'),
          'on': Schema.boolean(description: 'True to show the instrument, false to hide it. Default true.'),
        },
        optionalParameters: const <String>['on'],
        callable: setInstrument,
      ),
    ];
  }

  static Future<Map<String, Object?>> listMapDisplay() async {
    return displayState();
  }

  static Future<Map<String, Object?>> setMapLayer(Map<String, Object?> args) async {
    final String requested = AiTools.stringArg(args, 'name');
    final bool on = onArg(args);
    final List<String> layers = Storage().settings.getLayers();
    final String? name = resolveName(layers, requested, layerAliases);
    if (name == null) {
      return <String, Object?>{'error': 'Layer $requested was not found.', 'layers': layers};
    }
    _setLayerOpacity(name, on ? 1.0 : 0.0);
    _refreshMap();
    AiNavTools.pendingTab = 'map';
    return <String, Object?>{
      'layer': name,
      'on': on,
      ...displayState(),
    };
  }

  static Future<Map<String, Object?>> setWeatherProduct(Map<String, Object?> args) async {
    final String requested = AiTools.stringArg(args, 'name');
    final bool on = onArg(args);
    final List<String> products = Storage().settings.getWeatherProducts();
    final String? name = resolveName(products, requested, productAliases);
    if (name == null) {
      return <String, Object?>{'error': 'Weather product $requested was not found.', 'products': products};
    }
    if (on) {
      _setLayerOpacity('Weather', 1.0);
    }
    _setProductOpacity(name, on ? 1.0 : 0.0);
    _refreshMap();
    AiNavTools.pendingTab = 'map';
    return <String, Object?>{
      'product': name,
      'on': on,
      if (name == 'Radar') 'note': 'Radar needs internet.',
      ...displayState(),
    };
  }

  static Future<Map<String, Object?>> setInstrument(Map<String, Object?> args) async {
    final String requested = AiTools.stringArg(args, 'name');
    final bool on = onArg(args);
    final String? code = resolveInstrument(requested);
    if (code == null) {
      return <String, Object?>{
        'error': 'Instrument $requested was not found.',
        'instruments': InstrumentList.instrumentCodes(),
      };
    }
    if (on) {
      _setLayerOpacity('Instruments', 1.0);
    }
    InstrumentListState.setShown(code, on);
    _refreshMap();
    AiNavTools.pendingTab = 'map';
    return <String, Object?>{
      'instrument': code,
      'name': InstrumentList.instrumentName(code),
      'on': on,
      ...displayState(),
    };
  }

  static Map<String, Object?> displayState() {
    final List<String> layers = Storage().settings.getLayers();
    final List<double> layerOpacity = Storage().settings.getLayersOpacity();
    final List<String> products = Storage().settings.getWeatherProducts();
    final List<double> productOpacity = _padded(Storage().settings.getWeatherProductsOpacity(), products.length);
    final List<String> visible = InstrumentListState.visibleCodes();
    return <String, Object?>{
      'layers': <Map<String, Object?>>[
        for (int i = 0; i < layers.length; i++)
          <String, Object?>{'name': layers[i], 'on': i < layerOpacity.length && layerOpacity[i] > 0},
      ],
      'weatherProducts': <Map<String, Object?>>[
        for (int i = 0; i < products.length; i++)
          <String, Object?>{'name': products[i], 'on': productOpacity[i] > 0},
      ],
      'instruments': <Map<String, Object?>>[
        for (final String code in InstrumentList.instrumentCodes())
          <String, Object?>{
            'code': code,
            'name': InstrumentList.instrumentName(code),
            'on': visible.contains(code),
          },
      ],
    };
  }

  static String? resolveName(List<String> names, String requested, Map<String, String> aliases) {
    final String want = requested.trim();
    if (want.isEmpty) {
      return null;
    }
    final String? alias = aliases[want.toUpperCase()];
    if (alias != null && names.contains(alias)) {
      return alias;
    }
    return AiNavTools.matchName(names, want);
  }

  static String? resolveInstrument(String requested) {
    final String want = requested.trim();
    if (want.isEmpty) {
      return null;
    }
    final List<String> codes = InstrumentList.instrumentCodes();
    final String? byCode = AiNavTools.matchName(codes, want);
    if (byCode != null) {
      return byCode;
    }
    final String upper = want.toUpperCase();
    for (final String code in codes) {
      if (InstrumentList.instrumentName(code).toUpperCase() == upper ||
          InstrumentList.instrumentName(code).toUpperCase().contains(upper)) {
        return code;
      }
    }
    return null;
  }

  static bool onArg(Map<String, Object?> args) {
    if (!args.containsKey('on') || args['on'] == null) {
      return true;
    }
    final Object? value = args['on'];
    if (value is bool) {
      return value;
    }
    if (value is String) {
      final String text = value.toLowerCase();
      return text != 'false' && text != '0' && text != 'off';
    }
    if (value is num) {
      return value != 0;
    }
    return true;
  }

  static void _setLayerOpacity(String name, double value) {
    final List<String> layers = Storage().settings.getLayers();
    final List<double> opacity = List<double>.from(Storage().settings.getLayersOpacity());
    final int index = layers.indexOf(name);
    if (index < 0) {
      return;
    }
    while (opacity.length < layers.length) {
      opacity.add(0);
    }
    opacity[index] = value;
    Storage().settings.setLayersOpacity(opacity);
  }

  static void _setProductOpacity(String name, double value) {
    final List<String> products = Storage().settings.getWeatherProducts();
    final List<double> opacity = _padded(Storage().settings.getWeatherProductsOpacity(), products.length);
    final int index = products.indexOf(name);
    if (index < 0) {
      return;
    }
    opacity[index] = value;
    Storage().settings.setWeatherProductsOpacity(opacity);
  }

  static List<double> _padded(List<double> values, int length) {
    final List<double> opacity = List<double>.from(values);
    while (opacity.length < length) {
      opacity.add(0);
    }
    if (opacity.length > length) {
      return opacity.sublist(0, length);
    }
    return opacity;
  }

  static void _refreshMap() {
    MapScreenState.refreshMap();
  }
}
