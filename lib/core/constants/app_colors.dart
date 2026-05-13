import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const Color primary = Color(0xFF8A05BE);
  static const Color primaryDark = Color(0xFF6E049A);
  static const Color primaryLight = Color(0xFFF3E0FF);

  static const Color dark = Color(0xFF1A1A2E);
  static const Color darkCard = Color(0xFF16213E);
  static const Color darkSurface = Color(0xFF0F3460);

  static const Color background = Color(0xFFF6F6F4);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFF0F0EE);

  static const Color textPrimary = Color(0xFF1A1A1A);
  static const Color textSecondary = Color(0xFF6B6B6B);
  static const Color textTertiary = Color(0xFF9E9E9E);
  static const Color textLight = Color(0xFFFFFFFF);

  static const Color success = Color(0xFF2ECC71);
  static const Color successLight = Color(0xFFD5F5E3);
  static const Color warning = Color(0xFFF39C12);
  static const Color warningLight = Color(0xFFFEF9E7);
  static const Color error = Color(0xFFE74C3C);
  static const Color errorLight = Color(0xFFFDEDEC);
  static const Color info = Color(0xFF3498DB);
  static const Color infoLight = Color(0xFFEBF5FB);

  static const Color border = Color(0xFFE8E8E6);
  static const Color divider = Color(0xFFF0F0EE);

  static const Color statusAgendado = Color(0xFF3498DB);
  static const Color statusEmAndamento = Color(0xFFF39C12);
  static const Color statusConcluido = Color(0xFF2ECC71);
  static const Color statusCancelado = Color(0xFFE74C3C);
  static const Color statusPendente = Color(0xFF9B59B6);

  static const Color online = Color(0xFF2ECC71);
  static const Color offline = Color(0xFF95A5A6);

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF8A05BE), Color(0xFFAB20D4)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient darkGradient = LinearGradient(
    colors: [Color(0xFF1A1A2E), Color(0xFF16213E)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
