import 'package:avaremp/plan/plan_line_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('PLAN heading keeps Dist, Crs, Time, and Alt', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PlanLineWidgetState.getHeading(),
        ),
      ),
    );

    expect(find.text('Dist'), findsOneWidget);
    expect(find.text('Crs'), findsOneWidget);
    expect(find.text('Time'), findsOneWidget);
    expect(find.text('Alt'), findsOneWidget);
    expect(find.text('GSpd'), findsNothing);
    expect(find.text('Fuel'), findsNothing);

    final Text dist = tester.widget<Text>(find.text('Dist'));
    expect(dist.style?.fontSize, greaterThanOrEqualTo(16));
  });

  testWidgets('PLAN header Dist lines up with a waypoint Dist cell', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                title: PlanLineWidgetState.getHeading(),
                subtitle: PlanLineWidgetState.getFieldsFromCalculations(null),
                trailing: const SizedBox(width: 40, height: 40),
              ),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                title: const Text('BOS'),
                subtitle: const Row(
                  children: [
                    Expanded(child: Text('1')),
                    Expanded(child: Text('124')),
                    Expanded(child: Text('00:00')),
                    Expanded(child: Text('3000')),
                  ],
                ),
                trailing: const SizedBox(width: 40, height: 40),
              ),
            ],
          ),
        ),
      ),
    );

    final double headerDx = tester.getTopLeft(find.text('Dist')).dx;
    final double waypointDx = tester.getTopLeft(find.text('1')).dx;
    expect(
      (waypointDx - headerDx).abs(),
      lessThan(2),
      reason: 'Header Dist x=$headerDx waypoint Dist x=$waypointDx',
    );
  });
}
