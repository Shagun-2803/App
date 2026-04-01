import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../models/vehicle_data.dart';
import '../../providers/vehicle_provider.dart';
import '../../providers/theme_provider.dart';
import '../../providers/alert_provider.dart';
import 'widgets/battery_ring_card.dart';
import 'widgets/connection_badge.dart';
import 'widgets/lock_card.dart';
import 'widgets/nav_grid.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vehicle = context.watch<VehicleProvider>();
    final theme   = context.watch<ThemeProvider>();
    final isDark  = theme.isDark;

    final bg      = isDark ? AppColors.darkBg      : AppColors.lightBg;
    final text    = isDark ? AppColors.darkText     : AppColors.lightText;
    final dim     = isDark ? AppColors.darkDim      : AppColors.lightDim;

    return Scaffold(
      backgroundColor: bg,
      body: RefreshIndicator(
        color: AppColors.cyan,
        backgroundColor: isDark ? AppColors.darkCard : AppColors.lightCard,
        onRefresh: () => vehicle.reconnect(),
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header row
                      Row(
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '⚡ TEAM VALORIAN',
                                style: GoogleFonts.orbitron(
                                  fontSize: 10,
                                  color: AppColors.cyan,
                                  letterSpacing: 0.2,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'VALORIAN EV',
                                style: GoogleFonts.orbitron(
                                  fontSize: 22,
                                  color: text,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.06,
                                ),
                              ),
                              Text(
                                'Welcome back, Shagun',
                                style: GoogleFonts.rajdhani(
                                  fontSize: 14,
                                  color: dim,
                                  letterSpacing: 0.04,
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          ConnectionBadge(
                            status: vehicle.connectionStatus,
                            isDark: isDark,
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Battery ring card
                      BatteryRingCard(
                        vehicle: vehicle,
                        isDark: isDark,
                      ),
                      const SizedBox(height: 14),

                      // Lock card
                      LockCard(
                        vehicle: vehicle,
                        isDark: isDark,
                      ),
                      const SizedBox(height: 14),

                      // Location bar
                      _LocationBar(vehicle: vehicle, isDark: isDark),
                      const SizedBox(height: 16),

                      // Navigation grid
                      NavGrid(isDark: isDark),
                      const SizedBox(height: 30),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LocationBar extends StatelessWidget {
  final VehicleProvider vehicle;
  final bool isDark;

  const _LocationBar({required this.vehicle, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final card   = isDark ? AppColors.darkCard   : AppColors.lightCard;
    final border = isDark ? AppColors.darkBorder  : AppColors.lightBorder;
    final text   = isDark ? AppColors.darkText     : AppColors.lightText;
    final dim    = isDark ? AppColors.darkDim      : AppColors.lightDim;

    String locationText;
    if (vehicle.data?.gpsPosition != null) {
      // TODO: Reverse geocode GPS coords to human-readable address
      // Use package:geocoding or a REST geocoding API
      // For now show coordinates
      final pos = vehicle.data!.gpsPosition!;
      locationText =
          '${pos.latitude.toStringAsFixed(4)}°N, ${pos.longitude.toStringAsFixed(4)}°E';
    } else {
      locationText = 'Location unavailable';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          const Text('📍', style: TextStyle(fontSize: 16)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              locationText,
              style: GoogleFonts.rajdhani(
                fontSize: 13, color: text,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            'Last seen',
            style: GoogleFonts.rajdhani(fontSize: 11, color: dim),
          ),
        ],
      ),
    );
  }
}
