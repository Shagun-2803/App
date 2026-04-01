import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../models/user_profile.dart';
import '../../providers/profile_provider.dart';
import '../../providers/theme_provider.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final profiles = context.watch<ProfileProvider>();
    final isDark   = context.watch<ThemeProvider>().isDark;

    final bg     = isDark ? AppColors.darkBg     : AppColors.lightBg;
    final text   = isDark ? AppColors.darkText    : AppColors.lightText;
    final dim    = isDark ? AppColors.darkDim     : AppColors.lightDim;
    final accent = isDark ? AppColors.cyan        : AppColors.lightAccent;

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
              Text('PROFILES', style: GoogleFonts.orbitron(
                  fontSize: 14, fontWeight: FontWeight.w700,
                  color: text, letterSpacing: 0.18)),
              const Spacer(),
              // Add new user button
              GestureDetector(
                onTap: () => _showEditSheet(
                    context, isDark, profiles, null),
                child: Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                      shape: BoxShape.circle, color: accent,
                      boxShadow: [BoxShadow(
                          color: accent.withOpacity(0.35), blurRadius: 12)]),
                  child: const Center(child: Text('+',
                      style: TextStyle(
                          fontSize: 22, color: Colors.black,
                          fontWeight: FontWeight.w700))),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 20),

          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                Text('TEAM MEMBERS',
                    style: GoogleFonts.orbitron(
                        fontSize: 9, letterSpacing: 0.22,
                        color: dim, fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                ...profiles.profiles.map((p) => _ProfileCard(
                  profile: p,
                  isDark: isDark,
                  onTap: () => profiles.setActive(p.id),
                  onEdit: () => _showEditSheet(
                      context, isDark, profiles, p),
                  onDelete: profiles.profiles.length > 1
                      ? () => _confirmDelete(context, profiles, p, isDark)
                      : null,
                )),
                const SizedBox(height: 20),
                // Add user tile
                GestureDetector(
                  onTap: () => _showEditSheet(
                      context, isDark, profiles, null),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: accent.withOpacity(0.2),
                        width: 1.5,
                        // dashed effect via BoxDecoration isn't native —
                        // use solid with low opacity
                      ),
                      color: accent.withOpacity(0.04),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_circle_outline,
                            color: accent, size: 20),
                        const SizedBox(width: 8),
                        Text('Add Team Member',
                            style: GoogleFonts.rajdhani(
                                fontSize: 14, fontWeight: FontWeight.w600,
                                color: accent)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ]),
      ),
    );
  }

  void _showEditSheet(BuildContext context, bool isDark,
      ProfileProvider profiles, UserProfile? existing) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _EditProfileSheet(
        isDark: isDark,
        existing: existing,
        profiles: profiles,
      ),
    );
  }

  void _confirmDelete(BuildContext context, ProfileProvider profiles,
      UserProfile p, bool isDark) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: isDark ? AppColors.darkCard : Colors.white,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        title: Text('Remove ${p.name}?',
            style: GoogleFonts.orbitron(
                fontSize: 13, fontWeight: FontWeight.w700,
                color: isDark ? AppColors.darkText : AppColors.lightText)),
        content: Text('This will delete this profile permanently.',
            style: GoogleFonts.rajdhani(
                fontSize: 14,
                color: isDark ? AppColors.darkDim : AppColors.lightDim)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Cancel',
                  style: GoogleFonts.rajdhani(fontSize: 13,
                      color: isDark ? AppColors.darkDim : AppColors.lightDim))),
          TextButton(
              onPressed: () {
                profiles.deleteProfile(p.id);
                Navigator.pop(context);
              },
              child: Text('Remove',
                  style: GoogleFonts.rajdhani(
                      fontSize: 13, fontWeight: FontWeight.w700,
                      color: AppColors.red))),
        ],
      ),
    );
  }
}

// ── Profile Card ─────────────────────────────────────────────────────────────

