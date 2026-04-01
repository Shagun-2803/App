import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../models/ride.dart';
import '../../providers/ride_provider.dart';
import '../../providers/theme_provider.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String? _expandedRideId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<RideProvider>().fetchRides();
    });
  }

  @override
  Widget build(BuildContext context) {
    final rides  = context.watch<RideProvider>();
    final isDark = context.watch<ThemeProvider>().isDark;

    final bg   = isDark ? AppColors.darkBg   : AppColors.lightBg;
    final text = isDark ? AppColors.darkText  : AppColors.lightText;
    final dim  = isDark ? AppColors.darkDim   : AppColors.lightDim;

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: rides.loading
            ? const Center(child: CircularProgressIndicator())
            : CustomScrollView(slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Top bar
                        Row(children: [
                          _BackBtn(isDark: isDark),
                          const SizedBox(width: 12),
                          Text('RIDE HISTORY', style: GoogleFonts.orbitron(
                            fontSize: 14, fontWeight: FontWeight.w700,
                            color: text, letterSpacing: 0.18)),
                        ]),
                        const SizedBox(height: 16),
                        // Stats summary
                        _StatsSummary(stats: rides.stats, isDark: isDark),
                        const SizedBox(height: 14),
                      ],
                    ),
                  ),
                ),
                if (rides.rides.isEmpty)
                  SliverFillRemaining(child: _EmptyState(isDark: isDark))
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (ctx, i) {
                          final groups = rides.grouped;
                          final keys   = groups.keys.toList();
                          // Build flat list: group label + ride cards
                          final items = <dynamic>[];
                          for (final k in keys) {
                            items.add(k);
                            items.addAll(groups[k]!);
                          }
                          final item = items[i];
                          if (item is String) {
                            return _GroupLabel(label: item, isDark: isDark);
                          }
                          final ride = item as Ride;
                          return _RideCard(
                            ride: ride,
                            isDark: isDark,
                            isBest: ride == rides.bestRide,
                            isExpanded: _expandedRideId == ride.id,
                            onTap: () => setState(() =>
                              _expandedRideId =
                                  _expandedRideId == ride.id ? null : ride.id),
                          );
                        },
                        childCount: () {
                          int c = 0;
                          for (final v in rides.grouped.values) c += v.length + 1;
                          return c;
                        }(),
                      ),
                    ),
                  ),
              ]),
      ),
    );
  }
}

class _StatsSummary extends StatelessWidget {
  final RideStats stats;
  final bool isDark;
  const _StatsSummary({required this.stats, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final card   = isDark ? AppColors.darkCard   : AppColors.lightCard;
    final border = isDark ? AppColors.darkBorder  : AppColors.lightBorder;
    final text   = isDark ? AppColors.darkText     : AppColors.lightText;
    final dim    = isDark ? AppColors.darkDim      : AppColors.lightDim;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: card, borderRadius: BorderRadius.circular(22),
        border: Border.all(color: border)),
      child: Row(children: [
        _SumStat('${stats.totalDistanceKm.toStringAsFixed(0)} km',
            'Total Distance', text, dim),
        Container(width: 1, height: 36, color: border),
        _SumStat('${stats.totalRides}', 'Total Rides', text, dim),
        Container(width: 1, height: 36, color: border),
        _SumStat('${stats.avgSpeedKmh.toStringAsFixed(0)} km/h',
            'Avg Speed', text, dim),
      ]),
    );
  }
}

class _SumStat extends StatelessWidget {
  final String val, lbl;
  final Color text, dim;
  const _SumStat(this.val, this.lbl, this.text, this.dim);

  @override
  Widget build(BuildContext context) => Expanded(child: Column(children: [
    Text(val, style: GoogleFonts.orbitron(
      fontSize: 16, fontWeight: FontWeight.w700, color: text)),
    const SizedBox(height: 2),
    Text(lbl, style: GoogleFonts.rajdhani(fontSize: 11, color: dim)),
  ]));
}

