import 'dart:io';
import 'dart:math';

import 'package:avaremp/gdl90/adsb_status_screen.dart';
import 'package:avaremp/utils/geo_calculations.dart';
import 'package:avaremp/instruments/cdi_vdi.dart';
import 'package:avaremp/plan/plan_route.dart';
import 'package:avaremp/storage.dart';
import 'package:avaremp/plan/waypoint.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';

import '../constants.dart';
import 'package:avaremp/destination/destination.dart';
import '../io/gps.dart';


class InstrumentList extends StatefulWidget {
  // False while this list's tab is covered, so GPS and the clock do not
  // rebuild an instrument bar that is off screen.
  final bool active;

  const InstrumentList({super.key, this.active = true});

  @override
  State<InstrumentList> createState() => InstrumentListState();

  static const int defaultVisibleCount = 5;

  static double timeToWaypointSeconds(double distance, double groundSpeed) {
    if (groundSpeed <= 0) {
      return double.infinity;
    }
    return 3600 * distance / groundSpeed;
  }

  static List<String> instrumentCodes() {
    return Storage().settings.getInstruments().split(",").where((String c) => c.isNotEmpty).toList();
  }

  static String instrumentName(String code) {
    switch (code) {
      case "GS": return "Ground Speed";
      case "ALT": return "Altitude";
      case "MT": return "Magnetic Track";
      case "PRV": return "Previous Waypoint";
      case "NXT": return "Next Waypoint";
      case "BRG": return "Bearing";
      case "DIS": return "Distance";
      case "GEL": return "Ground Elevation";
      case "ETA": return "Estimated Time of Arrival";
      case "ETE": return "Estimated Time Enroute";
      case "VSR": return "Vertical Speed Required";
      case "UTC": return "UTC Time";
      case "UPT": return "Up Timer";
      case "DNT": return "Down Timer";
      case "SRC": return "GPS Source";
      case "FLT": return "Flight Time";
      case "RES": return "Memory Use";
      case "ADSB": return "ADS-B";
      case "DTL": return "Distance Tool";
      default: return code;
    }
  }

  /// Opacity from the Instruments layer, 0 to 1.
  static double layerOpacity() {
    final List<String> layers = Storage().settings.getLayers();
    final List<double> opacity = Storage().settings.getLayersOpacity();
    final int index = layers.indexOf("Instruments");
    if (index < 0 || index >= opacity.length) {
      return 1;
    }
    return opacity[index].clamp(0.0, 1.0);
  }

}

class InstrumentListState extends State<InstrumentList> {
  static final Set<InstrumentListState> _alive = <InstrumentListState>{};
  static final DateFormat _hourMinuteFormatter = DateFormat('HH:mm');
  // Instrument background while the map is track-up. North-up keeps the normal instrument color.
  static const Color _trackUpColor = Color(0xFF808000);
  final List<String> _items = Storage().settings.getInstruments().split(","); // get instruments
  late List<Color> _itemsColors;
  // Fractional (0..1) top-left position of each instrument, keyed by instrument code.
  final Map<String, Offset> _positions = {};
  bool? _loadedPortrait; // orientation whose positions are currently loaded
  // Instruments currently shown, in the order they were shown. The rest are hidden
  // and can be shown one by one from the menu.
  final List<String> _visible = [];
  static const int _defaultVisibleCount = 5;
  String _gndSpeed = "0";
  String _altitude = "0";
  String _magneticHeading = "0\u00b0";
  String _timerUp = "00:00";
  String _timerDown = "30:00";
  String _destination = "";
  String _previousDestination = "";
  String _bearing = "0\u00b0";
  String _distance = "";
  String _utc = "00:00";
  String _eta = "";
  String _ete = "";
  String _source = "Auto";
  String _vsr = "";
  String _flightTime = "00:00";
  String _gel = "DL";
  String _adsb = "\u25cb"; // ADSB instrument value: ownship tail number, else status circle
  String _res = "0\n0"; // RES instrument: current and maximum RSS memory
  String _dtl = "---"; // DTL instrument: two-finger map distance, --- when idle
  Color? _adsbColor; // callsign/circle color: null=default/disconnected, yellow=partial, green=connected

