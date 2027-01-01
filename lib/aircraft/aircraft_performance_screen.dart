import 'dart:convert';
import 'package:avaremp/aircraft/aircraft.dart';
import 'package:avaremp/aircraft/aircraft_performance.dart';
import 'package:avaremp/constants.dart';
import 'package:avaremp/data/user_database_helper.dart';
import 'package:avaremp/storage.dart';
import 'package:avaremp/utils/toast.dart';
import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:avaremp/widgets/tab_empty_message.dart';

class AircraftPerformanceScreen extends StatefulWidget {
  const AircraftPerformanceScreen({super.key});

  @override
  State<AircraftPerformanceScreen> createState() => _AircraftPerformanceScreenState();
}

class _TakeoffLandingEntry {
  double altitude;
  double temp;
  double weight;
  double groundRoll;
  double over50ft;
  
  _TakeoffLandingEntry({
    this.altitude = 0, 
    this.temp = 15, 
    this.weight = 2400, 
    this.groundRoll = 0,
    this.over50ft = 0,
  });
  
  Map<String, dynamic> toMap() => {
    'altitude': altitude, 
    'temp': temp, 
    'weight': weight, 
    'groundRoll': groundRoll,
    'over50ft': over50ft,
  };
  
  factory _TakeoffLandingEntry.fromMap(Map<String, dynamic> map) {
    return _TakeoffLandingEntry(
      altitude: (map['altitude'] ?? 0).toDouble(),
      temp: (map['temp'] ?? 15).toDouble(),
      weight: (map['weight'] ?? 2400).toDouble(),
      groundRoll: (map['groundRoll'] ?? map['value'] ?? 0).toDouble(),
      over50ft: (map['over50ft'] ?? 0).toDouble(),
    );
  }

  /// New row with same numbers as [other] (not the same object — safe to edit independently).
  factory _TakeoffLandingEntry.copyOf(_TakeoffLandingEntry other) {
    return _TakeoffLandingEntry(
      altitude: other.altitude,
      temp: other.temp,
      weight: other.weight,
      groundRoll: other.groundRoll,
      over50ft: other.over50ft,
    );
  }
}

class _CruiseEntry {
  int altitude;
  int temp;
  int powerPercent;
  double ktas;
  double gph;
  
  _CruiseEntry({this.altitude = 8000, this.temp = 0, this.powerPercent = 65, this.ktas = 110, this.gph = 8.5});
  
  Map<String, dynamic> toMap() => {'altitude': altitude, 'temp': temp, 'powerPercent': powerPercent, 'ktas': ktas, 'gph': gph};
  
  factory _CruiseEntry.fromMap(Map<String, dynamic> map) {
    return _CruiseEntry(
      altitude: (map['altitude'] ?? 8000).toInt(),
      temp: (map['temp'] ?? 0).toInt(),
      powerPercent: (map['powerPercent'] ?? 65).toInt(),
      ktas: (map['ktas'] ?? 110).toDouble(),
      gph: (map['gph'] ?? 8.5).toDouble(),
    );
  }

  factory _CruiseEntry.copyOf(_CruiseEntry other) {
    return _CruiseEntry(
      altitude: other.altitude,
      temp: other.temp,
      powerPercent: other.powerPercent,
      ktas: other.ktas,
      gph: other.gph,
    );
  }
}

class _WnbStation {
  String name;
  double arm;
  double armLateral;
  double weight;

  _WnbStation({this.name = '', this.arm = 0, this.armLateral = 0, this.weight = 0});

  double get moment => weight * arm;
  double get momentLat => weight * armLateral;

  Map<String, dynamic> toMap() => {'name': name, 'arm': arm, 'armLateral': armLateral, 'weight': weight};
}

class _AircraftPerformanceScreenState extends State<AircraftPerformanceScreen> {
  AircraftPerformanceData _selectedAircraft = CommonAircraftData.cessna172sp;

  // Takeoff inputs
  final _takeoffPressureAltController = TextEditingController(text: '0');
  final _takeoffTempController = TextEditingController(text: '15');
  final _takeoffWeightController = TextEditingController(text: '2400');
  final _takeoffHeadwindController = TextEditingController(text: '0');
  bool _takeoffSoftField = false;

  // Landing inputs
  final _landingPressureAltController = TextEditingController(text: '0');
  final _landingTempController = TextEditingController(text: '15');
  final _landingWeightController = TextEditingController(text: '2200');
  final _landingHeadwindController = TextEditingController(text: '0');
  bool _landingSoftField = false;

  // Cruise inputs (altitude text synced from plan altitude on init and when opening Cruise tab)
  final _cruiseAltitudeController = TextEditingController();
  final _cruiseTempController = TextEditingController(text: '0');
  int _cruisePowerPercent = 65;

  // My Aircraft (custom profiles)
  bool _showCustomEntry = false;
  String? _editingExistingTail;
  final _customNameController = TextEditingController();
  final _customIcaoController = TextEditingController();
  final _customMaxWeightController = TextEditingController(text: '2400');
  final _customUsableFuelController = TextEditingController(text: '48');
  final _customEmptyWeightController = TextEditingController(text: '1500');
  final _customToHeadwindController = TextEditingController(text: '1.5');
  final _customToTailwindController = TextEditingController(text: '10.0');
  final _customToSoftFieldController = TextEditingController(text: '15');
  final _customLdHeadwindController = TextEditingController(text: '1.5');
  final _customLdTailwindController = TextEditingController(text: '10.0');
  final _customLdSoftFieldController = TextEditingController(text: '20');
  
  // Aircraft identification fields
  String _customWake = 'LIGHT';
  String _customIcon = 'plane';
  final _customColorController = TextEditingController();
  final _customModeSController = TextEditingController();
  final _customPicController = TextEditingController();
  final _customPicInfoController = TextEditingController();
  final _customBaseController = TextEditingController();
  final _customEquipmentController = TextEditingController(text: 'S');
  final _customSurveillanceController = TextEditingController(text: 'N');
  final _customOtherController = TextEditingController();
  final _customCruiseTasController = TextEditingController();
  final _customFuelEnduranceController = TextEditingController();
  final _customSinkRateController = TextEditingController();
  final _customBestGlideController = TextEditingController();
  final _customBestClimbSpeedController = TextEditingController();
  final _customBestClimbRateController = TextEditingController();
  
  // Dynamic POH entries (combined tables)
  List<_TakeoffLandingEntry> _customTakeoffEntries = [];
  List<_TakeoffLandingEntry> _customLandingEntries = [];
  List<_CruiseEntry> _customCruiseEntries = [];

  List<AircraftPerformanceData> _customAircraft = [];

  // W&B data
  List<_WnbStation> _wnbStations = [];
  List<Offset> _wnbEnvelopePoints = [];
  double _wnbMinArm = 35;
  double _wnbMaxArm = 50;
  double _wnbMinWeight = 1000;
  double _wnbMaxWeight = 2800;
  List<Offset> _wnbEnvelopePointsLat = [];
  double _wnbMinArmLat = -8;
  double _wnbMaxArmLat = 8;
  /// True when the aircraft icon is helicopter (per-aircraft DB icon, else app default).
  /// Also hides fixed-wing-only performance tabs and POH performance tables in My Aircraft.
  bool _wnbHelicopterLayout = false;
  bool _wnbEditing = false;
  int? _wnbDragEnvelopeIndex;
  bool _wnbDragEnvelopeLat = false;
  Offset? _wnbDragLocalPosition;
  bool _wnbEnvelopeMoved = false;
  bool _wnbIgnoreNextEnvelopeTap = false;

  // Page navigation
  int _pageIndex = 0;
  static const List<String> _pageLabels = ['My Aircraft', 'T/O', 'L/D', 'Cruise', 'W&B'];

  void _syncCruiseAltitudeFromPlan() {
    _cruiseAltitudeController.text = Storage().route.altitude.toString();
  }

  @override
  void initState() {
    super.initState();
    _syncCruiseAltitudeFromPlan();
    _takeoffWeightController.text = _selectedAircraft.maxGrossWeight.toStringAsFixed(0);
    _initializeDefaultEntries();
    _loadCustomAircraft();
  }

  void _initializeDefaultEntries() {
    _customTakeoffEntries = [
      _TakeoffLandingEntry(altitude: 0, temp: 15, weight: 2400, groundRoll: 900, over50ft: 1500),
      _TakeoffLandingEntry(altitude: 0, temp: 15, weight: 2100, groundRoll: 720, over50ft: 1200),
      _TakeoffLandingEntry(altitude: 4000, temp: 15, weight: 2400, groundRoll: 1200, over50ft: 2100),
      _TakeoffLandingEntry(altitude: 4000, temp: 15, weight: 2100, groundRoll: 960, over50ft: 1700),
    ];
    _customLandingEntries = [
      _TakeoffLandingEntry(altitude: 0, temp: 15, weight: 2400, groundRoll: 550, over50ft: 1300),
      _TakeoffLandingEntry(altitude: 0, temp: 15, weight: 2100, groundRoll: 495, over50ft: 1170),
      _TakeoffLandingEntry(altitude: 4000, temp: 15, weight: 2400, groundRoll: 650, over50ft: 1500),
      _TakeoffLandingEntry(altitude: 4000, temp: 15, weight: 2100, groundRoll: 585, over50ft: 1350),
    ];
    _customCruiseEntries = [
      _CruiseEntry(altitude: 4000, temp: 0, powerPercent: 65, ktas: 118, gph: 8.8),
      _CruiseEntry(altitude: 8000, temp: 0, powerPercent: 55, ktas: 105, gph: 7.2),
      _CruiseEntry(altitude: 8000, temp: 0, powerPercent: 65, ktas: 116, gph: 8.6),
      _CruiseEntry(altitude: 8000, temp: 0, powerPercent: 75, ktas: 124, gph: 10.1),
      _CruiseEntry(altitude: 8000, temp: 20, powerPercent: 65, ktas: 118, gph: 8.4),
      _CruiseEntry(altitude: 12000, temp: 0, powerPercent: 65, ktas: 117, gph: 7.9),
    ];
  }

  Future<void> _loadWnbForAircraft() async {
    WnbData? wnbData;
    String icon = Storage().settings.getAircraftIcon();

    try {
      final Aircraft aircraft = await UserDatabaseHelper.db.getAircraft(_selectedAircraft.name);
      if (aircraft.icon.isNotEmpty) {
        icon = aircraft.icon;
      }
      if (aircraft.wnbData.isNotEmpty) {
        wnbData = WnbData.fromJson(aircraft.wnbData);
      }
    } catch (e) {
      // No row or query failed
    }

    wnbData ??= CommonWnbData.getWnbData(_selectedAircraft.name);
    wnbData ??= WnbData.defaultData();

    final bool wasHeli = _wnbHelicopterLayout;
    final bool heli = icon == 'helicopter';
    List<Offset> envLat = List<Offset>.from(wnbData.envelopePointsLateral);
    if (heli && envLat.length < 3) {
      envLat = List<Offset>.from(WnbData.defaultLateralEnvelopePoints(wnbData.minWeight, wnbData.maxWeight));
    }

    if (!mounted) {
      return;
    }
    setState(() {
      _wnbHelicopterLayout = heli;
      if (heli && !wasHeli) {
        if (_pageIndex == 4) {
          _pageIndex = 1;
        } else if (_pageIndex >= 1) {
          _pageIndex = 0;
        }
      } else if (!heli && wasHeli) {
        if (_pageIndex == 1) {
          _pageIndex = 4;
        }
      }
      _wnbStations = wnbData!.stations
          .map((s) => _WnbStation(name: s.name, arm: s.arm, armLateral: s.armLateral, weight: s.defaultWeight))
          .toList();
      _ensureLandingFuelStation();
      _wnbEnvelopePoints = List<Offset>.from(wnbData.envelopePoints);
      _wnbEnvelopePointsLat = envLat;
      _wnbMinArm = wnbData.minArm;
      _wnbMaxArm = wnbData.maxArm;
      _wnbMinWeight = wnbData.minWeight;
      _wnbMaxWeight = wnbData.maxWeight;
      _wnbMinArmLat = wnbData.minArmLat;
      _wnbMaxArmLat = wnbData.maxArmLat;
      _wnbEditing = false;
      _clearWnbEnvelopeDrag();
    });
  }

  /// Fuel remaining at landing; excluded from ramp/takeoff totals and CG.
  bool _isLandingFuelRow(_WnbStation s) {
    return s.name.toLowerCase().contains('landing fuel');
  }

  /// Ramp/takeoff fuel (typical POH row); excluded from landing CG in favor of [Landing fuel].
  bool _isRampFuelRow(_WnbStation s) {
    if (_isLandingFuelRow(s)) return false;
    final n = s.name.toLowerCase();
    return n.contains('fuel (lbs)') || n == 'fuel';
  }