class _GroupLabel extends StatelessWidget {
  final String label;
  final bool isDark;
  const _GroupLabel({required this.label, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final dim    = isDark ? AppColors.darkDim   : AppColors.lightDim;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(children: [
        Text(label.toUpperCase(), style: GoogleFonts.orbitron(
          fontSize: 9, color: dim, letterSpacing: 0.2,
          fontWeight: FontWeight.w700)),
        const SizedBox(width: 10),
        Expanded(child: Divider(height: 1, color: border)),
      ]),
    );
  }
}

class _RideCard extends StatelessWidget {
  final Ride ride;
  final bool isDark, isBest, isExpanded;
  final VoidCallback onTap;
  const _RideCard({
    required this.ride, required this.isDark,
    required this.isBest, required this.isExpanded,
    required this.onTap});

  @override
  Widget build(BuildContext context) {
    final card   = isDark ? AppColors.darkCard   : AppColors.lightCard;
    final border = isDark ? AppColors.darkBorder  : AppColors.lightBorder;
    final text   = isDark ? AppColors.darkText     : AppColors.lightText;
    final dim    = isDark ? AppColors.darkDim      : AppColors.lightDim;
    final accent = isDark ? AppColors.cyan         : AppColors.lightAccent;
    final chipBg = isDark ? AppColors.darkSurface  : AppColors.lightBg;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: card, borderRadius: BorderRadius.circular(20),
          border: Border.all(color: border)),
        child: Column(children: [
          // Main row
          Stack(children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                // Route thumbnail
                Container(
                  width: 72, height: 72,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: isDark ? AppColors.darkSurface : AppColors.lightBg,
                    border: Border.all(color: border)),
                  child: CustomPaint(
                    painter: _RouteThumbnailPainter(
                      color: accent, points: ride.routePoints)),
                ),
                const SizedBox(width: 12),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(ride.name, style: GoogleFonts.rajdhani(
                      fontSize: 14, fontWeight: FontWeight.w700, color: text)),
                    Text(
                      _formatTime(ride.startTime, ride.endTime),
                      style: GoogleFonts.rajdhani(fontSize: 11, color: dim)),
                    const SizedBox(height: 8),
                    Wrap(spacing: 6, runSpacing: 6, children: [
                      _Chip('📍 ${ride.distanceKm.toStringAsFixed(1)} km', chipBg, border, text),
                      _Chip('⏱ ${_duration(ride.duration)}', chipBg, border, text),
                      _Chip('🏎 ${ride.topSpeedKmh.toStringAsFixed(0)} km/h', chipBg, border, text),
                    ]),
                  ],
                )),
              ]),
            ),
            if (isBest) Positioned(
              top: 12, right: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.yellow.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(100),
                  border: Border.all(color: AppColors.yellow.withOpacity(0.3)),
                ),
                child: Text('🏆 BEST RIDE', style: GoogleFonts.orbitron(
                  fontSize: 8, color: AppColors.yellow,
                  fontWeight: FontWeight.w700, letterSpacing: 0.1)),
              ),
            ),
          ]),
          // Footer
          Divider(height: 1, color: border),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(children: [
              Text('🔋 ${ride.batteryStart}% → ${ride.batteryEnd}%',
                style: GoogleFonts.rajdhani(fontSize: 11, color: dim)),
              const SizedBox(width: 8),
              Expanded(child: ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: LinearProgressIndicator(
                  value: ride.batteryEnd / 100,
                  backgroundColor: Colors.white.withOpacity(0.06),
                  valueColor: AlwaysStoppedAnimation(
                    AppColors.batteryColor(ride.batteryEnd)),
                  minHeight: 3,
                ),
              )),
              const SizedBox(width: 12),
              Text(isExpanded ? 'Close ▾' : 'Details ›',
                style: GoogleFonts.rajdhani(
                  fontSize: 12, color: accent, fontWeight: FontWeight.w600)),
            ]),
          ),
          // Expanded detail
          if (isExpanded) _ExpandedDetail(ride: ride, isDark: isDark),
        ]),
      ),
    );
  }

  String _formatTime(DateTime start, DateTime end) {
    final date = '${_weekday(start.weekday)} • '
        '${start.hour.toString().padLeft(2,'0')}:'
        '${start.minute.toString().padLeft(2,'0')} AM → '
        '${end.hour.toString().padLeft(2,'0')}:'
        '${end.minute.toString().padLeft(2,'0')} AM';
    return date;
  }

  String _weekday(int d) {
    const days = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];
    return days[d - 1];
  }

  String _duration(Duration d) {
    return '${d.inHours > 0 ? "${d.inHours}h " : ""}${d.inMinutes.remainder(60)}m';
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final Color bg, border, text;
  const _Chip(this.label, this.bg, this.border, this.text);

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: bg, borderRadius: BorderRadius.circular(100),
      border: Border.all(color: border)),
    child: Text(label, style: GoogleFonts.rajdhani(
      fontSize: 11, color: text)),
  );
}

