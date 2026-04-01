import 'package:latlong2/latlong.dart';

class Ride {
  final String id;
  final String name;
  final DateTime startTime;
  final DateTime endTime;
  final double distanceKm;
  final double topSpeedKmh;
  final double avgSpeedKmh;
  final int batteryStart;
  final int batteryEnd;
  final double estimatedEnergyKwh;
  final List<LatLng> routePoints;

  const Ride({
    required this.id,
    required this.name,
    required this.startTime,
    required this.endTime,
    required this.distanceKm,
    required this.topSpeedKmh,
    required this.avgSpeedKmh,
    required this.batteryStart,
    required this.batteryEnd,
    required this.estimatedEnergyKwh,
    required this.routePoints,
  });

  Duration get duration => endTime.difference(startTime);
  int get batteryUsed   => batteryStart - batteryEnd;

  /// TODO: Parse from FastAPI rides endpoint response
  factory Ride.fromJson(Map<String, dynamic> json) {
    final pts = (json['route'] as List<dynamic>?)
        ?.map((p) => LatLng(
              (p['lat'] as num).toDouble(),
              (p['lon'] as num).toDouble(),
            ))
        .toList() ?? [];
    return Ride(
      id:                   json['id'] as String,
      name:                 json['name'] as String,
      startTime:            DateTime.parse(json['start_time'] as String),
      endTime:              DateTime.parse(json['end_time'] as String),
      distanceKm:           (json['distance_km'] as num).toDouble(),
      topSpeedKmh:          (json['top_speed'] as num).toDouble(),
      avgSpeedKmh:          (json['avg_speed'] as num).toDouble(),
      batteryStart:         json['battery_start'] as int,
      batteryEnd:           json['battery_end'] as int,
      estimatedEnergyKwh:   (json['energy_kwh'] as num).toDouble(),
      routePoints:          pts,
    );
  }
}

class RideStats {
  final double totalDistanceKm;
  final int totalRides;
  final double avgSpeedKmh;

  const RideStats({
    required this.totalDistanceKm,
    required this.totalRides,
    required this.avgSpeedKmh,
  });

  factory RideStats.fromRides(List<Ride> rides) {
    if (rides.isEmpty) {
      return const RideStats(totalDistanceKm: 0, totalRides: 0, avgSpeedKmh: 0);
    }
    final total = rides.fold(0.0, (s, r) => s + r.distanceKm);
    final avg   = rides.fold(0.0, (s, r) => s + r.avgSpeedKmh) / rides.length;
    return RideStats(
      totalDistanceKm: total,
      totalRides: rides.length,
      avgSpeedKmh: avg,
    );
  }
}
