import 'package:flutter/material.dart';

/// Палитра «Young honey»: монохромный тёмный интерфейс в стиле iOS.
/// Цвет используется только по смыслу: зелёный — NFC/успех, красный — удаление.
class AppColors {
  static const kBg = Color(0xFF0E0E10); // Фон экранов
  static const kCard = Color(0xFF1C1C1E); // Карточки, поля, шторки
  static const kSurfaceElevated = Color(0xFF2C2C2E); // Круги иконок, чипы, меню
  static const kBorder = Color(0xFF2A2A2D); // Тонкая рамка 1px

  static const kAccent = Color(0xFFE5E5EA); // Светлый акцент (иконки)
  static const kAccentBright = Color(0xFFFFFFFF); // Главные кнопки (белые пилюли)

  static const kText = Color(0xFFF5F5F7); // Основной текст
  static const kDim = Color(0xFF8E8E93); // Подписи, плейсхолдеры, счётчики

  static const kSuccess = Color(0xFF34C759); // NFC привязан / готово
  static const kWarning = Color(0xFFFFD60A);
  static const kDanger = Color(0xFFFF453A); // Удаление
}
