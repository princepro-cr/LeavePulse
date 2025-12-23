import 'package:flutter/material.dart';

class AppColors {
  // Primary Colors
  static const Color primary = Color(0xFF2563EB);
  static const Color primaryDark = Color(0xFF1D4ED8);
  static const Color primaryLight = Color(0xFF3B82F6);
  
  // Secondary Colors
  static const Color secondary = Color(0xFF8B5CF6);
  
  // Status Colors
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);
  
  // Neutral Colors
  static const Color neutral = Color(0xFF6B7280);
  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFE5E7EB);
  
  // Text Colors
  static const Color textPrimary = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textTertiary = Color(0xFF9CA3AF);
  
  // Leave Type Colors
  static const Color leaveAnnual = Color(0xFF0EA5E9);
  static const Color leaveSick = Color(0xFFF97316);
  static const Color leaveCasual = Color(0xFF8B5CF6);
  static const Color leaveMaternity = Color(0xFFEC4899);
  static const Color leavePaternity = Color(0xFF10B981);
  static const Color leaveUnpaid = Color(0xFF6B7280);
  
  // Gradients
  static const Gradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary, primaryDark],
  );
}