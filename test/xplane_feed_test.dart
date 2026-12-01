import 'dart:convert';
import 'dart:typed_data';

import 'package:avaremp/io/xplane_feed.dart';
import 'package:flutter_test/flutter_test.dart';

Uint8List _bytes(String text) => Uint8List.fromList(utf8.encode(text));

void main() {
  group("X-Plane mapping sentences", () {
    test("XGPS uses longitude then latitude, in meters and m/s", () {
      final XPlaneFeedGps gps = XPlaneFeed.buildMessage(
        _bytes("XGPSX-Plane,-80.11,34.55,1200.1,359.05,55.6"),
      )! as XPlaneFeedGps;
      expect(gps.name, "X-Plane");
      expect(gps.longitude, -80.11);
      expect(gps.latitude, 34.55);
      expect(gps.altitudeMslMeters, 1200.1);
      expect(gps.trackTrue, 359.05);
      expect(gps.groundSpeedMps, 55.6);
    });

    test("XATT is heading, pitch up, roll right", () {
      final XPlaneFeedAttitude attitude = XPlaneFeed.buildMessage(
        _bytes("XATTX-Plane,180.2,0.1,0.2\n"),
      )! as XPlaneFeedAttitude;
      expect(attitude.name, "X-Plane");
      expect(attitude.headingTrue, 180.2);
      expect(attitude.pitchDeg, 0.1);
      expect(attitude.rollDeg, 0.2);
    });

    test("XTRAFFIC uses latitude then longitude", () {
      final XPlaneFeedTraffic traffic = XPlaneFeed.buildMessage(
        _bytes(
            "XTRAFFICX-Plane,168,33.85397339,-118.32486725,3749.9,-213.0,1,68.2,126.0,KS6"),
      )! as XPlaneFeedTraffic;
      expect(traffic.name, "X-Plane");
      expect(traffic.icao, 168);
      expect(traffic.latitude, closeTo(33.85397339, 1e-9));
      expect(traffic.longitude, closeTo(-118.32486725, 1e-9));
      expect(traffic.altitudeFt, 3749.9);
      expect(traffic.verticalSpeedFpm, -213);
      expect(traffic.airborne, isTrue);
      expect(traffic.trackTrue, 68.2);
      expect(traffic.velocityKnots, 126);
      expect(traffic.callSign, "KS6");
    });

    test("one datagram can carry several sentences", () {
      final XPlaneFeedBuffer buffer = XPlaneFeedBuffer();
      buffer.put(_bytes(
        "XGPSX-Plane,-80.11,34.55,1200.1,359.05,55.6\r\n"
        "XATTX-Plane,180.2,0.1,-0.2\r\n"
        "XTRAFFICX-Plane,168,33.85,-118.32,3749.9,-213.0,0,68.2,126.0,KS6\r\n",
      ));
      expect(XPlaneFeed.buildMessage(buffer.get()!), isA<XPlaneFeedGps>());
      final XPlaneFeedAttitude attitude =
          XPlaneFeed.buildMessage(buffer.get()!)! as XPlaneFeedAttitude;
      expect(attitude.rollDeg, -0.2);
      final XPlaneFeedTraffic traffic =
          XPlaneFeed.buildMessage(buffer.get()!)! as XPlaneFeedTraffic;
      expect(traffic.airborne, isFalse);
      expect(buffer.get(), isNull);
    });

    test("a negative track wraps into 0..360", () {
      final XPlaneFeedAttitude attitude = XPlaneFeed.buildMessage(
        _bytes("XATTX-Plane,-10,0,0"),
      )! as XPlaneFeedAttitude;
      expect(attitude.headingTrue, 350);
    });

    test("a sentence with an impossible latitude is dropped", () {
      final XPlaneFeedBuffer buffer = XPlaneFeedBuffer();
      buffer.put(_bytes(
          "XGPSX-Plane,-80,91,100,90,10\nXGPSX-Plane,-80,34,100,90,10"));
      expect(XPlaneFeed.buildMessage(buffer.get()!), isNull);
      final XPlaneFeedGps gps =
          XPlaneFeed.buildMessage(buffer.get()!)! as XPlaneFeedGps;
      expect(gps.latitude, 34);
    });

    test("NMEA and GDL90 decode to nothing", () {
      expect(
          XPlaneFeed.buildMessage(_bytes(
              "\$GPRMC,123519,A,4807.038,N,01131.000,E,022.4,084.4,230394,003.1,W*6A")),
          isNull);
      expect(
          XPlaneFeed.buildMessage(Uint8List.fromList(<int>[0x7E, 0x00, 0x7E])),
          isNull);
    });

    test("the buffer returns one X-Plane sentence and skips other bytes", () {
      final XPlaneFeedBuffer buffer = XPlaneFeedBuffer();
      buffer.put(Uint8List.fromList(<int>[0x7E, 0x14, 0x7E]));
      buffer.put(_bytes("XGPSX-Plane,-80.11,34.55,1200.1,359.05,55.6"));
      expect(XPlaneFeed.buildMessage(buffer.get()!), isA<XPlaneFeedGps>());
      expect(buffer.get(), isNull);
    });
  });
}
