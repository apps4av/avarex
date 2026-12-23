import 'package:avaremp/weather/weather.dart';
import 'package:avaremp/weather/winds_aloft.dart';
import 'package:flutter_test/flutter_test.dart';

WindsAloft _winds({
  String w0k = "",
  String w3k = "2720",
  String w6k = "2730",
}) {
  final DateTime now = DateTime.now().toUtc();
  return WindsAloft(
    "TST06H",
    now.add(const Duration(hours: 1)),
    now,
    Weather.sourceInternet,
    w0k,
    w3k,
    w6k,
    "2740",
    "2750",
    "2760",
    "2770",
    "2780",
    "2790",
    "2705",
  );
}

void main() {
  test("KBOS elevation maps to the surface winds-aloft level", () {
    expect(WindsAloft.levelForElevation(20), 0);
  });

  test("a sea-level field is corrected at the surface level", () {
    final WindsAloft w = _winds(w0k: "1808");
    w.correctWindAtElevation("2710", 20);
    expect(w.w0k, "2710");
    expect(w.w3k, "2720");
  });

  test("a high field is corrected at the nearest level", () {
    final WindsAloft w = _winds();
    w.correctWindAtElevation("2710", 5431);
    expect(w.w0k, "");
    expect(w.w3k, "2720");
    expect(w.w6k, "2710");
  });

  test("a missing METAR wind leaves the forecast in place", () {
    final WindsAloft w = _winds();
    w.correctWindAtElevation("", 20);
    expect(w.w0k, "");
    expect(w.w3k, "2720");
  });
}
