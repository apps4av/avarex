import 'package:avaremp/weather/tfr.dart';
import 'package:latlong2/latlong.dart';
import 'package:avaremp/weather/weather.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('FAA TFR time without a zone is Zulu', () {
    expect(parseTfrTime('2026-06-15T18:30:00'), DateTime.utc(2026, 6, 15, 18, 30));
    expect(parseTfrTime('2026-06-15T18:30:00Z'), DateTime.utc(2026, 6, 15, 18, 30));
  });

  test('TFR label is the Zulu clock', () {
    final int ms = DateTime.utc(2026, 6, 15, 18, 30).millisecondsSinceEpoch;
    expect(formatTfrZulu(ms), '2026-06-15 18:30Z');
  });

  test('a window around the current Zulu clock is in effect', () {
    final DateTime now = DateTime.now().toUtc();
    final int start = parseTfrTime(_iso(now.subtract(const Duration(minutes: 30)))).millisecondsSinceEpoch;
    final int end = parseTfrTime(_iso(now.add(const Duration(minutes: 30)))).millisecondsSinceEpoch;
    final Tfr tfr = Tfr(
      'tfr',
      DateTime.utc(2100),
      DateTime.now().toUtc(),
      Weather.sourceInternet,
      <LatLng>[],
      'UNL',
      '0',
      start,
      end,
      0,
    );

    expect(tfr.isInEffect(), isTrue);
    expect(tfr.isRelevant(), isTrue);
    expect(tfr.toString(), contains(_label(now.subtract(const Duration(minutes: 30)))));
  });
}

String _iso(DateTime time) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${time.year}-${two(time.month)}-${two(time.day)}T${two(time.hour)}:${two(time.minute)}:00';
}

String _label(DateTime time) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${time.year}-${two(time.month)}-${two(time.day)} ${two(time.hour)}:${two(time.minute)}Z';
}
