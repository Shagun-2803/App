import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../models/vehicle_data.dart';
import '../../providers/vehicle_provider.dart';
import '../../providers/theme_provider.dart';
import '../home/widgets/connection_badge.dart';

class ControlScreen extends StatelessWidget {
  const ControlScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vehicle = context.watch<VehicleProvider>();
    final isDark  = context.watch<ThemeProvider>().isDark;
    final data    = vehicle.data;

    final bg     = isDark ? AppColors.darkBg     : AppColors.lightBg;
    final card   = isDark ? AppColors.darkCard   : AppColors.lightCard;
    final border = isDark ? AppColors.darkBorder  : AppColors.lightBorder;
    final text   = isDark ? AppColors.darkText     : AppColors.lightText;
    final dim    = isDark ? AppColors.darkDim      : AppColors.lightDim;

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top bar
              Row(children: [
                _BackBtn(isDark: isDark),
                const SizedBox(width: 12),
                Text('VEHICLE CONTROL', style: GoogleFonts.orbitron(
                  fontSize: 14, fontWeight: FontWeight.w700,
                  color: text, letterSpacing: 0.18)),
                const Spacer(),
                ConnectionBadge(status: vehicle.connectionStatus, isDark: isDark),
              ]),
              const SizedBox(height: 16),

              // Vehicle info card
              _VehicleInfoCard(vehicle: vehicle, isDark: isDark),
              const SizedBox(height: 10),
              _SectionLabel('Security', dim),

              // Big lock button
              _BigLockButton(vehicle: vehicle, isDark: isDark),
              const SizedBox(height: 10),
              _SectionLabel('Controls', dim),

              // Toggles
              // TODO: Connect toggle state to VehicleProvider / BleService
              _ToggleCard(isDark: isDark, children: [
                _ToggleRow(
                  icon: '⚡', label: 'Immobilizer',
                  sub: 'Cuts motor power instantly',
                  iconBg: AppColors.red.withOpacity(0.1),
                  value: false, // TODO: wire to provider
                  onChanged: (v) {
                    // TODO: vehicle.setImmobilizer(v)
                    // BleService will send IMMOB_ON / IMMOB_OFF command
                  },
                  isDark: isDark,
                ),
                _ToggleRow(
                  icon: '🚦', label: 'Speed Limit',
                  sub: 'Cap at 25 km/h (set in Settings)',
                  iconBg: AppColors.orange.withOpacity(0.1),
                  value: false, // TODO: wire to provider
                  onChanged: (v) {
                    // TODO: vehicle.setSpeedLimit(v)
                  },
                  isDark: isDark,
                ),
                _ToggleRow(
                  icon: '🔔', label: 'Anti-Theft Alerts',
                  sub: 'Notify on movement when locked',
                  iconBg: AppColors.cyan.withOpacity(0.1),
                  value: true,  // TODO: wire to provider
                  onChanged: (v) {
                    // TODO: vehicle.setAntiTheft(v)
                  },
                  isDark: isDark,
                  isLast: true,
                ),
              ]),
              const SizedBox(height: 10),
              _SectionLabel('Diagnostics', dim),

              // Motor temp
              _MotorTempCard(
                temp: data?.motorTempCelsius ?? 0,
                isDark: isDark,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Big lock button ─────────────────────────────

class _BigLockButton extends StatelessWidget {
  final VehicleProvider vehicle;
  final bool isDark;
  const _BigLockButton({required this.vehicle, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final data     = vehicle.data;
    final isLocked = data?.isLocked ?? true;
    final pending  = vehicle.lockPending;
    final error    = vehicle.lockError;
    final canTap   = data != null && !pending &&
        vehicle.dataState != DataState.neverConnected;

    final color  = pending
        ? AppColors.cyan
        : isLocked ? AppColors.red : AppColors.green;

    return Column(
      children: [
        GestureDetector(
          onTap: canTap ? vehicle.toggleLock : null,
          child: Container(
            width: 140, height: 140,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withOpacity(0.08),
              border: Border.all(color: color.withOpacity(0.35), width: 2),
              boxShadow: [
                BoxShadow(color: color.withOpacity(0.15), blurRadius: 40)],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                pending
                    ? SizedBox(
                        width: 40, height: 40,
                        child: CircularProgressIndicator(
                          color: AppColors.cyan, strokeWidth: 2))
                    : Text(
                        isLocked ? '🔒' : '🔓',
                        style: TextStyle(
                          fontSize: 48,
                          shadows: [Shadow(
                            color: color.withOpacity(0.6), blurRadius: 12)],
                        ),
                      ),
                const SizedBox(height: 6),
                Text(
                  pending ? 'SENDING...' :
                  isLocked ? 'TAP TO UNLOCK' : 'TAP TO LOCK',
                  style: GoogleFonts.orbitron(
                    fontSize: 9, fontWeight: FontWeight.w700,
                    color: color, letterSpacing: 0.2),
                ),
              ],
            ),
          ),
        ),
        if (error != null) ...[
          const SizedBox(height: 8),
          Text(error,
            style: GoogleFonts.rajdhani(
              fontSize: 12, color: AppColors.red)),
        ] else ...[
          const SizedBox(height: 8),
          Text(
            data != null
                ? (isLocked ? 'Vehicle is secured' : 'Tap to lock vehicle')
                : 'Connecting...',
            style: GoogleFonts.rajdhani(
              fontSize: 12, color: isDark ? AppColors.darkDim : AppColors.lightDim),
          ),
        ],
        const SizedBox(height: 12),
      ],
    );
  }
}

class _VehicleInfoCard extends StatelessWidget {
  final VehicleProvider vehicle;
  final bool isDark;
  const _VehicleInfoCard({required this.vehicle, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final card   = isDark ? AppColors.darkCard   : AppColors.lightCard;
    final border = isDark ? AppColors.darkBorder  : AppColors.lightBorder;
    final text   = isDark ? AppColors.darkText     : AppColors.lightText;
    final dim    = isDark ? AppColors.darkDim      : AppColors.lightDim;
    final pct    = vehicle.data?.batteryPercent ?? 0;
    final color  = AppColors.batteryColor(pct);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
      ),
      child: Row(children: [
        // Mini battery ring
        SizedBox(
          width: 60, height: 60,
          child: Stack(alignment: Alignment.center, children: [
            CircularProgressIndicator(
              value: pct / 100,
              backgroundColor: Colors.white.withOpacity(0.07),
              valueColor: AlwaysStoppedAnimation(color),
              strokeWidth: 5,
            ),
            Text('$pct%',
              style: GoogleFonts.orbitron(
                fontSize: 11, fontWeight: FontWeight.w700,
                color: color)),
          ]),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('VALORIAN EV',
                style: GoogleFonts.orbitron(
                  fontSize: 15, fontWeight: FontWeight.w900,
                  color: text, letterSpacing: 0.06)),
              Text('Team Valorian · Unit 01',
                style: GoogleFonts.rajdhani(fontSize: 12, color: dim)),
            ]),
        ),
      ]),
    );
  }
}

