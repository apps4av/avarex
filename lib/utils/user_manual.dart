import 'package:avaremp/constants.dart';
import 'package:avaremp/storage.dart';
import 'package:avaremp/utils/path_utils.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:universal_io/io.dart';
import 'package:yaml/yaml.dart';

/// The user manual published on the AvareX website and opened from Help.
class UserManual {
  static const String siteUrl = 'https://avarex.apps4av.org';
  static const String latestPdfUrl = '$siteUrl/USER_MANUAL.pdf';
  static const Duration downloadTimeout = Duration(seconds: 90);

  /// Downloads this version's manual from the website into the documents folder
  /// as `User Manual X.Y.Z.pdf`. Called when Help is opened. If the download
  /// fails, a previously saved copy of this version is used. An older
  /// `USER_MANUAL.pdf` or a previous version's file is removed then, so
  /// Documents shows this release's manual.
  static Future<String?> install() async {
    if (kIsWeb || !Constants.shouldShowPdf) {
      return null;
    }
    final String version = await _versionName();
    final String name = fileNameForVersion(version);
    final Directory dir = Directory(Storage().dataDir);
    final File file = File(PathUtils.getFilePath(dir.path, name));
    Uint8List? bytes = await _downloadPdf(versionedPdfUrl(version));
    bytes ??= await _downloadPdf(latestPdfUrl);
    if (bytes != null) {
      await file.writeAsBytes(bytes, flush: true);
      await _removeOlder(dir, name);
      return file.path;
    }
    if (await file.exists() && isPdf(await file.readAsBytes())) {
      await _removeOlder(dir, name);
      return file.path;
    }
    return null;
  }

  static String fileNameForVersion(String version) => 'User Manual $version.pdf';

  static String versionedPdfUrl(String version) => '$siteUrl/USER_MANUAL-$version.pdf';

  static bool isPdf(List<int> bytes) {
    return bytes.length >= 5 &&
        bytes[0] == 0x25 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x44 &&
        bytes[3] == 0x46 &&
        bytes[4] == 0x2D;
  }

  /// True for a manual this app wrote for another release.
  static bool isOlderManual(String name, String current) {
    if (name == current) {
      return false;
    }
    if (name == 'USER_MANUAL.pdf' || name == 'USER_MANUAL.pdf.stamp') {
      return true;
    }
    return RegExp(r'^User Manual \d+\.\d+\.\d+\.pdf$').hasMatch(name);
  }

  static Future<Uint8List?> _downloadPdf(String url) async {
    try {
      final http.Response response = await http.get(
        Uri.parse(url),
        headers: const <String, String>{'User-Agent': 'AvareX'},
      ).timeout(downloadTimeout);
      if (response.statusCode != 200 || !isPdf(response.bodyBytes)) {
        return null;
      }
      return response.bodyBytes;
    } catch (_) {
      return null;
    }
  }

  static Future<String> _versionName() async {
    final String raw = await rootBundle.loadString('pubspec.yaml');
    final dynamic doc = loadYaml(raw);
    final String name = doc['version'].toString().split('+').first.trim();
    if (!RegExp(r'^\d+\.\d+\.\d+$').hasMatch(name)) {
      throw FormatException('Unexpected app version: $name');
    }
    return name;
  }

  static Future<void> _removeOlder(Directory dir, String current) async {
    await for (final FileSystemEntity entity in dir.list()) {
      if (entity is! File) {
        continue;
      }
      if (isOlderManual(PathUtils.filename(entity.path), current)) {
        try {
          await entity.delete();
        } catch (_) {}
      }
    }
  }
}
