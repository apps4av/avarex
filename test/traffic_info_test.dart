import 'package:avaremp/gdl90/traffic_cache.dart';
import 'package:avaremp/gdl90/traffic_report_message.dart';
import 'package:avaremp/storage.dart';
import 'package:avaremp/utils/toast.dart';
import 'package:avaremp/utils/unit_conversion.dart';
import 'package:toastification/toastification.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

Traffic _sampleTraffic() {
  final TrafficReportMessage message = TrafficReportMessage(0);
  message.callSign = "N123AB";
  message.icao = 0xA1B2C3;
  message.coordinates = const LatLng(42.36, -71.01);
  message.altitude = 3500;
  message.velocity = 120 * 0.514444;
  message.heading = 270;
  message.verticalSpeed = -500;
  message.airborne = true;
  message.emitter = 1;
  message.addressType = 0;
  return Traffic(message);
}

void main() {
  setUp(() {
    Storage().units = UnitConversion("Nautical");
    Storage().airborne = true;
    Storage().vSpeed = 0;
    Storage().position = Position(
      longitude: -71.06,
      latitude: 42.36,
      timestamp: DateTime.utc(2026, 12, 19),
      accuracy: 0,
      altitude: 1066.8, // 3500 ft
      altitudeAccuracy: 0,
      heading: 90,
      headingAccuracy: 0,
      speed: 50,
      speedAccuracy: 0,
    );
  });

  test("traffic info text puts callsign and collision fields first", () {
    final String text = _sampleTraffic().toString();
    final List<String> lines = text.split("\n");
    expect(lines.first, "Callsign\tN123AB, Light");
    expect(lines[1], startsWith("Relative altitude\t"));
    expect(lines[2], startsWith("Distance\t"));
    expect(lines[3], "Altitude\t3500 ft");
    expect(lines[4], "Track\t270\u00b0");
    expect(lines[5], "Ground speed\t120 kt");
    expect(lines[6], "Vertical speed\t-500 fpm, descending");
    expect(text, contains("ICAO\tA1B2C3"));
    expect(text, isNot(contains("Aircraft type\t")));
    expect(text, contains("Address type\tADS-B (ICAO)"));
    expect(text, isNot(contains("Latitude")));
    expect(text, isNot(contains("Longitude")));
    expect(lines[lines.length - 2], "Report\tupdated");
    expect(lines.last, "Airborne\tyes");
    expect(text.indexOf("Relative altitude\t"), lessThan(text.indexOf("ICAO\t")));
  });

  test("emergency sits under the callsign and alert is last", () {
    final Traffic traffic = _sampleTraffic();
    traffic.message.emergencyCode = 3;
    traffic.message.alertStatus = 1;
    final List<String> lines = traffic.toString().split("\n");
    expect(lines[0], "Callsign\tN123AB, Light");
    expect(lines[1], "Emergency\tMinimum fuel");
    expect(lines[2], startsWith("Relative altitude\t"));
    expect(lines.last, "Alert\ttraffic");
  });

  testWidgets("tapping the traffic circle or label reports a tap", (tester) async {
    int taps = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: _sampleTraffic().getIcon(onTap: () => taps++),
        ),
      ),
    ));

    final Rect box = tester.getRect(find.byType(SizedBox).first);
    await tester.tapAt(box.center);
    await tester.pump();
    expect(taps, 1);

    // Relative-altitude label sits to the right of the circle.
    await tester.tapAt(Offset(box.center.dx + 40, box.center.dy));
    await tester.pump();
    expect(taps, 2);

    // Empty space in the wide marker should not count as a traffic tap.
    await tester.tapAt(Offset(box.left + 8, box.center.dy));
    await tester.pump();
    expect(taps, 2);
  });

  testWidgets("traffic toast shows a left-aligned two-column table", (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) {
            return TextButton(
              onPressed: () => Toast.showToast(context, _sampleTraffic().toString(), null, 30),
              child: const Text("show"),
            );
          },
        ),
      ),
    ));

    await tester.tap(find.text("show"));
    await tester.pumpAndSettle();

    expect(find.byType(Table), findsOneWidget);
    expect(find.text("Callsign"), findsOneWidget);
    expect(find.text("N123AB, Light"), findsOneWidget);
    expect(find.text("Altitude"), findsOneWidget);
    expect(find.text("3500 ft"), findsOneWidget);
    expect(find.textContaining(":"), findsNothing);
    expect(tester.widget<Text>(find.text("Callsign")).style?.fontSize, Toast.fontSize);
    expect(tester.widget<Text>(find.text("3500 ft")).style?.fontSize, Toast.fontSize);

    Toastification().dismissAll();
    await tester.pump(const Duration(seconds: 31));
  });

  testWidgets("plain toast text uses the larger toast font", (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) {
            return TextButton(
              onPressed: () => Toast.showToast(context, "KBOS METAR", null, 30),
              child: const Text("show"),
            );
          },
        ),
      ),
    ));

    await tester.tap(find.text("show"));
    await tester.pumpAndSettle();

    expect(tester.widget<Text>(find.text("KBOS METAR")).style?.fontSize, Toast.fontSize);

    Toastification().dismissAll();
    await tester.pump(const Duration(seconds: 31));
  });
}
