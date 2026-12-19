import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive_io.dart';
import 'package:avaremp/chart/chart_extract.dart';
import 'package:flutter_test/flutter_test.dart';

Archive _decode(List<int> zip) => ZipDecoder().decodeBytes(zip);

void main() {
  late Directory dir;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('chart_extract_test');
  });

  tearDown(() {
    dir.deleteSync(recursive: true);
  });

  List<int> makeZip(Uint8List data) {
    final Archive a = Archive()..add(ArchiveFile('main.db', data.length, data));
    return ZipEncoder().encode(a);
  }

  test('extracts, replaces old file and removes stale sqlite side files', () {
    final Uint8List data = Uint8List.fromList(List.generate(300000, (i) => i % 251));
    final String out = '${dir.path}/main.db';
    File(out).writeAsStringSync('old');
    File('$out-wal').writeAsStringSync('stale');
    File('$out-journal').writeAsStringSync('stale');

    extractFileStreaming(_decode(makeZip(data)).first, out);

    expect(File(out).readAsBytesSync(), data);
    expect(File('$out-wal').existsSync(), isFalse);
    expect(File('$out-journal').existsSync(), isFalse);
    expect(File('$out.part').existsSync(), isFalse);
  });

  test('replaces a file that Windows still has open for a moment', () async {
    final Uint8List data = Uint8List.fromList(List.generate(300000, (i) => i % 251));
    final String out = '${dir.path}${Platform.pathSeparator}main.db';
    File(out).writeAsStringSync('old');

    final ReceivePort ready = ReceivePort();
    await Isolate.spawn(_holdFileBriefly, <Object>[out, ready.sendPort]);
    await ready.first;

    extractFileStreaming(_decode(makeZip(data)).first, out);

    expect(File(out).readAsBytesSync(), data);
    expect(File('$out.part').existsSync(), isFalse);
  });

  test('damaged entry keeps the old file and leaves no partial file', () {
    final Uint8List data = Uint8List.fromList(List.generate(300000, (i) => i % 251));
    final String out = '${dir.path}/main.db';
    File(out).writeAsStringSync('old');

    final ArchiveFile f = _decode(makeZip(data)).first;
    f.crc32 = (f.crc32! ^ 0xdeadbeef) & 0xffffffff; // simulate corruption

    expect(() => extractFileStreaming(f, out), throwsA(isA<ChartExtractException>()));
    expect(File(out).readAsStringSync(), 'old');
    expect(File('$out.part').existsSync(), isFalse);
  });
}

/// Holds [args] path open, signals [SendPort], then releases it.
void _holdFileBriefly(List<Object> args) {
  final String path = args[0] as String;
  final SendPort send = args[1] as SendPort;
  final RandomAccessFile open = File(path).openSync();
  send.send(true);
  sleep(const Duration(milliseconds: 300));
  open.closeSync();
}