class _ExpandedDetail extends StatelessWidget {
  final Ride ride;
  final bool isDark;
  const _ExpandedDetail({required this.ride, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final border = isDark ? AppColors.darkBorder  : AppColors.lightBorder;
    final bg     = isDark ? AppColors.darkSurface : AppColors.lightBg;
    final text   = isDark ? AppColors.darkText     : AppColors.lightText;
    final dim    = isDark ? AppColors.darkDim      : AppColors.lightDim;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: border))),
      child: Column(children: [
        const SizedBox(height: 10),
        Row(children: [
          _DetailBox('Top Speed', '${ride.topSpeedKmh.toStringAsFixed(0)}', 'km/h', bg, border, text, dim),
          const SizedBox(width: 8),
          _DetailBox('Avg Speed', '${ride.avgSpeedKmh.toStringAsFixed(0)}', 'km/h', bg, border, text, dim),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          _DetailBox('Battery Used', '${ride.batteryUsed}', '%', bg, border, text, dim),
          const SizedBox(width: 8),
          _DetailBox('Est. Energy', '${ride.estimatedEnergyKwh.toStringAsFixed(1)}', 'kWh', bg, border, text, dim),
        ]),
      ]),
    );
  }
}

class _DetailBox extends StatelessWidget {
  final String label, value, unit;
  final Color bg, border, text, dim;
  const _DetailBox(this.label, this.value, this.unit, this.bg, this.border, this.text, this.dim);

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg, borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label.toUpperCase(), style: GoogleFonts.orbitron(
          fontSize: 8, color: dim, letterSpacing: 0.12)),
        const SizedBox(height: 4),
        RichText(text: TextSpan(
          text: value,
          style: GoogleFonts.orbitron(
            fontSize: 16, fontWeight: FontWeight.w700, color: text),
          children: [TextSpan(
            text: ' $unit',
            style: GoogleFonts.rajdhani(fontSize: 10, color: dim))],
        )),
      ]),
    ),
  );
}

class _RouteThumbnailPainter extends CustomPainter {
  final Color color;
  final List<dynamic> points; // LatLng list

  const _RouteThumbnailPainter({required this.color, required this.points});

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    // TODO: Project lat/lon to canvas coordinates properly
    // For now draw a simple decorative line
    final paint = Paint()
      ..color = color.withOpacity(0.8)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final path = Path()..moveTo(10, 55);
    path..cubicTo(25, 40, 40, 48, 55, 25);
    path..lineTo(62, 22);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

class _EmptyState extends StatelessWidget {
  final bool isDark;
  const _EmptyState({required this.isDark});

  @override
  Widget build(BuildContext context) {
    final dim = isDark ? AppColors.darkDim : AppColors.lightDim;
    return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      Text('🛵', style: TextStyle(fontSize: 48, color: dim.withOpacity(0.3))),
      const SizedBox(height: 12),
      Text('No rides yet', style: GoogleFonts.rajdhani(fontSize: 16, color: dim)),
      Text('Your ride history will appear here',
        style: GoogleFonts.rajdhani(fontSize: 13, color: dim.withOpacity(0.6))),
    ]));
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
        child: Center(child: Icon(Icons.arrow_back_ios_new, size: 14, color: text)),
      ),
    );
  }
}
