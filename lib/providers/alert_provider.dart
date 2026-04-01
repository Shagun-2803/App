import 'package:flutter/foundation.dart';
import '../models/alert.dart';
import '../services/api_service.dart';

class AlertProvider extends ChangeNotifier {
  final ApiService _api = ApiService();

  List<VehicleAlert> _alerts = [];
  bool _loading = false;
  String? _error;

  List<VehicleAlert> get alerts     => _alerts;
  bool               get loading    => _loading;
  String?            get error      => _error;
  int                get unreadCount =>
      _alerts.where((a) => !a.isRead).length;
  List<VehicleAlert> get unread     =>
      _alerts.where((a) => !a.isRead).toList();

  /// Called on app start and when Alerts screen opens
  Future<void> fetchAlerts() async {
    _loading = true;
    _error   = null;
    notifyListeners();
    try {
      // TODO: Connect to real API — returns alerts from FastAPI
      _alerts = await _api.fetchAlerts();
    } catch (e) {
      _error = e.toString();
      // Keep any existing alerts visible even if refresh fails
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// Called when ESP32 or FastAPI pushes a new alert in real time.
  /// In production: called from NotificationService when FCM arrives.
  void addAlert(VehicleAlert alert) {
    _alerts.insert(0, alert);
    notifyListeners();
  }

  Future<void> markRead(String id) async {
    final idx = _alerts.indexWhere((a) => a.id == id);
    if (idx == -1) return;
    _alerts[idx] = _alerts[idx].copyWith(isRead: true);
    notifyListeners();
    // TODO: Sync with backend
    await _api.markAlertRead(id);
  }

  Future<void> markAllRead() async {
    _alerts = _alerts.map((a) => a.copyWith(isRead: true)).toList();
    notifyListeners();
    // TODO: Sync with backend — POST /alerts/read-all
    for (final a in _alerts) {
      await _api.markAlertRead(a.id);
    }
  }

  Future<void> deleteAlert(String id) async {
    _alerts.removeWhere((a) => a.id == id);
    notifyListeners();
    await _api.deleteAlert(id);
  }
}
