import 'package:flutter/material.dart';

/// ─────────────────────────────────────────────
///  AppColors — single source of truth for all
///  colours used across the Valorian EV app.
/// ─────────────────────────────────────────────
class AppColors {
  AppColors._();

  // ── Brand / Accent ─────────────────────────
  static const Color cyan    = Color(0xFF00DCFF);
  static const Color green   = Color(0xFF00FF88);
  static const Color orange  = Color(0xFFFF8C00);
  static const Color red     = Color(0xFFFF3355);
  static const Color purple  = Color(0xFFB46CFF);
  static const Color yellow  = Color(0xFFFFD600);

  // ── Dark Theme ─────────────────────────────
  static const Color darkBg      = Color(0xFF06070D);
  static const Color darkSurface = Color(0xFF0D0F1A);
  static const Color darkCard    = Color(0xFF111320);
  static const Color darkBorder  = Color(0x1F00DCFF); // cyan 12%
  static const Color darkText    = Color(0xFFE8EDF5);
  static const Color darkDim     = Color(0x73E8EDF5); // text 45%

  // ── Light Theme ────────────────────────────
  static const Color lightBg      = Color(0xFFF0F4FA);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightCard    = Color(0xFFFFFFFF);
  static const Color lightBorder  = Color(0x1F0064FF); // blue 12%
  static const Color lightText    = Color(0xFF0A0E1A);
  static const Color lightDim     = Color(0x730A0E1A); // text 45%
  static const Color lightAccent  = Color(0xFF0070FF);

  // ── Battery colours ────────────────────────
  static Color batteryColor(int percent) {
    if (percent > 50) return green;
    if (percent > 20) return orange;
    return red;
  }

  // ── Connection status colours ──────────────
  static const Color statusBle        = green;
  static const Color statusApi        = cyan;
  static const Color statusScanning   = orange;
  static const Color statusOffline    = red;
}
