import 'dart:typed_data';

import 'package:avaremp/gdl90/traffic_report_message.dart';
import 'package:avaremp/instruments/pfd_painter.dart';
import 'package:avaremp/storage.dart';
import 'package:avaremp/utils/geo_calculations.dart';
import 'package:latlong2/latlong.dart';

/// Text X-Plane broadcasts on UDP 49002 when mapping-app output is on.
///
/// The sentence layout was reverse engineered from that output. One datagram
/// is one or more newline-separated sentences. The sender name is glued to
/// the keyword, and no field contains a comma.
///
/// * `XGPS<name>,<lon>,<lat>,<alt meters MSL>,<track true>,<groundspeed m/s>`
/// * `XATT<name>,<heading true>,<pitch up>,<roll right>`
/// * `XTRAFFIC<name>,<icao>,<lat>,<lon>,<alt feet>,<vs fpm>,<airborne>,<track true>,<knots>,<callsign>`
sealed class XPlaneFeedMessage {
  final String name;

  const XPlaneFeedMessage(this.name);
}

class XPlaneFeedGps extends XPlaneFeedMessage {
  final double longitude;
  final double latitude;
  final double altitudeMslMeters;
  final double trackTrue;
  final double groundSpeedMps;

  const XPlaneFeedGps({
    required String name,
    required this.longitude,
    required this.latitude,
    required this.altitudeMslMeters,
    required this.trackTrue,
    required this.groundSpeedMps,
  }) : super(name);

  double get groundSpeedKnots => groundSpeedMps / _mpsPerKnot;

  /// Feet per minute from this sample and the previous XGPS altitude.
  double verticalSpeedFpm(int nowMs) =>
      _verticalSpeedFpm(altitudeMslMeters, nowMs);
}

class XPlaneFeedAttitude extends XPlaneFeedMessage {
  final double headingTrue;
  final double pitchDeg;
  final double rollDeg;

  const XPlaneFeedAttitude({
    required String name,
    required this.headingTrue,
    required this.pitchDeg,
    required this.rollDeg,
  }) : super(name);

  void apply() {
    final Storage storage = Storage();
    final PfdData pfd = storage.pfdData;
    // Same sign as an ADS-B AHRS sample: pitch up, roll right.
    pfd.pitch = pitchDeg;
    pfd.roll = rollDeg * (storage.isRollReversed ? -1 : 1);
    // The heading tape shows magnetic. Synthetic vision adds variation back.
    pfd.yaw =
        GeoCalculations.getMagneticHeading(headingTrue, storage.area.variation);
    final int now = DateTime.now().millisecondsSinceEpoch;
    pfd.lastAttitudeMs = now;
    pfd.lastHeadingMs = now;
    storage.pfdChange.value++;
  }
}

class XPlaneFeedTraffic extends XPlaneFeedMessage {
  final int icao;
  final double latitude;
  final double longitude;
  final double altitudeFt;
  final double verticalSpeedFpm;
  final bool airborne;
  final double trackTrue;
  final double velocityKnots;
  final String callSign;

  const XPlaneFeedTraffic({
    required String name,
    required this.icao,
    required this.latitude,
    required this.longitude,
    required this.altitudeFt,
    required this.verticalSpeedFpm,
    required this.airborne,
    required this.trackTrue,
    required this.velocityKnots,
    required this.callSign,
  }) : super(name);

  void apply() {
    final TrafficReportMessage report = TrafficReportMessage(0);
    report.icao = icao;
    report.coordinates = LatLng(latitude, longitude);
    report.altitude = altitudeFt;
    report.verticalSpeed = verticalSpeedFpm;
    report.airborne = airborne;
    report.heading = trackTrue;
    report.velocity = velocityKnots * _mpsPerKnot;
    report.callSign = callSign;
    Storage().trafficCache.putTraffic(report);
  }
}

