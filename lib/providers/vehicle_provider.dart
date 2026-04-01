import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import '../core/constants.dart';
import '../models/vehicle_data.dart';
import '../services/ble_service.dart';
import '../services/api_service.dart';
import '../services/demo_data_service.dart';

/// ─────────────────────────────────────────────
///  VehicleProvider — the heart of the app.
///  Manages all vehicle state and orchestrates
///  BLE ↔ API fallback logic.
///
///  Data flow:
///  BLE (primary, 1s updates) → parse JSON → update state → rebuild UI
///  API (fallback, 3s poll)   → parse JSON → update state → rebuild UI
/// ─────────────────────────────────────────────
class VehicleProvider extends ChangeNotifier {
  final BleService     _ble  = BleService();
  final ApiService     _api  = ApiService();
  final DemoDataService _demo = DemoDataService();

  /// TODO: Set this to false once real ESP32 hardware is connected.
  /// When true, the app shows realistic simulated data for demos.
  static const bool useDemoMode = true;

  // ── State ──────────────────────────────────
  VehicleData?     _data;
  DataState        _dataState        = DataState.neverConnected;
  ConnectionStatus _connectionStatus = ConnectionStatus.offline;
  String?          _errorMessage;

  // Lock command state
  bool _lockPending = false;
  String? _lockError;

  // Route trail for tracking screen
  final List<RoutePoint> _routeTrail = [];

  // Subscriptions / timers
  StreamSubscription<VehicleData>? _bleSubscription;
  Timer?                           _apiPollingTimer;
  Timer?                           _staleCheckTimer;

  // ── Getters ────────────────────────────────
  VehicleData?     get data             => _data;
  DataState        get dataState        => _dataState;
  ConnectionStatus get connectionStatus => _connectionStatus;
  String?          get errorMessage     => _errorMessage;
  bool             get lockPending      => _lockPending;
  String?          get lockError        => _lockError;
  List<RoutePoint> get routeTrail       => List.unmodifiable(_routeTrail);
  bool             get isConnected      =>
      _connectionStatus == ConnectionStatus.ble ||
          _connectionStatus == ConnectionStatus.api;

  /// Called from SplashScreen on app start.
  /// Tries BLE first, falls back to API, then goes offline.
  Future<void> init() async {
    // ── DEMO MODE ──────────────────────────────
    // TODO: Remove this block when real hardware is ready.
    if (useDemoMode) {
      _setStatus(ConnectionStatus.ble);
      _setDataState(DataState.loading);
      _demo.start();
      _bleSubscription = _demo.dataStream.listen(_onBleData);
      _startStaleCheck();
      return;
    }
    // ── REAL HARDWARE ──────────────────────────
    await _tryBle();
    if (_connectionStatus != ConnectionStatus.ble) {
      await _tryApi();
    }
  }

  // ── BLE ────────────────────────────────────

  Future<void> _tryBle() async {
    _setStatus(ConnectionStatus.scanning);
    try {
      _setStatus(ConnectionStatus.connecting);
      await _ble.connect(
        timeout: const Duration(seconds: AppConstants.bleTimeoutSeconds),
      );
      _setStatus(ConnectionStatus.ble);
      _setDataState(DataState.loading);
      _bleSubscription = _ble.dataStream.listen(_onBleData);
      _startStaleCheck();
    } catch (_) {
      // BLE failed — will try API next
      _setStatus(ConnectionStatus.offline);
    }
  }

  void _onBleData(VehicleData data) {
    _data = data;
    _setDataState(DataState.loaded);
    _errorMessage = null;
    _appendRoutePoint(data);
    notifyListeners();
  }

  // ── API polling ────────────────────────────

  Future<void> _tryApi() async {
    try {
      final data = await _api.fetchVehicleStatus();
      _data = data;
      _setStatus(ConnectionStatus.api);
      _setDataState(DataState.loaded);
      _startApiPolling();
    } catch (_) {
      _setStatus(ConnectionStatus.offline);
      _setDataState(
        _data == null ? DataState.neverConnected : DataState.error,
      );
    }
  }

