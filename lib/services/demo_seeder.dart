import 'package:latlong2/latlong.dart';
import '../models/alert.dart';
import '../models/ride.dart';
import '../models/geofence_zone.dart';
import '../providers/alert_provider.dart';
import '../providers/ride_provider.dart';
import '../providers/geofence_provider.dart';

/// ─────────────────────────────────────────────
///  DemoSeeder — fills all providers with
///  realistic fake data so the app looks fully
///  live during a demo without any hardware.
///
///  Call DemoSeeder.seed(...) once from main.dart
///  after providers are created.
///
///  TODO: Remove this once real API data flows in.
/// ─────────────────────────────────────────────
class DemoSeeder {
  static void seed({
    required AlertProvider    alerts,
    required RideProvider     rides,
    required GeofenceProvider geofence,
  }) {
    _seedAlerts(alerts);
    _seedRides(rides);
    _seedGeofence(geofence);
  }

  // ── Demo Alerts ────────────────────────────
  static void _seedAlerts(AlertProvider provider) {
    final now = DateTime.now();
    final demoAlerts = [
      VehicleAlert(
        id:          'alert_1',
        type:        AlertType.antiTheft,
        severity:    AlertSeverity.critical,
        title:       'Anti-Theft Triggered',
        description: 'Vehicle moved 4 km/h while locked near PCCOE Gate',
        timestamp:   now.subtract(const Duration(minutes: 12)),
        isRead:      false,
        metadata: {
          'Location':  'PCCOE Gate, Pune',
          'Speed':     '4 km/h',
          'Time':      '09:28 AM',
        },
      ),
      VehicleAlert(
        id:          'alert_2',
        type:        AlertType.lowBattery,
        severity:    AlertSeverity.warning,
        title:       'Low Battery Warning',
        description: 'Battery dropped to 18% — approximately 14 km range remaining',
        timestamp:   now.subtract(const Duration(hours: 1, minutes: 5)),
        isRead:      false,
      ),
      VehicleAlert(
        id:          'alert_3',
        type:        AlertType.overspeed,
        severity:    AlertSeverity.warning,
        title:       'Overspeed Detected',
        description: 'Vehicle reached 58 km/h, exceeding your 50 km/h limit',
        timestamp:   now.subtract(const Duration(hours: 2, minutes: 30)),
        isRead:      true,
      ),
      VehicleAlert(
        id:          'alert_4',
        type:        AlertType.geofenceBreach,
        severity:    AlertSeverity.critical,
        title:       'Geofence Breach',
        description: 'Vehicle left "College Zone" at 08:14 AM',
        timestamp:   now.subtract(const Duration(hours: 3)),
        isRead:      true,
        metadata: {
          'Zone':      'College Zone',
          'Direction': 'Exited',
          'Time':      '08:14 AM',
        },
      ),
      VehicleAlert(
        id:          'alert_5',
        type:        AlertType.connectionLost,
        severity:    AlertSeverity.warning,
        title:       'Connection Lost',
        description: 'BLE connection to ValorianEV_Unit01 was lost briefly',
        timestamp:   now.subtract(const Duration(days: 1, hours: 2)),
        isRead:      true,
      ),
    ];

    for (final a in demoAlerts) {
      provider.addAlert(a);
    }
  }

  // ── Demo Rides ─────────────────────────────
  static void _seedRides(RideProvider provider) {
    final now = DateTime.now();

    final demoRides = [
      // Today
      Ride(
        id:                 'ride_1',
        name:               'Morning Commute',
        startTime:          now.subtract(const Duration(hours: 3)),
        endTime:            now.subtract(const Duration(hours: 2, minutes: 15)),
        distanceKm:         8.4,
        topSpeedKmh:        47.0,
        avgSpeedKmh:        26.3,
        batteryStart:       88,
        batteryEnd:         74,
        estimatedEnergyKwh: 0.42,
        routePoints: [
          LatLng(18.6279, 73.7997),
          LatLng(18.6290, 73.8010),
          LatLng(18.6310, 73.8050),
        ],
      ),
      // Yesterday
      Ride(
        id:                 'ride_2',
        name:               'Evening Ride',
        startTime:          now.subtract(const Duration(days: 1, hours: 5)),
        endTime:            now.subtract(const Duration(days: 1, hours: 4)),
        distanceKm:         12.7,
        topSpeedKmh:        52.0,
        avgSpeedKmh:        32.1,
        batteryStart:       95,
        batteryEnd:         73,
        estimatedEnergyKwh: 0.64,
        routePoints: [
          LatLng(18.6279, 73.7997),
          LatLng(18.6250, 73.8020),
          LatLng(18.6220, 73.8060),
          LatLng(18.6200, 73.8100),
        ],
      ),
      // Yesterday
      Ride(
        id:                 'ride_3',
        name:               'Quick Errand',
        startTime:          now.subtract(const Duration(days: 1, hours: 9)),
        endTime:            now.subtract(const Duration(days: 1, hours: 8, minutes: 35)),
        distanceKm:         3.2,
        topSpeedKmh:        38.0,
        avgSpeedKmh:        21.5,
        batteryStart:       72,
        batteryEnd:         67,
        estimatedEnergyKwh: 0.16,
        routePoints: [
          LatLng(18.6279, 73.7997),
          LatLng(18.6295, 73.8015),
        ],
      ),
      // This week
      Ride(
        id:                 'ride_4',
        name:               'College Trip',
        startTime:          now.subtract(const Duration(days: 3, hours: 2)),
        endTime:            now.subtract(const Duration(days: 3, hours: 1, minutes: 10)),
        distanceKm:         18.9,
        topSpeedKmh:        55.0,
        avgSpeedKmh:        34.8,
        batteryStart:       100,
        batteryEnd:         68,
        estimatedEnergyKwh: 0.95,
        routePoints: [
          LatLng(18.6100, 73.7800),
          LatLng(18.6150, 73.7900),
          LatLng(18.6200, 73.7950),
          LatLng(18.6279, 73.7997),
        ],
      ),
    ];

    // Directly set rides via internal method
    // Since RideProvider._rides is private, we use a workaround
    provider.setDemoRides(demoRides);
  }

  // ── Demo Geofence Zones ────────────────────
  static void _seedGeofence(GeofenceProvider provider) {
    final demoZones = [
      GeofenceZone(
        id:            'zone_1',
        name:          'College Zone',
        center:        const LatLng(18.6279, 73.7997), // PCCOE
        radiusMeters:  300,
        isActive:      true,
        status:        ZoneStatus.safe,
      ),
      GeofenceZone(
        id:            'zone_2',
        name:          'Home Area',
        center:        const LatLng(18.6150, 73.7850),
        radiusMeters:  150,
        isActive:      true,
        status:        ZoneStatus.safe,
      ),
      GeofenceZone(
        id:            'zone_3',
        name:          'Parking Spot',
        center:        const LatLng(18.6270, 73.7980),
        radiusMeters:  50,
        isActive:      false,
        status:        ZoneStatus.inactive,
      ),
    ];

    provider.setDemoZones(demoZones);
  }
}