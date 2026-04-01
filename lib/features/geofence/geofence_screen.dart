import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../models/geofence_zone.dart';
import '../../providers/geofence_provider.dart';
import '../../providers/theme_provider.dart';
import '../../providers/vehicle_provider.dart';

const LatLng _defaultCenter = LatLng(18.6279, 73.7997);

class GeofenceScreen extends StatefulWidget {
  const GeofenceScreen({super.key});

  @override
  State<GeofenceScreen> createState() => _GeofenceScreenState();
}

class _GeofenceScreenState extends State<GeofenceScreen> {
  @override
  void initState() {
    super.initState();
    // Load zones from API on open
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<GeofenceProvider>().fetchZones();
    });
  }

  @override
  Widget build(BuildContext context) {
    final geo     = context.watch<GeofenceProvider>();
    final vehicle = context.watch<VehicleProvider>();
    final isDark  = context.watch<ThemeProvider>().isDark;

    final bg     = isDark ? AppColors.darkBg     : AppColors.lightBg;
    final text   = isDark ? AppColors.darkText    : AppColors.lightText;
    final accent = isDark ? AppColors.cyan        : AppColors.lightAccent;

    final vehiclePos = vehicle.data?.gpsPosition ?? _defaultCenter;

    return Scaffold(
      backgroundColor: bg,
      body: Column(children: [
        // Top bar
        SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Row(children: [
              _BackBtn(isDark: isDark),
              const SizedBox(width: 12),
              Text('GEOFENCE', style: GoogleFonts.orbitron(
                fontSize: 14, fontWeight: FontWeight.w700,
                color: text, letterSpacing: 0.18)),
              const Spacer(),
              // Add zone button
              GestureDetector(
                onTap: () => _showAddZoneSheet(context, isDark),
                child: Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accent,
                    boxShadow: [BoxShadow(
                      color: accent.withOpacity(0.4), blurRadius: 12)],
                  ),
                  child: const Center(child: Text('+',
                    style: TextStyle(
                      fontSize: 22, color: Colors.black,
                      fontWeight: FontWeight.w700))),
                ),
              ),
            ]),
          ),
        ),

        // Map
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SizedBox(
              height: 220,
              child: FlutterMap(
                options: MapOptions(
                  initialCenter: vehiclePos,
                  initialZoom: 15,
                ),
                children: [
                  TileLayer(
                    urlTemplate: isDark
                        ? 'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png'
                        : 'https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}{r}.png',
                    subdomains: const ['a', 'b', 'c'],
                    userAgentPackageName: 'com.teamvalorian.ev',
                  ),
                  // Draw geofence circles
                  CircleLayer(
                    circles: geo.zones.map((z) => CircleMarker(
                      point: z.center,
                      radius: z.radiusMeters,
                      useRadiusInMeter: true,
                      color: _zoneColor(z.status).withOpacity(0.1),
                      borderColor: _zoneColor(z.status).withOpacity(0.5),
                      borderStrokeWidth: 2,
                    )).toList(),
                  ),
                  // Vehicle marker
                  MarkerLayer(markers: [
                    Marker(
                      point: vehiclePos,
                      width: 30, height: 30,
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: accent,
                          boxShadow: [BoxShadow(
                            color: accent.withOpacity(0.5), blurRadius: 8)],
                        ),
                        child: const Center(child: Text('⚡',
                          style: TextStyle(fontSize: 14))),
                      ),
                    ),
                  ]),
                ],
              ),
            ),
          ),
        ),

        // Zone list
        Expanded(
          child: geo.loading
              ? const Center(child: CircularProgressIndicator())
              : geo.zones.isEmpty
                  ? _EmptyZones(isDark: isDark)
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 30),
                      itemCount: geo.zones.length,
                      itemBuilder: (ctx, i) => _ZoneCard(
                        zone: geo.zones[i],
                        isDark: isDark,
                        onToggle: () => geo.toggleZone(geo.zones[i].id),
                        onDelete: () => geo.deleteZone(geo.zones[i].id),
                      ),
                    ),
        ),
      ]),
    );
  }

  Color _zoneColor(ZoneStatus s) {
    switch (s) {
      case ZoneStatus.safe:     return AppColors.green;
      case ZoneStatus.breached: return AppColors.red;
      case ZoneStatus.inactive: return Colors.white;
    }
  }

  void _showAddZoneSheet(BuildContext context, bool isDark) {
    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _AddZoneSheet(isDark: isDark),
    );
  }
}

