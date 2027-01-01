import 'package:auto_size_text/auto_size_text.dart';
import 'package:avaremp/ai/ai_screen.dart';
import 'package:avaremp/business/airport_businesses_gate.dart';
import 'package:avaremp/data/main_database_helper.dart';
import 'package:avaremp/data/user_database_helper.dart';
import 'package:avaremp/utils/geo_calculations.dart';
import 'package:avaremp/main_screen.dart';
import 'package:avaremp/map_screen.dart';
import 'package:avaremp/place/saa.dart';
import 'package:avaremp/place/airspace_3d_view.dart';
import 'package:avaremp/plan/hold_tab.dart';
import 'package:avaremp/storage.dart';
import 'package:avaremp/destination/nav.dart';
import 'package:avaremp/utils/toast.dart';
import 'package:avaremp/weather/notam.dart';
import 'package:avaremp/weather/sounding.dart';
import 'package:avaremp/weather/taf.dart';
import 'package:avaremp/plan/waypoint.dart';
import 'package:avaremp/weather/weather.dart';
import 'package:avaremp/weather/winds_aloft.dart';
import 'package:avaremp/weather/winds_cache.dart';
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import 'destination/airport.dart';
import 'constants.dart';
import 'widgets/tall_button_style.dart';
import 'package:avaremp/destination/destination.dart';
import 'weather/metar.dart';

class LongPressScreen extends StatefulWidget {
  final List<Destination> destinations;

  const LongPressScreen({super.key, required this.destinations});

  @override
  State<StatefulWidget> createState() => LongPressScreenState();

}

class LongPressFuture {

  final Destination _destination;
  Destination show;
  List<Saa> saa = [];
  List<NavDestination>? navs;

  LongPressFuture(this._destination) : show =
      Destination(
          locationID: Destination.toSexagesimal(
              _destination.coordinate),
              type: Destination.typeGps,
              facilityName: Destination.typeGps,
              coordinate: _destination.coordinate);

  Future<void> _getAll() async {
    show = await DestinationFactory.make(_destination);
    navs = await MainDatabaseHelper.db.findNearestVOR(_destination.coordinate);
    saa = await MainDatabaseHelper.db.getSaa(_destination.coordinate);
  }

  Future<LongPressFuture> getAll() async {
    await _getAll();
    return this;
  }
}

class LongPressScreenState extends State<LongPressScreen> {

  int _index = 0;
  static const List<String> labels = ["Main", "AD", "METAR", "NOTAM", "SUA", "Wind", "3D", "3DW", "ST", "Business"];
  static const double _detailFontSize = 20;
  static const TextStyle _detailStyle = TextStyle(fontSize: _detailFontSize);
  static const TextStyle _detailBoldStyle = TextStyle(fontSize: _detailFontSize, fontWeight: FontWeight.bold);

  late Future<LongPressFuture> _loadFuture;

  @override
  void initState() {
    super.initState();
    _loadFuture = LongPressFuture(widget.destinations[0]).getAll();
  }