class _ProfileCard extends StatelessWidget {
  final UserProfile profile;
  final bool isDark;
  final VoidCallback onTap, onEdit;
  final VoidCallback? onDelete;

  const _ProfileCard({
    required this.profile,
    required this.isDark,
    required this.onTap,
    required this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final card   = isDark ? AppColors.darkCard   : AppColors.lightCard;
    final border = isDark ? AppColors.darkBorder  : AppColors.lightBorder;
    final text   = isDark ? AppColors.darkText     : AppColors.lightText;
    final dim    = isDark ? AppColors.darkDim      : AppColors.lightDim;
    final accent = isDark ? AppColors.cyan         : AppColors.lightAccent;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: profile.isActive
              ? accent.withOpacity(0.06) : card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: profile.isActive
                  ? accent.withOpacity(0.35) : border,
              width: profile.isActive ? 1.5 : 1),
        ),
        child: Row(children: [
          // Avatar
          Stack(children: [
            Container(
              width: 52, height: 52,
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: LinearGradient(
                      colors: profile.isActive
                          ? [accent.withOpacity(0.3),
                        AppColors.purple.withOpacity(0.3)]
                          : [Colors.white.withOpacity(0.08),
                        Colors.white.withOpacity(0.04)]),
                  border: Border.all(
                      color: profile.isActive
                          ? accent.withOpacity(0.3)
                          : border)),
              child: Center(child: Text(profile.emoji,
                  style: const TextStyle(fontSize: 24))),
            ),
            // Active indicator dot
            if (profile.isActive)
              Positioned(
                bottom: 0, right: 0,
                child: Container(
                  width: 14, height: 14,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.green,
                    border: Border.all(
                        color: isDark
                            ? AppColors.darkCard : Colors.white,
                        width: 2),
                    boxShadow: [BoxShadow(
                        color: AppColors.green.withOpacity(0.5),
                        blurRadius: 4)],
                  ),
                ),
              ),
          ]),
          const SizedBox(width: 14),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Text(profile.name,
                    style: GoogleFonts.rajdhani(
                        fontSize: 16, fontWeight: FontWeight.w700,
                        color: text)),
                if (profile.isActive) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                        color: accent.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(100),
                        border: Border.all(
                            color: accent.withOpacity(0.25))),
                    child: Text('ACTIVE',
                        style: GoogleFonts.orbitron(
                            fontSize: 8, color: accent,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.1)),
                  ),
                ],
              ]),
              Text(profile.role,
                  style: GoogleFonts.rajdhani(
                      fontSize: 12, color: dim)),
            ],
          )),
          // Edit button
          IconButton(
            onPressed: onEdit,
            icon: Icon(Icons.edit_outlined,
                size: 18, color: dim),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
          if (onDelete != null) ...[
            const SizedBox(width: 10),
            IconButton(
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline,
                  size: 18, color: AppColors.red),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ],
        ]),
      ),
    );
  }
}

// ── Edit/Add Profile Sheet ───────────────────────────────────────────────────

class _EditProfileSheet extends StatefulWidget {
  final bool isDark;
  final UserProfile? existing;
  final ProfileProvider profiles;

  const _EditProfileSheet({
    required this.isDark,
    required this.existing,
    required this.profiles,
  });

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  late TextEditingController _nameCtrl;
  late TextEditingController _roleCtrl;
  late String _selectedEmoji;
  bool _saving = false;

  static const _emojis = [
    '👩‍💻','👨‍💻','🧑‍💻','👩‍🔧','👨‍🔧','🧑‍🔧',
    '👩‍🎓','👨‍🎓','🧑‍🎓','⚡','🏍️','🔋',
  ];

  @override
  void initState() {
    super.initState();
    _nameCtrl      = TextEditingController(
        text: widget.existing?.name ?? '');
    _roleCtrl      = TextEditingController(
        text: widget.existing?.role ?? '');
    _selectedEmoji = widget.existing?.emoji ?? '👩‍💻';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _roleCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty) return;
    setState(() => _saving = true);

