import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../providers/theme_provider.dart';
import '../../providers/profile_provider.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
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
class _SettingsScreenState extends State<SettingsScreen> {
  double _speedLimit = 25;

  // Notification preferences (persisted via SharedPreferences in production)
  // TODO: Load/save these from SharedPreferences and sync with FastAPI
  bool _notifAntiTheft    = true;
  bool _notifGeofence     = true;
  bool _notifLowBattery   = true;
  bool _notifOverspeed    = false;
  bool _notifDisconnect   = true;
  bool _autoLockOnBreach  = false;

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final isDark        = themeProvider.isDark;

    final bg     = isDark ? AppColors.darkBg      : AppColors.lightBg;
    final card   = isDark ? AppColors.darkCard    : AppColors.lightCard;
    final border = isDark ? AppColors.darkBorder   : AppColors.lightBorder;
    final text   = isDark ? AppColors.darkText      : AppColors.lightText;
    final dim    = isDark ? AppColors.darkDim       : AppColors.lightDim;
    final accent = isDark ? AppColors.cyan          : AppColors.lightAccent;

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
                Text('SETTINGS', style: GoogleFonts.orbitron(
                    fontSize: 14, fontWeight: FontWeight.w700,
                    color: text, letterSpacing: 0.18)),
              ]),
              const SizedBox(height: 16),

              // Profile card
              _ProfileCard(isDark: isDark),
              const SizedBox(height: 14),

              // ── APPEARANCE ───────────────────
              _SectionLabel('Appearance', dim),
              _Card(isDark: isDark, child: Column(children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(children: [
                    Row(children: [
                      _IconBox('🎨', AppColors.purple.withOpacity(0.1)),
                      const SizedBox(width: 14),
                      Expanded(child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('App Theme', style: GoogleFonts.rajdhani(
                              fontSize: 14, fontWeight: FontWeight.w600,
                              color: text)),
                          Text(isDark ? 'Dark mode active' : 'Light mode active',
                              style: GoogleFonts.rajdhani(
                                  fontSize: 11, color: dim)),
                        ],
                      )),
                    ]),
                    const SizedBox(height: 12),
                    Row(children: [
                      // Dark option
                      Expanded(child: _ThemeOption(
                        label: 'DARK',
                        isDark: true,
                        isSelected: isDark,
                        onTap: () => themeProvider.setDark(true),
                      )),
                      const SizedBox(width: 8),
                      // Light option
                      Expanded(child: _ThemeOption(
                        label: 'LIGHT',
                        isDark: false,
                        isSelected: !isDark,
                        onTap: () => themeProvider.setDark(false),
                      )),
                    ]),
                  ]),
                ),
              ])),
              const SizedBox(height: 14),

              // ── VEHICLE ──────────────────────
              _SectionLabel('Vehicle', dim),
              _Card(isDark: isDark, child: Column(children: [
                // BLE device
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(children: [
                    Row(children: [
                      _IconBox('📡', AppColors.green.withOpacity(0.1)),
                      const SizedBox(width: 14),
                      Expanded(child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('BLE Device', style: GoogleFonts.rajdhani(
                              fontSize: 14, fontWeight: FontWeight.w600,
                              color: text)),
                          Text('Connected vehicle', style: GoogleFonts.rajdhani(
                              fontSize: 11, color: dim)),
                        ],
                      )),
                      _Badge('LINKED', AppColors.green),
                    ]),
                    const SizedBox(height: 10),
                    // BLE device info row
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.green.withOpacity(0.04),
                        border: Border.all(
                            color: AppColors.green.withOpacity(0.15)),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(children: [
                        // Pulsing dot
                        Container(width: 8, height: 8,
                          decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.green,
                              boxShadow: [BoxShadow(
                                  color: AppColors.green.withOpacity(0.5),
                                  blurRadius: 6)]),
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('ValorianEV_Unit01',
                                style: GoogleFonts.rajdhani(
                                    fontSize: 13, fontWeight: FontWeight.w600,
                                    color: text)),
                            Text('Signal: Strong · ESP32',
                                style: GoogleFonts.rajdhani(
                                    fontSize: 10, color: dim)),
                          ],
                        )),
                        // TODO: Implement BLE disconnect
                        TextButton(
                          onPressed: () {
                            // TODO: vehicle.disconnect()
                          },
                          child: Text('Disconnect',
                              style: GoogleFonts.rajdhani(
                                  fontSize: 11, color: AppColors.red,
                                  fontWeight: FontWeight.w700)),
                        ),
                      ]),
                    ),
                  ]),
                ),
                Divider(height: 1, color: border),
                // Speed limit slider
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(children: [
                    Row(children: [
                      _IconBox('🚦', AppColors.orange.withOpacity(0.1)),
                      const SizedBox(width: 14),
                      Expanded(child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Speed Limit', style: GoogleFonts.rajdhani(
                              fontSize: 14, fontWeight: FontWeight.w600,
                              color: text)),
                          Text('Toggle on Control screen to activate',
                              style: GoogleFonts.rajdhani(
                                  fontSize: 11, color: dim)),
                        ],
                      )),
                    ]),
                    const SizedBox(height: 12),
                    Row(children: [
                      Text('${_speedLimit.toInt()}',
                          style: GoogleFonts.orbitron(
                              fontSize: 28, fontWeight: FontWeight.w900,
                              color: AppColors.orange)),
                      Text(' km/h',
                          style: GoogleFonts.rajdhani(
                              fontSize: 14, color: dim)),
                    ]),
                    SliderTheme(
                      data: SliderThemeData(
                        trackHeight: 4,
                        thumbColor: AppColors.orange,
                        activeTrackColor: AppColors.orange,
                        inactiveTrackColor: Colors.white.withOpacity(0.08),
                        overlayColor: AppColors.orange.withOpacity(0.2),
                        thumbShape: const RoundSliderThumbShape(
                            enabledThumbRadius: 8),
                      ),
                      child: Slider(
                        value: _speedLimit,
                        min: 10, max: 80, divisions: 7,
                        onChanged: (v) {
                          setState(() => _speedLimit = v);
                          // TODO: Persist to SharedPreferences
                          // TODO: When toggle is ON, send to ESP32:
                          //   BleService().sendSpeedLimit(v.toInt())
                        },
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: ['10','30','50','80']
                          .map((l) => Text(l, style: GoogleFonts.rajdhani(
                          fontSize: 10, color: dim)))
                          .toList(),
                    ),
                  ]),
                ),
                Divider(height: 1, color: border),
                // Auto-lock on breach
                _ToggleSettingRow(
                  icon: '🛡️',
                  iconBg: AppColors.cyan.withOpacity(0.1),
                  label: 'Auto-Lock on Breach',
                  sub: 'Lock vehicle when exits geofence',
                  value: _autoLockOnBreach,
                  isDark: isDark,
                  isLast: true,
                  onChanged: (v) {
                    setState(() => _autoLockOnBreach = v);
                    // TODO: Persist to SharedPreferences + sync to FastAPI
                  },
                ),
              ])),
              const SizedBox(height: 14),

              // ── NOTIFICATIONS ─────────────────
              _SectionLabel('Notifications', dim),
              _Card(isDark: isDark, child: Column(children: [
                _ToggleSettingRow(icon: '🚨', iconBg: AppColors.red.withOpacity(0.1),
                    label: 'Anti-Theft', sub: 'Movement while locked',
                    value: _notifAntiTheft, isDark: isDark,
                    onChanged: (v) => setState(() => _notifAntiTheft = v)),
                _ToggleSettingRow(icon: '📍', iconBg: AppColors.cyan.withOpacity(0.1),
                    label: 'Geofence Breach', sub: 'Vehicle exits safe zone',
                    value: _notifGeofence, isDark: isDark,
                    onChanged: (v) => setState(() => _notifGeofence = v)),
                _ToggleSettingRow(icon: '🔋', iconBg: AppColors.orange.withOpacity(0.1),
                    label: 'Low Battery', sub: 'Notify below 20%',
                    value: _notifLowBattery, isDark: isDark,
                    onChanged: (v) => setState(() => _notifLowBattery = v)),
                _ToggleSettingRow(icon: '🚦', iconBg: AppColors.orange.withOpacity(0.1),
                    label: 'Overspeed', sub: 'Exceeds speed limit',
                    value: _notifOverspeed, isDark: isDark,
                    onChanged: (v) => setState(() => _notifOverspeed = v)),
                _ToggleSettingRow(icon: '📡', iconBg: AppColors.purple.withOpacity(0.1),
                    label: 'Connection Lost', sub: 'BLE or API disconnect',
                    value: _notifDisconnect, isDark: isDark,
                    isLast: true,
                    onChanged: (v) => setState(() => _notifDisconnect = v)),
              ])),
              const SizedBox(height: 14),

              // ── ABOUT ──────────────────────────
              _SectionLabel('About', dim),
              _Card(isDark: isDark, child: Column(children: [
                _InfoRow('App Version',       'v1.0.0', false, isDark),
                _InfoRow('Firmware Version',  'ESP32-v2.1.4', true, isDark),
                _InfoRow('Vehicle Unit',      'ValorianEV_Unit01', false, isDark),
                _InfoRow('Data & Privacy',    '›', false, isDark, isLast: true),
              ])),
              const SizedBox(height: 16),

              // Danger zone
              GestureDetector(
                onTap: () {
                  // TODO: Show confirmation dialog before clearing
                  // RideProvider().clearAllRides()
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.red.withOpacity(0.07),
                    border: Border.all(color: AppColors.red.withOpacity(0.2)),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('🗑️', style: TextStyle(fontSize: 18)),
                      const SizedBox(width: 8),
                      Text('Clear All Ride Data',
                          style: GoogleFonts.rajdhani(
                              fontSize: 15, fontWeight: FontWeight.w700,
                              color: AppColors.red, letterSpacing: 0.04)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Supporting widgets ──────────────────────────

class _ThemeOption extends StatelessWidget {
  final String label;
  final bool isDark, isSelected;
  final VoidCallback onTap;

  const _ThemeOption({
    required this.label,
    required this.isDark,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = isDark ? AppColors.cyan : AppColors.lightAccent;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.08) : Colors.white.withOpacity(0.03),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: isSelected ? color.withOpacity(0.3) : Colors.white.withOpacity(0.08)),
        ),
        child: Column(children: [
          Container(
            width: double.infinity, height: 36,
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkBg : AppColors.lightBg,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                  color: isDark
                      ? AppColors.cyan.withOpacity(0.2)
                      : AppColors.lightAccent.withOpacity(0.15)),
            ),
            alignment: Alignment.bottomRight,
            padding: const EdgeInsets.all(6),
            child: Container(
              width: 8, height: 8,
              decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isDark ? AppColors.cyan : AppColors.lightAccent),
            ),
          ),
          const SizedBox(height: 6),
          Text(label,
              style: GoogleFonts.orbitron(
                  fontSize: 11, fontWeight: FontWeight.w600,
                  color: isSelected ? color : Colors.white.withOpacity(0.3),
                  letterSpacing: 0.06)),
        ]),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  final bool isDark;
  const _ProfileCard({required this.isDark});

  @override
  Widget build(BuildContext context) {
    final card   = isDark ? AppColors.darkCard   : AppColors.lightCard;
    final border = isDark ? AppColors.darkBorder  : AppColors.lightBorder;
    final text   = isDark ? AppColors.darkText     : AppColors.lightText;
    final dim    = isDark ? AppColors.darkDim      : AppColors.lightDim;
    final accent = isDark ? AppColors.cyan         : AppColors.lightAccent;

    // Read active profile from ProfileProvider
    final profile = context.watch<ProfileProvider>().activeProfile;
    final name    = profile?.name  ?? 'Team Valorian';
    final role    = profile?.role  ?? 'PCCOE';
    final emoji   = profile?.emoji ?? '👩‍💻';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: border),
      ),
      child: Row(children: [
        Container(
          width: 52, height: 52,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
                colors: [
                  AppColors.cyan.withOpacity(0.3),
                  AppColors.purple.withOpacity(0.3)]),
            border: Border.all(color: AppColors.cyan.withOpacity(0.25)),
          ),
          child: Center(child: Text(emoji,
              style: const TextStyle(fontSize: 24))),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name,
                style: GoogleFonts.rajdhani(
                    fontSize: 18, fontWeight: FontWeight.w700, color: text)),
            Text(role,
                style: GoogleFonts.rajdhani(fontSize: 12, color: dim)),
            Text('⚡ TEAM VALORIAN',
                style: GoogleFonts.orbitron(
                    fontSize: 9, color: accent, letterSpacing: 0.1)),
          ],
        )),
        TextButton(
          onPressed: () => Navigator.pushNamed(context, '/profiles'),
          child: Text('Manage ›',
              style: GoogleFonts.rajdhani(
                  fontSize: 12, color: accent, fontWeight: FontWeight.w700)),
        ),
      ]),
    );
  }
}

