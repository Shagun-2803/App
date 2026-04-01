import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/constants.dart';
import '../models/vehicle_data.dart';
import '../models/alert.dart';
import '../models/ride.dart';
import '../models/geofence_zone.dart';

/// ─────────────────────────────────────────────
///  ApiService — all REST calls to FastAPI backend.
///
///  TODO HARDWARE CHECKLIST:
///  1. Set AppConstants.apiBaseUrl to your server URL
///  2. Ensure FastAPI is running and reachable
///  3. Match endpoint paths in AppConstants
///  4. Add auth headers if your API requires a token
/// ─────────────────────────────────────────────
class ApiService {
  final String _base = AppConstants.apiBaseUrl;

  // TODO: Add auth token header when authentication is implemented
  // e.g. 'Authorization': 'Bearer $token'
  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    // 'Authorization': 'Bearer TODO_ADD_AUTH_TOKEN',
  };

  /// Fetch latest vehicle status from backend.
  /// FastAPI should return the last telemetry packet stored in DB.
  Future<VehicleData> fetchVehicleStatus() async {
    final res = await http
        .get(Uri.parse('$_base${AppConstants.apiVehicleStatus}'),
             headers: _headers)
        .timeout(const Duration(seconds: AppConstants.apiTimeoutSeconds));

    if (res.statusCode == 200) {
      return VehicleData.fromApiJson(
          jsonDecode(res.body) as Map<String, dynamic>);
    }
    throw Exception('API error ${res.statusCode}: ${res.body}');
  }

  /// Send lock command via API (used when BLE is not available)
  Future<bool> sendLock() async {
    final res = await http
        .post(Uri.parse('$_base${AppConstants.apiLockCommand}'),
              headers: _headers)
        .timeout(const Duration(seconds: AppConstants.apiTimeoutSeconds));
    return res.statusCode == 200;
  }

  Future<bool> sendUnlock() async {
    final res = await http
        .post(Uri.parse('$_base${AppConstants.apiUnlockCommand}'),
              headers: _headers)
        .timeout(const Duration(seconds: AppConstants.apiTimeoutSeconds));
    return res.statusCode == 200;
  }

  /// Fetch all rides from backend, sorted by most recent first.
  Future<List<Ride>> fetchRides() async {
    final res = await http
        .get(Uri.parse('$_base${AppConstants.apiRideHistory}'),
             headers: _headers)
        .timeout(const Duration(seconds: AppConstants.apiTimeoutSeconds));
    if (res.statusCode == 200) {
      final list = jsonDecode(res.body) as List<dynamic>;
      return list.map((j) => Ride.fromJson(j as Map<String, dynamic>)).toList();
    }
    throw Exception('Failed to fetch rides: ${res.statusCode}');
  }

  /// Fetch all alerts, unread first.
  Future<List<VehicleAlert>> fetchAlerts() async {
    final res = await http
        .get(Uri.parse('$_base${AppConstants.apiAlerts}'),
             headers: _headers)
        .timeout(const Duration(seconds: AppConstants.apiTimeoutSeconds));
    if (res.statusCode == 200) {
      final list = jsonDecode(res.body) as List<dynamic>;
      return list
          .map((j) => VehicleAlert.fromJson(j as Map<String, dynamic>))
          .toList();
    }
    throw Exception('Failed to fetch alerts: ${res.statusCode}');
  }

  Future<void> markAlertRead(String alertId) async {
    await http.patch(
      Uri.parse('$_base${AppConstants.apiAlerts}/$alertId/read'),
      headers: _headers,
    );
  }

  Future<void> deleteAlert(String alertId) async {
    await http.delete(
      Uri.parse('$_base${AppConstants.apiAlerts}/$alertId'),
      headers: _headers,
    );
  }

  /// Fetch saved geofence zones.
  Future<List<GeofenceZone>> fetchZones() async {
    final res = await http
        .get(Uri.parse('$_base${AppConstants.apiGeofenceZones}'),
             headers: _headers)
        .timeout(const Duration(seconds: AppConstants.apiTimeoutSeconds));
    if (res.statusCode == 200) {
      final list = jsonDecode(res.body) as List<dynamic>;
      return list
          .map((j) => GeofenceZone.fromJson(j as Map<String, dynamic>))
          .toList();
    }
    throw Exception('Failed to fetch zones: ${res.statusCode}');
  }

  Future<GeofenceZone> createZone(GeofenceZone zone) async {
    final res = await http.post(
      Uri.parse('$_base${AppConstants.apiGeofenceZones}'),
      headers: _headers,
      body: jsonEncode(zone.toJson()),
    );
    if (res.statusCode == 201) {
      return GeofenceZone.fromJson(
          jsonDecode(res.body) as Map<String, dynamic>);
    }
    throw Exception('Failed to create zone: ${res.statusCode}');
  }

  Future<void> deleteZone(String zoneId) async {
    await http.delete(
      Uri.parse('$_base${AppConstants.apiGeofenceZones}/$zoneId'),
      headers: _headers,
    );
  }

  Future<void> updateZoneActive(String zoneId, bool isActive) async {
    await http.patch(
      Uri.parse('$_base${AppConstants.apiGeofenceZones}/$zoneId'),
      headers: _headers,
      body: jsonEncode({'is_active': isActive}),
    );
  }
}
