import 'dart:async';

import 'package:avaremp/io/io_screen.dart';
import 'package:avaremp/storage.dart';
import 'package:flutter_bluetooth_serial_ble/flutter_bluetooth_serial_ble.dart';

/// Keeps a Bluetooth receiver connected without a visit to the IO screen. Whenever none is
/// connected (at start-up, or after the link drops because the receiver restarted or went out of
/// range), it scans and connects to the paired device heard with the strongest signal. Pairing is
/// the choice: unpair a device to keep it from being used.
class ReceiverLink {
  static const Duration _interval = Duration(seconds: 10);
  /// How long a device that would not connect (out of range, or not a receiver at all, such as a
  /// paired headset) is left alone.
  static const Duration _failedHoldOff = Duration(minutes: 5);

  static Timer? _timer;
  static bool _trying = false;
  static final Map<String, DateTime> _failedAt = {};
  /// Disconnected by hand on the IO screen: left alone until the app restarts or it is
  /// connected by hand again.
  static final Set<String> _disconnectedByHand = {};

  /// Set while the IO screen is open: its discovery and the user's own choices come first.
  static bool paused = false;

  static void start() {
    _timer ??= Timer.periodic(_interval, (_) => _tick());
    _tick();
  }

  static bool get isConnected => IoScreenState.connection?.isConnected ?? false;

  static void disconnectedByHand(String address) {
    _disconnectedByHand.add(address);
  }

  /// Connects and starts feeding the receiver's data to the app. True when connected.
  static Future<bool> connect(String address, String name, bool le) async {
    _disconnectedByHand.remove(address);
    // A Bluetooth LE receiver goes straight to LE: the default tries Classic first, which takes
    // some 16 s to fail.
    final BluetoothConnection value = await BluetoothConnection.toAddress(address,
        type: le ? ConnectionType.BLE : ConnectionType.AUTO);
    if(!value.isConnected) {
      return false;
    }
    final old = IoScreenState.connection;
    if(old != null && old != value) {
      old.dispose();
    }
    _failedAt.remove(address);
    IoScreenState.connection = value;
    IoScreenState.connectedDevice = BluetoothDevice(
        name: name,
        address: address,
        type: le ? BluetoothDeviceType.le : BluetoothDeviceType.unknown,
        isConnected: true,
        bondState: BluetoothBondState.bonded);
    value.input?.listen((data) {
      Storage().gdl90Buffer.put(data);
      Storage().nmeaBuffer.put(data);
    }, onDone: () {
      // The link dropped: clear it so the next tick looks for a receiver again.
      if(IoScreenState.connection == value) {
        IoScreenState.connection = null;
        IoScreenState.connectedDevice = null;
      }
    });
    return true;
  }

  static bool _eligible(BluetoothDevice device) {
    if(!device.isBonded || _disconnectedByHand.contains(device.address)) {
      return false;
    }
    final failed = _failedAt[device.address];
    return failed == null || DateTime.now().difference(failed) > _failedHoldOff;
  }

  /// Scans once and returns the paired devices heard, strongest first.
  static Future<List<BluetoothDiscoveryResult>> _scan() async {
    final heard = <String, BluetoothDiscoveryResult>{};
    final done = Completer<void>();
    final subscription = FlutterBluetoothSerial.instance.startDiscovery().listen((r) {
      if(_eligible(r.device)) {
        final previous = heard[r.device.address];
        if(previous == null || r.rssi > previous.rssi) {
          heard[r.device.address] = r;
        }
      }
    }, onDone: () {
      if(!done.isCompleted) done.complete();
    }, onError: (e) {
      if(!done.isCompleted) done.complete();
    });
    await done.future.timeout(const Duration(seconds: 20), onTimeout: () {});
    await subscription.cancel();
    return heard.values.toList()..sort((a, b) => b.rssi.compareTo(a.rssi));
  }

  static Future<void> _tick() async {
    if(paused || _trying || isConnected) {
      return;
    }
    _trying = true;
    try {
      if(!((await FlutterBluetoothSerial.instance.isEnabled) ?? false)) {
        return;
      }
      // Nothing paired that could be used: no need to scan.
      final bonded = await FlutterBluetoothSerial.instance.getBondedDevices();
      if(!bonded.any(_eligible)) {
        return;
      }
      final heard = await _scan();
      for(final result in heard) {
        if(paused || isConnected) {
          return;
        }
        final device = result.device;
        try {
          if(await connect(device.address, device.name ?? "", device.type.stringValue == "le")) {
            return;
          }
        }
        catch(e) {
          // fall through to the hold-off
        }
        _failedAt[device.address] = DateTime.now();
      }
    }
    catch(e) {
      // Bluetooth off or unavailable: try again next tick.
    }
    finally {
      _trying = false;
    }
  }
}
