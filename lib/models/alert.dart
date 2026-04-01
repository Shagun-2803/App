/// Types of alerts the system can generate
enum AlertType {
  antiTheft,
  geofenceBreach,
  lowBattery,
  overspeed,
  connectionLost,
}

/// Severity determines popup behaviour:
/// critical  → full screen takeover
/// warning   → slide-in banner
/// info      → silent, just added to list
enum AlertSeverity { critical, warning, info }

class VehicleAlert {
  final String id;
  final AlertType type;
  final AlertSeverity severity;
  final String title;
  final String description;
  final DateTime timestamp;
  final bool isRead;
  final Map<String, dynamic>? metadata; // extra data e.g. location, speed

  const VehicleAlert({
    required this.id,
    required this.type,
    required this.severity,
    required this.title,
    required this.description,
    required this.timestamp,
    this.isRead = false,
    this.metadata,
  });

  /// TODO: Parse from FastAPI alert payload
  /// FastAPI should send: {"id":"abc","type":"anti_theft","severity":"critical",
  ///   "title":"Anti-Theft Triggered","desc":"...","ts":"2024-03-04T09:38:00Z","meta":{...}}
  factory VehicleAlert.fromJson(Map<String, dynamic> json) {
    return VehicleAlert(
      id:          json['id'] as String,
      type:        _typeFromString(json['type'] as String),
      severity:    _severityFromString(json['severity'] as String),
      title:       json['title'] as String,
      description: json['desc'] as String,
      timestamp:   DateTime.parse(json['ts'] as String),
      isRead:      (json['is_read'] as bool?) ?? false,
      metadata:    json['meta'] as Map<String, dynamic>?,
    );
  }

  VehicleAlert copyWith({bool? isRead}) => VehicleAlert(
    id: id, type: type, severity: severity,
    title: title, description: description,
    timestamp: timestamp, metadata: metadata,
    isRead: isRead ?? this.isRead,
  );

  static AlertType _typeFromString(String s) {
    switch (s) {
      case 'anti_theft':       return AlertType.antiTheft;
      case 'geofence_breach':  return AlertType.geofenceBreach;
      case 'low_battery':      return AlertType.lowBattery;
      case 'overspeed':        return AlertType.overspeed;
      case 'connection_lost':  return AlertType.connectionLost;
      default:                 return AlertType.connectionLost;
    }
  }

  static AlertSeverity _severityFromString(String s) {
    switch (s) {
      case 'critical': return AlertSeverity.critical;
      case 'warning':  return AlertSeverity.warning;
      default:         return AlertSeverity.info;
    }
  }
}
