import 'package:flutter/material.dart';

/// Paleta do Workin Design System (acento funcional + neutros quentes).
class AppColors {
  AppColors._();

  static const Color primary = Color(0xFF5B0B99);
  static const Color primaryDark = Color(0xFF470879);
  static const Color primaryLight = Color(0xFFF3EAFA);

  static const Color dark = Color(0xFF121212);
  static const Color darkCard = Color(0xFF3D3D3B);
  static const Color darkSurface = Color(0xFF2B2B2A);

  static const Color background = Color(0xFFFAFAF8);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFF4F4F1);

  static const Color textPrimary = Color(0xFF121212);
  static const Color textSecondary = Color(0xFF6F6F6B);
  static const Color textTertiary = Color(0xFFA3A39E);
  static const Color textLight = Color(0xFFFFFFFF);

  static const Color success = Color(0xFF1E8E5A);
  static const Color successLight = Color(0xFFE7F4EC);
  static const Color warning = Color(0xFFA86A00);
  static const Color warningLight = Color(0xFFFBF1DE);
  static const Color error = Color(0xFFCC3B30);
  static const Color errorLight = Color(0xFFFBEAE8);
  static const Color info = Color(0xFF5B0B99);
  static const Color infoLight = Color(0xFFF3EAFA);

  static const Color border = Color(0xFFE8E8E5);
  static const Color divider = Color(0xFFEEEEEB);

  static const Color statusAgendado = Color(0xFF5B0B99);
  static const Color statusEmAndamento = Color(0xFFA86A00);
  static const Color statusConcluido = Color(0xFF1E8E5A);
  static const Color statusCancelado = Color(0xFFCC3B30);
  static const Color statusPendente = Color(0xFFA86A00);

  static const Color online = Color(0xFF1E8E5A);
  static const Color offline = Color(0xFFA3A39E);

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF5B0B99), Color(0xFF470879)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient darkGradient = LinearGradient(
    colors: [Color(0xFF121212), Color(0xFF3D3D3B)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
