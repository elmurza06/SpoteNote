import 'package:flutter/material.dart';

/// Формат веб-страницы v2 (колонка `pages.format`, см. design/data-contract.md).
enum PageFormat {
  card('card'),
  wifi('wifi'),
  list('list');

  const PageFormat(this.db);

  /// Значение в базе.
  final String db;

  IconData get icon => switch (this) {
        PageFormat.card => Icons.card_giftcard_rounded,
        PageFormat.wifi => Icons.wifi_rounded,
        PageFormat.list => Icons.checklist_rounded,
      };

  /// Формат уже можно создать в приложении.
  /// Онлайн-список — задача M3.
  bool get available => switch (this) {
        PageFormat.card => true,
        PageFormat.wifi => true,
        PageFormat.list => false,
      };
}
