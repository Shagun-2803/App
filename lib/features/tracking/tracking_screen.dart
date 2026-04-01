import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../models/vehicle_data.dart';
import '../../providers/vehicle_provider.dart';
import '../../providers/theme_provider.dart';

// Default map center (PCCOE, Pune) — until GPS lock
const LatLng _defaultCenter = LatLng(18.6279, 73.7997);

class TrackingScreen extends StatefulWidget {
  const TrackingScreen({super.key});

  @override
  State<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends State<TrackingScreen> {
  final MapController _mapController = MapController();
  bool _userPanned = false; // true = user moved map, disable auto-recenter

  @override
  Widget build(BuildContext context) {
    final vehicle = context.watch<VehicleProvider>();
    final isDark  = context.watch<ThemeProvider>().isDark;
    final data    = vehicle.data;
    final isStale = vehicle.dataState == DataState.stale;

    final pos = data?.gpsPosition ?? _defaultCenter;

    // Auto-recenter map when new GPS data arrives (unless user panned)
    if (!_userPanned && data?.gpsPosition != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _mapController.move(pos, _mapController.camera.zoom);
      });
    }

    final mapTileUrl = isDark
        // TODO: Replace with self-hosted tiles or premium tiles for production
        ? 'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png'
        : 'https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}{r}.png';

    return Scaffold(
      body: Stack(
        children: [
          // ── Full-screen map ──────────────────
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: pos,
              initialZoom: 16,
              onMapEvent: (event) {
                if (event is MapEventMoveEnd) {
                  setState(() => _userPanned = true);
                }
              },
            ),
            children: [
              TileLayer(
                urlTemplate: mapTileUrl,
                subdomains: const ['a', 'b', 'c'],
                userAgentPackageName: 'com.teamvalorian.ev',
              ),
              // Route trail polyline
              if (vehicle.routeTrail.length > 1)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: vehicle.routeTrail.map((p) => p.position).toList(),
                      strokeWidth: 3,
                      color: AppColors.cyan.withOpacity(isStale ? 0.3 : 0.8),
                    ),
                  ],
                ),
              // Vehicle marker
              MarkerLayer(
                markers: [
                  Marker(
                    point: pos,
                    width: 36, height: 36,
                    child: _VehicleMarker(isStale: isStale, isDark: isDark),
                  ),
                ],
              ),
            ],
          ),

          // ── Top bar ────────────────────────
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                children: [
                  // Back button
                  _MapBtn(
                    child: const Icon(Icons.arrow_back_ios_new,
                        size: 16, color: Colors.white),
                    isDark: isDark,
                    onTap: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 10),
                  // Title chip
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: (isDark ? AppColors.darkCard : Colors.white)
                          .withOpacity(0.9),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isDark
                            ? AppColors.darkBorder
                            : AppColors.lightBorder),
                    ),
                    child: Text(
                      '🗺️  LIVE TRACKING',
                      style: GoogleFonts.orbitron(
                        fontSize: 12, fontWeight: FontWeight.w700,
                        color: isDark
                            ? AppColors.darkText : AppColors.lightText,
                        letterSpacing: 0.12),
                    ),
                  ),
                  const Spacer(),
                  // Connection dot
                  Container(
                    width: 10, height: 10,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isStale
                          ? AppColors.orange
                          : vehicle.isConnected
                              ? AppColors.green
                              : AppColors.red,
                      boxShadow: [BoxShadow(
                        color: (isStale ? AppColors.orange : AppColors.green)
                            .withOpacity(0.5),
                        blurRadius: 6)],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Right side controls ────────────
          Positioned(
            right: 14,
            top: 0, bottom: 0,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _MapBtn(
                    isDark: isDark,
                    onTap: () => _mapController.move(
                      _mapController.camera.center,
                      _mapController.camera.zoom + 1,
                    ),
                    child: const Text('+',
                        style: TextStyle(
                            fontSize: 20, color: Colors.white,
                            fontWeight: FontWeight.w300)),
                  ),
                  const SizedBox(height: 8),
                  _MapBtn(
                    isDark: isDark,
                    onTap: () => _mapController.move(
                      _mapController.camera.center,
                      _mapController.camera.zoom - 1,
                    ),
                    child: const Text('−',
                        style: TextStyle(
                            fontSize: 20, color: Colors.white,
                            fontWeight: FontWeight.w300)),
                  ),
                  const SizedBox(height: 10),
                  // Recenter circular button
                  GestureDetector(
                    onTap: () {
                      setState(() => _userPanned = false);
                      _mapController.move(pos, 16);
                    },
                    child: Container(
                      width: 46, height: 46,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isDark ? AppColors.cyan : AppColors.lightAccent,
                        boxShadow: [BoxShadow(
                          color: AppColors.cyan.withOpacity(0.4),
                          blurRadius: 12)],
                      ),
                      child: const Center(
                        child: Text('◎',
                          style: TextStyle(
                            fontSize: 20, color: Colors.black)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Stale data warning banner ───────
          if (isStale)
            Positioned(
              top: 100, left: 14, right: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.orange.withOpacity(0.12),
                  border: Border.all(color: AppColors.orange.withOpacity(0.3)),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Text('⚠️', style: TextStyle(fontSize: 16)),
                    const SizedBox(width: 8),
                    Text(
                      'GPS data is stale',
                      style: GoogleFonts.rajdhani(
                        fontSize: 13, color: AppColors.orange,
                        fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),

          // ── Lock status chip (bottom left) ──
          if (vehicle.data != null)
            Positioned(
              left: 14, bottom: 90,
              child: _LockChip(
                isLocked: vehicle.data!.isLocked,
                isDark: isDark,
              ),
            ),

          // ── Coordinates chip (bottom right) ─
          Positioned(
            right: 14, bottom: 90,
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: (isDark ? AppColors.darkCard : Colors.white)
                    .withOpacity(0.9),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isDark
                      ? AppColors.darkBorder : AppColors.lightBorder),
              ),
              child: Text(
                '${pos.latitude.toStringAsFixed(4)}°N\n'
                '${pos.longitude.toStringAsFixed(4)}°E',
                textAlign: TextAlign.right,
                style: GoogleFonts.orbitron(
                  fontSize: 9,
                  color: isDark ? AppColors.darkDim : AppColors.lightDim),
              ),
            ),
          ),

          // ── Bottom stats strip ──────────────
          Positioned(
            bottom: 0, left: 0, right: 0,
            child: _StatsStrip(vehicle: vehicle, isDark: isDark),
          ),
        ],
      ),
    );
  }
}