class _Card extends StatelessWidget {
  final bool isDark;
  final Widget child;
  const _Card({required this.isDark, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
          color: isDark ? AppColors.darkCard : AppColors.lightCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.lightBorder)),
      child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: child),
    );
  }
}

class _ToggleSettingRow extends StatelessWidget {
  final String icon, label, sub;
  final Color iconBg;
  final bool value, isDark, isLast;
  final ValueChanged<bool> onChanged;

  const _ToggleSettingRow({
    required this.icon,
    required this.iconBg,
    required this.label,
    required this.sub,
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
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(children: [
          _IconBox(icon, iconBg),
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
            activeColor: isDark ? AppColors.cyan : AppColors.lightAccent,
            inactiveTrackColor: Colors.white.withOpacity(0.05),
          ),
        ]),
      ),
      if (!isLast) Divider(height: 1, color: border),
    ]);
  }
}

class _InfoRow extends StatelessWidget {
  final String label, value;
  final bool isAccent, isDark, isLast;

  const _InfoRow(this.label, this.value, this.isAccent, this.isDark,
      {this.isLast = false});

  @override
  Widget build(BuildContext context) {
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final text   = isDark ? AppColors.darkText    : AppColors.lightText;
    final dim    = isDark ? AppColors.darkDim     : AppColors.lightDim;
    final accent = isDark ? AppColors.cyan        : AppColors.lightAccent;

    return Column(children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(children: [
          Text(label, style: GoogleFonts.rajdhani(
              fontSize: 13, color: dim)),
          const Spacer(),
          Text(value, style: GoogleFonts.rajdhani(
              fontSize: 13, fontWeight: FontWeight.w600,
              color: isAccent ? accent : text)),
        ]),
      ),
      if (!isLast) Divider(height: 1, color: border),
    ]);
  }
}

class _IconBox extends StatelessWidget {
  final String icon;
  final Color bg;
  const _IconBox(this.icon, this.bg);

  @override
  Widget build(BuildContext context) => Container(
    width: 38, height: 38,
    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(11)),
    child: Center(child: Text(icon, style: const TextStyle(fontSize: 18))),
  );
}

class _Badge extends StatelessWidget {
  final String label;
  final Color color;
  const _Badge(this.label, this.color);

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: color.withOpacity(0.1),
      borderRadius: BorderRadius.circular(100),
      border: Border.all(color: color.withOpacity(0.2)),
    ),
    child: Text(label, style: GoogleFonts.orbitron(
        fontSize: 10, fontWeight: FontWeight.w700,
        color: color, letterSpacing: 0.1)),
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
