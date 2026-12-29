import 'package:avaremp/ai/ai_sql.dart';
import 'package:avaremp/ai/ai_tools.dart';
import 'package:avaremp/data/main_database_helper.dart';
import 'package:avaremp/data/user_database_helper.dart';
import 'package:avaremp/destination/destination.dart';
import 'package:avaremp/main_screen.dart';
import 'package:avaremp/storage.dart';
import 'package:avaremp/utils/path_utils.dart';
import 'package:firebase_ai/firebase_ai.dart' hide LatLng;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Gemini tools that open plates and CSUP, and read the Help manual as text.
class AiNavTools {
  static const String helpAsset = 'USER_MANUAL.md';
  static const int helpCharLimit = 8000;
  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  static String? pendingTab;

  static List<AutoFunctionDeclaration> declarations() {
    return <AutoFunctionDeclaration>[
      AutoFunctionDeclaration(
        name: 'list_plates',
        description: 'List downloaded approach plates and diagrams for an airport.',
        parameters: <String, Schema>{
          'identifier': Schema.string(description: 'Airport identifier, for example KBVY.'),
        },
        callable: listPlates,
      ),
      AutoFunctionDeclaration(
        name: 'show_plates',
        description:
            'Load an airport on the PLATE screen. Pass plate to open a named procedure, otherwise the airport diagram is shown.',
        parameters: <String, Schema>{
          'identifier': Schema.string(description: 'Airport identifier, for example KBVY.'),
          'plate': Schema.string(description: 'Optional plate name, for example ILS RWY 16 or AIRPORT DIAGRAM.'),
        },
        optionalParameters: const <String>['plate'],
        callable: showPlates,
      ),
      AutoFunctionDeclaration(
        name: 'list_csup',
        description: 'List Chart Supplement pages downloaded for an airport.',
        parameters: <String, Schema>{
          'identifier': Schema.string(description: 'Airport identifier, for example KBVY.'),
        },
        callable: listCsup,
      ),
      AutoFunctionDeclaration(
        name: 'show_csup',
        description:
            'Load an airport on the CSUP screen. Omit page to show the airport text page, or pass a CSUP page name.',
        parameters: <String, Schema>{
          'identifier': Schema.string(description: 'Airport identifier, for example KBVY.'),
          'page': Schema.string(description: 'Optional CSUP page name.'),
        },
        optionalParameters: const <String>['page'],
        callable: showCsup,
      ),
      AutoFunctionDeclaration(
        name: 'read_help',
        description:
            'Read the AvareX Help manual as text only. Pictures are omitted. Pass query or section to search. Omit both to list section titles.',
        parameters: <String, Schema>{
          'query': Schema.string(description: 'Optional words to find in the manual.'),
          'section': Schema.string(description: 'Optional section title, for example PLATE Tab.'),
        },
        optionalParameters: const <String>['query', 'section'],
        callable: readHelp,
      ),
    ];
  }

  static Future<Map<String, Object?>> listPlates(Map<String, Object?> args) async {
    final String? airport = await _airportId(args);
    if (airport == null) {
      return <String, Object?>{'error': 'Airport was not found.'};
    }
    final List<String> plates = await PathUtils.getPlatesSorted(Storage().dataDir, airport);
    return <String, Object?>{
      'airport': airport,
      'plates': plates,
      if (plates.isEmpty) 'note': 'No plates are downloaded for this airport.',
    };
  }

  static Future<Map<String, Object?>> showPlates(Map<String, Object?> args) async {
    final String? airport = await _airportId(args);
    if (airport == null) {
      return <String, Object?>{'error': 'Airport was not found.'};
    }
    final List<String> plates = await PathUtils.getPlatesSorted(Storage().dataDir, airport);
    if (plates.isEmpty) {
      return <String, Object?>{
        'error': 'No plates are downloaded for $airport. Download plates for that area first.',
        'airport': airport,
      };
    }
    final String requested = AiTools.stringArg(args, 'plate');
    String plate = plates.firstWhere(PathUtils.isAirportDiagram, orElse: () => plates.first);
    if (requested.isNotEmpty) {
      final String? matched = matchName(plates, requested);
      if (matched == null) {
        return <String, Object?>{
          'error': 'Plate $requested was not found for $airport.',
          'plates': plates,
        };
      }
      plate = matched;
    }
    await _selectAirport(airport);
    Storage().lastPlateAirport = airport;
    Storage().currentPlate = plate;
    Storage().plateTransform = Matrix4.identity();
    await Storage().loadPlate();
    pendingTab = 'plate';
    return <String, Object?>{
      'opened': 'PLATE',
      'airport': airport,
      'plate': plate,
      'plates': plates,
    };
  }

  static Future<Map<String, Object?>> listCsup(Map<String, Object?> args) async {
    final String? airport = await _airportId(args);
    if (airport == null) {
      return <String, Object?>{'error': 'Airport was not found.'};
    }
    final Map<String, String> pages = await PathUtils.getCsupPaths(Storage().dataDir, airport);
    return <String, Object?>{
      'airport': airport,
      'pages': <String>['CSUP', ...pages.keys],
    };
  }