  @override
  void dispose() {
    _alive.remove(this);
    Storage().gpsChange.removeListener(_gpsListener);
    Storage().route.change.removeListener(_routeListener);
    Storage().timeChange.removeListener(_timeListener);
    super.dispose();
  }

  String _distanceFormat(double distance) {
    // if distance is less than 10 then show 1 decimal place, otherwise round it
    return distance < 10 ? distance.toStringAsFixed(1) : distance.round().toString();
  }

  String _truncate(String value) {
    int maxLength = 10;
    return value.length > maxLength ? value.substring(0, maxLength) : value;
  }

  (double, double) _getDistanceBearing() {
    LatLng position = Gps.toLatLng(Storage().position);
    GeoCalculations calculations = GeoCalculations();

    Destination? d = Storage().route.getCurrentWaypoint()?.destination;
    if (d != null) {
      double distance = calculations.calculateDistance(
          position, d.coordinate);
      double bearing = GeoCalculations.getMagneticHeading(calculations.calculateBearing(
          position, d.coordinate), d.geoVariation?? 0);
      return (distance, bearing);
    }
    return (0, 0);
  }


  @override
  void didUpdateWidget(InstrumentList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !widget.active) {
          return;
        }
        _gpsListener();
        _routeListener();
        _timeListener();
      });
    }
  }

  void _gpsListener() {
    if (!widget.active) {
      return;
    }
    // connect to GPS
    double variation = Storage().area.variation;
    setState(() {
      double groundSpeed = GeoCalculations.convertSpeed(Storage().position.speed);
      _gndSpeed = _truncate(groundSpeed.round().toString());
      double q = GeoCalculations.convertAltitude(Storage().position.altitude);
      _altitude = _truncate(q.round().toString());
      q = GeoCalculations.getMagneticHeading(Storage().position.heading, variation);
      _magneticHeading = _truncate("${q.round()}\u00b0");
      var (distance, bearing) = _getDistanceBearing();
      _distance = _truncate(_distanceFormat(distance));
      _bearing = _truncate("${bearing.round().toString()}\u00b0");
      if (Storage().pfdData.obs == null) {
        Storage().pfdData.to = bearing;
      }
      Cdi.updatePfd();
      Vdi.updatePfd();

      Waypoint? next = Storage().route.getCurrentWaypoint();
      if(next != null) {
        double? destElev = next.destination is AirportDestination
            ? (next.destination as AirportDestination).elevation
            : null;
        double relativeAGL = destElev == null
            ? 0
            : Storage().units.mToF * Storage().position.altitude - destElev;

        // Live GPS speed is already ground speed, so do not apply forecast
        // winds again when calculating time to the active waypoint.
        double timeSeconds =
            InstrumentList.timeToWaypointSeconds(distance, groundSpeed);
        if(timeSeconds.isFinite) {
          Duration time = Duration(seconds: timeSeconds.round());
          if(time > const Duration(hours: 23)) { // no flight more than this long and saves overflow in instrument
            _eta = "XX:XX";
            _ete = "XX:XX";
            _vsr = "0";
          }
          else {
            _eta =
                _truncate(
                    _hourMinuteFormatter.format(DateTime.now().add(time)));
            _ete = _truncate(
                "${time.inHours.toString().padLeft(2, '0')}:${time.inMinutes.remainder(60).toString().padLeft(2, '0')}");
            if(destElev == null) {
              _vsr = "-";
            }
            else {
              if(time.inMinutes.toDouble() == 0) {
                _vsr = "-";
              }
              else {
                _vsr = _truncate(
                    ((relativeAGL - 1000) / time.inMinutes.toDouble())
                        .round()
                        .toStringAsFixed(0));
              }
            }
          }
        }
        else {
          _eta = "-";
          _ete = "-";
          _vsr = "-";
        }
      }
      double? elevation = Storage().area.elevation;
      _gel = elevation == null ? "DL" : _truncate(elevation.round().toString());
    });
  }

  String _formatDestination(Destination? d) {
    if(d == null) {
      return "";
    }
    if(Destination.typeGps == d.type) {
      return _truncate(d.facilityName);
    }
    else if((Destination.isAirway(d.type) || (Destination.isProcedure(d.type))) && d.secondaryName != null) {
      return _truncate(d.secondaryName!);
    }
    else {
      return _truncate(d.locationID);
    }
  }

  void _routeListener() {
    if (!widget.active) {
      return;
    }
    setState(() {
      PlanRoute? route = Storage().route;
      Destination? d = route.getCurrentWaypoint()?.destination;
      if(d == null) {
        _eta = "";
        _ete = "";
        _vsr = "";
        _destination = "";
      }
      else {
        _destination = _formatDestination(d);
      }
      var (distance, bearing) = _getDistanceBearing();
      _distance = _truncate(_distanceFormat(distance));
      _bearing = _truncate("${bearing.round().toString()}\u00b0");

      // previous destination
      d = Storage().route.getPreviousDestination();
      if(d == null) {
        _previousDestination = "";
      }
      else {
        _previousDestination = _formatDestination(d);
      }
    });


  }

  void _timeListener() {
    if (!widget.active) {
      return;
    }
    setState(() {
      _timerUp = _truncate(Storage().flightTimer.getTime().toString().substring(2, 7));
      _timerDown = _truncate(Storage().flightDownTimer.getTime().toString().substring(2, 7));
      Color defaultColor = Theme.of(context).cardColor.withValues(alpha: 0.8); // mostly opaque so text reads on any map
      // DNT: red when expired, green when counting, default otherwise
      _itemsColors[_items.indexOf("DNT")] = Storage().flightDownTimer.isExpired()
          ? Colors.red
          : (Storage().flightDownTimer.isStarted() ? Colors.green : defaultColor);
      // UPT: green when counting, default otherwise
      _itemsColors[_items.indexOf("UPT")] = Storage().flightTimer.isStarted() ? Colors.green : defaultColor;
      // MT: olive while track-up, normal instrument color while north-up
      _itemsColors[_items.indexOf("MT")] = Storage().settings.getNorthUp() ? defaultColor : _trackUpColor;
      _utc = _truncate(_hourMinuteFormatter.format(DateTime.now().toUtc()));
      _source = Storage().getGpsSourceModeString();
      // Auto = default instrument color, Green = Internal, Blue = External
      _itemsColors[_items.indexOf("SRC")] = {"Auto": defaultColor, "Internal": Colors.green, "External": Colors.blue}[Storage().gpsSourceMode] ?? defaultColor;
      // ADSB: show the ownship tail number when the receiver reports it;
      // otherwise fall back to a status circle (filled when connected, empty
      // when not). Color reflects the receiver state (green with GPS, yellow
      // without GPS).
      bool connected = Storage().adsbStatus.connected;
      bool gpsValid = Storage().adsbStatus.gpsValid;
      final String adsbCallsign = Storage().ownshipMessageCallsign;
      _adsb = adsbCallsign.isNotEmpty ? adsbCallsign : (connected ? "\u25cf" : "\u25cb");
      _adsbColor = !connected ? null : (gpsValid ? Colors.green : Colors.yellow);
      _flightTime = _truncate((Storage().flightStatus.flightTime.toDouble() / 3600).toStringAsFixed(2));
      _res = _memoryString();
      final double? dtlDistance = Storage().dtlDistance;
      _dtl = dtlDistance == null ? "---" : _truncate(_distanceFormat(dtlDistance));
    });
  }

  // RES instrument: resident set size of the app, current and maximum, in MB.
  String _memoryString() {
    try {
      final int current = (ProcessInfo.currentRss / (1024 * 1024)).round();
      final int maximum = (ProcessInfo.maxRss / (1024 * 1024)).round();
      return "$current\n${max(current, maximum)}";
    }
    catch (e) {
      return "-";
    }
  }

  InstrumentListState() {
    _alive.add(this);
    Storage().gpsChange.addListener(_gpsListener);
    // connect to dest change
    Storage().route.change.addListener(_routeListener);
    // up timer
    Storage().timeChange.addListener(_timeListener);
  }

  // up timer
  void _startUpTimer() {
    if(Storage().flightTimer.isStarted()) {
      Storage().flightTimer.stop();
    }
    else {
      Storage().flightTimer.reset();
      Storage().flightTimer.start();
    }
    setState(() {
      _timerUp = _truncate(Storage().flightTimer.getTime().toString().substring(2, 7));
    });
  }

  // skip waypoint
  void _planNextWaypoint() {
    Storage().route.advance();
  }

  // skip waypoint
  void _planPreviousWaypoint() {
    Storage().route.back();
  }

  // down timer
  void _startDownTimer() {

    if(Storage().flightDownTimer.isStarted()) {
      Storage().flightDownTimer.stop();
    }
    else {
      Storage().flightDownTimer.reset();
      Storage().flightDownTimer.start();
    }
    setState(() {
      _timerDown = _truncate(Storage().flightDownTimer.getTime().toString().substring(2, 7));
    });
  }

  // down timer
  void _resetTacTimer() {
    Storage().flightStatus.resetFlightTime();
  }

  void _cycleGpsSourceMode() {
    Storage().cycleGpsSourceMode();
    setState(() {
      _source = Storage().getGpsSourceModeString();
    });
  }

  // MT instrument: flip the map between north-up and track-up.
  void _toggleNorthUp() {
    Storage().toggleNorthUp();
    setState(() {});
  }

  // ADS-B instrument tap: open the receiver status screen.
  void _showAdsbDetails() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AdsbStatusScreen()),
    );
  }

  // instrument dimensions, scaled by the user adjustable factor
  double _instrumentWidth() {
    bool portrait = Constants.isPortrait(context);
    double factor = Storage().settings.getInstrumentScaleFactor();
    return (portrait ? Constants.screenWidth(context) / 5.7 : Constants.screenWidth(context) / 9.7) / factor;
  }

  double _instrumentHeight() {
    bool portrait = Constants.isPortrait(context);
    double factor = Storage().settings.getInstrumentScaleFactor();
    return (portrait ? Constants.screenHeight(context) / 12 : Constants.screenHeight(context) / 8) / factor;
  }

  // even rows near the top, wrapping onto the next line. [codes] sets the
  // left-to-right order. The first row starts below the corner menu button.
  Map<String, Offset> _rowPositions(Iterable<String> codes) {
    double w = Constants.screenWidth(context);
    double h = Constants.screenHeight(context);
    double tw = _instrumentWidth();
    double th = _instrumentHeight();
    const double gap = 4;
    const double startX = 5;
    const double startY = 42;
    Map<String, Offset> pos = {};
    double x = startX;
    double y = startY;
    for(String code in codes) {
      if(x + tw > w && x > startX) { // wrap to next row
        x = startX;
        y += th + gap;
      }
      pos[code] = Offset(x / w, y / h);
      x += tw + gap;
    }
    return pos;
  }

  // default layout: every instrument, in menu order
  Map<String, Offset> _defaultPositions() {
    return _rowPositions(_items);
  }

  // load saved positions for the current orientation, filling any gaps with defaults
  void _loadPositions() {
    bool portrait = Constants.isPortrait(context);
    String raw = Storage().settings.getInstrumentPositions(portrait);
    Map<String, Offset> parsed = {};
    if(raw.isNotEmpty) {
      for(String part in raw.split(",")) {
        List<String> f = part.split(":");
        if(f.length == 3) {
          double? dx = double.tryParse(f[1]);
          double? dy = double.tryParse(f[2]);
          if(dx != null && dy != null) {
            parsed[f[0]] = Offset(dx, dy);
          }
        }
      }
    }
    Map<String, Offset> defaults = _defaultPositions();
    _positions.clear();
    for(String code in _items) {
      _positions[code] = parsed[code] ?? defaults[code] ?? const Offset(0, 0);
    }
    _loadedPortrait = portrait;
  }

  void _savePositions() {
    bool portrait = Constants.isPortrait(context);
    String raw = _positions.entries
        .map((e) => "${e.key}:${e.value.dx.toStringAsFixed(4)}:${e.value.dy.toStringAsFixed(4)}")
        .join(",");
    Storage().settings.setInstrumentPositions(portrait, raw);
  }

  List<String> _defaultVisible() {
    return _items.where((c) => c.isNotEmpty).take(_defaultVisibleCount).toList();
  }

  // load which instruments are shown; first run / empty falls back to the default few
  void _loadVisible() {
    String raw = Storage().settings.getInstrumentVisible();
    _visible.clear();
    if(raw.isEmpty) {
      _visible.addAll(_defaultVisible());
    }
    else {
      for(String c in raw.split(",")) {
        if(c.isNotEmpty && _items.contains(c) && !_visible.contains(c)) {
          _visible.add(c);
        }
      }
    }
  }

  void _saveVisible() {
    Storage().settings.setInstrumentVisible(_visible.join(","));
  }

  static InstrumentListState? _layoutHost() {
    InstrumentListState? fallback;
    for (final InstrumentListState state in _alive) {
      if (!state.mounted) {
        continue;
      }
      fallback ??= state;
      if (state.widget.active) {
        return state;
      }
    }
    return fallback;
  }

  static void _refreshAll() {
    for (final InstrumentListState state in List<InstrumentListState>.of(_alive)) {
      if (!state.mounted) {
        continue;
      }
      state._loadPositions();
      state._loadVisible();
      state.setState(() {});
    }
  }

  static void expand() {
    Storage().settings.setInstrumentScaleFactor(Storage().settings.getInstrumentScaleFactor() - 0.1);
    _refreshAll();
  }

  static void contract() {
    Storage().settings.setInstrumentScaleFactor(Storage().settings.getInstrumentScaleFactor() + 0.1);
    _refreshAll();
  }

  static void toggleLock() {
    Storage().settings.setInstrumentsLocked(!Storage().settings.isInstrumentsLocked());
    _refreshAll();
  }

  static void rearrange() {
    _layoutHost()?._rearrangeInstruments();
    _refreshAll();
  }

  static void resetLayout() {
    final InstrumentListState? host = _layoutHost();
    if (host != null) {
      host._resetLayout();
    }
    _refreshAll();
  }

  static List<String> visibleCodes() {
    final String raw = Storage().settings.getInstrumentVisible();
    if (raw.trim().isEmpty) {
      return InstrumentList.instrumentCodes().take(InstrumentList.defaultVisibleCount).toList();
    }
    return raw.split(",").where((String c) => c.isNotEmpty).toList();
  }

  static void setShown(String code, bool show) {
    final List<String> visible = visibleCodes();
    if (show && !visible.contains(code)) {
      visible.add(code);
    }
    if (!show) {
      visible.remove(code);
    }
    Storage().settings.setInstrumentVisible(visible.join(","));
    _refreshAll();
  }

  static void toggle(String code) {
    final InstrumentListState? host = _layoutHost();
    if (host != null) {
      host._toggleInstrument(code);
    }
    _refreshAll();
  }

  // show/hide an instrument from the menu; shown instruments get their default slot
  void _toggleInstrument(String code) {
    setState(() {
      if(_visible.contains(code)) {
        _visible.remove(code);
      }
      else {
        _visible.add(code);
        _positions[code] ??= _defaultPositions()[code] ?? const Offset(0, 0);
      }
    });
    _saveVisible();
    _savePositions();
  }

  void _resetLayout() {
    setState(() {
      _visible
        ..clear()
        ..addAll(_defaultVisible());
      _positions
        ..clear()
        ..addAll(_defaultPositions());
    });
    _saveVisible();
    _savePositions();
  }

  // line up the instruments that are showing. Order follows where they sit now
  // (top to bottom, then left to right) so a tidy-up does not reshuffle them.
  void _rearrangeInstruments() {
    double screenW = Constants.screenWidth(context);
    double screenH = Constants.screenHeight(context);
    double rowBand = _instrumentHeight() / 2;
    List<String> codes = List<String>.from(_visible);
    codes.sort((String a, String b) {
      Offset pa = _positions[a] ?? const Offset(0, 0);
      Offset pb = _positions[b] ?? const Offset(0, 0);
      int byY = (pa.dy * screenH).compareTo(pb.dy * screenH);
      if(byY != 0) {
        return byY;
      }
      return (pa.dx * screenW).compareTo(pb.dx * screenW);
    });
    // instruments whose tops are within half an instrument of the row's first instrument stay on
    // that row, then that row is ordered left to right
    List<List<String>> rows = [];
    for(String code in codes) {
      double y = (_positions[code] ?? const Offset(0, 0)).dy * screenH;
      if(rows.isEmpty) {
        rows.add([code]);
        continue;
      }
      double anchor = (_positions[rows.last.first] ?? const Offset(0, 0)).dy * screenH;
      if((y - anchor).abs() > rowBand) {
        rows.add([code]);
      }
      else {
        rows.last.add(code);
      }
    }
    for(List<String> row in rows) {
      row.sort((String a, String b) {
        double xa = (_positions[a] ?? const Offset(0, 0)).dx * screenW;
        double xb = (_positions[b] ?? const Offset(0, 0)).dx * screenW;
        return xa.compareTo(xb);
      });
    }
    setState(() {
      _positions.addAll(_rowPositions(rows.expand((List<String> row) => row)));
    });
    _savePositions();
  }

  // make a draggable instrument, and the full name used under Show or Hide
  ({Widget widget, String name}) _makeInstrument(String code) {
    double width = _instrumentWidth();
    double height = _instrumentHeight();
    double screenW = Constants.screenWidth(context);
    double screenH = Constants.screenHeight(context);
    int index = _items.indexOf(code);
    Offset frac = _positions[code] ?? const Offset(0, 0);

    String value = "";
    String name = code;
    Color? valueColor; // override the value text color (used by the ADSB instrument)
    Function() cb = () {};

    // set callbacks and connect values
    switch(code) {
      case "GS":
        value = _gndSpeed;
        name = "Ground Speed";
        break;
      case "ALT":
        value = _altitude;
        name = "Altitude";
        break;
      case "MT":
        value = _magneticHeading;
        name = "Magnetic Track";
        cb = _toggleNorthUp;
        break;
      case "PRV":
        value = _previousDestination;
        name = "Previous Waypoint";
        cb = _planPreviousWaypoint;
        break;
      case "NXT":
        value = _destination;
        name = "Next Waypoint";
        cb = _planNextWaypoint;
        break;
      case "BRG":
        value = _bearing;
        name = "Bearing";
        break;
      case "DIS":
        value = _distance;
        name = "Distance";
        break;
      case "GEL":
        value = _gel;
        name = "Ground Elevation";
        break;
      case "ETA":
        value = _eta;
        name = "Estimated Time of Arrival";
        break;
      case "ETE":
        value = _ete;
        name = "Estimated Time Enroute";
        break;
      case "VSR":
        value = _vsr;
        name = "Vertical Speed Required";
        break;
      case "UTC":
        value = _utc;
        name = "UTC Time";
        break;
      case "UPT":
        value = _timerUp;
        name = "Up Timer";
        cb = _startUpTimer;
        break;
      case "DNT":
        value = _timerDown;
        name = "Down Timer";
        cb = _startDownTimer;
        break;
      case "SRC":
        value = _source;
        name = "GPS Source";
        cb = _cycleGpsSourceMode;
        break;
      case "FLT":
        value = _flightTime;
        name = "Flight Time";
        cb = _resetTacTimer;
        break;
      case "RES":
        value = _res;
        name = "Memory Use";
        break;
      case "ADSB":
        value = _adsb; // tail number when reported, otherwise the status circle
        name = "ADS-B";
        valueColor = _adsbColor;
        cb = _showAdsbDetails;
        break;
      case "DTL":
        value = _dtl;
        name = "Distance Tool";
        break;
    }

    return (name: name, widget: Positioned(
      left: frac.dx * screenW,
      top: frac.dy * screenH,
      width: width,
      height: height,
      child: GestureDetector(
        onTap: cb,
        onPanUpdate: Storage().settings.isInstrumentsLocked() ? null : (details) {
          Offset cur = _positions[code] ?? const Offset(0, 0);
          double nx = (cur.dx * screenW + details.delta.dx).clamp(0.0, max(0.0, screenW - width));
          double ny = (cur.dy * screenH + details.delta.dy).clamp(0.0, max(0.0, screenH - height));
          setState(() {
            _positions[code] = Offset(nx / screenW, ny / screenH);
          });
        },
        onPanEnd: Storage().settings.isInstrumentsLocked() ? null : (_) => _savePositions(),
        child: Container(
          width: width,
          decoration: _instrumentDecoration(_itemsColors[index]),
          child: Column(
            children: [
              Expanded(flex: 2, child: SizedBox(width: width - 10, child: FittedBox(child: Text(_items[index], style: const TextStyle( ), maxLines: 1,)))),
              Expanded(flex: 3, child: SizedBox(width: width - 10, child: FittedBox(child: Text(value,         style: TextStyle(color: valueColor), maxLines: value.contains("\n") ? 2 : 1, textAlign: TextAlign.center,)))),
            ]),
        ),
      ),
    ));
  }

  // outline and shadow separate instruments from light or dark maps
  BoxDecoration _instrumentDecoration(Color color) => BoxDecoration(
      borderRadius: const BorderRadius.all(Radius.circular(20)),
      color: color,
      border: Border.all(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.4)),
      boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 4, offset: Offset(1, 1))]);

  @override
  Widget build(BuildContext context) {
    _itemsColors = List.generate(_items.length, (index) => Theme.of(context).cardColor.withValues(alpha: 0.8));

    // init everything
    _gpsListener();
    _routeListener();
    _timeListener();

    // (re)load instrument positions when first built or when orientation changes
    bool portrait = Constants.isPortrait(context);
    if(_loadedPortrait != portrait || _positions.length != _items.length) {
      _loadPositions();
    }
    // Always reload the shown-instruments list from settings. The map and plate
    // screens each host their own InstrumentList that share this saved list;
    // reloading every build keeps them in sync so a long-lived instance can't
    // overwrite the setting with a stale list (which previously made instruments such
    // as ADSB disappear after being toggled on the other screen).
    _loadVisible();

    final double opacity = InstrumentList.layerOpacity();
    if (opacity <= 0) {
      return const SizedBox.shrink();
    }
    // Full screen overlay. The Stack itself does not absorb touches in empty
    // areas, so the underlying map remains fully interactive; only the instruments
    // receive gestures. Opacity follows the Instruments layer slider.
    return Opacity(
      opacity: opacity,
      child: Stack(
        children: <Widget>[
          for(final String code in _visible)
            _makeInstrument(code).widget,
        ],
      ),
    );
  }
}