/// Knots-to-m/s used by the GDL90 traffic decoder. Kept fixed so a statute-mile
/// display setting does not change the stored speed.
const double _mpsPerKnot = 0.514444;

double? _lastAltM;
int? _lastAltMs;

double _verticalSpeedFpm(double altitudeMslMeters, int nowMs) {
  double fpm = 0;
  if (_lastAltM != null && _lastAltMs != null) {
    final double dt = (nowMs - _lastAltMs!) / 1000.0;
    if (dt >= 0.2 && dt <= 5) {
      fpm = (altitudeMslMeters - _lastAltM!) * Storage().units.mToF / dt * 60.0;
    }
  }
  _lastAltM = altitudeMslMeters;
  _lastAltMs = nowMs;
  return fpm;
}

class XPlaneFeed {
  static const String _xtraffic = "XTRAFFIC";
  static const String _xgps = "XGPS";
  static const String _xatt = "XATT";

  static XPlaneFeedMessage? buildMessage(Uint8List message) {
    if (message.isEmpty) {
      return null;
    }
    return _parseLine(String.fromCharCodes(message));
  }

  static XPlaneFeedMessage? _parseLine(String raw) {
    final String line = raw.replaceAll("\u0000", "").trim();
    if (line.isEmpty) {
      return null;
    }
    final int comma = line.indexOf(",");
    if (comma <= 0) {
      return null;
    }
    final String head = line.substring(0, comma);
    final List<String> fields = line.substring(comma + 1).split(",");
    if (head.startsWith(_xtraffic)) {
      return _traffic(head.substring(_xtraffic.length), fields);
    }
    if (head.startsWith(_xgps)) {
      return _gps(head.substring(_xgps.length), fields);
    }
    if (head.startsWith(_xatt)) {
      return _attitude(head.substring(_xatt.length), fields);
    }
    return null;
  }

  static XPlaneFeedGps? _gps(String name, List<String> fields) {
    if (fields.length < 5) {
      return null;
    }
    final double? lon = _finite(fields[0]);
    final double? lat = _finite(fields[1]);
    final double? alt = _finite(fields[2]);
    final double? track = _finite(fields[3]);
    final double? speed = _finite(fields[4]);
    if (lon == null ||
        lat == null ||
        alt == null ||
        track == null ||
        speed == null) {
      return null;
    }
    if (lat.abs() > 90 || lon.abs() > 180 || speed < 0) {
      return null;
    }
    return XPlaneFeedGps(
      name: name,
      longitude: lon,
      latitude: lat,
      altitudeMslMeters: alt,
      trackTrue: _wrap360(track),
      groundSpeedMps: speed,
    );
  }

  static XPlaneFeedAttitude? _attitude(String name, List<String> fields) {
    if (fields.length < 3) {
      return null;
    }
    final double? heading = _finite(fields[0]);
    final double? pitch = _finite(fields[1]);
    final double? roll = _finite(fields[2]);
    if (heading == null || pitch == null || roll == null) {
      return null;
    }
    return XPlaneFeedAttitude(
      name: name,
      headingTrue: _wrap360(heading),
      pitchDeg: pitch,
      rollDeg: roll,
    );
  }

  static XPlaneFeedTraffic? _traffic(String name, List<String> fields) {
    if (fields.length < 9) {
      return null;
    }
    final int? icao = int.tryParse(fields[0].trim());
    final double? lat = _finite(fields[1]);
    final double? lon = _finite(fields[2]);
    final double? alt = _finite(fields[3]);
    final double? vs = _finite(fields[4]);
    final bool? airborne = _flag(fields[5]);
    final double? track = _finite(fields[6]);
    final double? knots = _finite(fields[7]);
    if (icao == null ||
        icao < 0 ||
        lat == null ||
        lon == null ||
        alt == null ||
        vs == null ||
        airborne == null ||
        track == null ||
        knots == null ||
        knots < 0) {
      return null;
    }
    if (lat.abs() > 90 || lon.abs() > 180) {
      return null;
    }
    return XPlaneFeedTraffic(
      name: name,
      icao: icao,
      latitude: lat,
      longitude: lon,
      altitudeFt: alt,
      verticalSpeedFpm: vs,
      airborne: airborne,
      trackTrue: _wrap360(track),
      velocityKnots: knots,
      callSign: fields[8].replaceAll(RegExp(r"[^A-Za-z0-9]"), ""),
    );
  }

