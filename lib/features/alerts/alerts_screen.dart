import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../models/alert.dart';
import '../../providers/alert_provider.dart';
import '../../providers/theme_provider.dart';

class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  AlertType? _filter; // null = show all

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AlertProvider>().fetchAlerts();
    });
  }

  @override
  Widget build(BuildContext context) {
    final alertProv = context.watch<AlertProvider>();
    final isDark    = context.watch<ThemeProvider>().isDark;

    final bg     = isDark ? AppColors.darkBg    : AppColors.lightBg;
    final text   = isDark ? AppColors.darkText   : AppColors.lightText;
    final dim    = isDark ? AppColors.darkDim    : AppColors.lightDim;
    final accent = isDark ? AppColors.cyan       : AppColors.lightAccent;

    final filtered = _filter == null
        ? alertProv.alerts
        : alertProv.alerts.where((a) => a.type == _filter).toList();

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Column(children: [
          // Top bar
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Row(children: [
              _BackBtn(isDark: isDark),
              const SizedBox(width: 12),
              Text('ALERTS', style: GoogleFonts.orbitron(
                fontSize: 14, fontWeight: FontWeight.w700,
                color: text, letterSpacing: 0.18)),
              const Spacer(),
              if (alertProv.unreadCount > 0)
                TextButton(
                  onPressed: alertProv.markAllRead,
                  child: Text('Mark all read',
                    style: GoogleFonts.rajdhani(
                      fontSize: 12, color: accent,
                      fontWeight: FontWeight.w600)),
                ),
            ]),
          ),

          // Unread summary
          if (alertProv.unreadCount > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: _UnreadBar(
                count: alertProv.unreadCount,
                criticalCount: alertProv.unread
                    .where((a) => a.severity == AlertSeverity.critical).length,
                warningCount: alertProv.unread
                    .where((a) => a.severity == AlertSeverity.warning).length,
              ),
            ),

          // Filter chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Row(children: [
              _FilterChip('All', null, _filter, isDark,
                  () => setState(() => _filter = null)),
              _FilterChip('🛡️ Geofence', AlertType.geofenceBreach,
                  _filter, isDark,
                  () => setState(() => _filter = AlertType.geofenceBreach)),
              _FilterChip('🚨 Anti-theft', AlertType.antiTheft,
                  _filter, isDark,
                  () => setState(() => _filter = AlertType.antiTheft)),
              _FilterChip('🔋 Battery', AlertType.lowBattery,
                  _filter, isDark,
                  () => setState(() => _filter = AlertType.lowBattery)),
              _FilterChip('🚦 Speed', AlertType.overspeed,
                  _filter, isDark,
                  () => setState(() => _filter = AlertType.overspeed)),
              _FilterChip('📡 Connection', AlertType.connectionLost,
                  _filter, isDark,
                  () => setState(() => _filter = AlertType.connectionLost)),
            ]),
          ),

          const SizedBox(height: 4),

          // Alert list
          Expanded(
            child: alertProv.loading
                ? const Center(child: CircularProgressIndicator())
                : filtered.isEmpty
                    ? _EmptyState(isDark: isDark)
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
                        itemCount: filtered.length,
                        itemBuilder: (ctx, i) {
                          final alert = filtered[i];
                          return _AlertCard(
                            alert: alert,
                            isDark: isDark,
                            onMarkRead: () => alertProv.markRead(alert.id),
                            onDelete: () => alertProv.deleteAlert(alert.id),
                          );
                        },
                      ),
          ),
        ]),
      ),
    );
  }
}

// ── Alert popup helpers (called from NotificationService) ────────────────────

/// Show a slide-in banner for warning alerts.
/// Call this from anywhere using the BuildContext.
void showAlertBanner(BuildContext context, VehicleAlert alert) {
  // TODO: Integrate with overlay system for proper full-screen support
  // For now uses ScaffoldMessenger
  final color = alert.severity == AlertSeverity.critical
      ? AppColors.red : AppColors.orange;
  ScaffoldMessenger.of(context).showMaterialBanner(
    MaterialBanner(
      backgroundColor: color.withOpacity(0.1),
      content: Text(alert.description,
        style: GoogleFonts.rajdhani(
          fontSize: 13, color: Colors.white)),
      leading: Text(_alertIcon(alert.type),
        style: const TextStyle(fontSize: 20)),
      actions: [
        TextButton(
          onPressed: () => ScaffoldMessenger.of(context)
              .hideCurrentMaterialBanner(),
          child: Text('DISMISS', style: GoogleFonts.orbitron(
            fontSize: 9, color: color))),
        TextButton(
          onPressed: () {
            ScaffoldMessenger.of(context).hideCurrentMaterialBanner();
            Navigator.pushNamed(context, '/alerts');
          },
          child: Text('VIEW', style: GoogleFonts.orbitron(
            fontSize: 9, color: color, fontWeight: FontWeight.w700))),
      ],
    ),
  );
}