  @override
  Widget build(BuildContext context) {

    return FutureBuilder<LongPressFuture>(
        future: _loadFuture,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            Storage().setException('${snapshot.error}\n${snapshot.stackTrace}');
          }
          if (snapshot.hasData) {
            return _makeContent(snapshot.data);
          }
          return _makeContent(null);
        }
    );
  }

  Widget _makeContent(LongPressFuture? future) {

    if (null == future) {
      return const Center(child: CircularProgressIndicator());
    }

    double width = Constants.screenWidth(context);
    double height = Constants.screenHeight(context);
    Destination showDestination = future.show;

    GeoCalculations geo = GeoCalculations();
    LatLng ll = LatLng(Storage().position.latitude, Storage().position.longitude);
    double distance = geo.calculateDistance(ll, widget.destinations[0].coordinate);
    double bearing = geo.calculateBearing(ll, widget.destinations[0].coordinate);
    String direction = ("${distance.round()} ${GeoCalculations.getGeneralDirectionFrom(bearing, Storage().area.variation)}");
    String facility = showDestination.facilityName.length > 16 ? showDestination.facilityName.substring(0, 16) : showDestination.facilityName;
    List<Widget?> pages = List.generate(labels.length, (index) => null);
    String label = "$facility (${showDestination.locationID}) $direction${showDestination.elevation != null ? "; EL ${showDestination.elevation!.round()}" : ""}";
    if (showDestination is AirportDestination) {

      pages[labels.indexOf("Main")] = Airport.parse(showDestination);

      Widget ad = Airport.runwaysWidget(showDestination, width, height, context);
      pages[labels.indexOf("AD")] = InteractiveViewer(maxScale: 5, child: ad);

      Metar? metar = Storage().metar.get(showDestination.locationID) as Metar?;
      Taf? taf = Storage().taf.get(showDestination.locationID) as Taf?;
      if (metar != null || taf != null) {
        pages[labels.indexOf("METAR")] = ListView(
          padding: const EdgeInsets.all(8),
          children: [
            if (metar != null)
              _weatherReportCard(
                title: "METAR",
                text: metar.toString(),
                icon: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: metar.getColor().withAlpha(50),
                    shape: BoxShape.circle,
                    border: Border.all(color: metar.getColor(), width: 2),
                  ),
                  child: Center(
                    child: Text(
                      "M",
                      style: TextStyle(fontWeight: FontWeight.bold, color: metar.getColor()),
                    ),
                  ),
                ),
              ),
            if (taf != null)
              _weatherReportCard(
                title: "TAF",
                text: taf.toString(),
                icon: taf.getIcon(size: 40),
              ),
          ],
        );
      }
      pages[labels.indexOf("NOTAM")] = FutureBuilder(
        future: Storage().notam.getSync(showDestination.locationID),
        builder: (context, snapshot) {
            if (snapshot.data != null) {
              Notam n = snapshot.data as Notam;

              List<String> lines = n.toString().split("\n");
              lines = lines.map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
              String title = lines.removeAt(0);
              return ListView(
                padding: const EdgeInsets.all(8),
                children: [
                  Card(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Icon(Icons.info, color: Theme.of(context).colorScheme.onPrimaryContainer),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              title,
                              style: TextStyle(
                                fontSize: _detailFontSize,
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.onPrimaryContainer,
                              ),
                            ),
                          ),
                          Text(
                            "${lines.length}",
                            style: TextStyle(
                              fontSize: _detailFontSize,
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.onPrimaryContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  for (String v in lines)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (Constants.shouldShowProServices) ...[
                              _notamPlainEnglishButton(context, showDestination, v),
                              const SizedBox(width: 12),
                            ],
                            Expanded(child: Text(v, style: _detailStyle)),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            } else {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.check_circle, size: 48, color: Theme.of(context).colorScheme.outline),
                    const SizedBox(height: 8),
                    Text("No NOTAMs / Unable to Download", style: TextStyle(fontSize: _detailFontSize, color: Theme.of(context).colorScheme.outline)),
                  ],
                ),
              );
            }
        },
      );
    } else {
      if (future.navs != null && future.navs!.isNotEmpty) {
        List<Widget> navRows = [];
        for (NavDestination nav in future.navs!) {
          List<String> vorData = Nav.getVorLine(nav);
          navRows.add(
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        vorData[0],
                        style: _detailBoldStyle,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          vorData[1],
                          style: _detailStyle,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        vorData[2],
                        style: const TextStyle(fontSize: _detailFontSize, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    vorData[3],
                    style: const TextStyle(fontSize: _detailFontSize, fontFamily: 'monospace', letterSpacing: 2),
                  ),
                ],
              ),
            ),
          );
        }
        Widget navList = ListView(
          children: navRows,
        );
        pages[labels.indexOf("Main")] = Padding(
          padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
          child: navList,
        );
      }
    }

    Weather? winds;
    String? station = WindsCache.locateNearestStation(showDestination.coordinate);
    if (station != null) {
      winds = Storage().winds.get("${station}06H");
      if (winds != null) {
        WindsAloft wa = winds as WindsAloft;
        pages[labels.indexOf("Wind")] = ListView(
          padding: const EdgeInsets.all(8),
          children: [
            Card(
              color: Theme.of(context).colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(Icons.air, color: Theme.of(context).colorScheme.onPrimaryContainer),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        winds.toString(),
                        style: TextStyle(
                          fontSize: _detailFontSize,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            for ((String, String) wl in wa.toList())
              Card(
                child: ListTile(
                  leading: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(wl.$1, style: _detailBoldStyle),
                  ),
                  title: Text(wl.$2, style: _detailStyle),
                ),
              ),
          ],
        );
      }
    }

    pages[labels.indexOf("3D")] = Airspace3DView(
      center: showDestination.coordinate,
      ownship: Storage().gpsChange,
      showPressPoint: true,
      showTerrain: true,
    );
    pages[labels.indexOf("3DW")] = Airspace3DView(
      weather: true,
      center: showDestination.coordinate,
      ownship: Storage().gpsChange,
      showPressPoint: true,
      showTerrain: true,
    );
    pages[labels.indexOf("ST")] = Sounding.getSoundingImage(showDestination.coordinate, context);

    if (future.saa.isNotEmpty) {
      pages[labels.indexOf("SUA")] = ListView(
        padding: const EdgeInsets.all(8),
        children: [
          for (Saa s in future.saa)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: s.toWidget(),
              ),
            ),
        ],
      );
    }

    // Build the Business tab for any airport. All cloud/Firebase logic lives
    // in AirportBusinessesTab; this screen only decides whether the platform
    // supports the feature. It is never gated by Pro.
    final bool isAirport = showDestination is AirportDestination;
    if (isAirport && AirportBusinessesGate.available) {
      pages[labels.indexOf("Business")] = AirportBusinessesTab(
          airport: showDestination.locationID,
          origin: showDestination.coordinate);
    }

    if (!isAirport) {
      final int main = labels.indexOf("Main");
      final Widget? mainPage = pages[main];
      final String facility = showDestination.facilityName.trim();
      final String ident = facility.isNotEmpty &&
              facility.toUpperCase() != showDestination.type.toUpperCase()
          ? facility
          : showDestination.locationID.trim();
      pages[main] = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 4, 4, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    "$ident, ${showDestination.type}",
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: _detailFontSize, fontWeight: FontWeight.w600),
                  ),
                ),
                TextButton(
                  onPressed: () => HoldSetup.open(
                    context,
                    fix: showDestination.coordinate,
                    name: showDestination.locationID,
                  ),
                  child: const Text("Hold"),
                ),
              ],
            ),
          ),
          Expanded(
            child: mainPage ?? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.info_outline, size: 48, color: Theme.of(context).colorScheme.outline),
                  const SizedBox(height: 8),
                  Text("No data available", style: TextStyle(fontSize: _detailFontSize, color: Theme.of(context).colorScheme.outline)),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: AutoSizeText(label, maxLines: 2, minFontSize: 10, maxFontSize: 16, style: const TextStyle(fontWeight: FontWeight.w700),),
      ),
      body: Column(
        children: [
          SizedBox(
            height: MediaQuery.textScalerOf(context).scale(40) + 16,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  TextButton(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text("\u2192D", style: TextStyle(fontSize: 40, height: 1),),
                    onPressed: () {
                      Storage().setDestination(showDestination);
                      MapScreenState.showOnMap(showDestination.coordinate);
                      MainScreenState.gotoMap();
                      Toast.showToast(
                        context,
                        "Destination set to ${showDestination.locationID}",
                        Icon(Icons.near_me, size: 20, color: Theme.of(context).colorScheme.primary),
                        3,
                      );
                      Navigator.of(context).pop();
                    },
                  ),
                  TextButton(
                    child: const Text("+Plan"),
                    onPressed: () {
                      Storage().route.insertWaypoint(Waypoint(showDestination));
                      Toast.showToast(
                        context,
                        "${showDestination.locationID} inserted in the plan",
                        Icon(Icons.playlist_add, size: 20, color: Theme.of(context).colorScheme.primary),
                        3,
                      );
                      Navigator.of(context).pop();
                      if(Storage().planSearch) {
                        Storage().planSearch = false;
                        Storage().planInsertIndex = null;
                        MainScreenState.gotoPlan();
                      }
                    },
                  ),
                  TextButton(
                    child: const Text("\u2193Plan"),
                    onPressed: () {
                      Storage().route.addWaypoint(Waypoint(showDestination));
                      Toast.showToast(
                        context,
                        "${showDestination.locationID} appended to the plan",
                        Icon(Icons.playlist_add, size: 20, color: Theme.of(context).colorScheme.primary),
                        3,
                      );
                      Navigator.of(context).pop();
                    },
                  ),
                  if (showDestination is AirportDestination)
                    TextButton(
                      child: const Text("Plates"),
                      onPressed: () {
                        Storage().settings.setCurrentPlateAirport(showDestination.locationID);
                        UserDatabaseHelper.db.addRecent(showDestination);
                        MainScreenState.gotoPlate();
                        Navigator.of(context).pop();
                      },
                    ),
                  if (showDestination is AirportDestination)
                    TextButton(
                      child: const Text("CSUP"),
                      onPressed: () {
                        Storage().settings.setCurrentPlateAirport(showDestination.locationID);
                        UserDatabaseHelper.db.addRecent(showDestination);
                        MainScreenState.gotoCsup();
                        Navigator.of(context).pop();
                      },
                    ),
                ],
              ),
            ),
          ),
          if (widget.destinations.length > 1)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  const Expanded(flex: 1, child: Divider()),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    child: Text(
                      "Nearby (${widget.destinations.length - 1})",
                      style: TextStyle(fontSize: 10, color: Theme.of(context).colorScheme.outline),
                    ),
                  ),
                  const Expanded(flex: 16, child: Divider()),
                ],
              ),
            ),
          if (widget.destinations.length > 1)
            SizedBox(
              height: 40,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  children: [
                    for (int index = 1; index < widget.destinations.length; index++)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: ActionChip(
                          avatar: DestinationFactory.getIcon(widget.destinations[index].type, Theme.of(context).colorScheme.primary),
                          label: Text(widget.destinations[index].locationID, style: const TextStyle(fontSize: 12)),
                          onPressed: () {
                            Navigator.of(context).pushReplacementNamed("/popup", arguments: [widget.destinations[index]]);
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: pages[_index] == null
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.info_outline, size: 48, color: Theme.of(context).colorScheme.outline),
                        const SizedBox(height: 8),
                        Text("No data available", style: TextStyle(color: Theme.of(context).colorScheme.outline)),
                      ],
                    ),
                  )
                : pages[_index]!,
          ),
          Padding(
            padding: const EdgeInsets.all(5),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  for (int i = 0; i < labels.length; i++)
                    if (pages[i] != null)
                      TextButton(
                        style: TallButtonStyle.of(context, selected: _index == i),
                        child: Text(labels[i]),
                        onPressed: () => setState(() => _index = i),
                      ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Title on the left, flight-category icon stacked at the top right, report below.
  Widget _weatherReportCard({required String title, required String text, required Widget icon}) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 8, 12),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 40,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(title, style: _detailBoldStyle),
                  ),
                ),
                const SizedBox(height: 4),
                Text(text, style: _detailStyle),
              ],
            ),
            Positioned(
              top: 0,
              right: 0,
              child: icon,
            ),
          ],
        ),
      ),
    );
  }

  Widget _notamPlainEnglishButton(BuildContext context, Destination destination, String notam) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Tooltip(
      message: "Press to translate this NOTAM to plain English",
      child: Material(
        color: colors.secondaryContainer,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: () {
            final String query = "Translate this NOTAM for ${destination.facilityName} (${destination.locationID}) into plain English:\n\n$notam";
            AiScreenState.teleportToAiScreen(context, query);
          },
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.translate, size: 22, color: colors.onSecondaryContainer),
                const SizedBox(height: 4),
                Text(
                  "Plain\nEnglish",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, height: 1.15, fontWeight: FontWeight.w600, color: colors.onSecondaryContainer),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
