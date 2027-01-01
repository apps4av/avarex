import 'package:universal_io/io.dart';

import 'package:avaremp/chart/download_screen.dart';
import 'package:avaremp/find_screen.dart';
import 'package:avaremp/checklist/checklist.dart';
import 'package:avaremp/constants.dart';
import 'package:avaremp/data/user_database_helper.dart';
import 'package:avaremp/firebase_options.dart';
import 'package:avaremp/legal/terms_dialog.dart';
import 'package:avaremp/main.dart';
import 'package:avaremp/plan/plan_line_widget.dart';
import 'package:avaremp/storage.dart';
import 'package:avaremp/utils/path_utils.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

/// The map, terms hint, and several screens keep ticking, so pumpAndSettle
/// never returns. These helpers only pump a bounded number of frames.
Future<void> settle(WidgetTester tester, {int frames = 8}) async {
  for (int i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> waitFor(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 20),
}) async {
  final DateTime end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 100));
    if (tester.any(finder)) {
      return;
    }
  }
  expect(finder, findsWidgets);
}

Future<void> tapFinder(WidgetTester tester, Finder finder) async {
  expect(finder, findsWidgets);
  await tester.tap(finder.first);
  await settle(tester);
}

bool _isHittable(WidgetTester tester, Finder finder) {
  if (!tester.any(finder)) {
    return false;
  }
  final RenderObject renderObject = tester.renderObject(finder.first);
  if (renderObject is! RenderBox ||
      !renderObject.hasSize ||
      !renderObject.attached) {
    return false;
  }
  final Offset center = tester.getCenter(finder.first);
  final HitTestResult result = tester.hitTestOnBinding(center);
  for (final HitTestEntry entry in result.path) {
    if (identical(entry.target, renderObject)) {
      return true;
    }
  }
  return false;
}

bool _isOnScreen(WidgetTester tester, Finder finder) {
  if (!tester.any(finder)) {
    return false;
  }
  final Rect rect = tester.getRect(finder.first);
  final Size size = tester.view.physicalSize / tester.view.devicePixelRatio;
  // Keep a margin from the window edges. Desktop test windows are short, and
  // controls near the bottom can sit under chrome even when
  // their center is still inside the view.
  return rect.bottom > 48 &&
      rect.top < size.height - 72 &&
      rect.right > 8 &&
      rect.left < size.width - 8;
}

Future<void> scrollUntilOnScreen(
  WidgetTester tester,
  Finder item, {
  Finder? scrollable,
  Offset drag = const Offset(0, -220),
}) async {
  if (tester.any(item)) {
    try {
      // Jump the ancestor scrollable without pumpAndSettle; the map never settles.
      await tester.ensureVisible(item.first);
      await settle(tester);
      if (_isOnScreen(tester, item)) {
        return;
      }
    } catch (_) {}
  }
  final Finder scroller = scrollable ?? find.byType(Scrollable);
  for (int i = 0; i < 24; i++) {
    if (_isOnScreen(tester, item)) {
      return;
    }
    final int count = scroller.evaluate().length;
    if (count == 0) {
      await tester.pump(const Duration(milliseconds: 100));
      continue;
    }
    // Documents uses a grid, and some screens have more than one scrollable.
    // Drag each one so an off-screen tile can move into the window.
    for (int s = 0; s < count; s++) {
      await tester.drag(scroller.at(s), drag);
      await settle(tester);
      if (_isOnScreen(tester, item)) {
        return;
      }
    }
  }
  expect(_isOnScreen(tester, item), isTrue,
      reason: 'Widget should scroll into view');
}

Future<void> tapOnScreen(
  WidgetTester tester,
  Finder finder, {
  Finder? scrollable,
}) async {
  await waitFor(tester, finder);
  if (!_isOnScreen(tester, finder)) {
    await scrollUntilOnScreen(tester, finder, scrollable: scrollable);
  }
  await tester.tap(finder.first);
  await settle(tester);
}

