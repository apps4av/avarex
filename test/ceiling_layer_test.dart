import 'package:avaremp/storage.dart';
import 'package:avaremp/weather/ceiling_layer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test("METAR ceiling AGL plus field elevation is MSL", () {
    expect(CeilingLayer.ceilingMslFt(2000, 4000), 6000);
    expect(CeilingLayer.ceilingMslFt(800, 19), 819);
  });

  test("slider MSL is compared with the MSL cloud base", () {
    const int ceilingMsl = 6000; // 2000 AGL at a 4000 ft field
    expect(CeilingLayer.altitudeAboveCeilingMsl(0, ceilingMsl), isFalse);
    expect(CeilingLayer.altitudeAboveCeilingMsl(5000, ceilingMsl), isFalse);
    expect(CeilingLayer.altitudeAboveCeilingMsl(6000, ceilingMsl), isFalse);
    expect(CeilingLayer.altitudeAboveCeilingMsl(7000, ceilingMsl), isTrue);
  });

  test("weather altitude label names MSL, including zero", () {
    expect(Storage.weatherAltitudeLabel(0), "0 MSL");
    expect(Storage.weatherAltitudeLabel(3000), "3K MSL");
    expect(Storage.weatherAltitudeLabel(30000), "30K MSL");
  });
}