  void _startApiPolling() {
    _apiPollingTimer?.cancel();
    _apiPollingTimer = Timer.periodic(const Duration(seconds: 3), (_) async {
      try {
        final data = await _api.fetchVehicleStatus();
        _data = data;
        _setDataState(DataState.loaded);
        _appendRoutePoint(data);
        notifyListeners();
      } catch (_) {
        // Polling failed once — don't immediately go offline
        // Stale check will handle it
      }
    });
  }

  // ── Stale data check ───────────────────────

  void _startStaleCheck() {
    _staleCheckTimer?.cancel();
    _staleCheckTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_data == null) return;
      final age = DateTime.now().difference(_data!.timestamp).inSeconds;
      if (age > AppConstants.staleDataSeconds &&
          _dataState == DataState.loaded) {
        _setDataState(DataState.stale);
        notifyListeners();
      }
    });
  }

  // ── Route trail ────────────────────────────

  void _appendRoutePoint(VehicleData data) {
    if (data.gpsPosition == null) return;
    if (_routeTrail.isNotEmpty) {
      const dist = Distance();
      final d = dist.as(
        LengthUnit.Meter,
        _routeTrail.last.position,
        data.gpsPosition!,
      );
      if (d < AppConstants.minMovementMeters) return;
    }
    _routeTrail.add(RoutePoint(
      position: data.gpsPosition!,
      time:     data.timestamp,
      speedKmh: data.speedKmh,
    ));
  }

  void clearRouteTrail() {
    _routeTrail.clear();
    notifyListeners();
  }

  // ── Lock / Unlock ──────────────────────────

  Future<void> toggleLock() async {
    if (_data == null || _lockPending) return;
    final desiredLocked = !_data!.isLocked;

    _lockPending = true;
    _lockError   = null;
    notifyListeners();

    try {
      // Demo mode — instant response, no real hardware
      if (useDemoMode) {
        await Future.delayed(const Duration(milliseconds: 600));
        _demo.setLocked(desiredLocked);
        _data = _data!.copyWith(isLocked: desiredLocked);
        _lockPending = false;
        notifyListeners();
        return;
      }
      if (_connectionStatus == ConnectionStatus.ble) {
        // BLE is available — send directly to ESP32
        if (desiredLocked) {
          await _ble.sendLock();
        } else {
          await _ble.sendUnlock();
        }
        // ESP32 will confirm via BLE notification — we don't update state here,
        // we wait for the next data packet which will reflect the new lock status
      } else {
        // No BLE — send via API to backend which relays to ESP32
        // TODO: Ensure FastAPI can reach ESP32 to relay this command
        bool success = desiredLocked
            ? await _api.sendLock()
            : await _api.sendUnlock();
        if (!success) throw Exception('API command rejected');
        // Optimistically update until next data packet
        _data = _data!.copyWith(isLocked: desiredLocked);
      }
    } catch (e) {
      _lockError = 'Command failed. Check connection.';
    } finally {
      _lockPending = false;
      notifyListeners();
    }
  }

  // ── Reconnect ──────────────────────────────

  Future<void> reconnect() async {
    await _bleSubscription?.cancel();
    _apiPollingTimer?.cancel();
    _staleCheckTimer?.cancel();
    await _ble.disconnect();
    await init();
  }

  // ── Helpers ────────────────────────────────

  void _setStatus(ConnectionStatus s) {
    _connectionStatus = s;
    notifyListeners();
  }

  void _setDataState(DataState s) {
    _dataState = s;
    notifyListeners();
  }

  @override
  void dispose() {
    _bleSubscription?.cancel();
    _apiPollingTimer?.cancel();
    _staleCheckTimer?.cancel();
    _ble.dispose();
    super.dispose();
  }
}