class _ZoneCard extends StatelessWidget {
  final GeofenceZone zone;
  final bool isDark;
  final VoidCallback onToggle, onDelete;

  const _ZoneCard({
    required this.zone,
    required this.isDark,
    required this.onToggle,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final card   = isDark ? AppColors.darkCard   : AppColors.lightCard;
    final border = isDark ? AppColors.darkBorder  : AppColors.lightBorder;
    final text   = isDark ? AppColors.darkText     : AppColors.lightText;
    final dim    = isDark ? AppColors.darkDim      : AppColors.lightDim;
    final accent = isDark ? AppColors.cyan         : AppColors.lightAccent;

    final statusColor = zone.status == ZoneStatus.safe
        ? AppColors.green
        : zone.status == ZoneStatus.breached
            ? AppColors.red
            : Colors.white.withOpacity(0.3);
    final statusLabel = zone.status.name.toUpperCase();

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: zone.status == ZoneStatus.breached
              ? AppColors.red.withOpacity(0.25) : border),
      ),
      child: Column(children: [
        // Header
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
          child: Row(children: [
            Container(width: 10, height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle, color: statusColor,
                boxShadow: [BoxShadow(
                  color: statusColor.withOpacity(0.5), blurRadius: 6)]),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(zone.name, style: GoogleFonts.rajdhani(
                  fontSize: 14, fontWeight: FontWeight.w700, color: text)),
                Text(
                  'Radius: ${zone.radiusMeters.toInt()}m  •  '
                  'Vehicle ${zone.status == ZoneStatus.safe ? "inside" : "outside"}',
                  style: GoogleFonts.rajdhani(fontSize: 11, color: dim)),
              ],
            )),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(100),
                border: Border.all(color: statusColor.withOpacity(0.25)),
              ),
              child: Text(statusLabel, style: GoogleFonts.orbitron(
                fontSize: 9, fontWeight: FontWeight.w700,
                color: statusColor, letterSpacing: 0.1)),
            ),
          ]),
        ),
        // Footer
        Divider(height: 1, color: border),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(children: [
            Switch(
              value: zone.isActive, onChanged: (_) => onToggle(),
              activeColor: isDark ? AppColors.cyan : AppColors.lightAccent,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            Text(zone.isActive ? 'Active' : 'Inactive',
              style: GoogleFonts.rajdhani(fontSize: 11, color: dim)),
            const Spacer(),
            TextButton(
              onPressed: () {},
              child: Text('History ›', style: GoogleFonts.rajdhani(
                fontSize: 12, color: accent, fontWeight: FontWeight.w600)),
            ),
            IconButton(
              onPressed: onDelete,
              icon: const Text('🗑', style: TextStyle(fontSize: 16)),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _AddZoneSheet extends StatefulWidget {
  final bool isDark;
  const _AddZoneSheet({required this.isDark});

  @override
  State<_AddZoneSheet> createState() => _AddZoneSheetState();
}

class _AddZoneSheetState extends State<_AddZoneSheet> {
  final _nameCtrl   = TextEditingController();
  final _latCtrl    = TextEditingController();
  final _lonCtrl    = TextEditingController();
  final _radiusCtrl = TextEditingController(text: '500');
  bool _useMap = true; // tap on map vs manual entry

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final bg     = isDark ? AppColors.darkSurface : Colors.white;
    final card   = isDark ? AppColors.darkCard    : AppColors.lightBg;
    final border = isDark ? AppColors.darkBorder   : AppColors.lightBorder;
    final text   = isDark ? AppColors.darkText      : AppColors.lightText;
    final dim    = isDark ? AppColors.darkDim       : AppColors.lightDim;
    final accent = isDark ? AppColors.cyan          : AppColors.lightAccent;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20, 16, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        // Handle
        Container(width: 40, height: 4,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.15),
            borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(height: 16),
        Text('ADD NEW ZONE', style: GoogleFonts.orbitron(
          fontSize: 13, fontWeight: FontWeight.w700,
          color: text, letterSpacing: 0.12)),
        const SizedBox(height: 16),
        // Method toggle
        Row(children: [
          _MethodBtn(
            label: '🗺️  Tap on Map',
            selected: _useMap,
            onTap: () => setState(() => _useMap = true),
            isDark: isDark,
          ),
          const SizedBox(width: 8),
          _MethodBtn(
            label: '✏️  Enter Manually',
            selected: !_useMap,
            onTap: () => setState(() => _useMap = false),
            isDark: isDark,
          ),
        ]),
        const SizedBox(height: 14),
        // Zone name
        _FakeInput(
          controller: _nameCtrl,
          hint: 'Zone name (e.g. College)',
          isDark: isDark,
        ),
        const SizedBox(height: 8),
        if (!_useMap) ...[
          Row(children: [
            Expanded(child: _FakeInput(
              controller: _latCtrl, hint: 'Latitude', isDark: isDark)),
            const SizedBox(width: 8),
            Expanded(child: _FakeInput(
              controller: _lonCtrl, hint: 'Longitude', isDark: isDark)),
          ]),
          const SizedBox(height: 8),
        ],
        Row(children: [
          Expanded(child: _FakeInput(
            controller: _radiusCtrl, hint: 'Radius (m)', isDark: isDark)),
        ]),
        const SizedBox(height: 14),
        GestureDetector(
          onTap: () {
            // TODO: Validate inputs then call GeofenceProvider.addZone(...)
            // If _useMap: use vehicle's current GPS position as center
            // If manual: parse lat/lon from text fields
            Navigator.pop(context);
          },
          child: Container(
            width: double.infinity, height: 48,
            decoration: BoxDecoration(
              color: accent,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [BoxShadow(
                color: accent.withOpacity(0.3), blurRadius: 16)],
            ),
            child: Center(child: Text('CREATE ZONE',
              style: GoogleFonts.orbitron(
                fontSize: 12, fontWeight: FontWeight.w700,
                color: Colors.black, letterSpacing: 0.12))),
          ),
        ),
      ]),
    );
  }
}

