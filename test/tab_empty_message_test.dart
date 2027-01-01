import 'package:avaremp/widgets/tab_empty_message.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('PLAN, PLATE, CSUP, and FIND empty messages share icon and font sizes', (WidgetTester tester) async {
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
            ],
          ),
        ),
      ),
    );

    final List<Icon> icons = tester.widgetList<Icon>(find.byType(Icon)).toList();
    expect(icons, hasLength(4));
    for (final Icon icon in icons) {
      expect(icon.size, TabEmptyMessage.iconSize);
    }

    for (final String title in <String>[
      'No waypoints in plan',
      'No plates available',
      'No CSUP available',
      'No recent destinations',
    ]) {
      final Text text = tester.widget<Text>(find.text(title));
      expect(text.style?.fontSize, TabEmptyMessage.titleFontSize);
    }

    for (final String subtitle in <String>[
      'Use the buttons below to create or load a plan',
      'Search for an airport to view its plates',
      'Search for an airport to view its CSUP',
      'Search for a destination above',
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
