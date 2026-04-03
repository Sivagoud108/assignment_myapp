// ── Design tokens ────────────────────────────────────────────────────────────
import 'package:flutter/material.dart';

class AppColors {
  static const navyDark = Color(0xFF1C2340);
  static const surface = Color(0xFFF7F8FC);
  static const cardBg = Colors.white;
  static const divider = Color(0xFFECEDF2);
  static const textPrimary = Color(0xFF1A1D2E);
  static const textSecondary = Color(0xFF6B7280);
  static const onlineGreen = Color(0xFF5DCAA5);
  static const onlineGreenBg = Color(0xFFE1F5EE);
  static const offlineRed = Color(0xFFE24B4A);
  static const offlineRedBg = Color(0xFFFCEBEB);
  static const fabBg = Color(0xFF1C2340);

  // Avatar palette — cycles by index
  static const List<Color> avatarBgs = [
    Color(0xFF2D3561),
    Color(0xFF1A3D2E),
    Color(0xFF3A1F0E),
    Color(0xFF2D1532),
    Color(0xFF0C3050),
    Color(0xFF1A2B14),
  ];
  static const List<Color> avatarFgs = [
    Color(0xFFAFA9EC),
    Color(0xFF5DCAA5),
    Color(0xFFEF9F27),
    Color(0xFFED93B1),
    Color(0xFF85B7EB),
    Color(0xFF97C459),
  ];
}