/// Show full-screen critical alert takeover.
/// Call this for anti-theft and geofence breach alerts.
void showCriticalTakeover(BuildContext context, VehicleAlert alert) {
  showDialog(
    context: context,
    barrierDismissible: false, // cannot be dismissed by tapping outside
    builder: (_) => _CriticalTakeover(alert: alert),
  );
}

String _alertIcon(AlertType t) {
  switch (t) {
    case AlertType.antiTheft:      return '🚨';
    case AlertType.geofenceBreach: return '📍';
    case AlertType.lowBattery:     return '🔋';
    case AlertType.overspeed:      return '🚦';
    case AlertType.connectionLost: return '📡';
  }
}

// ── Widgets ───────────────────────────────────────────────────────────────────

class _UnreadBar extends StatelessWidget {
  final int count, criticalCount, warningCount;
  const _UnreadBar({
    required this.count,
    required this.criticalCount,
    required this.warningCount,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: AppColors.red.withOpacity(0.07),
      border: Border.all(color: AppColors.red.withOpacity(0.2)),
      borderRadius: BorderRadius.circular(14)),
    child: Row(children: [
      Text('$count', style: GoogleFonts.orbitron(
        fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.red)),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Unread Alerts', style: GoogleFonts.rajdhani(
            fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white)),
          Text('$criticalCount critical · $warningCount warning',
            style: GoogleFonts.rajdhani(
              fontSize: 11, color: AppColors.darkDim)),
        ])),
      const Text('🔔', style: TextStyle(fontSize: 22)),
    ]),
  );
}

class _FilterChip extends StatelessWidget {
  final String label;
  final AlertType? type, current;
  final bool isDark;
  final VoidCallback onTap;
  const _FilterChip(this.label, this.type, this.current,
      this.isDark, this.onTap);

  @override
  Widget build(BuildContext context) {
    final selected = type == current;
    final accent   = isDark ? AppColors.cyan : AppColors.lightAccent;
    final card     = isDark ? AppColors.darkCard : AppColors.lightCard;
    final border   = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final dim      = isDark ? AppColors.darkDim : AppColors.lightDim;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? accent.withOpacity(0.1) : card,
          borderRadius: BorderRadius.circular(100),
          border: Border.all(
            color: selected ? accent.withOpacity(0.35) : border)),
        child: Text(label, style: GoogleFonts.rajdhani(
          fontSize: 11, fontWeight: FontWeight.w600,
          color: selected ? accent : dim, letterSpacing: 0.06)),
      ),
    );
  }
}

class _AlertCard extends StatelessWidget {
  final VehicleAlert alert;
  final bool isDark;
  final VoidCallback onMarkRead, onDelete;
  const _AlertCard({
    required this.alert, required this.isDark,
    required this.onMarkRead, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final card   = isDark ? AppColors.darkCard   : AppColors.lightCard;
    final border = isDark ? AppColors.darkBorder  : AppColors.lightBorder;
    final text   = isDark ? AppColors.darkText     : AppColors.lightText;
    final dim    = isDark ? AppColors.darkDim      : AppColors.lightDim;
    final accent = isDark ? AppColors.cyan         : AppColors.lightAccent;

    final isCritical = alert.severity == AlertSeverity.critical;
    final isWarning  = alert.severity == AlertSeverity.warning;
    final accentColor = isCritical ? AppColors.red
        : isWarning ? AppColors.orange : AppColors.cyan;

    return Opacity(
      opacity: alert.isRead ? 0.55 : 1.0,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: card,
          borderRadius: BorderRadius.circular(18),
          border: Border(
            left: BorderSide(
              color: isCritical || isWarning
                  ? accentColor : Colors.transparent,
              width: 3),
            right: BorderSide(color: border),
            top:   BorderSide(color: border),
            bottom:BorderSide(color: border),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Icon
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                  color: accentColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12)),
                child: Center(child: Text(_alertIcon(alert.type),
                  style: const TextStyle(fontSize: 18))),
              ),
              const SizedBox(width: 12),
              // Content
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    if (!alert.isRead) ...[
                      Container(
                        width: 7, height: 7,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle, color: accentColor,
                          boxShadow: [BoxShadow(
                            color: accentColor.withOpacity(0.5), blurRadius: 4)]),
                      ),
                      const SizedBox(width: 6),
                    ],
                    Expanded(child: Text(alert.title,
                      style: GoogleFonts.rajdhani(
                        fontSize: 14, fontWeight: FontWeight.w700,
                        color: text))),
                  ]),
                  const SizedBox(height: 3),
                  Text(alert.description,
                    style: GoogleFonts.rajdhani(fontSize: 12, color: dim)),
                  const SizedBox(height: 4),
                  Text(_formatTime(alert.timestamp),
                    style: GoogleFonts.rajdhani(fontSize: 10, color: dim)),
                ],
              )),
              // Actions
              Column(children: [
                GestureDetector(
                  onTap: onDelete,
                  child: Text('🗑', style: TextStyle(
                    fontSize: 16, color: text.withOpacity(0.3)))),
                if (!alert.isRead) ...[
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: onMarkRead,
                    child: Text('Mark\nread',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.rajdhani(
                        fontSize: 10, color: accent,
                        fontWeight: FontWeight.w600))),
                ],
              ]),
            ]),
        ),
      ),
    );
  }

  String _formatTime(DateTime t) {
    final now  = DateTime.now();
    final diff = now.difference(t);
    if (diff.inMinutes < 60) return '${diff.inMinutes} mins ago';
    if (diff.inHours   < 24) return '${diff.inHours} hrs ago';
    return 'Yesterday';
  }
}

