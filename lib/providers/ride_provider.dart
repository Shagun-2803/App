import 'package:flutter/foundation.dart';
import '../models/ride.dart';
import '../services/api_service.dart';

class RideProvider extends ChangeNotifier {
  final ApiService _api = ApiService();

  List<Ride> _rides   = [];
  bool       _loading = false;
  String?    _error;

  List<Ride>  get rides   => _rides;
  bool        get loading => _loading;
  String?     get error   => _error;
  RideStats   get stats   => RideStats.fromRides(_rides);

  /// Rides grouped for display (Today / Yesterday / This Week / Older)
  Map<String, List<Ride>> get grouped {
    final now       = DateTime.now();
    final today     = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final weekAgo   = today.subtract(const Duration(days: 7));

    final result = <String, List<Ride>>{};
    for (final ride in _rides) {
      final d = DateTime(ride.startTime.year, ride.startTime.month, ride.startTime.day);
      String group;
      if (!d.isBefore(today))           group = 'Today';
      else if (!d.isBefore(yesterday))  group = 'Yesterday';
      else if (!d.isBefore(weekAgo))    group = 'This Week';
      else                              group = 'Older';
      result.putIfAbsent(group, () => []).add(ride);
    }
    return result;
  }

  Ride? get bestRide {
    if (_rides.isEmpty) return null;
    return _rides.reduce((a, b) => a.distanceKm > b.distanceKm ? a : b);
  }

  Future<void> fetchRides() async {
    _loading = true;
    _error   = null;
    notifyListeners();
    try {
      // TODO: Connect to real FastAPI /rides endpoint
      _rides = await _api.fetchRides();
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// Used by DemoSeeder to populate fake rides for demo
  void setDemoRides(List<Ride> rides) {
    _rides = rides;
    notifyListeners();
  }
}