// ── Supporting widgets ──────────────────────────

class _MapBtn extends StatelessWidget {
  final Widget child;
  final bool isDark;
  final VoidCallback onTap;

  const _MapBtn({
    required this.child,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 40, height: 40,
      decoration: BoxDecoration(
        color: (isDark ? AppColors.darkCard : Colors.white).withOpacity(0.9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
      ),
      child: Center(child: child),
    ),
  );
}

class _VehicleMarker extends StatefulWidget {
  final bool isStale, isDark;
  const _VehicleMarker({required this.isStale, required this.isDark});

  @override
  State<_VehicleMarker> createState() => _VehicleMarkerState();
}

class _VehicleMarkerState extends State<_VehicleMarker>
    with SingleTickerProviderStateMixin {
  late AnimationController _c;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1200))
      ..repeat(reverse: true);
    _scale = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _c, curve: Curves.easeInOut));
  }

  @override
  void dispose() { _c.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final color = widget.isStale
        ? AppColors.orange
        : (widget.isDark ? AppColors.cyan : AppColors.lightAccent);
    return AnimatedBuilder(
      animation: _scale,
      builder: (_, __) => Transform.scale(
        scale: _scale.value,
        child: Opacity(
          opacity: widget.isStale ? 0.4 : 1.0,
          child: Container(
            width: 32, height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.5), blurRadius: 10)],
            ),
            child: const Center(
              child: Text('⚡',
                style: TextStyle(fontSize: 16)),
            ),
          ),
        ),
      ),
    );
  }
}