class _CriticalTakeover extends StatelessWidget {
  final VehicleAlert alert;
  const _CriticalTakeover({required this.alert});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.darkBg.withOpacity(0.97),
    body: Stack(children: [
      // Radial red glow
      Center(child: Container(
        width: 300, height: 300,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [
            AppColors.red.withOpacity(0.15), Colors.transparent])),
      )),
      SafeArea(child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(children: [
          // Alert type label
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.red.withOpacity(0.08),
              border: Border.all(color: AppColors.red.withOpacity(0.3)),
              borderRadius: BorderRadius.circular(100)),
            child: Text('⚠ CRITICAL ALERT', style: GoogleFonts.orbitron(
              fontSize: 10, color: AppColors.red,
              letterSpacing: 0.3, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(height: 32),
          // Pulsing icon
          Container(
            width: 110, height: 110,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.red.withOpacity(0.08),
              border: Border.all(color: AppColors.red.withOpacity(0.2))),
            child: Center(child: Text(
              _alertIcon(alert.type),
              style: const TextStyle(fontSize: 44))),
          ),
          const SizedBox(height: 28),
          Text(
            alert.title.toUpperCase(),
            textAlign: TextAlign.center,
            style: GoogleFonts.orbitron(
              fontSize: 22, fontWeight: FontWeight.w900,
              color: Colors.white, letterSpacing: 0.04),
          ),
          const SizedBox(height: 10),
          Text(alert.description, textAlign: TextAlign.center,
            style: GoogleFonts.rajdhani(
              fontSize: 14, color: AppColors.darkDim, height: 1.5)),
          const SizedBox(height: 28),
          // Detail chips from metadata
          if (alert.metadata != null)
            ...alert.metadata!.entries.map((e) => _MetaChip(
              label: e.key, value: e.value.toString())),
          const Spacer(),
          // Action buttons
          GestureDetector(
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, '/control');
              // TODO: Trigger immediate lock via VehicleProvider
            },
            child: Container(
              width: double.infinity, height: 52,
              decoration: BoxDecoration(
                color: AppColors.red,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(
                  color: AppColors.red.withOpacity(0.4), blurRadius: 20)]),
              child: Center(child: Text('🔒  LOCK VEHICLE NOW',
                style: GoogleFonts.orbitron(
                  fontSize: 13, fontWeight: FontWeight.w700,
                  color: Colors.white, letterSpacing: 0.1))),
            ),
          ),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: double.infinity, height: 48,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                border: Border.all(color: Colors.white.withOpacity(0.1)),
                borderRadius: BorderRadius.circular(16)),
              child: Center(child: Text("I'M AWARE — DISMISS",
                style: GoogleFonts.orbitron(
                  fontSize: 11, fontWeight: FontWeight.w600,
                  color: AppColors.darkDim, letterSpacing: 0.1))),
            ),
          ),
        ]),
      )),
    ]),
  );
}

class _MetaChip extends StatelessWidget {
  final String label, value;
  const _MetaChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(
      color: AppColors.red.withOpacity(0.06),
      border: Border.all(color: AppColors.red.withOpacity(0.15)),
      borderRadius: BorderRadius.circular(12)),
    child: Row(children: [
      Expanded(child: Text(label.toUpperCase(),
        style: GoogleFonts.orbitron(
          fontSize: 9, color: AppColors.darkDim, letterSpacing: 0.12))),
      Text(value, style: GoogleFonts.rajdhani(
        fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white)),
    ]),
  );
}

class _EmptyState extends StatelessWidget {
  final bool isDark;
  const _EmptyState({required this.isDark});

  @override
  Widget build(BuildContext context) {
    final dim = isDark ? AppColors.darkDim : AppColors.lightDim;
    return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      Text('🔕', style: TextStyle(fontSize: 48, color: dim.withOpacity(0.25))),
      const SizedBox(height: 12),
      Text('No alerts yet', style: GoogleFonts.rajdhani(fontSize: 16, color: dim)),
      Text("You'll be notified when something needs attention",
        style: GoogleFonts.rajdhani(
          fontSize: 13, color: dim.withOpacity(0.6)),
        textAlign: TextAlign.center),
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