/// Instrument commands shown under the Instruments layer. Taps leave the
/// layers list open.
class InstrumentLayerControls extends StatefulWidget {
  const InstrumentLayerControls({super.key});

  @override
  State<InstrumentLayerControls> createState() => _InstrumentLayerControlsState();
}

class _InstrumentLayerControlsState extends State<InstrumentLayerControls> {
  void _run(VoidCallback action) {
    action();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final List<String> visible = Storage().settings.getInstrumentVisible().isEmpty
        ? InstrumentList.instrumentCodes().take(InstrumentList.defaultVisibleCount).toList()
        : Storage().settings.getInstrumentVisible().split(",").where((String c) => c.isNotEmpty).toList();
    final bool locked = Storage().settings.isInstrumentsLocked();
    return Column(
      children: [
        _row(Icons.zoom_in, "Expand", InstrumentListState.expand),
        _row(Icons.zoom_out, "Contract", InstrumentListState.contract),
        _row(locked ? Icons.lock_open : Icons.lock_outline, locked ? "Unlock" : "Lock", InstrumentListState.toggleLock),
        _row(Icons.view_agenda, "Rearrange", InstrumentListState.rearrange),
        _row(Icons.restart_alt, "Reset Layout", InstrumentListState.resetLayout),
        for (final String code in InstrumentList.instrumentCodes())
          _row(
            visible.contains(code) ? Icons.visibility_off_outlined : Icons.visibility_outlined,
            code,
            () => InstrumentListState.toggle(code),
            subtitle: "${visible.contains(code) ? "Hide" : "Show"} ${InstrumentList.instrumentName(code)}",
            titleColor: visible.contains(code) ? Colors.green : null,
          ),
      ],
    );
  }

  Widget _row(IconData icon, String title, VoidCallback onTap, {String? subtitle, Color? titleColor}) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: () => _run(onTap),
      child: Padding(
        padding: const EdgeInsets.only(left: 46, right: 16, top: 6, bottom: 6),
        child: Row(
          children: [
            Icon(icon, size: 20, color: scheme.onSurface),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: titleColor ?? scheme.onSurface),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