class _MotorTempCard extends StatelessWidget {
  final double temp;
  final bool isDark;
  const _MotorTempCard({required this.temp, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final card   = isDark ? AppColors.darkCard  : AppColors.lightCard;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final text   = isDark ? AppColors.darkText    : AppColors.lightText;
    final dim    = isDark ? AppColors.darkDim     : AppColors.lightDim;

    // TODO: Adjust thresholds based on your motor specs
    final statusColor = temp < 50
        ? AppColors.green : temp < 70 ? AppColors.orange : AppColors.red;
    final statusText  = temp < 50 ? 'NORMAL' : temp < 70 ? 'WARM' : 'HOT';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
      ),
      child: Row(children: [
        Container(
          width: 40, height: 40,
          decoration: BoxDecoration(
            color: AppColors.cyan.withOpacity(0.08),
            borderRadius: BorderRadius.circular(12)),
          child: const Center(child: Text('🌡️', style: TextStyle(fontSize: 20))),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Motor Temperature',
                style: GoogleFonts.rajdhani(
                  fontSize: 10, color: dim, letterSpacing: 0.15,
                  fontWeight: FontWeight.w600)),
              Text('${temp.toStringAsFixed(1)} °C',
                style: GoogleFonts.orbitron(
                  fontSize: 20, fontWeight: FontWeight.w700,
                  color: AppColors.cyan)),
              const SizedBox(height: 4),
              LinearProgressIndicator(
                value: (temp / 100).clamp(0, 1),
                backgroundColor: Colors.white.withOpacity(0.06),
                valueColor: AlwaysStoppedAnimation(statusColor),
                minHeight: 3,
              ),
            ]),
        ),
        Text(statusText,
          style: GoogleFonts.orbitron(
            fontSize: 10, color: statusColor,
            fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

// ── Shared helpers ──────────────────────────────

class _ToggleCard extends StatelessWidget {
  final bool isDark;
  final List<Widget> children;
  const _ToggleCard({required this.isDark, required this.children});

  @override
  Widget build(BuildContext context) {
    final card   = isDark ? AppColors.darkCard   : AppColors.lightCard;
    final border = isDark ? AppColors.darkBorder  : AppColors.lightBorder;
    return Container(
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
      ),
      child: Column(children: children),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  final String icon, label, sub;
  final Color iconBg;
  final bool value, isDark, isLast;
  final ValueChanged<bool> onChanged;

  const _ToggleRow({
    required this.icon,
    required this.label,
    required this.sub,
    required this.iconBg,
    required this.value,
    required this.isDark,
    required this.onChanged,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final text   = isDark ? AppColors.darkText    : AppColors.lightText;
    final dim    = isDark ? AppColors.darkDim     : AppColors.lightDim;

    return Column(children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(children: [
          Container(
            width: 38, height: 38,
            decoration: BoxDecoration(
              color: iconBg, borderRadius: BorderRadius.circular(11)),
            child: Center(child: Text(icon,
                style: const TextStyle(fontSize: 18))),
          ),
          const SizedBox(width: 14),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: GoogleFonts.rajdhani(
                fontSize: 14, fontWeight: FontWeight.w600, color: text)),
              Text(sub, style: GoogleFonts.rajdhani(
                fontSize: 11, color: dim)),
            ],
          )),
          Switch(
            value: value, onChanged: onChanged,
            activeColor: AppColors.cyan,
            inactiveTrackColor: Colors.white.withOpacity(0.06),
          ),
        ]),
      ),
      if (!isLast) Divider(height: 1, color: border),
    ]);
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;
  final Color color;
  const _SectionLabel(this.label, this.color);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8, left: 2),
    child: Text(label.toUpperCase(),
      style: GoogleFonts.orbitron(
        fontSize: 9, letterSpacing: 0.22,
        color: color, fontWeight: FontWeight.w700)),
  );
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
