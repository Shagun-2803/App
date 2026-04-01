import 'dart:async';
import 'dart:math';
import 'package:latlong2/latlong.dart';
import '../models/vehicle_data.dart';

/// ─────────────────────────────────────────────
///  DemoDataService — simulates live ESP32 data
///  so the app looks fully alive during demos
///  without needing real hardware.
///
///  TODO: Remove or disable this once ESP32 is
///  sending real BLE data. In VehicleProvider,
///  set useDemoMode = false.
/// ─────────────────────────────────────────────
class DemoDataService {
  final _controller = StreamController<VehicleData>.broadcast();
  Stream<VehicleData> get dataStream => _controller.stream;

  Timer? _timer;
  final _rng = Random();

  // Simulated vehicle state
  double  _speed       = 0;
  int     _battery     = 81;
  double  _motorTemp   = 36.5;
  bool    _isLocked    = false;
  double  _lat         = 18.6279; // PCCOE, Pune
  double  _lon         = 73.7997;
  int     _tick        = 0;

  void start() {
    _timer?.cancel();
    // Send update every 1 second — same as real ESP32 BLE interval
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick_());
  }

  void stop() {
    _timer?.cancel();
    _controller.close();
  }

  /// Simulate realistic EV telemetry changes every second
  void _tick_() {
    _tick++;

    // Speed: oscillates like real riding (0–55 km/h)
    // Cycles through: idle → accelerate → cruise → brake → idle
    final phase = (_tick % 60) / 60.0; // 60s cycle
    if (phase < 0.1) {
      _speed = 0; // stopped
    } else if (phase < 0.3) {
      _speed = (_speed + 2 + _rng.nextDouble()).clamp(0, 42); // accelerating
    } else if (phase < 0.6) {
      _speed = 38 + _rng.nextDouble() * 8 - 4; // cruising ~38 km/h ± noise
    } else if (phase < 0.8) {
      _speed = (_speed - 3 - _rng.nextDouble()).clamp(0, 60); // braking
    } else {
      _speed = _rng.nextDouble() * 5; // crawling / stopped
    }
    _speed = _speed.clamp(0, 55);

    // Battery: drains slowly when moving, charges when stopped (demo)
    if (_speed > 5) {
      _battery = (_battery - 0.01).clamp(5, 100).round();
    }

    // Motor temp: rises with speed, cools when stopped
    if (_speed > 20) {
      _motorTemp = (_motorTemp + 0.05 + _rng.nextDouble() * 0.03)
          .clamp(35, 85);
    } else {
      _motorTemp = (_motorTemp - 0.02).clamp(35, 85);
    }

    // GPS: slowly moves along a route near PCCOE
    if (_speed > 2) {
      _lat += 0.00003 * (_rng.nextDouble() - 0.3);
      _lon += 0.00004 * (_rng.nextDouble() + 0.1);
    }

    _controller.add(VehicleData(
      speedKmh:         double.parse(_speed.toStringAsFixed(1)),
      batteryPercent:   _battery,
      gpsPosition:      LatLng(_lat, _lon),
      isLocked:         _isLocked,
      motorTempCelsius: double.parse(_motorTemp.toStringAsFixed(1)),
      timestamp:        DateTime.now(),
    ));
  }

  /// Allow lock/unlock from Control screen even in demo mode
  void setLocked(bool locked) {
    _isLocked = locked;
  }

  /// Set battery manually for demo purposes
  void setBattery(int percent) {
    _battery = percent.clamp(0, 100);
  }
}
