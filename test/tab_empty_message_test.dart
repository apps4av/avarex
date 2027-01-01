import 'package:avaremp/widgets/tab_empty_message.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('PLAN, PLATE, CSUP, FIND, saved plans, Navigation Log, altitude profile, IFR ATC routes, Log Book, and Messages empty messages share icon and font sizes', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              Expanded(
                child: TabEmptyMessage(
                  icon: Icons.add_location_alt,
                  title: 'No waypoints in plan',
                  subtitle: 'Use the buttons below to create or load a plan',
                ),
              ),
              Expanded(
                child: TabEmptyMessage(
                  icon: Icons.map_outlined,
                  title: 'No plates available',
                  subtitle: 'Search for an airport to view its plates',
                ),
              ),
              Expanded(
                child: TabEmptyMessage(
                  icon: Icons.info_outline,
                  title: 'No CSUP available',
                  subtitle: 'Search for an airport to view its CSUP',
                ),
              ),
              Expanded(
                child: TabEmptyMessage(
                  icon: Icons.location_searching,
                  title: 'No recent destinations',
                  subtitle: 'Search for a destination above',
                ),
              ),
              Expanded(
                child: TabEmptyMessage(
                  icon: Icons.folder_open,
                  title: 'No saved plans',
                  subtitle: 'Save your current plan above',
                ),
              ),
              Expanded(
                child: TabEmptyMessage(
                  icon: Icons.route,
                  title: 'No route created',
                  subtitle: 'Add waypoints to see navigation log',
                ),
              ),
              Expanded(
                child: TabEmptyMessage(
                  icon: Icons.show_chart,
                  title: 'No route for winds aloft',
                ),
              ),
              Expanded(
                child: TabEmptyMessage(
                  icon: Icons.search_off,
                  title: 'No routes found',
                ),
              ),
              Expanded(
                child: TabEmptyMessage(
                  icon: Icons.book_outlined,
                  title: 'No log entries yet',
                ),
              ),
              Expanded(
                child: TabEmptyMessage(
                  icon: Icons.campaign_outlined,
                  title: 'No messages',
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final List<Icon> icons = tester.widgetList<Icon>(find.byType(Icon)).toList();
    expect(icons, hasLength(10));
    for (final Icon icon in icons) {
      expect(icon.size, TabEmptyMessage.iconSize);
    }

    for (final String title in <String>[
      'No waypoints in plan',
      'No plates available',
      'No CSUP available',
      'No recent destinations',
      'No saved plans',
      'No route created',
      'No route for winds aloft',
      'No routes found',
      'No log entries yet',
      'No messages',
    ]) {
      final Text text = tester.widget<Text>(find.text(title));
      expect(text.style?.fontSize, TabEmptyMessage.titleFontSize);
    }

    for (final String subtitle in <String>[
      'Use the buttons below to create or load a plan',
      'Search for an airport to view its plates',
      'Search for an airport to view its CSUP',
      'Search for a destination above',
      'Save your current plan above',
      'Add waypoints to see navigation log',
    ]) {
      final Text text = tester.widget<Text>(find.text(subtitle));
      expect(text.style?.fontSize, TabEmptyMessage.subtitleFontSize);
    }
  });

  testWidgets('FIND empty message without a subtitle still uses the shared sizes', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: TabEmptyMessage(
            icon: Icons.search_off,
            title: 'No results found',
          ),
        ),
      ),
    );

    final Icon icon = tester.widget<Icon>(find.byType(Icon));
    expect(icon.size, TabEmptyMessage.iconSize);
    final Text title = tester.widget<Text>(find.text('No results found'));
    expect(title.style?.fontSize, TabEmptyMessage.titleFontSize);
    expect(find.text('Search for a destination above'), findsNothing);
  });
}