  void _ensureLandingFuelStation() {
    if (_wnbStations.any(_isLandingFuelRow)) {
      return;
    }
    var insertAt = _wnbStations.length;
    var arm = 48.0;
    var armLateral = 0.0;
    for (var i = 0; i < _wnbStations.length; i++) {
      if (_isRampFuelRow(_wnbStations[i])) {
        arm = _wnbStations[i].arm;
        armLateral = _wnbStations[i].armLateral;
        insertAt = i + 1;
        break;
      }
    }
    _wnbStations.insert(
      insertAt,
      _WnbStation(name: 'Landing fuel (lbs)', arm: arm, armLateral: armLateral, weight: 0),
    );
  }

  /// Ramp / takeoff weight & CG (excludes landing-fuel row).
  Offset _calculateCG() {
    double totalWeight = 0;
    double totalMoment = 0;
    for (var station in _wnbStations) {
      if (_isLandingFuelRow(station)) {
        continue;
      }
      totalWeight += station.weight;
      totalMoment += station.moment;
    }
    if (totalWeight == 0) return const Offset(0, 0);
    return Offset(totalMoment / totalWeight, totalWeight);
  }

  /// Landing weight & CG: same load except ramp fuel row replaced by landing fuel row.
  Offset _calculateLandingCG() {
    if (!_wnbStations.any(_isLandingFuelRow)) {
      return _calculateCG();
    }
    double totalWeight = 0;
    double totalMoment = 0;
    for (var station in _wnbStations) {
      if (_isRampFuelRow(station)) {
        continue;
      }
      totalWeight += station.weight;
      totalMoment += station.moment;
    }
    if (totalWeight == 0) return const Offset(0, 0);
    return Offset(totalMoment / totalWeight, totalWeight);
  }

  bool _isCGWithinLimits() {
    if (_wnbEnvelopePoints.length < 3) return false;
    Offset cg = _calculateCG();
    return _isPointInPolygon(cg.dx, cg.dy, _wnbEnvelopePoints);
  }

  bool _isLandingCGWithinLimits() {
    if (_wnbEnvelopePoints.length < 3) return false;
    Offset cg = _calculateLandingCG();
    return _isPointInPolygon(cg.dx, cg.dy, _wnbEnvelopePoints);
  }

  Offset _calculateCGLateral() {
    double totalWeight = 0;
    double totalMoment = 0;
    for (var station in _wnbStations) {
      if (_isLandingFuelRow(station)) {
        continue;
      }
      totalWeight += station.weight;
      totalMoment += station.momentLat;
    }
    if (totalWeight == 0) return const Offset(0, 0);
    return Offset(totalMoment / totalWeight, totalWeight);
  }

  Offset _calculateLandingCGLateral() {
    if (!_wnbStations.any(_isLandingFuelRow)) {
      return _calculateCGLateral();
    }
    double totalWeight = 0;
    double totalMoment = 0;
    for (var station in _wnbStations) {
      if (_isRampFuelRow(station)) {
        continue;
      }
      totalWeight += station.weight;
      totalMoment += station.momentLat;
    }
    if (totalWeight == 0) return const Offset(0, 0);
    return Offset(totalMoment / totalWeight, totalWeight);
  }

  bool _isCGLateralWithinLimits() {
    if (!_wnbHelicopterLayout) return true;
    if (_wnbEnvelopePointsLat.length < 3) return false;
    Offset cg = _calculateCGLateral();
    return _isPointInPolygon(cg.dx, cg.dy, _wnbEnvelopePointsLat);
  }

  bool _isLandingCGLateralWithinLimits() {
    if (!_wnbHelicopterLayout) return true;
    if (_wnbEnvelopePointsLat.length < 3) return false;
    Offset cg = _calculateLandingCGLateral();
    return _isPointInPolygon(cg.dx, cg.dy, _wnbEnvelopePointsLat);
  }

  void _clearWnbEnvelopeDrag() {
    _wnbDragEnvelopeIndex = null;
    _wnbDragEnvelopeLat = false;
    _wnbDragLocalPosition = null;
    _wnbEnvelopeMoved = false;
  }

  int? _wnbEnvelopeHitIndex(LineTouchResponse? touchResponse, int pointCount) {
    final spots = touchResponse?.lineBarSpots;
    if (spots == null || spots.isEmpty) return null;
    final hit = spots.first;
    if (hit.barIndex != 0) return null;
    int idx = hit.spotIndex;
    if (idx >= pointCount) idx = 0;
    if (idx < 0 || idx >= pointCount) return null;
    return idx;
  }

  bool _isPointInPolygon(double x, double y, List<Offset> polygon) {
    int n = polygon.length;
    bool inside = false;
    
    for (int i = 0, j = n - 1; i < n; j = i++) {
      double xi = polygon[i].dx, yi = polygon[i].dy;
      double xj = polygon[j].dx, yj = polygon[j].dy;
      
      if (((yi > y) != (yj > y)) &&
          (x < (xj - xi) * (y - yi) / (yj - yi) + xi)) {
        inside = !inside;
      }
    }
    
    return inside;
  }

  bool _isCustomAircraft() {
    return _customAircraft.any((a) => a.name == _selectedAircraft.name);
  }

  Future<void> _populateFromSelectedAircraft() async {
    AircraftPerformanceData a = _selectedAircraft;
    
    _customNameController.text = a.name;
    _customIcaoController.text = a.icaoType;
    _customMaxWeightController.text = a.maxGrossWeight.toStringAsFixed(0);
    _customUsableFuelController.text = a.usableFuel.toStringAsFixed(0);
    _customEmptyWeightController.text = a.emptyWeight.toStringAsFixed(0);
    _customToHeadwindController.text = a.takeoffHeadwindPct.toStringAsFixed(1);
    _customToTailwindController.text = a.takeoffTailwindPct.toStringAsFixed(1);
    _customToSoftFieldController.text = a.takeoffSoftFieldPct.toStringAsFixed(0);
    _customLdHeadwindController.text = a.landingHeadwindPct.toStringAsFixed(1);
    _customLdTailwindController.text = a.landingTailwindPct.toStringAsFixed(1);
    _customLdSoftFieldController.text = a.landingSoftFieldPct.toStringAsFixed(0);
    
    // Try to load full aircraft data from database
    try {
      Aircraft aircraft = await UserDatabaseHelper.db.getAircraft(a.name);
      _customWake = aircraft.wake.isNotEmpty ? aircraft.wake : 'LIGHT';
      _customIcon = aircraft.icon.isNotEmpty ? aircraft.icon : 'plane';
      _customColorController.text = aircraft.color;
      _customModeSController.text = aircraft.icao;
      _customPicController.text = aircraft.pic;
      _customPicInfoController.text = aircraft.picInfo;
      _customBaseController.text = aircraft.base;
      _customEquipmentController.text = aircraft.equipment.isNotEmpty ? aircraft.equipment : 'S';
      _customSurveillanceController.text = aircraft.surveillance.isNotEmpty ? aircraft.surveillance : 'N';
      _customOtherController.text = aircraft.other;
      _customCruiseTasController.text = aircraft.cruiseTas;
      _customFuelEnduranceController.text = aircraft.fuelEndurance;
      _customSinkRateController.text = aircraft.sinkRate;
      _customBestGlideController.text = aircraft.bestGlide;
      _customBestClimbSpeedController.text = aircraft.bestClimbSpeed;
      _customBestClimbRateController.text = aircraft.bestClimbRate;
    } catch (e) {
      // Aircraft not in database (predefined), use defaults
      _customWake = 'LIGHT';
      _customIcon = 'plane';
      _customColorController.clear();
      _customModeSController.clear();
      _customPicController.clear();
      _customPicInfoController.clear();
      _customBaseController.clear();
      _customEquipmentController.text = 'S';
      _customSurveillanceController.text = 'N';
      _customOtherController.clear();
      _customCruiseTasController.text = _knotsText(a.cruiseSpeedKt);
      _customFuelEnduranceController.text = _hoursText(a.fuelEnduranceHr);
      _customSinkRateController.text = _fpmText(a.sinkRateFpm);
      _customBestGlideController.text = _knotsText(a.bestGlideKt);
      _customBestClimbSpeedController.text = _knotsText(a.bestClimbKt);
      _customBestClimbRateController.text = _fpmText(a.bestClimbFpm);
    }
    
    if (a.hasRawEntries) {
      _customTakeoffEntries = _convertRawToEntries(
        a.rawTakeoffRollEntries ?? [], a.rawTakeoff50ftEntries ?? []);
      _customLandingEntries = _convertRawToEntries(
        a.rawLandingRollEntries ?? [], a.rawLanding50ftEntries ?? []);
      _customCruiseEntries = _convertRawCruiseToEntries(a.rawCruiseEntries ?? []);
    } else {
      _customTakeoffEntries = _extractPerformanceEntries(
        a.takeoffGroundRoll, a.takeoffOver50ft, a.maxGrossWeight);
      _customLandingEntries = _extractPerformanceEntries(
        a.landingGroundRoll, a.landingOver50ft, a.maxGrossWeight);
      _customCruiseEntries = _extractCruiseEntries(a.cruiseTable);
    }
    
    setState(() {});
  }

  Future<void> _beginEditCustomAircraft(AircraftPerformanceData perf) async {
    setState(() {
      _selectedAircraft = perf;
    });
    await _populateFromSelectedAircraft();
    if (!mounted) {
      return;
    }
    setState(() {
      _editingExistingTail = perf.name;
      _showCustomEntry = true;
    });
  }

  List<_TakeoffLandingEntry> _convertRawToEntries(
      List<Performance3DEntry> rollEntries, List<Performance3DEntry> over50Entries) {
    List<_TakeoffLandingEntry> entries = [];
    for (var roll in rollEntries) {
      Performance3DEntry? matching = over50Entries.cast<Performance3DEntry?>().firstWhere(
        (e) => e!.altitude == roll.altitude && e.temp == roll.temp && e.weight == roll.weight,
        orElse: () => null,
      );
      entries.add(_TakeoffLandingEntry(
        altitude: roll.altitude,
        temp: roll.temp,
        weight: roll.weight,
        groundRoll: roll.value,
        over50ft: matching?.value ?? roll.value * 1.5,
      ));
    }
    return entries;
  }

  List<_CruiseEntry> _convertRawCruiseToEntries(List<Cruise3DEntry> rawEntries) {
    return rawEntries.map((e) => _CruiseEntry(
      altitude: e.altitude.toInt(),
      temp: e.temp.toInt(),
      powerPercent: e.powerPercent.toInt(),
      ktas: e.ktas,
      gph: e.gph,
    )).toList();
  }

  List<_TakeoffLandingEntry> _extractPerformanceEntries(
      PerformanceTable rollTable, PerformanceTable over50Table, double maxWeight) {
    List<_TakeoffLandingEntry> entries = [];
    
    List<double> alts = rollTable.pressureAltitudes;
    List<double> temps = rollTable.temperatures;
    
    List<int> altIndices = _selectIndices(alts.length, 4);
    List<int> tempIndices = _selectIndices(temps.length, 3);
    
    for (int ai in altIndices) {
      for (int ti in tempIndices) {
        double alt = alts[ai];
        double temp = temps[ti];
        double roll = rollTable.values[ai][ti];
        double over50 = over50Table.values[ai][ti];
        
        entries.add(_TakeoffLandingEntry(
          altitude: alt,
          temp: temp,
          weight: maxWeight,
          groundRoll: roll,
          over50ft: over50,
        ));
      }
    }
    
    return entries;
  }

  List<int> _selectIndices(int length, int count) {
    if (length <= count) {
      return List.generate(length, (i) => i);
    }
    List<int> indices = [];
    for (int i = 0; i < count; i++) {
      indices.add((i * (length - 1) / (count - 1)).round());
    }
    return indices.toSet().toList()..sort();
  }

  List<_CruiseEntry> _extractCruiseEntries(CruisePerformanceTable table) {
    List<_CruiseEntry> entries = [];
    
    Set<int> altitudes = table.entries.map((e) => e.altitude).toSet();
    List<int> sortedAlts = altitudes.toList()..sort();
    List<int> selectedAlts = sortedAlts.length <= 4 
        ? sortedAlts 
        : _selectIndices(sortedAlts.length, 4).map((i) => sortedAlts[i]).toList();
    
    for (int alt in selectedAlts) {
      List<CruiseTableEntry> atAlt = table.entries.where((e) => e.altitude == alt).toList();
      atAlt.sort((a, b) => b.percentPower.compareTo(a.percentPower));
      
      List<CruiseTableEntry> selected = atAlt.length <= 3 
          ? atAlt 
          : _selectIndices(atAlt.length, 3).map((i) => atAlt[i]).toList();
      
      for (var e in selected) {
        entries.add(_CruiseEntry(
          altitude: e.altitude,
          temp: e.temp,
          powerPercent: e.percentPower,
          ktas: e.ktas,
          gph: e.gph,
        ));
      }
    }
    
    return entries;
  }

