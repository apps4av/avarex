import 'dart:async';
import 'dart:convert';

import 'package:avaremp/io/ble_io_screen.dart';
import 'package:avaremp/storage.dart';
import 'package:universal_ble/universal_ble.dart';

/// Keeps a Bluetooth LE receiver connected on iOS without a visit to the IO screen. iOS does
/// not show apps the devices it has paired, so the receivers connected from the IO screen are
/// remembered instead. Whenever none is connected (at start-up, or after the link drops because
/// the receiver restarted or went out of range) a short scan runs and the remembered receiver
/// heard with the strongest signal is connected. Forget on the IO screen stops one being used.
class BleReceiverLink {
  static const Duration _interval = Duration(seconds: 10);
  static const Duration _scanTime = Duration(seconds: 5);
  /// How long a receiver that would not connect is left alone.
  static const Duration _failedHoldOff = Duration(minutes: 5);

  static Timer? _timer;
  static bool _trying = false;
  static final Map<String, DateTime> _failedAt = {};
  /// Disconnected by hand on the IO screen: left alone until the app restarts or it is
  /// connected by hand again.
  static final Set<String> _disconnectedByHand = {};

  /// Set while the IO screen is open: its scan and the user's own choices come first.
  static bool paused = false;

  static void start() {
    _timer ??= Timer.periodic(_interval, (_) => _tick());
    _tick();
  }

  static List<String> known() {
    try {
      return (jsonDecode(Storage().settings.getKnownBleReceivers()) as List<dynamic>).cast<String>();
    }
    catch(e) {
      return [];
    }
  }

  static bool isKnown(String deviceId) => known().contains(deviceId);

  static void remember(String deviceId) {
    _disconnectedByHand.remove(deviceId);
    _failedAt.remove(deviceId);
    final list = known()..remove(deviceId);
    list.insert(0, deviceId);
    Storage().settings.setKnownBleReceivers(jsonEncode(list));
  }

  static void forget(String deviceId) {
    final list = known()..remove(deviceId);
    Storage().settings.setKnownBleReceivers(jsonEncode(list));
  }

  static void disconnectedByHand(String deviceId) {
    _disconnectedByHand.add(deviceId);
  }

  static bool _eligible(String deviceId, Set<String> known) {
    if(!known.contains(deviceId) || _disconnectedByHand.contains(deviceId)) {
      return false;
    }
    final failed = _failedAt[deviceId];
    return failed == null || DateTime.now().difference(failed) > _failedHoldOff;
  }

  /// Scans once and returns the remembered receivers heard, strongest first.
  static Future<List<BleDevice>> _scan(Set<String> known) async {
    final heard = <String, BleDevice>{};
    final subscription = UniversalBle.scanStream.listen((d) {
      if(_eligible(d.deviceId, known)) {
        final previous = heard[d.deviceId];
        if(previous == null || (d.rssi ?? -999) > (previous.rssi ?? -999)) {
          heard[d.deviceId] = d;
        }
      }
    });
    try {
      await UniversalBle.startScan(scanFilter: ScanFilter(
          withServices: [BleIoScreenState.nusService, BleIoScreenState.hm10Service]));
      await Future.delayed(_scanTime);
    }
    finally {
      await UniversalBle.stopScan().catchError((_) {});
      await subscription.cancel();
    }
    return heard.values.toList()..sort((a, b) => (b.rssi ?? -999).compareTo(a.rssi ?? -999));
  }

  static Future<void> _tick() async {
    if(paused || _trying || BleIoScreenState.connectedDevice.value != null) {
      return;
    }
    final knownIds = known().toSet();
    if(knownIds.isEmpty || !knownIds.any((id) => _eligible(id, knownIds))) {
      return;
    }
    _trying = true;
    try {
      if(await UniversalBle.getBluetoothAvailabilityState() != AvailabilityState.poweredOn) {
        return;
      }
      for(final device in await _scan(knownIds)) {
        if(paused || BleIoScreenState.connectedDevice.value != null) {
          return;
        }
        try {
          await BleIoScreenState.connect(device);
          return;
        }
        catch(e) {
          _failedAt[device.deviceId] = DateTime.now();
        }
      }
    }
    catch(e) {
      // Bluetooth unavailable: try again next tick.
    }
    finally {
      _trying = false;
    }
  }
}