class _LockChip extends StatelessWidget {
  final bool isLocked, isDark;
  const _LockChip({required this.isLocked, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final color = isLocked ? AppColors.red : AppColors.green;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        isLocked ? '🔒 LOCKED' : '🔓 UNLOCKED',
        style: GoogleFonts.orbitron(
          fontSize: 10, color: color,
          fontWeight: FontWeight.w700, letterSpacing: 0.1),
      ),
    );
  }
}

class _StatsStrip extends StatelessWidget {
  final VehicleProvider vehicle;
  final bool isDark;
  const _StatsStrip({required this.vehicle, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final data    = vehicle.data;
    final isStale = vehicle.dataState == DataState.stale;

    return Opacity(
      opacity: isStale ? 0.45 : 1.0,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 28),
        decoration: BoxDecoration(
          color: (isDark ? AppColors.darkCard : Colors.white).withOpacity(0.95),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          border: Border(
            top: BorderSide(
              color: isDark ? AppColors.darkBorder : AppColors.lightBorder)),
        ),
        child: Row(
          children: [
            _StatBox(
              label: 'Speed',
              value: '${data?.speedKmh.toStringAsFixed(0) ?? '--'}',
              unit:  'km/h',
              isDark: isDark,
            ),
            _StatBox(
              label: 'Battery',
              value: '${data?.batteryPercent ?? '--'}',
              unit:  '%',
              isDark: isDark,
              showBar: true,
              barValue: (data?.batteryPercent ?? 0) / 100,
              barColor: data != null
                  ? AppColors.batteryColor(data.batteryPercent)
                  : AppColors.cyan,
            ),
            _StatBox(
              label: 'Distance',
              // TODO: Compute actual distance from routeTrail
              value: vehicle.routeTrail.length > 1
                  ? _trailDistance(vehicle).toStringAsFixed(1)
                  : '--',
              unit:  'km',
              isDark: isDark,
            ),
          ],
        ),
      ),
    );
  }

  double _trailDistance(VehicleProvider v) {
    const d = Distance();
    double total = 0;
    for (int i = 1; i < v.routeTrail.length; i++) {
      total += d.as(LengthUnit.Kilometer,
          v.routeTrail[i - 1].position,
          v.routeTrail[i].position);
    }
    return total;
  }
}

class _StatBox extends StatelessWidget {
  final String label, value, unit;
  final bool isDark;
  final bool showBar;
  final double barValue;
  final Color barColor;

  const _StatBox({
    required this.label,
    required this.value,
    required this.unit,
    required this.isDark,
    this.showBar = false,
    this.barValue = 0,
    this.barColor = AppColors.cyan,
  });

  @override
  Widget build(BuildContext context) {
    final card   = isDark ? AppColors.darkSurface : AppColors.lightBg;
    final border = isDark ? AppColors.darkBorder   : AppColors.lightBorder;
    final text   = isDark ? AppColors.darkText      : AppColors.lightText;
    final dim    = isDark ? AppColors.darkDim       : AppColors.lightDim;

    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
              style: GoogleFonts.rajdhani(
                fontSize: 10, color: dim, letterSpacing: 0.1)),
            const SizedBox(height: 2),
            RichText(
              text: TextSpan(
                text: value,
                style: GoogleFonts.orbitron(
                  fontSize: 15, fontWeight: FontWeight.w700, color: text),
                children: [
                  TextSpan(
                    text: ' $unit',
                    style: GoogleFonts.rajdhani(
                      fontSize: 10, color: dim)),
                ],
              ),
            ),
            if (showBar) ...[
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: LinearProgressIndicator(
                  value: barValue,
                  backgroundColor: Colors.white.withOpacity(0.06),
                  valueColor: AlwaysStoppedAnimation(barColor),
                  minHeight: 3,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
