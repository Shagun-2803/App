import 'package:latlong2/latlong.dart';

/// Connection source — where is data coming from?
enum ConnectionStatus {
  ble,         // directly over BLE from ESP32
  api,         // remotely via FastAPI backend
  scanning,    // actively scanning for BLE device
  connecting,  // BLE device found, handshaking
  offline,     // no connection at all
}

/// The state of vehicle data in the app
enum DataState {
  neverConnected, // first launch, no data ever received
  loading,        // connected but waiting for first packet
  loaded,         // live data received within stale threshold
  stale,          // data received but older than threshold
  error,          // last operation failed
}

/// Full snapshot of vehicle telemetry from ESP32
class VehicleData {
  final double speedKmh;
  final int batteryPercent;
  final LatLng? gpsPosition;
  final bool isLocked;
  final double motorTempCelsius;
  final DateTime timestamp;

  const VehicleData({
    required this.speedKmh,
    required this.batteryPercent,
    this.gpsPosition,
    required this.isLocked,
    required this.motorTempCelsius,
    required this.timestamp,
  });

  /// Parse from BLE JSON payload sent by ESP32.
  /// TODO: Adjust key names to match your ESP32 firmware output.
  /// ESP32 should send: {"spd":42.0,"bat":81,"lat":18.627,"lon":73.799,"lk":false,"tmp":38.0,"ts":1709123456}
  factory VehicleData.fromBleJson(Map<String, dynamic> json) {
    return VehicleData(
      speedKmh:         (json['spd'] as num).toDouble(),
      batteryPercent:   json['bat'] as int,
      gpsPosition: (json['lat'] != null && json['lon'] != null)
          ? LatLng(
              (json['lat'] as num).toDouble(),
              (json['lon'] as num).toDouble(),
            )
          : null,
      isLocked:         json['lk'] as bool,
      motorTempCelsius: (json['tmp'] as num).toDouble(),
      timestamp: json['ts'] != null
          ? DateTime.fromMillisecondsSinceEpoch((json['ts'] as int) * 1000)
          : DateTime.now(),
    );
  }

  /// Parse from FastAPI REST response.
  /// TODO: Adjust to match your FastAPI response schema.
  factory VehicleData.fromApiJson(Map<String, dynamic> json) {
    return VehicleData(
      speedKmh:         (json['speed_kmh'] as num).toDouble(),
      batteryPercent:   json['battery_percent'] as int,
      gpsPosition: (json['latitude'] != null && json['longitude'] != null)
          ? LatLng(
              (json['latitude'] as num).toDouble(),
              (json['longitude'] as num).toDouble(),
            )
          : null,
      isLocked:         json['is_locked'] as bool,
      motorTempCelsius: (json['motor_temp'] as num).toDouble(),
      timestamp: DateTime.parse(json['timestamp'] as String),
    );
  }

  VehicleData copyWith({
    double? speedKmh,
    int? batteryPercent,
    LatLng? gpsPosition,
    bool? isLocked,
    double? motorTempCelsius,
    DateTime? timestamp,
  }) {
    return VehicleData(
      speedKmh:         speedKmh         ?? this.speedKmh,
      batteryPercent:   batteryPercent   ?? this.batteryPercent,
      gpsPosition:      gpsPosition      ?? this.gpsPosition,
      isLocked:         isLocked         ?? this.isLocked,
      motorTempCelsius: motorTempCelsius ?? this.motorTempCelsius,
      timestamp:        timestamp        ?? this.timestamp,
    );
  }
}

/// A single GPS point in a ride's route trail
class RoutePoint {
  final LatLng position;
  final DateTime time;
  final double speedKmh;

  const RoutePoint({
    required this.position,
    required this.time,
    required this.speedKmh,
  });
}
