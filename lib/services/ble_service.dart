import 'dart:async';
import 'dart:convert';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import '../core/constants.dart';
import '../models/vehicle_data.dart';

/// ─────────────────────────────────────────────
///  BleService — handles all BLE communication
///  between the Flutter app and the ESP32.
///
///  TODO HARDWARE CHECKLIST:
///  1. Set AppConstants.bleServiceUuid to match ESP32
///  2. Set AppConstants.bleDataCharUuid (notify char)
///  3. Set AppConstants.bleCommandCharUuid (write char)
///  4. Set AppConstants.bleDeviceName to ESP32 ad name
///  5. On ESP32: enable BLE server with those UUIDs
///     and send JSON every 1 second on the notify char
/// ─────────────────────────────────────────────
class BleService {
  BluetoothDevice?           _device;
  BluetoothCharacteristic?   _dataChar;
  BluetoothCharacteristic?   _commandChar;
  StreamSubscription?        _dataSubscription;

  // Stream that VehicleProvider listens to for live data
  final _dataController = StreamController<VehicleData>.broadcast();
  Stream<VehicleData> get dataStream => _dataController.stream;

  bool get isConnected => _device?.isConnected ?? false;

  /// Scan for and connect to the ESP32 BLE device.
  /// Throws TimeoutException if not found within [timeout].
  Future<void> connect({Duration timeout = const Duration(seconds: 10)}) async {
    // TODO: On real hardware, FlutterBluePlus will scan and find the ESP32.
    // Ensure Bluetooth is ON and location permission is granted on Android.

    // Start scanning
    await FlutterBluePlus.startScan(
      withNames: [AppConstants.bleDeviceName],
      timeout: timeout,
    );

    // Wait for device to appear in scan results
    _device = await FlutterBluePlus.scanResults
        .expand((results) => results)
        .firstWhere(
          (r) => r.device.platformName == AppConstants.bleDeviceName,
          orElse: () => throw TimeoutException('ESP32 not found'),
        )
        .then((r) => r.device)
        .timeout(timeout);

    await FlutterBluePlus.stopScan();

    // Connect to device
    await _device!.connect(autoConnect: false);

    // Discover services
    final services = await _device!.discoverServices();
    final service = services.firstWhere(
      (s) => s.uuid.toString().toLowerCase() ==
             AppConstants.bleServiceUuid.toLowerCase(),
      orElse: () => throw Exception('BLE service UUID not found on device'),
    );

    // Get characteristics
    _dataChar = service.characteristics.firstWhere(
      (c) => c.uuid.toString().toLowerCase() ==
             AppConstants.bleDataCharUuid.toLowerCase(),
    );
    _commandChar = service.characteristics.firstWhere(
      (c) => c.uuid.toString().toLowerCase() ==
             AppConstants.bleCommandCharUuid.toLowerCase(),
    );

    // Subscribe to data notifications from ESP32
    await _dataChar!.setNotifyValue(true);
    _dataSubscription = _dataChar!.onValueReceived.listen(_onDataReceived);
  }

  /// Called every time ESP32 sends a BLE notification (every ~1s)
  void _onDataReceived(List<int> bytes) {
    try {
      final jsonString = utf8.decode(bytes);
      final json = jsonDecode(jsonString) as Map<String, dynamic>;
      final data = VehicleData.fromBleJson(json);
      _dataController.add(data);
    } catch (e) {
      // TODO: Log parse errors for debugging
      // If you get parse errors, print the raw bytes:
      // print('BLE raw: ${utf8.decode(bytes)}');
    }
  }

  /// Send a command string to ESP32 via BLE write characteristic.
  /// TODO: ESP32 firmware must read this characteristic and act on it.
  Future<void> sendCommand(String command) async {
    if (_commandChar == null) throw Exception('Not connected');
    await _commandChar!.write(utf8.encode(command), withoutResponse: false);
  }

  Future<void> sendLock()           => sendCommand(AppConstants.cmdLock);
  Future<void> sendUnlock()         => sendCommand(AppConstants.cmdUnlock);
  Future<void> sendImmobilize()     => sendCommand(AppConstants.cmdImmobilize);
  Future<void> sendDeimmobilize()   => sendCommand(AppConstants.cmdDeimmobilize);
  Future<void> sendSpeedLimit(int kmh) =>
      sendCommand('${AppConstants.cmdSpeedLimit}$kmh');

  Future<void> disconnect() async {
    await _dataSubscription?.cancel();
    await _dataChar?.setNotifyValue(false);
    await _device?.disconnect();
    _device = null;
    _dataChar = null;
    _commandChar = null;
  }

  void dispose() {
    disconnect();
    _dataController.close();
  }
}