/// GridView.builder only creates tiles near the viewport, so a folder name may
/// not exist in the tree until the documents grid has been dragged.
Future<void> scrollUntilFound(
  WidgetTester tester,
  Finder item, {
  Finder? scrollable,
  Offset drag = const Offset(0, -220),
}) async {
  final Finder scroller = scrollable ?? find.byType(GridView);
  for (int i = 0; i < 24; i++) {
    if (tester.any(item)) {
      try {
        await tester.ensureVisible(item.first);
        await settle(tester);
      } catch (_) {}
      return;
    }
    if (tester.any(scroller)) {
      await tester.drag(scroller.first, drag);
      await settle(tester);
    } else {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }
}

/// Document tiles are tall on a 1280x720 Linux window. The filename sits at the
/// bottom of the card and can fall below the fold, while the card center stays
/// hittable. Open the file or folder by tapping the card.
Future<bool> tapDocumentNamed(WidgetTester tester, String name) async {
  final Finder label = find.text(name);
  await scrollUntilFound(
    tester,
    label,
    scrollable: find.byType(GridView),
  );
  if (!tester.any(label)) {
    return false;
  }
  final Finder card = find.ancestor(
    of: label.first,
    matching: find.byType(Card),
  );
  final Finder target = tester.any(card) ? card.first : label.first;
  try {
    await tester.ensureVisible(target);
    await settle(tester);
  } catch (_) {}
  final Rect rect = tester.getRect(target);
  final Size size = tester.view.physicalSize / tester.view.devicePixelRatio;
  // Tap the icon area near the top of the tile. The filename can sit below a
  // 720-pixel Linux window even when the card itself is on screen.
  final Offset point = Offset(
    rect.center.dx.clamp(16.0, size.width - 16.0),
    (rect.top + 72.0).clamp(56.0, size.height - 24.0),
  );
  await tester.tapAt(point);
  await settle(tester);
  return true;
}

Future<void> goBack(WidgetTester tester) async {
  final Finder back = find.byTooltip('Back');
  if (tester.any(back)) {
    await tester.tap(back.first);
    await settle(tester);
  }
}

Future<void> dismissOverlays(WidgetTester tester) async {
  for (final String tooltip in <String>['Close', 'Dismiss']) {
    final Finder finder = find.byTooltip(tooltip);
    if (tester.any(finder)) {
      await tester.tap(finder.first);
      await settle(tester);
    }
  }
}

Future<void> openMap(WidgetTester tester) async {
  await tapFinder(tester, find.byTooltip('View the maps and overlays'));
}

Future<void> openDrawer(WidgetTester tester) async {
  await openMap(tester);
  await waitFor(tester, find.widgetWithText(TextButton, 'Menu'));
  await tester.tap(find.widgetWithText(TextButton, 'Menu'));
  await settle(tester);
  await waitFor(tester, find.byType(Drawer));
}

Future<void> revealInDrawer(WidgetTester tester, Finder item) async {
  final Finder list = find.descendant(
    of: find.byType(Drawer),
    matching: find.byType(ListView),
  );
  // The drawer ListView builds every row, so a title can exist in the tree
  // while it sits below the fold. iPhone 17 puts Log Book near the bottom
  // padding, where a tap misses the row.
  for (int i = 0; i < 16; i++) {
    if (_isHittable(tester, item)) {
      return;
    }
    if (tester.any(item)) {
      try {
        await tester.ensureVisible(item.first);
        await settle(tester);
        if (_isHittable(tester, item)) {
          return;
        }
      } catch (_) {}
    }
    if (tester.any(list)) {
      await tester.drag(list.first, const Offset(0, -180));
      await settle(tester);
    } else {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }
  expect(_isHittable(tester, item), isTrue,
      reason: 'Drawer item should be tappable');
}

Future<void> openDrawerItem(WidgetTester tester, String title) async {
  await openDrawer(tester);
  final Finder item = find.text(title);
  await revealInDrawer(tester, item);
  await waitFor(tester, item);
  await tester.tap(item.first);
  await settle(tester);
}

Future<bool> databasesReady() async {
  return DownloadScreenState.doDatabasesExist();
}

void logStep(String step) {
  debugPrint('E2E STEP: $step');
}

void expectPlanHeading(WidgetTester tester) {
  expect(find.text('Dist'), findsOneWidget);
  expect(find.text('GSpd'), findsOneWidget);
  expect(find.text('Crs'), findsOneWidget);
  expect(find.text('Time'), findsOneWidget);
  expect(find.text('Fuel'), findsOneWidget);
  expect(find.text('Alt'), findsOneWidget);
}

void expectAltitudeIconRightCenter(WidgetTester tester) {
  final Finder icon = find.byTooltip('Calculate altitudes');
  expect(icon, findsOneWidget);
  final Size size = tester.view.physicalSize / tester.view.devicePixelRatio;
  final Offset center = tester.getCenter(icon);
  expect(center.dx, greaterThan(size.width * 0.7),
      reason: 'Altitude icon should sit on the right');
  expect(center.dy, greaterThan(size.height * 0.25),
      reason: 'Altitude icon should sit near vertical center');
  expect(center.dy, lessThan(size.height * 0.75),
      reason: 'Altitude icon should sit near vertical center');
}

void expectPlanColumnsAligned(WidgetTester tester) {
  expect(find.text('BOS'), findsWidgets);
  final Finder bosTile = find.ancestor(
    of: find.text('BOS').first,
    matching: find.byType(ListTile),
  );
  final Finder bosLine = find.descendant(
    of: bosTile,
    matching: find.byType(PlanLineWidget),
  );
  final Finder waypointDist = find.descendant(
    of: bosLine,
    matching: find.byType(Text),
  );
  expect(waypointDist, findsWidgets);
  final double headerDx = tester.getTopLeft(find.text('Dist')).dx;
  final double waypointDx = tester.getTopLeft(waypointDist.first).dx;
  expect(
    (waypointDx - headerDx).abs(),
    lessThan(3),
    reason: 'Header Dist x=$headerDx waypoint Dist x=$waypointDx',
  );
}

Future<bool> waitForDatabases(
  WidgetTester tester, {
  int seconds = 1800,
}) async {
  for (int i = 0; i < seconds; i++) {
    await tester.pump(const Duration(seconds: 1));
    if (i > 0 && i % 30 == 0) {
      logStep('waiting for databases ${i}s');
    }
    if (await databasesReady()) {
      return true;
    }
  }
  return databasesReady();
}

Future<void> ensureDatabasesDownloaded(WidgetTester tester) async {
  if (await databasesReady()) {
    return;
  }

  await openDrawerItem(tester, 'Download');
  await waitFor(tester, find.widgetWithText(ExpansionTile, 'Databases'));
  await tester.tap(find.widgetWithText(ExpansionTile, 'Databases'));
  await settle(tester);

  final Finder databasesX = find.widgetWithText(ListTile, 'DatabasesX');
  await waitFor(tester, databasesX);
  await tester.tap(databasesX);
  await settle(tester);

  await tester.tap(find.widgetWithText(TextButton, 'Download'));
  await settle(tester);

  // The Download tap is a no-op unless DatabasesX is selected. Confirm a
  // transfer actually started before waiting out the long extract window.
  bool started = await databasesReady();
  for (int i = 0; i < 20 && !started; i++) {
    await tester.pump(const Duration(seconds: 1));
    started = await databasesReady() || Storage().downloadManager.total() > 0;
  }
  if (!started) {
    logStep('start DatabasesX download from manager');
    Storage().downloadManager.download(
          DownloadScreenState.getDatabasesChart(),
          false,
          false,
        );
  }

  bool downloadComplete = await waitForDatabases(tester);
  if (!downloadComplete && Storage().downloadManager.total() == 0) {
    logStep('retry DatabasesX from backup server');
    Storage().downloadManager.download(
          DownloadScreenState.getDatabasesChart(),
          false,
          true,
        );
    downloadComplete = await waitForDatabases(tester, seconds: 900);
  }
  expect(
    downloadComplete,
    isTrue,
    reason: 'DatabasesX should finish downloading and extracting',
  );
  await settle(tester);
  await goBack(tester);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('end-to-end test', () {
    testWidgets(
      'Onboarding and All Screens',
      (tester) async {
        WidgetController.hitTestWarningShouldBeFatal = true;
        addTearDown(() async {
          await settle(tester);
        });

        logStep('init storage');
        await Storage().init();
        Storage().settings.setSign(false);
        // The test pumps MainApp directly, so Firebase is not started by main().
        // Drawer items such as Community otherwise throw when Firebase is configured.
        if (Constants.firebaseAvailable) {
          try {
            await Firebase.initializeApp(
              options: DefaultFirebaseOptions.currentPlatform,
            );
          } catch (_) {}
        }

        await tester.pumpWidget(const MainApp());
        await tester.pump(const Duration(seconds: 2));
        await settle(tester);

        logStep('sign terms');
        await waitFor(
            tester, find.widgetWithText(FilledButton, 'I Agree & Sign'));
        final Finder signButton =
            find.widgetWithText(FilledButton, 'I Agree & Sign');
        expect(signButton, findsOneWidget);
        if (tester.widget<FilledButton>(signButton).onPressed == null) {
          expect(
            find.text(
              'Scroll down to read the entire notice. Signing stays off until you reach the end.',
            ),
            findsOneWidget,
          );
        }
        final Finder policy = find.descendant(
          of: find.byType(TermsDialog),
          matching: find.byType(Scrollable),
        );
        for (int i = 0; i < 30; i++) {
          if (tester.widget<FilledButton>(signButton).onPressed != null) {
            break;
          }
          if (tester.any(policy)) {
            await tester.drag(policy, const Offset(0, -400));
          }
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(tester.widget<FilledButton>(signButton).onPressed, isNotNull);
        await tester.tap(signButton);
        await settle(tester);
        await waitFor(
          tester,
          find.widgetWithText(TextButton, 'Menu'),
          timeout: const Duration(seconds: 15),
        );
        expect(find.text('I Agree & Sign'), findsNothing);
        await dismissOverlays(tester);

        logStep('download databases if needed');
        await ensureDatabasesDownloaded(tester);

        expect(await databasesReady(), isTrue);
        await waitFor(tester, find.widgetWithText(TextButton, 'Center'));

        logStep('map tab');
        await openMap(tester);
        expect(find.byTooltip('View the maps and overlays'), findsOneWidget);
        await tapFinder(tester, find.widgetWithText(TextButton, 'Center'));
        expect(find.widgetWithText(TextButton, 'Menu'), findsOneWidget);

        logStep('plate and csup tabs');
        await tapFinder(
          tester,
          find.byTooltip(
              'Look at approach plates, airport diagrams, Minimums, etc.'),
        );
        expect(find.text('PLATE'), findsOneWidget);
        if (tester.any(find.text('No plates available'))) {
          expect(find.text('Search for an airport to view its plates'),
              findsOneWidget);
        }
        await tapFinder(
          tester,
          find.byTooltip('Look at the Chart Supplement (CSUP) for the airport'),
        );
        expect(find.text('CSUP'), findsOneWidget);
        if (tester.any(find.text('No CSUP available'))) {
          expect(find.text('Search for an airport to view its CSUP'),
              findsOneWidget);
        }

        logStep('plan tab');
        Storage().route.clear();
        await tapFinder(tester, find.byTooltip('Create a flight plan'));
        await waitFor(tester, find.widgetWithText(TextButton, 'Create'));
        expectPlanHeading(tester);
        expect(find.text('No waypoints in plan'), findsOneWidget);
        expectAltitudeIconRightCenter(tester);
        await tapFinder(tester, find.widgetWithText(TextButton, 'Create'));
        expect(find.byTooltip('Calculate altitudes'), findsNothing);
        final Finder routeField = find.ancestor(
          of: find.text('Route'),
          matching: find.byType(TextFormField),
        );
        await waitFor(tester, routeField);
        await tester.enterText(routeField, 'KBOS BOS CMK KHPN');
        await settle(tester);
        await tapFinder(
            tester, find.widgetWithText(ListTile, 'Create As Entered'));
        await tester.pump(const Duration(seconds: 2));
        await settle(tester);
        await waitFor(tester, find.text('BOS'));
        expectPlanHeading(tester);
        expectAltitudeIconRightCenter(tester);
        expectPlanColumnsAligned(tester);

        await tapFinder(tester, find.widgetWithText(TextButton, 'Load & Save'));
        expect(find.byIcon(Icons.save), findsWidgets);
        expect(find.text('Save'), findsWidgets);
        expect(find.byTooltip('Calculate altitudes'), findsNothing);
        await tapFinder(tester, find.widgetWithText(TextButton, 'Plan'));
        expectPlanHeading(tester);
        expectAltitudeIconRightCenter(tester);
        expectPlanColumnsAligned(tester);

        logStep('find tab');
        await tapFinder(
            tester, find.byTooltip('Search for Airports, NavAids, etc.'));
        await tapFinder(tester, find.widgetWithText(TextButton, 'Recent'));
        if (tester.any(find.text('No recent destinations'))) {
          expect(find.text('Search for a destination above'), findsOneWidget);
        }
        await tapFinder(tester, find.widgetWithText(TextButton, 'Nearest'));
        await tester.pump(const Duration(seconds: 1));
        await settle(tester);
        await tapFinder(tester, find.widgetWithText(TextButton, 'Nearest 2K'));
        await tester.pump(const Duration(seconds: 1));
        await settle(tester);
        await tapFinder(tester, find.widgetWithText(TextButton, 'Nearest 4K'));
        await tester.pump(const Duration(seconds: 1));
        await settle(tester);

        final Finder searchField = find.ancestor(
          of: find.text('Search'),
          matching: find.byType(TextFormField),
        );
        await tester.enterText(searchField, 'KSBA');
        await settle(tester);
        await waitFor(
          tester,
          find.textContaining('SANTA BARBARA'),
          timeout: const Duration(seconds: 15),
        );
        // Find rows show type on the left and distance with bearing on the
        // right, such as "AIRPORT" and "18 NM 101°".
        expect(find.text('AIRPORT'), findsWidgets);
        expect(find.textContaining('AIRPORT -'), findsNothing);
        expect(find.textContaining('NM '), findsWidgets);
        final double airportTypeRight =
            tester.getTopRight(find.text('AIRPORT').first).dx;
        final Finder airportDistance = find.descendant(
          of: find.ancestor(
            of: find.text('AIRPORT').first,
            matching: find.byType(FindTileSubtitle),
          ),
          matching: find.textContaining('NM '),
        );
        expect(airportDistance, findsWidgets);
        expect(
          tester.getTopLeft(airportDistance.first).dx,
          greaterThan(airportTypeRight),
        );

        // CIFP procedure names are full titles such as "RNAV (GPS) RWY 34".
        await tester.enterText(searchField, 'KBVY.RNAV');
        await settle(tester);
        await waitFor(
          tester,
          find.text('Procedure'),
          timeout: const Duration(seconds: 15),
        );
        expect(find.textContaining('Procedure -'), findsNothing);
        expect(find.textContaining('KBVY.RNAV'), findsWidgets);

        logStep('documents');
        await openDrawerItem(tester, 'Documents');
        await waitFor(tester, find.text('Documents'));
        expect(find.byIcon(Icons.file_download_outlined), findsOneWidget);
        expect(find.byTooltip('Create folder'), findsOneWidget);
        await goBack(tester);

        logStep('aircraft and performance');
        await openDrawerItem(tester, 'Aircraft & Performance');
        await waitFor(tester, find.text('My Aircraft'));
        final Finder addAircraft = find.textContaining('Add from');
        await waitFor(tester, addAircraft);
        await scrollUntilOnScreen(
          tester,
          addAircraft,
          scrollable: find.byType(SingleChildScrollView),
        );
        final Finder addButton = find.ancestor(
          of: addAircraft,
          matching: find.byType(ElevatedButton),
        );
        await tester
            .tap(tester.any(addButton) ? addButton.first : addAircraft.first);
        await settle(tester);
        await tester.pump(const Duration(seconds: 2));
        await settle(tester);
        await waitFor(tester, find.text('Aircraft Identification'));
        await waitFor(tester, find.text('Tail Number'));

        final Finder tailField = find.ancestor(
          of: find.text('Tail Number'),
          matching: find.byType(TextFormField),
        );
        await waitFor(tester, tailField);
        await tester.enterText(tailField, 'N12345');
        await settle(tester);
        final Finder typeField = find.ancestor(
          of: find.text('Type'),
          matching: find.byType(TextFormField),
        );
        await tester.enterText(typeField, 'C172');
        await settle(tester);

        // Save aircraft is a floating button pinned 16px above the bottom.
        // _isOnScreen keeps a 72px margin from the window edge, so the button
        // never counts as on screen, and scrolling cannot move a Positioned FAB.
        FocusManager.instance.primaryFocus?.unfocus();
        await settle(tester);
        await tapFinder(
          tester,
          find.widgetWithText(FloatingActionButton, 'Save aircraft'),
        );
        await tester.pump(const Duration(seconds: 1));
        await settle(tester);
        await waitFor(tester, find.text('My Aircraft'));

        await tapFinder(tester, find.widgetWithText(TextButton, 'W&B'));
        await tester.pump(const Duration(seconds: 1));
        await settle(tester);
        expect(find.widgetWithText(ElevatedButton, 'Edit'), findsWidgets);
        await goBack(tester);

        logStep('check lists');
        await openDrawerItem(tester, 'Check Lists');
        await waitFor(tester, find.text('Check Lists'));
        expect(find.widgetWithText(TextButton, 'Import'), findsOneWidget);
        expect(find.byIcon(Icons.info), findsWidgets);
        await goBack(tester);

        logStep('log book');
        await openDrawerItem(tester, 'Log Book');
        await waitFor(tester, find.text('Log Book'));
        expect(find.text('Total Hours'), findsOneWidget);
        expect(find.byTooltip('Import CSV'), findsOneWidget);
        expect(find.byTooltip('Export CSV'), findsOneWidget);
        expect(find.byTooltip('View Details'), findsOneWidget);

        await tapFinder(tester, find.byType(FloatingActionButton));
        await waitFor(tester, find.text('New Log Book Entry'));
        expect(find.text('Date (YYYY-MM-DD)'), findsOneWidget);
        expect(find.text('Aircraft Tail Number'), findsOneWidget);
        expect(find.text('Aircraft Type'), findsOneWidget);
        await goBack(tester);

        await tapFinder(tester, find.byTooltip('View Details'));
        await waitFor(tester, find.text('Log Book Dashboard'));
        await goBack(tester);
        await goBack(tester);

        logStep('notes');
        await openDrawerItem(tester, 'Write a Note');
        await waitFor(tester, find.text('Notes'));
        expect(find.byIcon(Icons.undo), findsOneWidget);
        expect(find.byIcon(Icons.redo), findsOneWidget);
        expect(find.byIcon(Icons.save), findsOneWidget);
        expect(find.byIcon(Icons.note_alt_outlined), findsOneWidget);
        expect(find.byIcon(MdiIcons.eraser), findsOneWidget);

        await tapFinder(tester, find.byIcon(Icons.note_alt_outlined));
        expect(find.text('None'), findsOneWidget);
        expect(find.text('Cost'), findsOneWidget);
        expect(find.text('ATIS'), findsOneWidget);
        expect(find.text('CRAFT'), findsOneWidget);
        expect(find.text('Clearance'), findsOneWidget);
        expect(find.text('Ground Taxi'), findsOneWidget);
        expect(find.text('Tower Takeoff'), findsOneWidget);
        expect(find.text('Departure'), findsOneWidget);
        expect(find.text('Approach'), findsOneWidget);
        expect(find.text('Tower Landing'), findsOneWidget);
        expect(find.text('Ground Landed'), findsOneWidget);
        await tapFinder(tester, find.text('CRAFT'));
        await tester.pump(const Duration(seconds: 1));
        await settle(tester);

        final Finder keypad = find.byIcon(Icons.dialpad);
        if (tester.any(keypad)) {
          await tester.tap(keypad);
          await settle(tester);
          expect(find.text('1'), findsWidgets);
          expect(find.text('C'), findsWidgets);
          await tester.tap(find.text('1').first);
          await settle(tester);
          await tester.tap(find.text('C').first);
          await settle(tester);
          await tester.tap(find.byIcon(Icons.dialpad));
          await settle(tester);
        }

        await tapFinder(tester, find.byIcon(Icons.save));
        await tester.pump(const Duration(seconds: 1));
        await settle(tester);
        await goBack(tester);

        logStep('download screen');
        await openDrawerItem(tester, 'Download');
        await waitFor(tester, find.text('Downloads'));
        expect(find.widgetWithText(TextButton, 'Download'), findsWidgets);
        expect(find.widgetWithText(TextButton, 'Update'), findsOneWidget);
        expect(find.widgetWithText(ExpansionTile, 'Databases'), findsOneWidget);
        expect(find.widgetWithText(ExpansionTile, 'Sectional'), findsOneWidget);
        expect(find.text('This Cycle'), findsOneWidget);
        await goBack(tester);

        logStep('bottom navigation');
        await tapFinder(tester, find.byTooltip('View the maps and overlays'));
        expect(find.text('MAP'), findsOneWidget);
        await tapFinder(
          tester,
          find.byTooltip(
              'Look at approach plates, airport diagrams, Minimums, etc.'),
        );
        expect(find.text('PLATE'), findsOneWidget);
        await tapFinder(tester, find.byTooltip('Create a flight plan'));
        expect(find.text('PLAN'), findsOneWidget);
        await tapFinder(
            tester, find.byTooltip('Search for Airports, NavAids, etc.'));
        expect(find.text('FIND'), findsOneWidget);

        logStep('kml in documents');
        const String testKml = '''<?xml version="1.0" encoding="UTF-8"?>
<kml xmlns="http://www.opengis.net/kml/2.2">
  <Document>
    <name>Test Flight Track</name>
    <Placemark>
      <name>Flight Path</name>
      <LineString>
        <coordinates>
          -118.4,34.0,1000
          -118.3,34.1,1500
          -118.2,34.2,2000
          -118.1,34.1,1800
          -118.0,34.0,1200
        </coordinates>
      </LineString>
    </Placemark>
  </Document>
</kml>''';
        final String tracksFolder =
            PathUtils.getTracksFolder(Storage().dataDir);
        await PathUtils.ensureTracksFolderExists(Storage().dataDir);
        final File testKmlFile = File('$tracksFolder/test_track.kml');
        await testKmlFile.writeAsString(testKml);

        await openDrawerItem(tester, 'Documents');
        await waitFor(tester, find.text('Documents'));
        // The All Documents / User Docs control is an app-bar dropdown. On
        // desktop CI windows it can sit off the hit-test area, and scrolling
        // the grid cannot move it. Folders are already listed for the default
        // All Documents filter, so open tracks from the grid.
        if (await tapDocumentNamed(tester, 'tracks')) {
          await tester.pump(const Duration(seconds: 1));
          await settle(tester);
          if (await tapDocumentNamed(tester, 'test_track.kml')) {
            await settle(tester);
            await tester.pump(const Duration(seconds: 2));
            await settle(tester);
            if (tester.any(find.text('Test Flight Track'))) {
              expect(find.byTooltip('2D Map'), findsOneWidget);
              expect(find.byTooltip('Altitude Profile'), findsOneWidget);
              expect(find.byTooltip('3D View'), findsOneWidget);
            }
            await goBack(tester);
          }
          if (tester.any(find.byTooltip('Back to Documents'))) {
            await tester.tap(find.byTooltip('Back to Documents'));
            await settle(tester);
          }
        }
        await goBack(tester);
        if (await testKmlFile.exists()) {
          await testKmlFile.delete();
        }

        logStep('checklist import');
        final Checklist testChecklist = Checklist(
          'Pre-Flight Check',
          '',
          <String>[
            'Check fuel quantity and quality',
            'Inspect control surfaces',
            'Check tire pressure',
            'Verify oil level',
            'Test lights and avionics',
            'Check weather briefing',
            'File flight plan',
          ],
        );
        await UserDatabaseHelper.db.addChecklist(testChecklist);
        await openDrawerItem(tester, 'Check Lists');
        await waitFor(tester, find.text('Pre-Flight Check'));
        expect(find.text('Check fuel quantity and quality'), findsOneWidget);
        expect(find.text('Inspect control surfaces'), findsOneWidget);
        expect(find.text('Check tire pressure'), findsOneWidget);
        expect(find.text('Verify oil level'), findsOneWidget);
        expect(find.text('Test lights and avionics'), findsOneWidget);

        final Finder laterStep = find.text('Check weather briefing');
        await scrollUntilOnScreen(
          tester,
          laterStep,
          scrollable: find.byType(SingleChildScrollView),
          drag: const Offset(0, -120),
        );
        expect(find.text('Check weather briefing'), findsOneWidget);
        expect(find.text('File flight plan'), findsOneWidget);

        await tester.tap(find.byType(CheckboxListTile).first);
        await settle(tester);
        await tester.tap(find.byType(CheckboxListTile).at(1));
        await settle(tester);
        await tester.tap(find.byIcon(Icons.info));
        await settle(tester);
        await goBack(tester);
        await UserDatabaseHelper.db.deleteChecklist('Pre-Flight Check');

        logStep('io screen when bluetooth is available');
        await openDrawer(tester);
        final Finder ioItem = find.text('IO');
        // IO is absent on some platforms. The Android emulator has no
        // Bluetooth radio, and opening IO throws bluetooth_unavailable.
        if (tester.any(ioItem) && !Platform.isAndroid) {
          await revealInDrawer(tester, ioItem);
          await tester.tap(ioItem);
          await settle(tester);
          await waitFor(tester, find.text('IO (Bluetooth)'));
          expect(find.text('Not connected'), findsOneWidget);
          expect(find.byIcon(Icons.replay), findsOneWidget);
          await goBack(tester);
        } else {
          await tester.tapAt(const Offset(8, 8));
          await settle(tester);
        }

        logStep('done');
      },
      timeout: const Timeout(Duration(minutes: 90)),
    );
  });
}