  Future<void> _loadCustomAircraft() async {
    // Load aircraft from database that have performance data
    List<Aircraft> dbAircraft = await UserDatabaseHelper.db.getAllAircraft();
    _customAircraft = dbAircraft
        .where((a) => a.hasPerformanceData)
        .map((a) => _aircraftToPerformanceData(a))
        .toList();
    
    // Also load legacy custom aircraft from settings (for migration)
    await _migrateLegacyCustomAircraft();
    
    // Load last used aircraft
    _loadSelectedAircraft();
    _cruisePowerPercent = Storage().settings.getPerformanceCruisePowerPercent();

    setState(() {
      _ensureSelectedAircraftInList();
      _takeoffWeightController.text = _selectedAircraft.maxGrossWeight.toStringAsFixed(0);
      _landingWeightController.text = (_selectedAircraft.maxGrossWeight * 0.9).toStringAsFixed(0);
    });

    await _loadWnbForAircraft();
    await Aircraft.reloadAircraftIcon();
  }

  Future<void> _migrateLegacyCustomAircraft() async {
    String? data = await _getCustomAircraftData();
    if (data != null && data.isNotEmpty) {
      try {
        List<dynamic> list = jsonDecode(data);
        for (var e in list) {
          AircraftPerformanceData perfData = _customAircraftFromMap(e);
          // Save to aircraft database
          Aircraft aircraft = _performanceDataToAircraft(perfData, e);
          await UserDatabaseHelper.db.addAircraft(aircraft);
          if (!_customAircraft.any((a) => a.name == perfData.name)) {
            _customAircraft.add(perfData);
          }
        }
        // Clear legacy data after migration
        await UserDatabaseHelper.db.insertSetting('customAircraftPerformance', '');
      } catch (e) {
        // ignore migration errors
      }
    }
  }
  
  AircraftPerformanceData _aircraftToPerformanceData(Aircraft aircraft) {
    return aircraftPerformanceDataFromAircraft(aircraft);
  }
  
  Aircraft _performanceDataToAircraft(AircraftPerformanceData perfData, [Map<String, dynamic>? legacyMap]) {
    List<Map<String, dynamic>> takeoffEntries = [];
    List<Map<String, dynamic>> landingEntries = [];
    List<Map<String, dynamic>> cruiseEntries = [];
    
    if (legacyMap != null) {
      takeoffEntries = (legacyMap['takeoffEntries'] as List?)?.map((e) => e as Map<String, dynamic>).toList() ?? [];
      landingEntries = (legacyMap['landingEntries'] as List?)?.map((e) => e as Map<String, dynamic>).toList() ?? [];
      cruiseEntries = (legacyMap['cruiseEntries'] as List?)?.map((e) => e as Map<String, dynamic>).toList() ?? [];
    }
    
    return Aircraft(
      tail: perfData.name,
      type: perfData.icaoType,
      wake: 'LIGHT',
      icao: '',
      equipment: 'S',
      cruiseTas: '',
      surveillance: 'N',
      fuelEndurance: '',
      color: '',
      pic: '',
      picInfo: '',
      sinkRate: '',
      fuelBurn: '',
      base: '',
      other: '',
      maxGrossWeight: perfData.maxGrossWeight,
      usableFuel: perfData.usableFuel,
      emptyWeight: perfData.emptyWeight,
      takeoffData: jsonEncode({
        'entries': takeoffEntries,
        'headwindPct': perfData.takeoffHeadwindPct,
        'tailwindPct': perfData.takeoffTailwindPct,
        'softFieldPct': perfData.takeoffSoftFieldPct,
      }),
      landingData: jsonEncode({
        'entries': landingEntries,
        'headwindPct': perfData.landingHeadwindPct,
        'tailwindPct': perfData.landingTailwindPct,
        'softFieldPct': perfData.landingSoftFieldPct,
      }),
      cruiseData: jsonEncode(cruiseEntries),
    );
  }
  
  void _loadSelectedAircraft() {
    final String name = Storage().settings.getLastPerformanceAircraft();
    if (name.isEmpty) return;
    final AircraftPerformanceData? match = _allAircraft.cast<AircraftPerformanceData?>().firstWhere(
      (a) => a!.name == name,
      orElse: () => null,
    );
    if (match != null) {
      _selectedAircraft = match;
    }
  }
  
  void _saveSelectedAircraft() {
    Storage().settings.setLastPerformanceAircraft(_selectedAircraft.name);
  }

  void _saveCruisePowerPercent() {
    Storage().settings.setPerformanceCruisePowerPercent(_cruisePowerPercent);
  }

  void _ensureSelectedAircraftInList() {
    List<AircraftPerformanceData> all = _allAircraft;
    if (!all.contains(_selectedAircraft)) {
      AircraftPerformanceData? match = all.cast<AircraftPerformanceData?>().firstWhere(
        (a) => a!.name == _selectedAircraft.name,
        orElse: () => null,
      );
      _selectedAircraft = match ?? CommonAircraftData.cessna172sp;
    }
  }

  AircraftPerformanceData _customAircraftFromMap(Map<String, dynamic> map) {
    List<_TakeoffLandingEntry> takeoffEntries = (map['takeoffEntries'] as List?)
        ?.map((e) => _TakeoffLandingEntry.fromMap(e))
        .toList() ?? [];
    List<_TakeoffLandingEntry> landingEntries = (map['landingEntries'] as List?)
        ?.map((e) => _TakeoffLandingEntry.fromMap(e))
        .toList() ?? [];
    List<_CruiseEntry> cruiseEntries = (map['cruiseEntries'] as List?)
        ?.map((e) => _CruiseEntry.fromMap(e))
        .toList() ?? [];

    List<Performance3DEntry> rawToRoll = takeoffEntries.map((e) => Performance3DEntry(
      altitude: e.altitude,
      temp: e.temp,
      weight: e.weight,
      value: e.groundRoll,
    )).toList();
    
    List<Performance3DEntry> rawTo50 = takeoffEntries.map((e) => Performance3DEntry(
      altitude: e.altitude,
      temp: e.temp,
      weight: e.weight,
      value: e.over50ft,
    )).toList();
    
    List<Performance3DEntry> rawLdRoll = landingEntries.map((e) => Performance3DEntry(
      altitude: e.altitude,
      temp: e.temp,
      weight: e.weight,
      value: e.groundRoll,
    )).toList();
    
    List<Performance3DEntry> rawLd50 = landingEntries.map((e) => Performance3DEntry(
      altitude: e.altitude,
      temp: e.temp,
      weight: e.weight,
      value: e.over50ft,
    )).toList();
    
    List<Cruise3DEntry> rawCruise = cruiseEntries.map((e) => Cruise3DEntry(
      altitude: e.altitude.toDouble(),
      temp: e.temp.toDouble(),
      powerPercent: e.powerPercent.toDouble(),
      ktas: e.ktas,
      gph: e.gph,
    )).toList();

    return AircraftPerformanceData(
      name: map['name'] ?? 'MY AIRCRAFT',
      icaoType: map['icaoType'] ?? '',
      maxGrossWeight: (map['maxGrossWeight'] ?? 2400).toDouble(),
      usableFuel: (map['usableFuel'] ?? 48).toDouble(),
      emptyWeight: (map['emptyWeight'] ?? 1500).toDouble(),
      takeoffGroundRoll: _buildDummyTable(),
      takeoffOver50ft: _buildDummyTable(),
      landingGroundRoll: _buildDummyTable(),
      landingOver50ft: _buildDummyTable(),
      cruiseTable: CruisePerformanceTable(entries: []),
      rawTakeoffRollEntries: rawToRoll,
      rawTakeoff50ftEntries: rawTo50,
      rawLandingRollEntries: rawLdRoll,
      rawLanding50ftEntries: rawLd50,
      rawCruiseEntries: rawCruise,
      takeoffHeadwindPct: (map['takeoffHeadwindPct'] ?? map['headwindPercentPerKt'] ?? 1.5).toDouble(),
      takeoffTailwindPct: (map['takeoffTailwindPct'] ?? map['tailwindPercentPerKt'] ?? 10.0).toDouble(),
      takeoffSoftFieldPct: (map['takeoffSoftFieldPct'] ?? map['softFieldTakeoffPercent'] ?? 15.0).toDouble(),
      landingHeadwindPct: (map['landingHeadwindPct'] ?? map['headwindPercentPerKt'] ?? 1.5).toDouble(),
      landingTailwindPct: (map['landingTailwindPct'] ?? map['tailwindPercentPerKt'] ?? 10.0).toDouble(),
      landingSoftFieldPct: (map['landingSoftFieldPct'] ?? map['softFieldLandingPercent'] ?? 20.0).toDouble(),
    );
  }
  
  PerformanceTable _buildDummyTable() {
    return PerformanceTable(
      pressureAltitudes: [0],
      temperatures: [15],
      values: [[1000]],
    );
  }

  Future<String?> _getCustomAircraftData() async {
    List<Map<String, dynamic>> settings = await UserDatabaseHelper.db.getAllSettings();
    for (var s in settings) {
      if (s['key'] == 'customAircraftPerformance') {
        return s['value'];
      }
    }
    return null;
  }

  Future<void> _saveCustomAircraftToDb(Aircraft aircraft) async {
    await UserDatabaseHelper.db.addAircraft(aircraft);
  }
  
  Future<void> _deleteCustomAircraftFromDb(String name) async {
    await UserDatabaseHelper.db.deleteAircraft(name);
  }

  @override
  void dispose() {
    _takeoffPressureAltController.dispose();
    _takeoffTempController.dispose();
    _takeoffWeightController.dispose();
    _takeoffHeadwindController.dispose();
    _landingPressureAltController.dispose();
    _landingTempController.dispose();
    _landingWeightController.dispose();
    _landingHeadwindController.dispose();
    _cruiseAltitudeController.dispose();
    _cruiseTempController.dispose();
    _customNameController.dispose();
    _customIcaoController.dispose();
    _customMaxWeightController.dispose();
    _customUsableFuelController.dispose();
    _customToHeadwindController.dispose();
    _customToTailwindController.dispose();
    _customToSoftFieldController.dispose();
    _customLdHeadwindController.dispose();
    _customLdTailwindController.dispose();
    _customLdSoftFieldController.dispose();
    _customEmptyWeightController.dispose();
    _customColorController.dispose();
    _customModeSController.dispose();
    _customPicController.dispose();
    _customPicInfoController.dispose();
    _customBaseController.dispose();
    _customEquipmentController.dispose();
    _customSurveillanceController.dispose();
    _customOtherController.dispose();
    _customCruiseTasController.dispose();
    _customFuelEnduranceController.dispose();
    _customBestClimbSpeedController.dispose();
    _customBestClimbRateController.dispose();
    _customSinkRateController.dispose();
    _customBestGlideController.dispose();
    super.dispose();
  }

  List<AircraftPerformanceData> get _allAircraft => [...CommonAircraftData.all, ..._customAircraft];

