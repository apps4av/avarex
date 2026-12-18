import 'dart:async';
import 'dart:typed_data';
import 'package:avaremp/storage.dart';
import 'package:avaremp/utils/toast.dart';
import 'package:flutter/material.dart';
import 'package:universal_ble/universal_ble.dart';

// The IO screen on iOS. iOS has no Bluetooth Classic serial (SPP) for apps,
// so ADS-B receivers there are Bluetooth LE ones that send GDL90/NMEA over a
// BLE serial service: the Nordic UART service or an HM-10 module. Same list
// and Connect as on Android; the bytes go to the same buffers. iOS pairs on
// its own when a receiver asks for it, so there is no Pair/Unpair here.
class BleIoScreen extends StatefulWidget {
  const BleIoScreen({super.key});
  final bool start = true;
  @override
  State<StatefulWidget> createState() => BleIoScreenState();
}

class BleIoScreenState extends State<BleIoScreen> {

  static final String nusService = BleUuidParser.string("6E400001-B5A3-F393-E0A9-E50E24DCCA9E");
  static final String nusTx = BleUuidParser.string("6E400003-B5A3-F393-E0A9-E50E24DCCA9E"); // notify
  static final String hm10Service = BleUuidParser.string("FFE0");
  static final String hm10Data = BleUuidParser.string("FFE1"); // notify

  // the connection outlives the screen, as on Android
  static final ValueNotifier<BleDevice?> connectedDevice = ValueNotifier(null);
  static StreamSubscription<Uint8List>? _dataSubscription;
  static StreamSubscription<bool>? _connectionSubscription;

  StreamSubscription<BleDevice>? _scanSubscription;
  Timer? _scanTimer;
  List<BleDevice> results = List<BleDevice>.empty(growable: true);
  bool isDiscovering = false;

  Future<void> _startDiscovery() async {
    setState(() {
      results.clear();
      isDiscovering = true;
    });
    _scanSubscription?.cancel();
    _scanSubscription = UniversalBle.scanStream.listen((d) {
      if(!mounted) {
        return;
      }
      setState(() {
        final existingIndex = results.indexWhere((element) => element.deviceId == d.deviceId);
        if (existingIndex >= 0) {
          results[existingIndex] = d;
        }
        else {
          results.add(d);
        }
      });
    });
    try {
      // only receivers: devices that advertise a BLE serial service
      await UniversalBle.startScan(scanFilter: ScanFilter(withServices: [nusService, hm10Service]));
      _scanTimer = Timer(const Duration(seconds: 10), _stopDiscovery);
    }
    catch(e) {
      _stopDiscovery();
      if(mounted) {
        Toast.showToast(context, "Bluetooth scan failed. Is Bluetooth on and allowed for AvareX?", const Icon(Icons.error, color: Colors.red), 3);
      }
    }
  }

  void _stopDiscovery() {
    _scanTimer?.cancel();
    _scanTimer = null;
    UniversalBle.stopScan().catchError((_) {});
    _scanSubscription?.cancel();
    _scanSubscription = null;
    if(mounted) {
      setState(() {
        isDiscovering = false;
      });
    }
  }

  static Future<void> connect(BleDevice device) async {
    await disconnect();
    String id = device.deviceId;
    await UniversalBle.connect(id, timeout: const Duration(seconds: 15));
    try {
      // One characteristic only: receivers that offer both send every byte
      // on each. Prefer HM-10, else the Nordic UART.
      String? service;
      String? characteristic;
      for(BleService s in await UniversalBle.discoverServices(id)) {
        for(BleCharacteristic c in s.characteristics) {
          if(s.uuid == hm10Service && c.uuid == hm10Data) {
            service = s.uuid;
            characteristic = c.uuid;
          }
          else if(s.uuid == nusService && c.uuid == nusTx && characteristic == null) {
            service = s.uuid;
            characteristic = c.uuid;
          }
        }
      }
      if(service == null || characteristic == null) {
        throw Exception("no Bluetooth serial service on ${device.name ?? id}");
      }
      _dataSubscription = UniversalBle.characteristicValueStream(id, characteristic).listen((data) {
        Storage().gdl90Buffer.put(data);
        Storage().nmeaBuffer.put(data);
      });
      await UniversalBle.subscribeNotifications(id, service, characteristic);
      _connectionSubscription = UniversalBle.connectionStream(id).listen((connected) {
        if(!connected) {
          _clear();
        }
      });
      connectedDevice.value = device;
    }
    catch(e) {
      await disconnect(deviceId: id);
      rethrow;
    }
  }

