import 'package:flutter/material.dart';

class AppColors {
  // --- Light Theme Colors ---
  static const Color primaryPurple = Color(0xFF5B5AD6);
  static const Color lightPurple = Color(0xFF6C6CE5);
  static const Color bgColor = Color(0xFFF4F3FF);
  static const Color receiverBubble = Color(0xFF7473E8);
  static const Color senderBubble = Colors.white;
  
  static const Color textPrimary = Color(0xFF1E1E1E);
  static const Color textSecondary = Color(0xFF8E8E8E);
  static const Color textWhite = Colors.white;

  // --- Dark Theme Colors (Instagram Style) ---
  static const Color darkBg = Colors.black; // Pure Black
  static const Color darkSurface = Color(0xFF121212); // Very dark grey for cards/bottom bar
  static const Color darkTextPrimary = Colors.white;
  static const Color darkTextSecondary = Color(0xFFAAAAAA);
  static const Color darkSenderBubble = Color(0xFF262626);

  // Legacy support
  static const Color primary = primaryPurple;
  static const Color background = bgColor;
}