  static Future<Map<String, Object?>> showCsup(Map<String, Object?> args) async {
    final String? airport = await _airportId(args);
    if (airport == null) {
      return <String, Object?>{'error': 'Airport was not found.'};
    }
    final Map<String, String> pages = await PathUtils.getCsupPaths(Storage().dataDir, airport);
    final String requested = AiTools.stringArg(args, 'page');
    String page = '@text';
    if (requested.isNotEmpty && requested.toUpperCase() != 'CSUP') {
      final String? matched = matchName(pages.keys.toList(), requested);
      if (matched == null) {
        return <String, Object?>{
          'error': 'CSUP page $requested was not found for $airport.',
          'pages': <String>['CSUP', ...pages.keys],
        };
      }
      page = matched;
    }
    await _selectAirport(airport);
    Storage().lastCsupAirport = airport;
    Storage().currentCsup = page;
    pendingTab = 'csup';
    return <String, Object?>{
      'opened': 'CSUP',
      'airport': airport,
      'page': page == '@text' ? 'CSUP' : page,
      'pages': <String>['CSUP', ...pages.keys],
    };
  }

  static Future<Map<String, Object?>> readHelp(Map<String, Object?> args) async {
    try {
      final String raw = await rootBundle.loadString(helpAsset);
      return helpResult(
        markdown: raw,
        query: AiTools.stringArg(args, 'query'),
        section: AiTools.stringArg(args, 'section'),
      );
    } catch (e) {
      return <String, Object?>{'error': 'Help manual unavailable: $e'};
    }
  }

  static Map<String, Object?> helpResult({
    required String markdown,
    String query = '',
    String section = '',
  }) {
    final String text = stripHelpMarkdown(markdown);
    final List<HelpSection> sections = splitHelpSections(text);
    if (query.trim().isEmpty && section.trim().isEmpty) {
      return <String, Object?>{
        'sections': sections.map((HelpSection item) => item.title).toList(),
        'note': 'Pass query or section to read Help text. Pictures are omitted.',
      };
    }
    final String needle = (section.trim().isNotEmpty ? section : query).toLowerCase();
    final List<HelpSection> titleMatches = sections
        .where((HelpSection item) => item.title.toLowerCase().contains(needle))
        .toList();
    final List<HelpSection> matches = titleMatches.isNotEmpty
        ? titleMatches
        : sections.where((HelpSection item) => item.body.toLowerCase().contains(needle)).toList();
    if (matches.isEmpty) {
      return <String, Object?>{
        'query': needle,
        'matches': <String>[],
        'note': 'No Help section matched.',
      };
    }
    final StringBuffer out = StringBuffer();
    for (final HelpSection item in matches) {
      if (out.isNotEmpty) {
        out.writeln();
      }
      out.writeln('## ${item.title}');
      out.writeln(item.body.trim());
      if (out.length >= helpCharLimit) {
        break;
      }
    }
    String body = out.toString().trim();
    final bool truncated = body.length > helpCharLimit;
    if (truncated) {
      body = '${body.substring(0, helpCharLimit)}...';
    }
    return <String, Object?>{
      'query': needle,
      'matchCount': matches.length,
      'text': body,
      if (truncated) 'truncated': true,
    };
  }

  static String stripHelpMarkdown(String markdown) {
    return markdown
        .replaceAll(RegExp(r'!\[[^\]]*\]\([^)]+\)'), '')
        .replaceAll(RegExp(r'<img\b[^>]*>', caseSensitive: false), '')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
  }

  static List<HelpSection> splitHelpSections(String text) {
    final List<HelpSection> sections = <HelpSection>[];
    final List<String> lines = text.split('\n');
    String title = 'Introduction';
    final StringBuffer body = StringBuffer();
    void flush() {
      sections.add(HelpSection(title: title, body: body.toString().trim()));
      body.clear();
    }

    for (final String line in lines) {
      final Match? heading = RegExp(r'^#{1,3}\s+(.*)$').firstMatch(line);
      if (heading != null) {
        if (body.isNotEmpty || sections.isNotEmpty) {
          flush();
        }
        title = heading.group(1)!.trim();
        continue;
      }
      body.writeln(line);
    }
    flush();
    return sections.where((HelpSection item) => item.title.isNotEmpty).toList();
  }

  static String? matchName(List<String> names, String requested) {
    final String want = requested.trim().toUpperCase();
    if (want.isEmpty) {
      return null;
    }
    for (final String name in names) {
      if (name.toUpperCase() == want) {
        return name;
      }
    }
    for (final String name in names) {
      if (name.toUpperCase().contains(want)) {
        return name;
      }
    }
    return null;
  }

  static void openPending() {
    final String? tab = pendingTab;
    pendingTab = null;
    if (tab == null) {
      return;
    }
    navigatorKey.currentState?.popUntil((Route<dynamic> route) => route.isFirst);
    if (tab == 'plate') {
      MainScreenState.gotoPlate();
    } else if (tab == 'csup') {
      MainScreenState.gotoCsup();
    } else if (tab == 'map') {
      MainScreenState.gotoMap();
    }
  }

  static Future<String?> _airportId(Map<String, Object?> args) async {
    final String identifier = AiTools.stringArg(args, 'identifier');
    return AiTools.resolveAirportIdentifier(identifier);
  }

  static Future<void> _selectAirport(String airport) async {
    Storage().settings.setCurrentPlateAirport(airport);
    Storage().plateAirportChange.value++;
    try {
      final Destination? destination = await MainDatabaseHelper.db.findAirport(AiSql.literal(airport));
      if (destination != null) {
        await UserDatabaseHelper.db.addRecent(destination);
      }
    } catch (_) {}
  }
}

class HelpSection {
  const HelpSection({required this.title, required this.body});

  final String title;
  final String body;
}