    if (widget.existing != null) {
      await widget.profiles.updateProfile(
        id:    widget.existing!.id,
        name:  _nameCtrl.text.trim(),
        role:  _roleCtrl.text.trim(),
        emoji: _selectedEmoji,
      );
    } else {
      await widget.profiles.addProfile(
        name:  _nameCtrl.text.trim(),
        role:  _roleCtrl.text.trim(),
        emoji: _selectedEmoji,
      );
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final text   = isDark ? AppColors.darkText  : AppColors.lightText;
    final dim    = isDark ? AppColors.darkDim   : AppColors.lightDim;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final card   = isDark ? AppColors.darkCard  : AppColors.lightBg;
    final accent = isDark ? AppColors.cyan      : AppColors.lightAccent;
    final isEdit = widget.existing != null;

    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 16, 20,
          MediaQuery.of(context).viewInsets.bottom + 24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        // Handle
        Container(width: 40, height: 4,
            decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 16),
        Text(isEdit ? 'EDIT PROFILE' : 'NEW PROFILE',
            style: GoogleFonts.orbitron(
                fontSize: 13, fontWeight: FontWeight.w700,
                color: text, letterSpacing: 0.12)),
        const SizedBox(height: 20),

        // Emoji picker
        Text('Choose Avatar',
            style: GoogleFonts.rajdhani(
                fontSize: 11, color: dim, letterSpacing: 0.12,
                fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8, runSpacing: 8,
          children: _emojis.map((e) => GestureDetector(
            onTap: () => setState(() => _selectedEmoji = e),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 44, height: 44,
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: _selectedEmoji == e
                      ? accent.withOpacity(0.12)
                      : card,
                  border: Border.all(
                      color: _selectedEmoji == e
                          ? accent.withOpacity(0.4) : border)),
              child: Center(child: Text(e,
                  style: const TextStyle(fontSize: 22))),
            ),
          )).toList(),
        ),
        const SizedBox(height: 16),

        // Name field
        _InputField(
          controller: _nameCtrl,
          hint: 'Name (e.g. Shagun)',
          isDark: isDark,
        ),
        const SizedBox(height: 10),

        // Role field
        _InputField(
          controller: _roleCtrl,
          hint: 'Role (e.g. App Developer · PCCOE)',
          isDark: isDark,
        ),
        const SizedBox(height: 20),

        // Save button
        GestureDetector(
          onTap: _saving ? null : _save,
          child: Container(
            width: double.infinity, height: 50,
            decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(
                    color: accent.withOpacity(0.3), blurRadius: 16)]),
            child: Center(
              child: _saving
                  ? SizedBox(
                  width: 20, height: 20,
                  child: CircularProgressIndicator(
                      color: Colors.black, strokeWidth: 2))
                  : Text(isEdit ? 'SAVE CHANGES' : 'CREATE PROFILE',
                  style: GoogleFonts.orbitron(
                      fontSize: 12, fontWeight: FontWeight.w700,
                      color: Colors.black, letterSpacing: 0.12)),
            ),
          ),
        ),
      ]),
    );
  }
}

class _InputField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final bool isDark;
  const _InputField({
    required this.controller,
    required this.hint,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      style: GoogleFonts.rajdhani(
          color: isDark ? AppColors.darkText : AppColors.lightText,
          fontSize: 14),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.rajdhani(
            color: isDark ? AppColors.darkDim : AppColors.lightDim,
            fontSize: 14),
        filled: true,
        fillColor: isDark ? AppColors.darkCard : AppColors.lightBg,
        contentPadding: const EdgeInsets.symmetric(
            horizontal: 16, vertical: 12),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
                color: isDark ? AppColors.darkBorder : AppColors.lightBorder)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
                color: isDark ? AppColors.darkBorder : AppColors.lightBorder)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
                color: isDark ? AppColors.cyan : AppColors.lightAccent,
                width: 1.5)),
      ),
    );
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
