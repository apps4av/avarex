import 'dart:io';

import 'package:avaremp/csup_screen.dart';
import 'package:avaremp/destination/airport.dart';
import 'package:avaremp/destination/destination.dart';
import 'package:avaremp/storage.dart';
import 'package:avaremp/weather/metar_cache.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

AirportDestination _sampleAirport() {
  return AirportDestination(
    locationID: "KBVY",
    type: "ARP",
    facilityName: "BEVERLY",
    coordinate: const LatLng(42.58, -70.92),
    frequencies: [
      {"Type": "ATIS", "Freq": "119.2"},
      {"Type": "LCL/P", "Freq": "125.2"},
      {"Type": "GND/P", "Freq": "121.6"},
    ],
    awos: [],
    runways: [],
    unicom: "122.950",
    ctaf: "125.200",
    use: "PU",
    fuelTypes: "",
    customs: "",
    beacon: "",
    segCircle: "",
    trafficPatternAltitude: "",
    atct: "",
    nonCommercialLandingFee: "",
  );
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() {
    Storage().dataDir = Directory.systemTemp.path;
    Storage().metar = MetarCache(const [], () async => []);
  });

  testWidgets("airport frequency labels are not blue and use the larger font", (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: Airport.parse(_sampleAirport())),
    ));

    final Text atis = tester.widget<Text>(find.text("ATIS"));
    expect(atis.style?.color, isNot(Colors.blue));
    expect(atis.style?.fontSize, 20);

    final Text frequency = tester.widget<Text>(find.text("119.2"));
    expect(frequency.style?.fontSize, 20);
  });

  test("CSUP text page header uses the airport name and identifier", () {
    expect(CsupScreenState.textPageHeader(_sampleAirport()), "BEVERLY (KBVY)");
  });
}
