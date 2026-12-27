import 'package:avaremp/place/saa.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

void main() {
  testWidgets("SUA table uses the larger long-press font", (tester) async {
    final Saa saa = Saa(
      designator: "R-4101",
      name: "CAMP EDWARDS",
      frequencyTx: "0",
      frequencyRx: "0",
      coordinate: const LatLng(41.7, -70.5),
      upperLimit: "FL180",
      lowerLimit: "SFC",
      beginTime: "00:00",
      endTime: "23:59",
      beginDay: "MON",
      endDay: "SUN",
      day: "CONT",
    );

    await tester.pumpWidget(MaterialApp(home: Scaffold(body: saa.toWidget())));

    expect(tester.widget<Text>(find.text("Designator")).style?.fontSize, 20);
    expect(tester.widget<Text>(find.text("R-4101")).style?.fontSize, 20);
    expect(tester.widget<Text>(find.text("CAMP EDWARDS")).style?.fontSize, 20);
  });
}