class _MethodBtn extends StatelessWidget {
  final String label;
  final bool selected, isDark;
  final VoidCallback onTap;
  const _MethodBtn({
    required this.label, required this.selected,
    required this.onTap, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final accent = isDark ? AppColors.cyan : AppColors.lightAccent;
    return Expanded(child: GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: selected ? accent.withOpacity(0.08) : Colors.white.withOpacity(0.03),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? accent.withOpacity(0.3) : Colors.white.withOpacity(0.08)),
        ),
        child: Center(child: Text(label, style: GoogleFonts.rajdhani(
          fontSize: 12, fontWeight: FontWeight.w600,
          color: selected ? accent : Colors.white.withOpacity(0.4)))),
      ),
    ));
  }
}

class _FakeInput extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final bool isDark;
  const _FakeInput({required this.controller, required this.hint, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      style: GoogleFonts.rajdhani(
        color: isDark ? AppColors.darkText : AppColors.lightText,
        fontSize: 13),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.rajdhani(
          color: isDark ? AppColors.darkDim : AppColors.lightDim,
          fontSize: 13),
        filled: true,
        fillColor: isDark ? AppColors.darkCard : AppColors.lightBg,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(
            color: isDark ? AppColors.darkBorder : AppColors.lightBorder)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(
            color: isDark ? AppColors.darkBorder : AppColors.lightBorder)),
      ),
    );
  }
}

class _EmptyZones extends StatelessWidget {
  final bool isDark;
  const _EmptyZones({required this.isDark});

  @override
  Widget build(BuildContext context) {
    final dim = isDark ? AppColors.darkDim : AppColors.lightDim;
    return Center(child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('🛡️', style: TextStyle(fontSize: 48, color: dim.withOpacity(0.3))),
        const SizedBox(height: 12),
        Text('No geofence zones yet',
          style: GoogleFonts.rajdhani(fontSize: 16, color: dim)),
        Text('Tap + to create your first zone',
          style: GoogleFonts.rajdhani(fontSize: 13, color: dim.withOpacity(0.6))),
      ],
    ));
  }
}

class _BackBtn extends StatelessWidget {
  final bool isDark;
  const _BackBtn({required this.isDark});

  @override
  Widget build(BuildContext context) {
    final card   = isDark ? AppColors.darkCard   : AppColors.lightCard;
    final border = isDark ? AppColors.darkBorder  : AppColors.lightBorder;
    final text   = isDark ? AppColors.darkText     : AppColors.lightText;
    return GestureDetector(
      onTap: () => Navigator.pop(context),
      child: Container(
        width: 38, height: 38,
        decoration: BoxDecoration(
          color: card, borderRadius: BorderRadius.circular(12),
          border: Border.all(color: border)),
        child: Center(child: Icon(
          Icons.arrow_back_ios_new, size: 14, color: text)),
      ),
    );
  }
}
