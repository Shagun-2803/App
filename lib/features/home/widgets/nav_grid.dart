import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../core/app_colors.dart';
import '../../../providers/alert_provider.dart';

class NavGrid extends StatelessWidget {
  final bool isDark;
  const NavGrid({super.key, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final alertCount = context.watch<AlertProvider>().unreadCount;
    final card   = isDark ? AppColors.darkCard   : AppColors.lightCard;
    final border = isDark ? AppColors.darkBorder  : AppColors.lightBorder;
    final text   = isDark ? AppColors.darkText     : AppColors.lightText;

    final tiles = [
      _NavTile('🗺️', 'Live\nTracking', '/tracking', null,  null),
      _NavTile('🛡️', 'Geofence',      '/geofence',  null,  null),
      _NavTile('📊', 'Ride\nHistory',  '/history',   null,  null),
      _NavTile('🔒', 'Control',        '/control',   null,  null),
      _NavTile('🔔', 'Alerts',         '/alerts',
          alertCount > 0 ? alertCount : null, null),
      _NavTile('🤖', 'ARIA\nChat',     '/chat',      null,
          [AppColors.cyan, AppColors.purple]),
      _NavTile('⚙️', 'Settings',       '/settings',  null,  null),
    ];

    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      childAspectRatio: 1.1,
      children: tiles.map((t) => _NavTileWidget(
        tile: t, card: card, border: border,
        text: text, isDark: isDark,
      )).toList(),
    );
  }
}

class _NavTile {
  final String icon, label, route;
  final int? badgeCount;
  final List<Color>? gradientColors;
  const _NavTile(this.icon, this.label, this.route,
      this.badgeCount, this.gradientColors);
}

class _NavTileWidget extends StatelessWidget {
  final _NavTile tile;
  final Color card, border, text;
  final bool isDark;

  const _NavTileWidget({
    required this.tile, required this.card,
    required this.border, required this.text, required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final hasGradient = tile.gradientColors != null;
    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, tile.route),
      child: Container(
        decoration: BoxDecoration(
          gradient: hasGradient
              ? LinearGradient(
              colors: tile.gradientColors!
                  .map((c) => c.withOpacity(0.12)).toList(),
              begin: Alignment.topLeft,
              end: Alignment.bottomRight)
              : null,
          color: hasGradient ? null : card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
              color: hasGradient
                  ? AppColors.cyan.withOpacity(0.3) : border),
          boxShadow: hasGradient
              ? [BoxShadow(color: AppColors.cyan.withOpacity(0.08),
              blurRadius: 12, spreadRadius: 1)]
              : [],
        ),
        child: Stack(children: [
          Center(child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(tile.icon, style: const TextStyle(fontSize: 24)),
              const SizedBox(height: 6),
              Text(tile.label, textAlign: TextAlign.center,
                  style: GoogleFonts.rajdhani(
                      fontSize: 12, fontWeight: FontWeight.w600,
                      color: hasGradient
                          ? (isDark ? AppColors.cyan : AppColors.lightAccent)
                          : text,
                      letterSpacing: 0.04)),
            ],
          )),
          if (tile.badgeCount != null)
            Positioned(top: 8, right: 8,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                      color: AppColors.red, shape: BoxShape.circle),
                  child: Text('${tile.badgeCount}',
                      style: const TextStyle(
                          fontSize: 9, color: Colors.white,
                          fontWeight: FontWeight.w700)),
                )),
        ]),
      ),
    );
  }
}