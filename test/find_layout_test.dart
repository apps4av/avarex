import 'package:avaremp/find_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('FIND distance and bearing text drops the dash and comma', () {
    expect(FindTileSubtitle.distanceBearingText(117, 'NM', 24), '117 NM 24\u00b0');
    expect(FindTileSubtitle.distanceBearingText(2, 'miles', 80), '2 miles 80\u00b0');
  });

  testWidgets('FIND tile subtitle puts type on the left and distance with bearing on the right', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1015, 600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FindTileSubtitle(
            type: 'AIRPORT',
            distanceBearing: FindTileSubtitle.distanceBearingText(117, 'NM', 24),
          ),
        ),
      ),
    );

    expect(find.text('AIRPORT'), findsOneWidget);
    expect(find.text('117 NM 24\u00b0'), findsOneWidget);
    expect(find.textContaining('AIRPORT -'), findsNothing);
    expect(find.textContaining('117 NM, 24'), findsNothing);

    final double typeRight = tester.getTopRight(find.text('AIRPORT')).dx;
    final double distanceLeft = tester.getTopLeft(find.text('117 NM 24\u00b0')).dx;
    expect(
      distanceLeft,
      greaterThan(typeRight),
      reason: 'Distance should sit to the right of the type',
    );

    final double rowRight = tester.getTopRight(find.byType(FindTileSubtitle)).dx;
    final double distanceRight = tester.getTopRight(find.text('117 NM 24\u00b0')).dx;
    expect(
      (rowRight - distanceRight).abs(),
      lessThan(2),
      reason: 'Distance and bearing should align to the right edge',
    );
  });
}