  @override
  Widget build(BuildContext context) {
    final bool heli = _wnbHelicopterLayout;
    final List<String> pageLabels = heli
        ? ['My Aircraft', 'W&B']
        : _pageLabels;
    final List<Widget> pages = heli
        ? [_buildCustomTab(), _buildWnbTab()]
        : [
            _buildCustomTab(),
            _buildTakeoffTab(),
            _buildLandingTab(),
            _buildCruiseTab(),
            _buildWnbTab(),
          ];

    return PopScope(
      canPop: !_showCustomEntry,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop) {
          _leaveCustomAircraftEntry();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Constants.appBarBackgroundColor,
          leading: _showCustomEntry
              ? BackButton(onPressed: _leaveCustomAircraftEntry)
              : null,
          title: Text(
            !_showCustomEntry
                ? 'Performance'
                : (_editingExistingTail != null
                    ? 'Performance - Edit Aircraft'
                    : 'Performance - New Aircraft'),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: DropdownButtonHideUnderline(
                child: DropdownButton2<AircraftPerformanceData>(
                  buttonStyleData: ButtonStyleData(
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(10)),
                  ),
                  dropdownStyleData: DropdownStyleData(
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(10)),
                    maxHeight: 400,
                  ),
                  isExpanded: false,
                  valueListenable: ValueNotifier(_selectedAircraft),
                  items: _allAircraft.map((a) => DropdownItem<AircraftPerformanceData>(
                    value: a,
                    child: Text(a.name, style: TextStyle(fontSize: Constants.dropDownButtonFontSize)),
                  )).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _selectedAircraft = value;
                        _takeoffWeightController.text = value.maxGrossWeight.toStringAsFixed(0);
                        _landingWeightController.text = (value.maxGrossWeight * 0.9).toStringAsFixed(0);
                      });
                      _saveSelectedAircraft();
                      _loadWnbForAircraft();
                      Aircraft.reloadAircraftIcon();
                    }
                  },
                ),
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            Expanded(child: pages[_pageIndex.clamp(0, pages.length - 1)]),
            if (!_showCustomEntry)
              Padding(
                padding: const EdgeInsets.all(5),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (int i = 0; i < pageLabels.length; i++)
                        TextButton(
                          style: _pageIndex == i
                              ? TextButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.primaryContainer)
                              : null,
                          onPressed: () {
                            setState(() {
                              if (pageLabels[i] == 'Cruise') {
                                _syncCruiseAltitudeFromPlan();
                              }
                              _pageIndex = i;
                            });
                            if (pageLabels[i] == 'W&B') {
                              _loadWnbForAircraft();
                            }
                          },
                          child: Text(pageLabels[i]),
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTakeoffTab() {
    double pressureAlt = double.tryParse(_takeoffPressureAltController.text) ?? 0;
    double temp = double.tryParse(_takeoffTempController.text) ?? 15;
    double weight = double.tryParse(_takeoffWeightController.text) ?? _selectedAircraft.maxGrossWeight;
    double headwind = double.tryParse(_takeoffHeadwindController.text) ?? 0;

    double densityAlt = PerformanceCalculator.calculateDensityAltitude(pressureAlt, temp);

    double groundRoll = _selectedAircraft.getTakeoffGroundRoll(
      pressureAlt, temp, weight, headwind, _takeoffSoftField,
    );
    double distance50 = _selectedAircraft.getTakeoffOver50ft(
      pressureAlt, temp, weight, headwind, _takeoffSoftField,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildResultCard(
            'Takeoff Performance (POH Interpolated)',
            Icons.flight_takeoff,
            [
              _ResultRow('Ground Roll', '${groundRoll.round()}'),
              _ResultRow('Over 50ft Obstacle', '${distance50.round()}'),
              _ResultRow('Density Altitude', '${densityAlt.round()} ft'),
            ],
            groundRoll > 3000 ? Colors.red : (groundRoll > 2000 ? Colors.orange : Colors.green),
          ),
          const SizedBox(height: 16),
          _buildInputCard(
            'Input Parameters',
            Icons.tune,
            [
              _buildTextField('Pressure Altitude (ft)', _takeoffPressureAltController, keyboard: TextInputType.number),
              _buildTextField('Temperature (°C)', _takeoffTempController, keyboard: const TextInputType.numberWithOptions(signed: true, decimal: true)),
              _buildTextField('Takeoff Weight (lbs)', _takeoffWeightController, keyboard: TextInputType.number),
              _buildTextField('Headwind (negative=tailwind)', _takeoffHeadwindController, keyboard: const TextInputType.numberWithOptions(signed: true)),
              _buildSwitch('Soft/Grass Field', _takeoffSoftField, (v) => setState(() => _takeoffSoftField = v)),
            ],
          ),
          const SizedBox(height: 16),
          _buildPohNoteCard(),
        ],
      ),
    );
  }

  Widget _buildLandingTab() {
    double pressureAlt = double.tryParse(_landingPressureAltController.text) ?? 0;
    double temp = double.tryParse(_landingTempController.text) ?? 15;
    double weight = double.tryParse(_landingWeightController.text) ?? _selectedAircraft.maxGrossWeight * 0.9;
    double headwind = double.tryParse(_landingHeadwindController.text) ?? 0;

    double densityAlt = PerformanceCalculator.calculateDensityAltitude(pressureAlt, temp);

    double groundRoll = _selectedAircraft.getLandingGroundRoll(
      pressureAlt, temp, weight, headwind, _landingSoftField,
    );
    double distance50 = _selectedAircraft.getLandingOver50ft(
      pressureAlt, temp, weight, headwind, _landingSoftField,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildResultCard(
            'Landing Performance (POH Interpolated)',
            Icons.flight_land,
            [
              _ResultRow('Ground Roll', '${groundRoll.round()}'),
              _ResultRow('Over 50ft Obstacle', '${distance50.round()}'),
              _ResultRow('Density Altitude', '${densityAlt.round()} ft'),
            ],
            groundRoll > 2500 ? Colors.red : (groundRoll > 1500 ? Colors.orange : Colors.green),
          ),
          const SizedBox(height: 16),
          _buildInputCard(
            'Input Parameters',
            Icons.tune,
            [
              _buildTextField('Pressure Altitude (ft)', _landingPressureAltController, keyboard: TextInputType.number),
              _buildTextField('Temperature (°C)', _landingTempController, keyboard: const TextInputType.numberWithOptions(signed: true, decimal: true)),
              _buildTextField('Landing Weight (lbs)', _landingWeightController, keyboard: TextInputType.number),
              _buildTextField('Headwind (negative=tailwind)', _landingHeadwindController, keyboard: const TextInputType.numberWithOptions(signed: true)),
              _buildSwitch('Soft/Grass Field', _landingSoftField, (v) => setState(() => _landingSoftField = v)),
            ],
          ),
          const SizedBox(height: 16),
          _buildPohNoteCard(),
        ],
      ),
    );
  }

  Widget _buildCruiseTab() {
    int altitude = int.tryParse(_cruiseAltitudeController.text) ?? Storage().route.altitude;
    int temp = int.tryParse(_cruiseTempController.text) ?? 0;

    CruiseResult performance = _selectedAircraft.getCruisePerformance(altitude, _cruisePowerPercent, temp);

    double usableFuel = _selectedAircraft.usableFuel;
    double enduranceHours = performance.gph > 0 ? usableFuel / performance.gph : 0;
    double range = performance.ktas * enduranceHours * 0.9;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildResultCard(
            'Cruise Performance (POH Interpolated)',
            MdiIcons.airplane,
            [
              _ResultRow('True Airspeed', '${performance.ktas.round()}'),
              _ResultRow('Fuel Flow', '${performance.gph.toStringAsFixed(1)} gph'),
              _ResultRow('Endurance (no reserve)', '${enduranceHours.toStringAsFixed(1)} hrs'),
              _ResultRow('Range (w/ 45min reserve)', '${range.round()}'),
            ],
            Colors.blue,
          ),
          const SizedBox(height: 16),
          _buildInputCard(
            'Input Parameters',
            Icons.tune,
            [
              _buildTextField(
                'Cruise Altitude (ft)',
                _cruiseAltitudeController,
                keyboard: TextInputType.number,
                tooltip: 'Prefilled from PLAN tab altitude when you open this tab; you can edit for what-if.',
              ),
              _buildTextField('Temperature deviation from std (°C)', _cruiseTempController, keyboard: const TextInputType.numberWithOptions(signed: true)),
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  '${PerformanceCalculator.densityAltitudeFromIsaDeviation(altitude.toDouble(), temp.toDouble()).round()} ft',
                  style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
              ),
              _buildPowerSlider(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWnbScatterEnvelopeCard({
    required String title,
    required String bottomAxisLabel,
    required List<Offset> envelopePoints,
    required double minX,
    required double maxX,
    required Offset cgRamp,
    required Offset cgLand,
    required bool rampInside,
    required bool landingInside,
    required bool lateralChart,
    required bool showWeightLimitFields,
  }) {
    FlDotPainter dotPainter(double size, Color color) {
      return FlDotCirclePainter(color: color, radius: size);
    }

    List<FlSpot> envelopeSpots() {
      return envelopePoints.map((p) => FlSpot(p.dx, p.dy)).toList();
    }

    List<LineChartBarData> makeLineBars() {
      final spots = envelopeSpots();
      // Repeat the first point so the envelope outline closes.
      final closedSpots = spots.length >= 2 ? [...spots, spots.first] : spots;
      return [
        LineChartBarData(
          spots: closedSpots,
          isCurved: false,
          color: Colors.blueAccent,
          barWidth: spots.length >= 2 ? 2 : 0,
          isStrokeCapRound: true,
          isStrokeJoinRound: true,
          dotData: FlDotData(
            show: true,
            getDotPainter: (spot, percent, bar, index) {
              if (index == bar.spots.length - 1 && spots.length >= 2) {
                return FlDotCirclePainter(color: Colors.transparent, radius: 0);
              }
              final bool draggingThis = _wnbDragEnvelopeIndex == index &&
                  _wnbDragEnvelopeLat == lateralChart &&
                  _wnbDragLocalPosition != null;
              return dotPainter(draggingThis ? 6 : 4, Colors.blueAccent);
            },
          ),
        ),
        LineChartBarData(
          spots: [FlSpot(cgRamp.dx, cgRamp.dy)],
          color: Colors.transparent,
          barWidth: 0,
          dotData: FlDotData(
            show: true,
            getDotPainter: (spot, percent, bar, index) =>
                dotPainter(8, rampInside ? Colors.green : Colors.red),
          ),
        ),
        LineChartBarData(
          spots: [FlSpot(cgLand.dx, cgLand.dy)],
          color: Colors.transparent,
          barWidth: 0,
          dotData: FlDotData(
            show: true,
            getDotPainter: (spot, percent, bar, index) =>
                dotPainter(8, landingInside ? Colors.orange : Colors.deepPurple),
          ),
        ),
      ];
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.show_chart, size: 20, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
                if (_wnbEditing)
                  Text("Tap to add/remove • Drag to move", style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.outline)),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                "Blue line: envelope • Dots: ramp (green/red) • landing (orange/purple)",
                style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.outline),
              ),
            ),
            const SizedBox(height: 8),
            if (_wnbEditing && !lateralChart) ...[
              Row(
                children: [
                  Expanded(
                    child: _buildWnbLimitField(
                      _wnbHelicopterLayout ? "Longitudinal min" : "Arm Min",
                      _wnbMinArm,
                      (v) => setState(() => _wnbMinArm = v),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildWnbLimitField(
                      _wnbHelicopterLayout ? "Longitudinal max" : "Arm Max",
                      _wnbMaxArm,
                      (v) => setState(() => _wnbMaxArm = v),
                    ),
                  ),
                  if (showWeightLimitFields) ...[
                    const SizedBox(width: 8),
                    Expanded(child: _buildWnbLimitField("Wt Min", _wnbMinWeight, (v) => setState(() => _wnbMinWeight = v))),
                    const SizedBox(width: 8),
                    Expanded(child: _buildWnbLimitField("Wt Max", _wnbMaxWeight, (v) => setState(() => _wnbMaxWeight = v))),
                  ],
                ],
              ),
              if (!showWeightLimitFields) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: _buildWnbLimitField("Wt Min", _wnbMinWeight, (v) => setState(() => _wnbMinWeight = v))),
                    const SizedBox(width: 8),
                    Expanded(child: _buildWnbLimitField("Wt Max", _wnbMaxWeight, (v) => setState(() => _wnbMaxWeight = v))),
                  ],
                ),
              ],
              const SizedBox(height: 16),
            ],
            if (_wnbEditing && lateralChart) ...[
              Row(
                children: [
                  Expanded(child: _buildWnbLimitField("Lateral min", _wnbMinArmLat, (v) => setState(() => _wnbMinArmLat = v))),
                  const SizedBox(width: 8),
                  Expanded(child: _buildWnbLimitField("Lateral max", _wnbMaxArmLat, (v) => setState(() => _wnbMaxArmLat = v))),
                ],
              ),
              const SizedBox(height: 16),
            ],
            AspectRatio(
              aspectRatio: 1.2,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  double reservedSize = 44 + 16;
                  Offset pixelToCoordinate(Offset offset, BoxConstraints c) {
                    return Offset(
                      minX + (maxX - minX) * (offset.dx) / (c.maxWidth - reservedSize),
                      (_wnbMaxWeight + _wnbMinWeight) -
                          (_wnbMinWeight +
                              (_wnbMaxWeight - _wnbMinWeight) * (offset.dy) / (c.maxHeight - reservedSize)),
                    );
                  }

                  final bool showDragBox = _wnbEditing &&
                      _wnbDragEnvelopeIndex != null &&
                      _wnbDragEnvelopeLat == lateralChart &&
                      _wnbDragLocalPosition != null &&
                      _wnbDragEnvelopeIndex! < envelopePoints.length;
                  final Offset? dragPoint = showDragBox ? envelopePoints[_wnbDragEnvelopeIndex!] : null;
                  final Offset dragLocal = _wnbDragLocalPosition ?? Offset.zero;
                  const double boxWidth = 92;
                  const double boxHeight = 40;
                  double boxLeft = dragLocal.dx + 12;
                  double boxTop = dragLocal.dy - boxHeight - 8;
                  if (boxLeft + boxWidth > constraints.maxWidth) {
                    boxLeft = dragLocal.dx - boxWidth - 12;
                  }
                  if (boxTop < 0) {
                    boxTop = dragLocal.dy + 12;
                  }
                  boxLeft = boxLeft.clamp(0, (constraints.maxWidth - boxWidth).clamp(0, constraints.maxWidth));
                  boxTop = boxTop.clamp(0, (constraints.maxHeight - boxHeight).clamp(0, constraints.maxHeight));

                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      LineChart(
                        LineChartData(
                          titlesData: FlTitlesData(
                            leftTitles: AxisTitles(
                              axisNameSize: 16,
                              axisNameWidget: const Text("Weight (lbs)"),
                              sideTitles: SideTitles(reservedSize: 44, showTitles: true),
                            ),
                            bottomTitles: AxisTitles(
                              axisNameSize: 16,
                              axisNameWidget: Text(bottomAxisLabel),
                              sideTitles: SideTitles(reservedSize: 44, showTitles: true),
                            ),
                            rightTitles: const AxisTitles(sideTitles: SideTitles(reservedSize: 0, showTitles: false)),
                            topTitles: const AxisTitles(sideTitles: SideTitles(reservedSize: 0, showTitles: false)),
                            show: true,
                          ),
                          lineBarsData: makeLineBars(),
                          minX: minX,
                          minY: _wnbMinWeight,
                          maxX: maxX,
                          maxY: _wnbMaxWeight,
                          gridData: FlGridData(
                            show: true,
                            drawHorizontalLine: true,
                            checkToShowHorizontalLine: (value) => true,
                            getDrawingHorizontalLine: (value) => FlLine(color: Theme.of(context).colorScheme.outlineVariant),
                            drawVerticalLine: true,
                            checkToShowVerticalLine: (value) => true,
                            getDrawingVerticalLine: (value) => FlLine(color: Theme.of(context).colorScheme.outlineVariant),
                          ),
                          lineTouchData: LineTouchData(
                            touchSpotThreshold: 16,
                            enabled: true,
                            handleBuiltInTouches: false,
                            distanceCalculator: (touch, spot) => (touch - spot).distance,
                            touchCallback: (FlTouchEvent event, LineTouchResponse? touchResponse) {
                              if (!_wnbEditing) return;

                              void beginDragIfHit(Offset localPosition) {
                                final idx = _wnbEnvelopeHitIndex(touchResponse, envelopePoints.length);
                                if (idx == null) return;
                                setState(() {
                                  _wnbDragEnvelopeIndex = idx;
                                  _wnbDragEnvelopeLat = lateralChart;
                                  _wnbDragLocalPosition = localPosition;
                                  _wnbEnvelopeMoved = false;
                                });
                              }

                              void moveDraggedPoint(Offset localPosition) {
                                if (_wnbDragEnvelopeIndex == null || _wnbDragEnvelopeLat != lateralChart) {
                                  return;
                                }
                                if (touchResponse == null) return;
                                final Offset chart = touchResponse.touchChartCoordinate;
                                final Offset next = Offset(
                                  chart.dx.clamp(minX, maxX),
                                  chart.dy.clamp(_wnbMinWeight, _wnbMaxWeight),
                                );
                                setState(() {
                                  _wnbEnvelopeMoved = true;
                                  _wnbDragLocalPosition = localPosition;
                                  if (lateralChart) {
                                    _wnbEnvelopePointsLat[_wnbDragEnvelopeIndex!] = next;
                                  } else {
                                    _wnbEnvelopePoints[_wnbDragEnvelopeIndex!] = next;
                                  }
                                });
                              }

                              if (event is FlPanDownEvent) {
                                _wnbIgnoreNextEnvelopeTap = false;
                                beginDragIfHit(event.localPosition);
                              } else if (event is FlPanStartEvent) {
                                if (_wnbDragEnvelopeIndex == null) {
                                  beginDragIfHit(event.localPosition);
                                }
                                if (_wnbDragEnvelopeIndex != null) {
                                  _wnbIgnoreNextEnvelopeTap = true;
                                }
                              } else if (event is FlPanUpdateEvent) {
                                moveDraggedPoint(event.localPosition);
                                if (_wnbDragEnvelopeIndex != null) {
                                  _wnbIgnoreNextEnvelopeTap = true;
                                }
                              } else if (event is FlPanEndEvent || event is FlPanCancelEvent) {
                                if (_wnbDragEnvelopeIndex != null) {
                                  setState(_clearWnbEnvelopeDrag);
                                }
                              } else if (event is FlTapUpEvent) {
                                if (_wnbIgnoreNextEnvelopeTap || _wnbEnvelopeMoved) {
                                  _wnbIgnoreNextEnvelopeTap = false;
                                  setState(_clearWnbEnvelopeDrag);
                                  return;
                                }
                                if (touchResponse != null) {
                                  final spots = touchResponse.lineBarSpots;
                                  if (spots != null && spots.isNotEmpty) {
                                    final hit = spots.first;
                                    if (hit.barIndex == 0) {
                                      setState(() {
                                        int idx = hit.spotIndex;
                                        if (idx >= envelopePoints.length) {
                                          idx = 0;
                                        }
                                        if (lateralChart) {
                                          _wnbEnvelopePointsLat.removeAt(idx);
                                        } else {
                                          _wnbEnvelopePoints.removeAt(idx);
                                        }
                                        _clearWnbEnvelopeDrag();
                                      });
                                    } else {
                                      setState(_clearWnbEnvelopeDrag);
                                    }
                                  } else {
                                    setState(() {
                                      final p = pixelToCoordinate(event.details.localPosition, constraints);
                                      if (lateralChart) {
                                        _wnbEnvelopePointsLat.add(p);
                                      } else {
                                        _wnbEnvelopePoints.add(p);
                                      }
                                      _clearWnbEnvelopeDrag();
                                    });
                                  }
                                } else {
                                  setState(_clearWnbEnvelopeDrag);
                                }
                              }
                            },
                          ),
                        ),
                      ),
                      if (showDragBox && dragPoint != null)
                        Positioned(
                          left: boxLeft.toDouble(),
                          top: boxTop.toDouble(),
                          child: IgnorePointer(
                            child: Material(
                              elevation: 3,
                              color: Theme.of(context).colorScheme.inverseSurface,
                              borderRadius: BorderRadius.circular(4),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                child: Text(
                                  "x: ${dragPoint.dx.toStringAsFixed(2)}\ny: ${dragPoint.dy.toStringAsFixed(1)}",
                                  style: TextStyle(
                                    fontSize: 11,
                                    height: 1.2,
                                    color: Theme.of(context).colorScheme.onInverseSurface,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWnbTab() {
    Offset cgRamp = _calculateCG();
    Offset cgLand = _calculateLandingCG();
    bool rampLongOk = _isCGWithinLimits();
    bool landingLongOk = _isLandingCGWithinLimits();

    Offset cgRampLat = _calculateCGLateral();
    Offset cgLandLat = _calculateLandingCGLateral();
    bool rampLatOk = _isCGLateralWithinLimits();
    bool landingLatOk = _isLandingCGLateralWithinLimits();

    final bool allOk = _wnbHelicopterLayout
        ? (rampLongOk && rampLatOk && landingLongOk && landingLatOk)
        : (rampLongOk && landingLongOk);

    return SingleChildScrollView(
      physics: _wnbDragEnvelopeIndex != null ? const NeverScrollableScrollPhysics() : null,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            color: allOk ? Colors.green.withAlpha(30) : Colors.red.withAlpha(30),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    allOk ? Icons.check_circle : Icons.warning,
                    color: allOk ? Colors.green : Colors.red,
                    size: 32,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          allOk ? "Within Limits" : "Outside Limits",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: allOk ? Colors.green : Colors.red,
                          ),
                        ),
                        Text(
                          _wnbHelicopterLayout
                              ? "Ramp: longitudinal CG ${cgRamp.dx.toStringAsFixed(2)} in | ${cgRamp.dy.toStringAsFixed(1)} lbs"
                                  " ${rampLongOk ? '✓' : '✗'}"
                              : "Ramp: CG ${cgRamp.dx.toStringAsFixed(2)} in | ${cgRamp.dy.toStringAsFixed(1)} lbs"
                                  " ${rampLongOk ? '✓' : '✗'}",
                          style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                        ),
                        if (_wnbHelicopterLayout)
                          Text(
                            "Ramp: lateral CG ${cgRampLat.dx.toStringAsFixed(2)} in | ${cgRampLat.dy.toStringAsFixed(1)} lbs"
                            " ${rampLatOk ? '✓' : '✗'}",
                            style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                          ),
                        Text(
                          _wnbHelicopterLayout
                              ? "Landing: longitudinal CG ${cgLand.dx.toStringAsFixed(2)} in | ${cgLand.dy.toStringAsFixed(1)} lbs"
                                  " ${landingLongOk ? '✓' : '✗'}"
                              : "Landing: CG ${cgLand.dx.toStringAsFixed(2)} in | ${cgLand.dy.toStringAsFixed(1)} lbs"
                                  " ${landingLongOk ? '✓' : '✗'}",
                          style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                        ),
                        if (_wnbHelicopterLayout)
                          Text(
                            "Landing: lateral CG ${cgLandLat.dx.toStringAsFixed(2)} in | ${cgLandLat.dy.toStringAsFixed(1)} lbs"
                            " ${landingLatOk ? '✓' : '✗'}",
                            style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          _buildWnbScatterEnvelopeCard(
            title: _wnbHelicopterLayout ? "Longitudinal CG" : "CG Envelope",
            bottomAxisLabel: "Longitudinal arm (in)",
            envelopePoints: _wnbEnvelopePoints,
            minX: _wnbMinArm,
            maxX: _wnbMaxArm,
            cgRamp: cgRamp,
            cgLand: cgLand,
            rampInside: rampLongOk,
            landingInside: landingLongOk,
            lateralChart: false,
            showWeightLimitFields: true,
          ),
          if (_wnbHelicopterLayout) ...[
            const SizedBox(height: 16),
            _buildWnbScatterEnvelopeCard(
              title: "Lateral CG",
              bottomAxisLabel: "Lateral arm (in from centerline)",
              envelopePoints: _wnbEnvelopePointsLat,
              minX: _wnbMinArmLat,
              maxX: _wnbMaxArmLat,
              cgRamp: cgRampLat,
              cgLand: cgLandLat,
              rampInside: rampLatOk,
              landingInside: landingLatOk,
              lateralChart: true,
              showWeightLimitFields: false,
            ),
          ],
          const SizedBox(height: 16),

          // Weight Items Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.scale, size: 20, color: Theme.of(context).colorScheme.primary),
                      const SizedBox(width: 8),
                      Text(
                        "Weight Stations",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                      const Spacer(),
                      if (_wnbEditing)
                        IconButton(
                          icon: const Icon(Icons.add_circle, color: Colors.green),
                          tooltip: 'Add station',
                          onPressed: () {
                            setState(() {
                              _wnbStations.add(_WnbStation(name: 'New Station', arm: 40, armLateral: 0, weight: 0));
                            });
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildWnbStationsTable(),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          
          // Info about aircraft type (only for predefined aircraft)
          if (!_isCustomAircraft())
            Card(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(
                      Icons.lock_outline,
                      size: 18,
                      color: Theme.of(context).colorScheme.outline,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        "Predefined aircraft - W&B data from POH (read-only)",
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (!_isCustomAircraft()) const SizedBox(height: 16),
          
          // Action Buttons (only for custom aircraft)
          if (_isCustomAircraft())
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (_wnbEditing)
                    TextButton.icon(
                      icon: const Icon(Icons.delete_outline),
                      label: const Text("Reset"),
                      onPressed: () {
                        _loadWnbForAircraft();
                        setState(() => _wnbEditing = false);
                      },
                    ),
                  if (_wnbEditing) const SizedBox(width: 16),
                  ElevatedButton.icon(
                    icon: Icon(_wnbEditing ? Icons.save : Icons.edit),
                    label: Text(_wnbEditing ? "Save" : "Edit"),
                    onPressed: () async {
                      if (_wnbEditing) {
                        await _saveWnbData();
                      }
                      setState(() {
                        _wnbEditing = !_wnbEditing;
                        _clearWnbEnvelopeDrag();
                      });
                    },
                  ),
                ],
              ),
            ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
  
  Widget _buildWnbLimitField(String label, double value, Function(double) onChanged) {
    return TextFormField(
      initialValue: value.toString(),
      decoration: InputDecoration(
        border: const OutlineInputBorder(),
        labelText: label,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      ),
      keyboardType: const TextInputType.numberWithOptions(signed: true, decimal: true),
      onChanged: (v) {
        try {
          onChanged(double.parse(v));
        } catch (e) {
          // ignore
        }
      },
    );
  }
  
  Widget _buildWnbStationsTable() {
    double rampMoment = 0;
    double landingMoment = 0;
    double rampMomentLat = 0;
    double landingMomentLat = 0;
    for (final s in _wnbStations) {
      if (!_isLandingFuelRow(s)) {
        rampMoment += s.moment;
        rampMomentLat += s.momentLat;
      }
      if (!_isRampFuelRow(s)) {
        landingMoment += s.moment;
        landingMomentLat += s.momentLat;
      }
    }

    List<Widget> rows = [];

    TextStyle th = TextStyle(fontWeight: FontWeight.bold, fontSize: _wnbHelicopterLayout ? 11 : 12);

    rows.add(
      Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Expanded(flex: 3, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: Text("Station", style: th))),
            Expanded(flex: 2, child: Text("Weight", style: th, textAlign: TextAlign.center)),
            Expanded(
              flex: 2,
              child: Text(_wnbHelicopterLayout ? "Longitudinal" : "Arm", style: th, textAlign: TextAlign.center),
            ),
            if (_wnbHelicopterLayout) ...[
              Expanded(flex: 2, child: Text("Lateral", style: th, textAlign: TextAlign.center)),
              Expanded(flex: 2, child: Text("Longitudinal moment", style: th, textAlign: TextAlign.center)),
              Expanded(flex: 2, child: Text("Lateral moment", style: th, textAlign: TextAlign.center)),
            ] else
              Expanded(flex: 2, child: Text("Moment", style: th, textAlign: TextAlign.center)),
            if (_wnbEditing) const SizedBox(width: 40),
          ],
        ),
      ),
    );

    Widget momentCell(double value) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          value.toStringAsFixed(0),
          style: const TextStyle(fontSize: 13),
          textAlign: TextAlign.center,
        ),
      );
    }

    for (int i = 0; i < _wnbStations.length; i++) {
      final _WnbStation station = _wnbStations[i];

      rows.add(
        Container(
          key: ObjectKey(station),
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: TextFormField(
                    enabled: _wnbEditing,
                    initialValue: station.name,
                    decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 12)),
                    style: const TextStyle(fontSize: 13),
                    onChanged: (value) => station.name = value,
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: TextFormField(
                    initialValue: station.weight.toStringAsFixed(1),
                    keyboardType: const TextInputType.numberWithOptions(signed: true, decimal: true),
                    decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 12)),
                    style: const TextStyle(fontSize: 13),
                    onChanged: (value) {
                      try {
                        setState(() => station.weight = double.parse(value));
                      } catch (e) {
                        // ignore
                      }
                    },
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: TextFormField(
                    enabled: _wnbEditing,
                    initialValue: station.arm.toStringAsFixed(1),
                    keyboardType: const TextInputType.numberWithOptions(signed: true, decimal: true),
                    decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 12)),
                    style: const TextStyle(fontSize: 13),
                    onChanged: (value) {
                      try {
                        setState(() => station.arm = double.parse(value));
                      } catch (e) {
                        // ignore
                      }
                    },
                  ),
                ),
              ),
              if (_wnbHelicopterLayout) ...[
                Expanded(
                  flex: 2,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: TextFormField(
                      enabled: _wnbEditing,
                      initialValue: station.armLateral.toStringAsFixed(1),
                      keyboardType: const TextInputType.numberWithOptions(signed: true, decimal: true),
                      decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 12)),
                      style: const TextStyle(fontSize: 13),
                      onChanged: (value) {
                        try {
                          setState(() => station.armLateral = double.parse(value));
                        } catch (e) {
                          // ignore
                        }
                      },
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: momentCell(station.moment),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: momentCell(station.momentLat),
                  ),
                ),
              ] else
                Expanded(
                  flex: 2,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: momentCell(station.moment),
                  ),
                ),
              if (_wnbEditing)
                SizedBox(
                  width: 40,
                  child: IconButton(
                    icon: const Icon(Icons.remove_circle_outline, color: Colors.red, size: 20),
                    tooltip: 'Remove station',
                    padding: EdgeInsets.zero,
                    onPressed: () => setState(() => _wnbStations.remove(station)),
                  ),
                ),
            ],
          ),
        ),
      );
    }

    Offset cgRamp = _calculateCG();
    Offset cgLand = _calculateLandingCG();
    Offset cgRampLat = _calculateCGLateral();
    Offset cgLandLat = _calculateLandingCGLateral();
    bool rampLongOk = _isCGWithinLimits();
    bool landingLongOk = _isLandingCGWithinLimits();
    bool rampLatOk = _isCGLateralWithinLimits();
    bool landingLatOk = _isLandingCGLateralWithinLimits();

    Widget totalTilePlane(String label, Offset cg, double moment, bool inside) {
      return Container(
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: inside ? Colors.green.withAlpha(30) : Colors.red.withAlpha(30),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: inside ? Colors.green : Colors.red),
        ),
        child: Row(
          children: [
            Expanded(flex: 3, child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold))),
            Expanded(flex: 2, child: Text(cg.dy.toStringAsFixed(1), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold))),
            Expanded(flex: 2, child: Text(cg.dx.toStringAsFixed(2), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold))),
            Expanded(flex: 2, child: Text(moment.toStringAsFixed(0), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold))),
            if (_wnbEditing) const SizedBox(width: 40),
          ],
        ),
      );
    }

    Widget totalTileHeli(String label, Offset cgLong, Offset cgLat, double momLong, double momLat, bool inside) {
      return Container(
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: inside ? Colors.green.withAlpha(30) : Colors.red.withAlpha(30),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: inside ? Colors.green : Colors.red),
        ),
        child: Row(
          children: [
            Expanded(flex: 3, child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold))),
            Expanded(flex: 2, child: Text(cgLong.dy.toStringAsFixed(1), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold))),
            Expanded(flex: 2, child: Text(cgLong.dx.toStringAsFixed(2), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold))),
            Expanded(flex: 2, child: Text(cgLat.dx.toStringAsFixed(2), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold))),
            Expanded(flex: 2, child: Text(momLong.toStringAsFixed(0), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold))),
            Expanded(flex: 2, child: Text(momLat.toStringAsFixed(0), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold))),
            if (_wnbEditing) const SizedBox(width: 40),
          ],
        ),
      );
    }

    if (_wnbHelicopterLayout) {
      rows.add(totalTileHeli("TOTAL (ramp)", cgRamp, cgRampLat, rampMoment, rampMomentLat, rampLongOk && rampLatOk));
      rows.add(totalTileHeli("TOTAL (landing)", cgLand, cgLandLat, landingMoment, landingMomentLat, landingLongOk && landingLatOk));
    } else {
      rows.add(totalTilePlane("TOTAL (ramp)", cgRamp, rampMoment, rampLongOk));
      rows.add(totalTilePlane("TOTAL (landing)", cgLand, landingMoment, landingLongOk));
    }

    final Widget table = Column(children: rows);
    if (_wnbHelicopterLayout) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: 920,
          child: table,
        ),
      );
    }
    return table;
  }
  
  Future<void> _saveWnbData() async {
    // Convert current W&B data to JSON
    List<WnbStationDef> stationDefs = _wnbStations
        .map((s) => WnbStationDef(name: s.name, arm: s.arm, armLateral: s.armLateral, defaultWeight: s.weight))
        .toList();
    WnbData wnbData = WnbData(
      stations: stationDefs,
      envelopePoints: _wnbEnvelopePoints,
      minArm: _wnbMinArm,
      maxArm: _wnbMaxArm,
      minWeight: _wnbMinWeight,
      maxWeight: _wnbMaxWeight,
      envelopePointsLateral: _wnbEnvelopePointsLat,
      minArmLat: _wnbMinArmLat,
      maxArmLat: _wnbMaxArmLat,
    );
    
    // Get existing aircraft from database or create new
    try {
      Aircraft aircraft = await UserDatabaseHelper.db.getAircraft(_selectedAircraft.name);
      aircraft = aircraft.copyWith(wnbData: wnbData.toJson());
      await UserDatabaseHelper.db.addAircraft(aircraft);
    } catch (e) {
      // Aircraft not in database, create minimal entry with W&B data
      Aircraft aircraft = Aircraft(
        tail: _selectedAircraft.name,
        type: _selectedAircraft.icaoType,
        wake: 'LIGHT',
        icao: '',
        equipment: 'S',
        cruiseTas: '',
        surveillance: 'N',
        fuelEndurance: '',
        color: '',
        pic: '',
        picInfo: '',
        sinkRate: '',
        fuelBurn: '',
        base: '',
        other: '',
        maxGrossWeight: _selectedAircraft.maxGrossWeight,
        usableFuel: _selectedAircraft.usableFuel,
        emptyWeight: _selectedAircraft.emptyWeight,
        wnbData: wnbData.toJson(),
      );
      await UserDatabaseHelper.db.addAircraft(aircraft);
    }
  }

  Widget _buildCustomTab() {
    if (_showCustomEntry) {
      return _buildCustomEntryForm();
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.airplanemode_active, size: 20, color: Theme.of(context).colorScheme.primary),
                      const SizedBox(width: 8),
                      Text(
                        'My Aircraft',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (_customAircraft.isEmpty)
                    const TabEmptyMessage(
                      icon: Icons.airplanemode_active,
                      title: "No saved aircraft profiles yet",
                      subtitle:
                          "Use Add from template or Edit on a profile after you create one.",
                    )
                  else
                    ...(_customAircraft.map((a) => _buildCustomAircraftTile(a))),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () async {
              _editingExistingTail = null;
              await _populateFromSelectedAircraft();
              if (mounted) {
                setState(() => _showCustomEntry = true);
              }
            },
            icon: const Icon(Icons.add),
            label: Text('Add from ${_selectedAircraft.name.split(' ').first}'),
          ),
          const SizedBox(height: 32),
          _buildAircraftSpecsCard(),
        ],
      ),
    );
  }

  void _leaveCustomAircraftEntry() {
    setState(() {
      _showCustomEntry = false;
      _editingExistingTail = null;
    });
  }

  Widget _buildCustomEntryForm() {
    return Stack(
      children: [
        SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
          // Aircraft Identification Section
          _buildSectionCard(
            'Aircraft Identification',
            Icons.airplanemode_active,
            [
              _buildTextField('Tail Number', _customNameController, tooltip: 'Tail number, e.g. N172EF'),
              _buildTextField('Type', _customIcaoController, tooltip: 'Aircraft type code, e.g. C172'),
              _buildIconDropdown(),
              _buildTextField('Color & Markings', _customColorController, tooltip: 'Color codes: W=White, B=Blue, R=Red, etc.'),
              _buildTextField('Mode S Code', _customModeSController, tooltip: 'Mode S code in hex (registry.faa.gov)'),
            ],
          ),
          const SizedBox(height: 12),
          
          // Pilot Information Section
          _buildSectionCard(
            'Pilot Information',
            Icons.person,
            [
              _buildTextField('PIC', _customPicController, tooltip: 'Pilot in Command name'),
              _buildTextField('PIC Information', _customPicInfoController, tooltip: 'Pilot info, e.g. phone number'),
              _buildTextField('Home Base', _customBaseController, tooltip: 'Home base airport, e.g. KBVY'),
            ],
          ),
          const SizedBox(height: 12),
          
          // Performance Settings Section
          _buildSectionCard(
            'Performance Settings',
            Icons.speed,
            [
              _buildTextField('Max Gross Weight (lbs)', _customMaxWeightController, keyboard: TextInputType.number),
              _buildTextField('Empty Weight (lbs)', _customEmptyWeightController, keyboard: TextInputType.number),
              _buildTextField('Usable Fuel (gal)', _customUsableFuelController, keyboard: const TextInputType.numberWithOptions(decimal: true)),
              _buildTextField('Cruise Speed', _customCruiseTasController, keyboard: TextInputType.number, tooltip: 'Cruise true airspeed'),
              _buildTextField('Fuel Endurance (hrs)', _customFuelEnduranceController, keyboard: const TextInputType.numberWithOptions(decimal: true)),
              _buildTextField('Best Glide Speed', _customBestGlideController, keyboard: TextInputType.number, tooltip: 'POH best-glide speed used by the map glide circle'),
              _buildTextField('Sink Rate (fpm)', _customSinkRateController, keyboard: TextInputType.number, tooltip: 'Power-off sink rate at best glide, used by the map glide circle'),
              _buildTextField('Best Climb Speed', _customBestClimbSpeedController, keyboard: TextInputType.number, tooltip: 'POH best-rate-of-climb speed. The plan altitude icon uses it for the climb'),
              _buildTextField('Best Climb Rate (fpm)', _customBestClimbRateController, keyboard: TextInputType.number, tooltip: 'POH best rate of climb in feet per minute. The plan altitude icon uses it for the climb'),
              _buildWakeDropdown(),
            ],
          ),
          const SizedBox(height: 12),
          
          // Equipment Section
          _buildSectionCard(
            'Equipment',
            Icons.settings_input_antenna,
            [
              _buildTextField('Equipment', _customEquipmentController, tooltip: 'D=DME, G=GNSS, I=INS, L=ILS, O=VOR, S=Standard'),
              _buildTextField('Surveillance', _customSurveillanceController, tooltip: 'N=None, A=Mode A, C=Modes A+C, S=Mode S'),
              _buildTextField('Other Information', _customOtherController, tooltip: 'STS/, PBN/, NAV/, etc.'),
            ],
          ),
          const SizedBox(height: 16),
          
          if (_customIcon != 'helicopter') ...[
            _buildCombinedTableCard(
              'TAKEOFF PERFORMANCE',
              'Enter ground roll and 50ft obstacle distances from POH',
              _customTakeoffEntries,
              () => setState(() {
                if (_customTakeoffEntries.isEmpty) {
                  _customTakeoffEntries.add(_TakeoffLandingEntry(
                      altitude: 0, temp: 15, weight: 2400, groundRoll: 900, over50ft: 1500));
                } else {
                  _customTakeoffEntries.add(_TakeoffLandingEntry.copyOf(_customTakeoffEntries.last));
                }
              }),
            ),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Takeoff Corrections', style: TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 13, 
                      color: Theme.of(context).colorScheme.primary)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(child: _buildTextField('Headwind (%)', _customToHeadwindController, 
                          keyboard: const TextInputType.numberWithOptions(decimal: true))),
                        const SizedBox(width: 8),
                        Expanded(child: _buildTextField('Tailwind (%)', _customToTailwindController, 
                          keyboard: const TextInputType.numberWithOptions(decimal: true))),
                        const SizedBox(width: 8),
                        Expanded(child: _buildTextField('Soft Field (%)', _customToSoftFieldController, 
                          keyboard: TextInputType.number)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            
            _buildCombinedTableCard(
              'LANDING PERFORMANCE',
              'Enter ground roll and 50ft obstacle distances from POH',
              _customLandingEntries,
              () => setState(() {
                if (_customLandingEntries.isEmpty) {
                  _customLandingEntries.add(_TakeoffLandingEntry(
                      altitude: 0, temp: 15, weight: 2400, groundRoll: 550, over50ft: 1300));
                } else {
                  _customLandingEntries.add(_TakeoffLandingEntry.copyOf(_customLandingEntries.last));
                }
              }),
            ),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Landing Corrections', style: TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 13, 
                      color: Theme.of(context).colorScheme.primary)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(child: _buildTextField('Headwind (%)', _customLdHeadwindController, 
                          keyboard: const TextInputType.numberWithOptions(decimal: true))),
                        const SizedBox(width: 8),
                        Expanded(child: _buildTextField('Tailwind (%)', _customLdTailwindController, 
                          keyboard: const TextInputType.numberWithOptions(decimal: true))),
                        const SizedBox(width: 8),
                        Expanded(child: _buildTextField('Soft Field (%)', _customLdSoftFieldController, 
                          keyboard: TextInputType.number)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            
            _buildCruiseTableCard2(),
            const SizedBox(height: 24),
          ],
            ],
          ),
        ),
        Positioned(
          right: 16,
          bottom: 16,
          child: FloatingActionButton.extended(
            heroTag: 'saveCustomAircraft',
            onPressed: () => _saveCustomAircraftEntry(),
            icon: const Icon(Icons.save),
            label: Text(_editingExistingTail != null ? 'Save changes' : 'Save aircraft'),
          ),
        ),
      ],
    );
  }

  Widget _buildCombinedTableCard(String title, String subtitle, List<_TakeoffLandingEntry> entries, VoidCallback onAdd) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      Text(subtitle, style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.outline)),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.add_circle, color: Colors.green),
                  tooltip: 'Add entry',
                  onPressed: onAdd,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Row(
                children: const [
                  Expanded(flex: 2, child: Text('Alt', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 10), textAlign: TextAlign.center)),
                  Expanded(flex: 2, child: Text('Temp', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 10), textAlign: TextAlign.center)),
                  Expanded(flex: 2, child: Text('Wt', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 10), textAlign: TextAlign.center)),
                  Expanded(flex: 2, child: Text('Roll', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 10), textAlign: TextAlign.center)),
                  Expanded(flex: 2, child: Text('50ft', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 10), textAlign: TextAlign.center)),
                  SizedBox(width: 36),
                ],
              ),
            ),
            ...entries.map((e) => _buildCombinedEntryRow(e, entries)),
          ],
        ),
      ),
    );
  }

  Widget _buildCombinedEntryRow(_TakeoffLandingEntry entry, List<_TakeoffLandingEntry> list) {
    final double daFt = PerformanceCalculator.calculateDensityAltitude(entry.altitude, entry.temp);
    return Padding(
      key: ObjectKey(entry),
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                flex: 2,
                child: TextFormField(
                  initialValue: entry.altitude.toStringAsFixed(0),
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 6, vertical: 10)),
                  style: const TextStyle(fontSize: 12),
                  onChanged: (v) {
                    entry.altitude = double.tryParse(v) ?? 0;
                    setState(() {});
                  },
                ),
              ),
              const SizedBox(width: 3),
              Expanded(
                flex: 2,
                child: TextFormField(
                  initialValue: entry.temp.toStringAsFixed(0),
                  keyboardType: const TextInputType.numberWithOptions(signed: true),
                  decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 6, vertical: 10)),
                  style: const TextStyle(fontSize: 12),
                  onChanged: (v) {
                    entry.temp = double.tryParse(v) ?? 15;
                    setState(() {});
                  },
                ),
              ),
              const SizedBox(width: 3),
              Expanded(
                flex: 2,
                child: TextFormField(
                  initialValue: entry.weight.toStringAsFixed(0),
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 6, vertical: 10)),
                  style: const TextStyle(fontSize: 12),
                  onChanged: (v) => entry.weight = double.tryParse(v) ?? 2400,
                ),
              ),
              const SizedBox(width: 3),
              Expanded(
                flex: 2,
                child: TextFormField(
                  initialValue: entry.groundRoll.toStringAsFixed(0),
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 6, vertical: 10)),
                  style: const TextStyle(fontSize: 12),
                  onChanged: (v) => entry.groundRoll = double.tryParse(v) ?? 0,
                ),
              ),
              const SizedBox(width: 3),
              Expanded(
                flex: 2,
                child: TextFormField(
                  initialValue: entry.over50ft.toStringAsFixed(0),
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 6, vertical: 10)),
                  style: const TextStyle(fontSize: 12),
                  onChanged: (v) => entry.over50ft = double.tryParse(v) ?? 0,
                ),
              ),
              SizedBox(
                width: 36,
                child: IconButton(
                  icon: const Icon(Icons.remove_circle_outline, color: Colors.red, size: 18),
                  padding: EdgeInsets.zero,
                  onPressed: list.length > 1 ? () => setState(() => list.remove(entry)) : null,
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 2, top: 2),
            child: Text(
              '${daFt.round()} ft',
              style: TextStyle(fontSize: 10, color: Theme.of(context).colorScheme.outline),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCruiseTableCard2() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('CRUISE PERFORMANCE', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      Text('Enter values at different altitudes, temps, and power settings', 
                           style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.outline)),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.add_circle, color: Colors.green),
                  tooltip: 'Add cruise entry',
                  onPressed: () => setState(() {
                    if (_customCruiseEntries.isEmpty) {
                      _customCruiseEntries.add(_CruiseEntry());
                    } else {
                      _customCruiseEntries.add(_CruiseEntry.copyOf(_customCruiseEntries.last));
                    }
                  }),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Row(
                children: const [
                  Expanded(flex: 2, child: Text('Alt', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 10), textAlign: TextAlign.center)),
                  Expanded(flex: 2, child: Text('Temp', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 10), textAlign: TextAlign.center)),
                  Expanded(flex: 2, child: Text('Pwr%', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 10), textAlign: TextAlign.center)),
                  Expanded(flex: 2, child: Text('TAS', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 10), textAlign: TextAlign.center)),
                  Expanded(flex: 2, child: Text('GPH', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 10), textAlign: TextAlign.center)),
                  SizedBox(width: 40),
                ],
              ),
            ),
            ..._customCruiseEntries.map(_buildCruiseEntryRow),
          ],
        ),
      ),
    );
  }

  Widget _buildCruiseEntryRow(_CruiseEntry entry) {
    final double daFt = PerformanceCalculator.densityAltitudeFromIsaDeviation(
      entry.altitude.toDouble(),
      entry.temp.toDouble(),
    );
    return Padding(
      key: ObjectKey(entry),
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                flex: 2,
                child: TextFormField(
                  initialValue: entry.altitude.toString(),
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 6, vertical: 10)),
                  style: const TextStyle(fontSize: 12),
                  onChanged: (v) {
                    entry.altitude = int.tryParse(v) ?? 8000;
                    setState(() {});
                  },
                ),
              ),
              const SizedBox(width: 3),
              Expanded(
                flex: 2,
                child: TextFormField(
                  initialValue: entry.temp.toString(),
                  keyboardType: const TextInputType.numberWithOptions(signed: true),
                  decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 6, vertical: 10)),
                  style: const TextStyle(fontSize: 12),
                  onChanged: (v) {
                    entry.temp = int.tryParse(v) ?? 0;
                    setState(() {});
                  },
                ),
              ),
              const SizedBox(width: 3),
              Expanded(
                flex: 2,
                child: TextFormField(
                  initialValue: entry.powerPercent.toString(),
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 6, vertical: 10)),
                  style: const TextStyle(fontSize: 12),
                  onChanged: (v) => entry.powerPercent = int.tryParse(v) ?? 65,
                ),
              ),
              const SizedBox(width: 3),
              Expanded(
                flex: 2,
                child: TextFormField(
                  initialValue: entry.ktas.toStringAsFixed(0),
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 6, vertical: 10)),
                  style: const TextStyle(fontSize: 12),
                  onChanged: (v) => entry.ktas = double.tryParse(v) ?? 110,
                ),
              ),
              const SizedBox(width: 3),
              Expanded(
                flex: 2,
                child: TextFormField(
                  initialValue: entry.gph.toStringAsFixed(1),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 6, vertical: 10)),
                  style: const TextStyle(fontSize: 12),
                  onChanged: (v) => entry.gph = double.tryParse(v) ?? 8.5,
                ),
              ),
              SizedBox(
                width: 40,
                child: IconButton(
                  icon: const Icon(Icons.remove_circle_outline, color: Colors.red, size: 20),
                  padding: EdgeInsets.zero,
                  onPressed: _customCruiseEntries.length > 1
                      ? () => setState(() => _customCruiseEntries.remove(entry))
                      : null,
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 2, top: 2),
            child: Text(
              '${daFt.round()} ft',
              style: TextStyle(fontSize: 10, color: Theme.of(context).colorScheme.outline),
            ),
          ),
        ],
      ),
    );
  }

  void _deleteCustomAircraft(AircraftPerformanceData aircraft) {
    bool wasSelected = _selectedAircraft.name == aircraft.name;
    setState(() {
      _customAircraft.removeWhere((a) => a.name == aircraft.name);
      if (wasSelected) {
        _selectedAircraft = CommonAircraftData.cessna172sp;
        _saveSelectedAircraft();
      }
    });
    _deleteCustomAircraftFromDb(aircraft.name);
    if (wasSelected) {
      _loadWnbForAircraft();
      Aircraft.reloadAircraftIcon();
    }
  }

  Widget _buildCustomAircraftTile(AircraftPerformanceData aircraft) {
    return ListTile(
      leading: Icon(MdiIcons.airplane),
      title: Text(aircraft.name),
      subtitle: Text(aircraft.icaoType),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Dismissible(
            key: ValueKey<String>('delete-aircraft-${aircraft.name}'),
            background: const Icon(Icons.delete_forever),
            direction: DismissDirection.endToStart,
            onDismissed: (_) => _deleteCustomAircraft(aircraft),
            child: const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.swipe_left, size: 18),
                Text("Delete", style: TextStyle(fontSize: 8)),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit profile',
            onPressed: () => _beginEditCustomAircraft(aircraft),
          ),
        ],
      ),
      onTap: () {
        setState(() {
          _selectedAircraft = aircraft;
          _pageIndex = 0;
        });
        _saveSelectedAircraft();
        _loadWnbForAircraft();
        Aircraft.reloadAircraftIcon();
      },
    );
  }

  Future<void> _saveCustomAircraftEntry() async {
    String tailNumber = _customNameController.text.trim().toUpperCase();
    if (tailNumber.isEmpty) {
      tailNumber = _editingExistingTail ?? 'CUSTOM';
    }

    final String? editingTail = _editingExistingTail;

    if (editingTail == null) {
      String baseName = tailNumber;
      int suffix = 1;
      while (_allAircraft.any((a) => a.name == tailNumber)) {
        suffix++;
        tailNumber = '$baseName$suffix';
      }
    } else {
      if (tailNumber != editingTail && _allAircraft.any((a) => a.name == tailNumber)) {
        if (mounted) {
          Toast.showToast(context, 'That tail number is already in use', const Icon(Icons.error, color: Colors.red), 3);
        }
        return;
      }
    }

    String preservedWnb = '';
    try {
      final Aircraft ex = await UserDatabaseHelper.db.getAircraft(editingTail ?? tailNumber);
      preservedWnb = ex.wnbData;
    } catch (_) {}

    double maxWeight = double.tryParse(_customMaxWeightController.text) ?? 2400;
    double usableFuel = double.tryParse(_customUsableFuelController.text) ?? 48;
    double emptyWeight = double.tryParse(_customEmptyWeightController.text) ?? maxWeight * 0.6;

    double toHeadwindPct = double.tryParse(_customToHeadwindController.text) ?? 1.5;
    double toTailwindPct = double.tryParse(_customToTailwindController.text) ?? 10.0;
    double toSoftFieldPct = double.tryParse(_customToSoftFieldController.text) ?? 15.0;
    double ldHeadwindPct = double.tryParse(_customLdHeadwindController.text) ?? 1.5;
    double ldTailwindPct = double.tryParse(_customLdTailwindController.text) ?? 10.0;
    double ldSoftFieldPct = double.tryParse(_customLdSoftFieldController.text) ?? 20.0;

    Aircraft aircraft = Aircraft(
      tail: tailNumber,
      type: _customIcaoController.text.toUpperCase().trim(),
      wake: _customWake,
      icao: _customModeSController.text.toUpperCase().trim(),
      equipment: _customEquipmentController.text.toUpperCase().trim(),
      cruiseTas: _customCruiseTasController.text.trim(),
      surveillance: _customSurveillanceController.text.toUpperCase().trim(),
      fuelEndurance: _customFuelEnduranceController.text.trim(),
      color: _customColorController.text.toUpperCase().trim(),
      pic: _customPicController.text.toUpperCase().trim(),
      picInfo: _customPicInfoController.text.toUpperCase().trim(),
      sinkRate: _customSinkRateController.text.trim(),
      bestGlide: _customBestGlideController.text.trim(),
      bestClimbSpeed: _customBestClimbSpeedController.text.trim(),
      bestClimbRate: _customBestClimbRateController.text.trim(),
      fuelBurn: usableFuel > 0 && _customCruiseEntries.isNotEmpty
          ? _customCruiseEntries.first.gph.toStringAsFixed(1)
          : '',
      base: _customBaseController.text.toUpperCase().trim(),
      other: _customOtherController.text.toUpperCase().trim(),
      icon: _customIcon,
      maxGrossWeight: maxWeight,
      usableFuel: usableFuel,
      emptyWeight: emptyWeight,
      takeoffData: jsonEncode({
        'entries': _customTakeoffEntries.map((e) => e.toMap()).toList(),
        'headwindPct': toHeadwindPct,
        'tailwindPct': toTailwindPct,
        'softFieldPct': toSoftFieldPct,
      }),
      landingData: jsonEncode({
        'entries': _customLandingEntries.map((e) => e.toMap()).toList(),
        'headwindPct': ldHeadwindPct,
        'tailwindPct': ldTailwindPct,
        'softFieldPct': ldSoftFieldPct,
      }),
      cruiseData: jsonEncode(_customCruiseEntries.map((e) => e.toMap()).toList()),
      wnbData: preservedWnb,
    );

    List<Performance3DEntry> rawToRoll = _customTakeoffEntries.map((e) => Performance3DEntry(
      altitude: e.altitude, temp: e.temp, weight: e.weight, value: e.groundRoll,
    )).toList();

    List<Performance3DEntry> rawTo50 = _customTakeoffEntries.map((e) => Performance3DEntry(
      altitude: e.altitude, temp: e.temp, weight: e.weight, value: e.over50ft,
    )).toList();

    List<Performance3DEntry> rawLdRoll = _customLandingEntries.map((e) => Performance3DEntry(
      altitude: e.altitude, temp: e.temp, weight: e.weight, value: e.groundRoll,
    )).toList();

    List<Performance3DEntry> rawLd50 = _customLandingEntries.map((e) => Performance3DEntry(
      altitude: e.altitude, temp: e.temp, weight: e.weight, value: e.over50ft,
    )).toList();

    List<Cruise3DEntry> rawCruise = _customCruiseEntries.map((e) => Cruise3DEntry(
      altitude: e.altitude.toDouble(),
      temp: e.temp.toDouble(),
      powerPercent: e.powerPercent.toDouble(),
      ktas: e.ktas,
      gph: e.gph,
    )).toList();

    AircraftPerformanceData custom = AircraftPerformanceData(
      name: tailNumber,
      icaoType: aircraft.type,
      maxGrossWeight: maxWeight,
      usableFuel: usableFuel,
      emptyWeight: emptyWeight,
      takeoffGroundRoll: _buildDummyTable(),
      takeoffOver50ft: _buildDummyTable(),
      landingGroundRoll: _buildDummyTable(),
      landingOver50ft: _buildDummyTable(),
      cruiseTable: CruisePerformanceTable(entries: []),
      rawTakeoffRollEntries: rawToRoll,
      rawTakeoff50ftEntries: rawTo50,
      rawLandingRollEntries: rawLdRoll,
      rawLanding50ftEntries: rawLd50,
      rawCruiseEntries: rawCruise,
      takeoffHeadwindPct: toHeadwindPct,
      takeoffTailwindPct: toTailwindPct,
      takeoffSoftFieldPct: toSoftFieldPct,
      landingHeadwindPct: ldHeadwindPct,
      landingTailwindPct: ldTailwindPct,
      landingSoftFieldPct: ldSoftFieldPct,
    );

    if (editingTail != null && editingTail != tailNumber) {
      await _deleteCustomAircraftFromDb(editingTail);
    }

    await _saveCustomAircraftToDb(aircraft);

    if (!mounted) {
      return;
    }

    setState(() {
      if (editingTail != null) {
        _customAircraft.removeWhere((a) => a.name == editingTail);
      }
      _customAircraft.add(custom);
      _showCustomEntry = false;
      _selectedAircraft = custom;
      _editingExistingTail = null;
    });

    _saveSelectedAircraft();
    _loadWnbForAircraft();
    await Aircraft.reloadAircraftIcon();
    _resetCustomForm();
  }

  void _resetCustomForm() {
    _editingExistingTail = null;
    _customNameController.clear();
    _customIcaoController.clear();
    _customMaxWeightController.text = '2400';
    _customUsableFuelController.text = '48';
    _customEmptyWeightController.text = '1500';
    _customToHeadwindController.text = '1.5';
    _customToTailwindController.text = '10.0';
    _customToSoftFieldController.text = '15';
    _customLdHeadwindController.text = '1.5';
    _customLdTailwindController.text = '10.0';
    _customLdSoftFieldController.text = '20';
    _customWake = 'LIGHT';
    _customIcon = 'plane';
    _customColorController.clear();
    _customModeSController.clear();
    _customPicController.clear();
    _customPicInfoController.clear();
    _customBaseController.clear();
    _customEquipmentController.text = 'S';
    _customSurveillanceController.text = 'N';
    _customOtherController.clear();
    _customCruiseTasController.clear();
    _customFuelEnduranceController.clear();
    _customSinkRateController.clear();
    _customBestGlideController.clear();
    _customBestClimbSpeedController.clear();
    _customBestClimbRateController.clear();
  }

  Widget _buildPohNoteCard() {
    return Card(
      color: Theme.of(context).colorScheme.primaryContainer.withAlpha(50),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(Icons.info_outline, size: 18, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Values interpolated from POH performance tables. Always verify with your actual POH.',
                style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAircraftSpecsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.info_outline, size: 20, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  'Current Aircraft Specs',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(_selectedAircraft.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const Divider(),
            _buildSpecRow('Max Gross Weight', '${_selectedAircraft.maxGrossWeight.round()} lbs'),
            _buildSpecRow('Usable Fuel', '${_selectedAircraft.usableFuel.round()} gal'),
            if (_selectedAircraft.cruiseSpeedKt > 0)
              _buildSpecRow('Cruise Speed', '${_knotsText(_selectedAircraft.cruiseSpeedKt)} ${_speedUnit()}'),
            if (_selectedAircraft.fuelEnduranceHr > 0)
              _buildSpecRow('Fuel Endurance', '${_hoursText(_selectedAircraft.fuelEnduranceHr)} hr'),
            if (_selectedAircraft.bestGlideKt > 0)
              _buildSpecRow('Best Glide Speed', '${_knotsText(_selectedAircraft.bestGlideKt)} ${_speedUnit()}'),
            if (_selectedAircraft.sinkRateFpm > 0)
              _buildSpecRow('Sink Rate', '${_fpmText(_selectedAircraft.sinkRateFpm)} fpm'),
            if (_selectedAircraft.bestClimbKt > 0)
              _buildSpecRow('Best Climb Speed', '${_knotsText(_selectedAircraft.bestClimbKt)} ${_speedUnit()}'),
            if (_selectedAircraft.bestClimbFpm > 0)
              _buildSpecRow('Best Climb Rate', '${_fpmText(_selectedAircraft.bestClimbFpm)} fpm'),
          ],
        ),
      ),
    );
  }

  String _speedUnit() => Storage().units.knotsTo == 1 ? 'kt' : 'mph';

  String _knotsText(double knots) {
    if (knots <= 0) {
      return '';
    }
    final double factor = Storage().units.knotsTo == 0 ? 1 : Storage().units.knotsTo;
    return (knots * factor).round().toString();
  }

  String _hoursText(double hours) {
    if (hours <= 0) {
      return '';
    }
    final String text = hours.toStringAsFixed(1);
    return text.endsWith('.0') ? text.substring(0, text.length - 2) : text;
  }

  String _fpmText(double fpm) {
    if (fpm <= 0) {
      return '';
    }
    return fpm.round().toString();
  }

  Widget _buildSpecRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildPowerSlider() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Power Setting: $_cruisePowerPercent%'),
        Slider(
          value: _cruisePowerPercent.toDouble(),
          min: 25,
          max: 100,
          divisions: 25,
          label: '$_cruisePowerPercent%',
          onChanged: (value) {
            setState(() {
              _cruisePowerPercent = value.round();
            });
            _saveCruisePowerPercent();
          },
        ),
      ],
    );
  }

  Widget _buildResultCard(String title, IconData icon, List<_ResultRow> results, Color statusColor) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: statusColor.withAlpha(30),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 24, color: statusColor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...results.map((r) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(r.label, style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  )),
                  Text(
                    r.value,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: statusColor,
                    ),
                  ),
                ],
              ),
            )),
          ],
        ),
      ),
    );
  }

  Widget _buildInputCard(String title, IconData icon, List<Widget> children) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, {TextInputType? keyboard, String? tooltip}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboard,
        decoration: InputDecoration(
          border: const OutlineInputBorder(),
          labelText: label,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          suffixIcon: tooltip != null ? Tooltip(
            showDuration: const Duration(seconds: 30),
            triggerMode: TooltipTriggerMode.tap,
            message: tooltip,
            child: const Icon(Icons.info_outline, size: 20),
          ) : null,
        ),
        onChanged: (_) => setState(() {}),
      ),
    );
  }
  
  Widget _buildSectionCard(String title, IconData icon, List<Widget> children) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }
  
  Widget _buildWakeDropdown() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        initialValue: _customWake,
        decoration: const InputDecoration(
          border: OutlineInputBorder(),
          labelText: 'Wake Turbulence',
          isDense: true,
        ),
        items: ['LIGHT', 'MEDIUM', 'HEAVY'].map((w) => DropdownMenuItem(
          value: w,
          child: Text(w),
        )).toList(),
        onChanged: (value) {
          if (value != null) {
            setState(() => _customWake = value);
          }
        },
      ),
    );
  }
  
  Widget _buildIconDropdown() {
    const List<String> iconTypes = ['plane', 'helicopter', 'canard'];
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InputDecorator(
        decoration: const InputDecoration(
          border: OutlineInputBorder(),
          labelText: 'Aircraft Icon',
          isDense: true,
          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: _customIcon,
            isDense: true,
            isExpanded: true,
            items: iconTypes.map((iconType) => DropdownMenuItem<String>(
              value: iconType,
              child: Row(
                children: [
                  Image.asset(
                    'assets/images/$iconType.png',
                    width: 28,
                    height: 28,
                  ),
                  const SizedBox(width: 12),
                  Text(iconType.substring(0, 1).toUpperCase() + iconType.substring(1)),
                ],
              ),
            )).toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() => _customIcon = value);
              }
            },
          ),
        ),
      ),
    );
  }

  Widget _buildSwitch(String label, bool value, Function(bool) onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

class _ResultRow {
  final String label;
  final String value;

  _ResultRow(this.label, this.value);
}
