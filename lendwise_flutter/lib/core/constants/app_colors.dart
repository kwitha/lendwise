import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // ── Brand ──────────────────────────────────────────────────────
  static const Color primary       = Color(0xFF1A56DB); // vibrant blue
  static const Color primaryDark   = Color(0xFF1239A6); // deeper blue
  static const Color primaryLight  = Color(0xFF3B82F6); // lighter blue
  static const Color accent        = Color(0xFF06B6D4); // cyan accent
  static const Color accentGreen   = Color(0xFF10B981); // success green
  static const Color accentOrange  = Color(0xFFF59E0B); // warning amber
  static const Color accentRed     = Color(0xFFEF4444); // danger red
  static const Color accentPurple  = Color(0xFF8B5CF6); // purple accent

  // ── Neutrals ──────────────────────────────────────────────────
  static const Color white         = Color(0xFFFFFFFF);
  static const Color background    = Color(0xFFF8FAFC);
  static const Color surface       = Color(0xFFFFFFFF);
  static const Color surfaceVariant= Color(0xFFF1F5F9);
  static const Color border        = Color(0xFFE2E8F0);
  static const Color divider       = Color(0xFFE2E8F0);

  // ── Text ──────────────────────────────────────────────────────
  static const Color textPrimary   = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textTertiary  = Color(0xFF94A3B8);
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  // ── Role Colors ───────────────────────────────────────────────
  static const Color adminColor       = Color(0xFF7C3AED); // purple
  static const Color officerColor     = Color(0xFF1A56DB); // blue
  static const Color chairColor       = Color(0xFFD97706); // amber
  static const Color treasurerColor   = Color(0xFF059669); // green
  static const Color secretaryColor   = Color(0xFF0284C7); // sky
  static const Color memberColor      = Color(0xFF64748B); // slate

  // ── Status Colors ─────────────────────────────────────────────
  static const Color statusActive    = Color(0xFF10B981);
  static const Color statusPending   = Color(0xFFF59E0B);
  static const Color statusSuspended = Color(0xFFEF4444);
  static const Color statusCompleted = Color(0xFF6366F1);
  static const Color statusTraining  = Color(0xFF06B6D4);
  static const Color statusRejected  = Color(0xFFEF4444);
  static const Color statusExpired   = Color(0xFF94A3B8);

  // ── Gradients ─────────────────────────────────────────────────
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF1A56DB), Color(0xFF06B6D4)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cardGradient = LinearGradient(
    colors: [Color(0xFF1239A6), Color(0xFF1A56DB)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient greenGradient = LinearGradient(
    colors: [Color(0xFF059669), Color(0xFF10B981)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient orangeGradient = LinearGradient(
    colors: [Color(0xFFD97706), Color(0xFFF59E0B)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}