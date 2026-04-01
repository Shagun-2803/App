import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import '../models/geofence_zone.dart';
import '../services/api_service.dart';

class GeofenceProvider extends ChangeNotifier {
  final ApiService _api = ApiService();

  List<GeofenceZone> _zones   = [];
  bool               _loading = false;
  String?            _error;

  List<GeofenceZone> get zones   => _zones;
  bool               get loading => _loading;
  String?            get error   => _error;

  Future<void> fetchZones() async {
    _loading = true;
    _error   = null;
    notifyListeners();
    try {
      // TODO: Fetch from FastAPI /geofence/zones
      _zones = await _api.fetchZones();
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// Used by DemoSeeder to populate fake zones for demo
  void setDemoZones(List<GeofenceZone> zones) {
    _zones = zones;
    notifyListeners();
  }

  Future<void> addZone(GeofenceZone zone) async {
    try {
      final created = await _api.createZone(zone);
      _zones.add(created);
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<void> toggleZone(String id) async {
    final idx = _zones.indexWhere((z) => z.id == id);
    if (idx == -1) return;
    final updated = _zones[idx].copyWith(
      isActive: !_zones[idx].isActive,
      status: !_zones[idx].isActive ? ZoneStatus.safe : ZoneStatus.inactive,
    );
    _zones[idx] = updated;
    notifyListeners();
    await _api.updateZoneActive(id, updated.isActive);
  }

  Future<void> deleteZone(String id) async {
    _zones.removeWhere((z) => z.id == id);
    notifyListeners();
    await _api.deleteZone(id);
  }

  /// Check vehicle position against all active zones.
  /// Called every time a new GPS point arrives in VehicleProvider.
  /// TODO: This can also be done server-side in FastAPI for reliability.
  void checkPosition(LatLng position) {
    bool anyChanged = false;
    for (int i = 0; i < _zones.length; i++) {
      final zone = _zones[i];
      if (!zone.isActive) continue;
      final inside = zone.containsPoint(position);
      final newStatus = inside ? ZoneStatus.safe : ZoneStatus.breached;
      if (zone.status != newStatus) {
        _zones[i] = zone.copyWith(status: newStatus);
        anyChanged = true;
        // TODO: Trigger local alert if breached
        // AlertProvider().addAlert(...)
      }
    }
    if (anyChanged) notifyListeners();
  }
}