  static double? _finite(String raw) {
    final double? value = double.tryParse(raw.trim());
    if (value == null || value.isNaN || value.isInfinite) {
      return null;
    }
    return value;
  }

  static bool? _flag(String raw) {
    final double? value = _finite(raw);
    if (value == null) {
      return null;
    }
    return value != 0;
  }

  static double _wrap360(double degrees) {
    final double wrapped = degrees % 360;
    return wrapped < 0 ? wrapped + 360 : wrapped;
  }
}

/// Byte stream of X-Plane mapping sentences. Same shape as [NmeaBuffer]:
/// [put] appends whatever arrived, [get] returns one sentence.
class XPlaneFeedBuffer {
  static const int _maxLength = 1024 * 1024;
  static const List<int> _xtraffic = <int>[
    0x58, 0x54, 0x52, 0x41, 0x46, 0x46, 0x49, 0x43
  ]; // XTRAFFIC
  static const List<int> _xgps = <int>[0x58, 0x47, 0x50, 0x53]; // XGPS
  static const List<int> _xatt = <int>[0x58, 0x41, 0x54, 0x54]; // XATT

  final List<int> _buffer = List<int>.empty(growable: true);

  // not thread safe
  void put(Uint8List data) {
    if (_buffer.length > _maxLength) {
      _buffer.clear(); // this should not happen
      return;
    }
    _buffer.addAll(data);
    // A UDP payload is one sentence and often has no line ending.
    if (data.isNotEmpty && data.last != 0x0A && data.last != 0x0D) {
      _buffer.add(0x0A);
    }
  }

  Uint8List? get() {
    final int start = _keywordAt(0);
    if (start == -1) {
      if (_buffer.length > 16) {
        _buffer.removeRange(0, _buffer.length - 8);
      }
      return null;
    }
    if (start > 0) {
      _buffer.removeRange(0, start);
    }

    int end = _buffer.indexOf(0x0A);
    final int cr = _buffer.indexOf(0x0D);
    if (cr != -1 && (end == -1 || cr < end)) {
      end = cr;
    }
    final int next = _keywordAt(1);
    if (next != -1 && (end == -1 || next < end)) {
      final Uint8List data = Uint8List.fromList(_buffer.sublist(0, next));
      _buffer.removeRange(0, next);
      return data.isEmpty ? get() : data;
    }
    if (end == -1) {
      return null;
    }
    final Uint8List data = Uint8List.fromList(_buffer.sublist(0, end));
    int consume = end + 1;
    if (consume < _buffer.length &&
        _buffer[end] == 0x0D &&
        _buffer[consume] == 0x0A) {
      consume++;
    }
    _buffer.removeRange(0, consume);
    return data.isEmpty ? get() : data;
  }

  int _keywordAt(int from) {
    int best = -1;
    for (final List<int> key in <List<int>>[_xtraffic, _xgps, _xatt]) {
      final int at = _indexOf(key, from);
      if (at != -1 && (best == -1 || at < best)) {
        best = at;
      }
    }
    return best;
  }

  int _indexOf(List<int> key, int from) {
    final int last = _buffer.length - key.length;
    for (int i = from; i <= last; i++) {
      bool match = true;
      for (int j = 0; j < key.length; j++) {
        if (_buffer[i + j] != key[j]) {
          match = false;
          break;
        }
      }
      if (match) {
        return i;
      }
    }
    return -1;
  }
}
