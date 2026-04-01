import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/app_colors.dart';
import '../../../models/vehicle_data.dart';
import '../../../providers/vehicle_provider.dart';

class LockCard extends StatelessWidget {
  final VehicleProvider vehicle;
  final bool isDark;

  const LockCard({super.key, required this.vehicle, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final card   = isDark ? AppColors.darkCard   : AppColors.lightCard;
    final border = isDark ? AppColors.darkBorder  : AppColors.lightBorder;
    final text   = isDark ? AppColors.darkText     : AppColors.lightText;
    final dim    = isDark ? AppColors.darkDim      : AppColors.lightDim;

    final data         = vehicle.data;
    final isLocked     = data?.isLocked ?? true;
    final lockPending  = vehicle.lockPending;
    final lockError    = vehicle.lockError;
    final canInteract  = data != null &&
        vehicle.dataState != DataState.neverConnected && !lockPending;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Text(
            isLocked ? '🔒' : '🔓',
            style: const TextStyle(fontSize: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isLocked ? 'LOCKED' : 'UNLOCKED',
                  style: GoogleFonts.orbitron(
                    fontSize: 13, fontWeight: FontWeight.w700,
                    color: isLocked ? AppColors.red : AppColors.green,
                    letterSpacing: 0.1,
                  ),
                ),
                if (lockError != null)
                  Text(lockError,
                    style: GoogleFonts.rajdhani(
                      fontSize: 11, color: AppColors.red)),
              ],
            ),
          ),
          // Toggle switch
          lockPending
              ? SizedBox(
                  width: 20, height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.cyan,
                  ),
                )
              : GestureDetector(
                  onTap: canInteract ? vehicle.toggleLock : null,
                  child: Opacity(
                    opacity: canInteract ? 1.0 : 0.3,
                    child: _ToggleSwitch(isOn: !isLocked),
                  ),
                ),
        ],
      ),
    );
  }
}

class _ToggleSwitch extends StatelessWidget {
  final bool isOn;
  const _ToggleSwitch({required this.isOn});

  @override
  Widget build(BuildContext context) {
    final color = isOn ? AppColors.green : AppColors.red;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: 48, height: 26,
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Stack(
        children: [
          AnimatedPositioned(
            duration: const Duration(milliseconds: 250),
            top: 4,
            left: isOn ? null : 4,
            right: isOn ? 4  : null,
            child: Container(
              width: 18, height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle, color: color,
                boxShadow: [BoxShadow(
                  color: color.withOpacity(0.5), blurRadius: 6)],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