  static void _clear() {
    _dataSubscription?.cancel();
    _dataSubscription = null;
    _connectionSubscription?.cancel();
    _connectionSubscription = null;
    connectedDevice.value = null;
  }

  static Future<void> disconnect({String? deviceId}) async {
    String? id = deviceId ?? connectedDevice.value?.deviceId;
    _clear();
    if(id != null) {
      try {
        await UniversalBle.disconnect(id);
      }
      catch(_) {}
    }
  }

  @override
  void initState() {
    super.initState();
    if(widget.start) {
      _startDiscovery();
    }
  }

  @override
  void dispose() {
    _scanTimer?.cancel();
    UniversalBle.stopScan().catchError((_) {});
    _scanSubscription?.cancel();
    super.dispose();
  }

  String _name(BleDevice device) => (device.name == null || device.name!.isEmpty) ? device.deviceId : device.name!;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('IO (Bluetooth)'),
        actions: <Widget>[
          isDiscovering
              ? FittedBox(
            child: Container(
              margin: const EdgeInsets.all(16.0),
              child: const CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ),
          )
              : IconButton(
            icon: const Icon(Icons.replay),
            onPressed: _startDiscovery,
          )
        ],
      ),
      body: ValueListenableBuilder<BleDevice?>(
        valueListenable: connectedDevice,
        builder: (context, connected, _) => Column(children: [Expanded(flex: 8, child: ListView.builder(
          itemCount: results.length,
          itemBuilder: (BuildContext context, index) {
            BleDevice device = results[index];
            bool isConnected = connected?.deviceId == device.deviceId;
            return ListTile(
              leading: const Icon(Icons.devices),
              title: Text(device.name ?? ""),
              subtitle: Text(device.deviceId),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if(device.rssi != null) Text("${device.rssi} dBm"),
                  if(isConnected) const Icon(Icons.import_export),
                ],
              ),
              onTap: () {
                showDialog(
                  context: context,
                  builder: (BuildContext dialogContext) {
                    return AlertDialog(
                      title: Text(_name(device)),
                      content: const Text('Choose an operation with this device.'),
                      actions: <Widget>[
                        if(!isConnected) TextButton(
                          child: const Text("Connect←"),
                          onPressed: () {
                            Navigator.of(dialogContext).pop();
                            Toast.showToast(this.context, "Connecting to ${_name(device)}", null, 3);
                            connect(device).catchError((e) {
                              if(mounted) {
                                Toast.showToast(this.context, "Failed to connect to ${_name(device)}", const Icon(Icons.error, color: Colors.red), 3);
                              }
                            });
                          },
                        ),
                        TextButton(
                          child: const Text("Cancel"),
                          onPressed: () {
                            Navigator.of(dialogContext).pop();
                          },
                        ),
                      ],
                    );
                  },
                );
              },
            );
          },
        )),
        Expanded(flex: 1, child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Text(connected == null ? "Not connected" : "Connected to ${_name(connected)}"),
          if(connected != null) TextButton(
            child: const Text("Disconnect"),
            onPressed: () {
              disconnect();
              Toast.showToast(context, "Disconnecting ...", null, 3);
            },
          ),
        ])),
        ]),
      ),
    );
  }
}
