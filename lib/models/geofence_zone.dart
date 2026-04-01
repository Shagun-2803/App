import 'package:latlong2/latlong.dart';

enum ZoneStatus { safe, breached, inactive }

class GeofenceZone {
  final String id;
  final String name;
  final LatLng center;
  final double radiusMeters;
  final bool isActive;
  final ZoneStatus status;
  final List<ZoneBreach> breachHistory;

  const GeofenceZone({
    required this.id,
    required this.name,
    required this.center,
    required this.radiusMeters,
    required this.isActive,
    required this.status,
    this.breachHistory = const [],
  });

  /// TODO: Parse from FastAPI geofence endpoint
  factory GeofenceZone.fromJson(Map<String, dynamic> json) {
    return GeofenceZone(
      id:            json['id'] as String,
      name:          json['name'] as String,
      center: LatLng(
        (json['lat'] as num).toDouble(),
        (json['lon'] as num).toDouble(),
      ),
      radiusMeters:  (json['radius_m'] as num).toDouble(),
      isActive:      json['is_active'] as bool,
      status:        _statusFromString(json['status'] as String),
      breachHistory: (json['breach_history'] as List<dynamic>?)
          ?.map((b) => ZoneBreach.fromJson(b as Map<String, dynamic>))
          .toList() ?? [],
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id, 'name': name,
    'lat': center.latitude, 'lon': center.longitude,
    'radius_m': radiusMeters, 'is_active': isActive,
    'status': status.name,
  };

  GeofenceZone copyWith({bool? isActive, ZoneStatus? status}) => GeofenceZone(
    id: id, name: name, center: center,
    radiusMeters: radiusMeters,
    isActive: isActive ?? this.isActive,
    status:   status   ?? this.status,
    breachHistory: breachHistory,
  );

  /// Check if a GPS point is inside this zone
  bool containsPoint(LatLng point) {
    const distance = Distance();
    return distance.as(LengthUnit.Meter, center, point) <= radiusMeters;
  }

  static ZoneStatus _statusFromString(String s) {
    switch (s) {
      case 'breached': return ZoneStatus.breached;
      case 'inactive': return ZoneStatus.inactive;
      default:         return ZoneStatus.safe;
    }
  }
}

class ZoneBreach {
  final String description;
  final DateTime timestamp;

  const ZoneBreach({required this.description, required this.timestamp});

  factory ZoneBreach.fromJson(Map<String, dynamic> json) => ZoneBreach(
    description: json['desc'] as String,
    timestamp:   DateTime.parse(json['ts'] as String),
  );
}
