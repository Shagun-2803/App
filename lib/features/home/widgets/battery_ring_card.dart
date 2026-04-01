import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shimmer/shimmer.dart';
import '../../../core/app_colors.dart';
import '../../../models/vehicle_data.dart';
import '../../../providers/vehicle_provider.dart';

class BatteryRingCard extends StatelessWidget {
  final VehicleProvider vehicle;
  final bool isDark;

  const BatteryRingCard({super.key, required this.vehicle, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final card   = isDark ? AppColors.darkCard   : AppColors.lightCard;
    final border = isDark ? AppColors.darkBorder  : AppColors.lightBorder;

    final isLoading = vehicle.dataState == DataState.loading ||
                      vehicle.dataState == DataState.neverConnected;
    final isStale   = vehicle.dataState == DataState.stale;
    final data      = vehicle.data;

    return Opacity(
      opacity: isStale ? 0.4 : 1.0,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: card,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: border),
        ),
        child: isLoading
            ? _buildShimmer(isDark)
            : _buildContent(data, isStale),
      ),
    );
  }

  Widget _buildContent(VehicleData? data, bool isStale) {
    final pct    = data?.batteryPercent ?? 0;
    final speed  = data?.speedKmh       ?? 0.0;
    final color  = AppColors.batteryColor(pct);

    return Row(
      children: [
        // Battery ring
        _BatteryRing(percent: pct, color: color),
        const SizedBox(width: 20),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _StatRow(icon: '⚡', label: 'Speed',
                  value: '${speed.toStringAsFixed(0)} km/h'),
              const SizedBox(height: 8),
              _StatRow(icon: '📍', label: 'Est. Range',
                  value: data != null
                      ? '${(data.batteryPercent * 0.8).toStringAsFixed(0)} km'
                      : '-- km'),
              const SizedBox(height: 8),
              _StatusChip(
                isStale: isStale,
                isMoving: speed > 0,
                isDark: isDark,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildShimmer(bool isDark) {
    final base = isDark ? AppColors.darkSurface : AppColors.lightBg;
    final hl   = isDark ? AppColors.darkCard     : AppColors.lightCard;
    return Shimmer.fromColors(
      baseColor: base, highlightColor: hl,
      child: Row(
        children: [
          Container(
            width: 88, height: 88,
            decoration: const BoxDecoration(
              shape: BoxShape.circle, color: Colors.white),
          ),
          const SizedBox(width: 20),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(width: 100, height: 14,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(7))),
              const SizedBox(height: 10),
              Container(width: 80, height: 14,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(7))),
            ],
          ),
        ],
      ),
    );
  }
}

class _BatteryRing extends StatefulWidget {
  final int percent;
  final Color color;
  const _BatteryRing({required this.percent, required this.color});

  @override
  State<_BatteryRing> createState() => _BatteryRingState();
}

class _BatteryRingState extends State<_BatteryRing>
    with SingleTickerProviderStateMixin {
  late AnimationController _c;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1000));
    _anim = Tween<double>(begin: 0, end: widget.percent / 100).animate(
      CurvedAnimation(parent: _c, curve: Curves.easeOut));
    _c.forward();
  }

  @override
  void dispose() { _c.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) => SizedBox(
        width: 88, height: 88,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              painter: _RingPainter(
                progress: _anim.value,
                color: widget.color,
              ),
              size: const Size(88, 88),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${(widget.percent * _anim.value).toInt()}%',
                  style: GoogleFonts.orbitron(
                    fontSize: 16, fontWeight: FontWeight.w700,
                    color: widget.color,
                  ),
                ),
                Text('BATT',
                  style: GoogleFonts.orbitron(
                    fontSize: 7, color: AppColors.darkDim,
                    letterSpacing: 0.1),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final Color  color;
  _RingPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final c      = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 6;
    const strokeW = 6.0;

    // Track
    canvas.drawCircle(c, radius, Paint()
      ..color = Colors.white.withOpacity(0.07)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW);

    // Fill arc
    final rect = Rect.fromCircle(center: c, radius: radius);
    canvas.drawArc(
      rect,
      -pi / 2,
      2 * pi * progress,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          startAngle: -pi / 2,
          endAngle:   -pi / 2 + 2 * pi * progress,
          colors: [color.withOpacity(0.6), color],
          tileMode: TileMode.clamp,
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.progress != progress;
}

class _StatRow extends StatelessWidget {
  final String icon, label, value;
  const _StatRow({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(icon, style: const TextStyle(fontSize: 14)),
        const SizedBox(width: 8),
        Text(label,
          style: GoogleFonts.rajdhani(
            fontSize: 12, color: AppColors.darkDim)),
        const Spacer(),
        Text(value,
          style: GoogleFonts.orbitron(
            fontSize: 13, fontWeight: FontWeight.w700,
            color: AppColors.darkText)),
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  final bool isStale, isMoving, isDark;
  const _StatusChip({
    required this.isStale,
    required this.isMoving,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final (label, color) = isStale
        ? ('IDLE', AppColors.orange)
        : isMoving
            ? ('LIVE', AppColors.green)
            : ('PARKED', AppColors.cyan);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(label,
        style: GoogleFonts.orbitron(
          fontSize: 9, fontWeight: FontWeight.w700,
          color: color, letterSpacing: 0.12)),
    );
  }
}
