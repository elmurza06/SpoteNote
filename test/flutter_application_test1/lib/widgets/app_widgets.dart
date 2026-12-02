import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/constants/app_colors.dart';
import '../models/item_model.dart';
import '../providers/app_state.dart';
import '../services/nfc_service.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Дизайн-система «Young honey»
// Монохромный тёмный UI: крупные заголовки, круглые кнопки, карточки с
// радиусом 22, кнопки-пилюли, шторки с шапкой «Отмена · Заголовок · Готово».
// ─────────────────────────────────────────────────────────────────────────────

/// Мини-хелпер локализации. Единственное место, где читается текущий язык.
String tr(String ru, String en) => appState.isRu ? ru : en;

const String kMonoFont = 'monospace';

/// Радиус карточек.
const double kRadius = 22;

/// Радиус полей ввода и групп.
const double kFieldRadius = 20;

/// Отступ экрана по горизонтали.
const double kScreenPadding = 20;

/// Плоский «тинт» цвета поверх kCard (без прозрачности и теней).
Color tint(Color c, [int alpha = 28]) =>
    Color.alphaBlend(c.withAlpha(alpha), AppColors.kCard);

IconData categoryIcon(SpotCategory c) {
  switch (c) {
    case SpotCategory.todo:
      return Icons.checklist_rounded;
    case SpotCategory.note:
      return Icons.format_list_bulleted_rounded;
    case SpotCategory.wifi:
      return Icons.wifi_rounded;
  }
}

String categoryLabel(SpotCategory c) {
  switch (c) {
    case SpotCategory.todo:
      return 'To-Do';
    case SpotCategory.note:
      return tr('Список', 'List');
    case SpotCategory.wifi:
      return 'Wi-Fi';
  }
}

/// Иконки, которые можно выбрать для списка. Ключ хранится в файле списка.
const Map<String, IconData> kListIcons = {
  'list': Icons.format_list_bulleted_rounded,
  'check': Icons.checklist_rounded,
  'note': Icons.sticky_note_2_rounded,
  'book': Icons.menu_book_rounded,
  'idea': Icons.lightbulb_rounded,
  'wifi': Icons.wifi_rounded,
  'router': Icons.router_rounded,
  'door': Icons.door_front_door_rounded,
  'home': Icons.home_rounded,
  'key': Icons.key_rounded,
  'backpack': Icons.backpack_rounded,
  'basket': Icons.shopping_basket_rounded,
  'shirt': Icons.checkroom_rounded,
  'kitchen': Icons.kitchen_rounded,
  'coffee': Icons.local_cafe_rounded,
  'yoga': Icons.self_improvement_rounded,
  'gym': Icons.fitness_center_rounded,
  'run': Icons.directions_run_rounded,
  'pill': Icons.medication_rounded,
  'plant': Icons.local_florist_rounded,
  'laptop': Icons.laptop_mac_rounded,
  'terminal': Icons.terminal_rounded,
  'school': Icons.school_rounded,
  'work': Icons.work_rounded,
  'people': Icons.group_rounded,
  'car': Icons.directions_car_rounded,
  'plane': Icons.flight_rounded,
  'pet': Icons.pets_rounded,
  'gift': Icons.card_giftcard_rounded,
  'music': Icons.music_note_rounded,
};

/// Иконка по умолчанию для категории (ключ из kListIcons).
String defaultIconKey(SpotCategory c) {
  switch (c) {
    case SpotCategory.todo:
      return 'check';
    case SpotCategory.note:
      return 'list';
    case SpotCategory.wifi:
      return 'wifi';
  }
}

/// Иконка конкретного списка: выбранная пользователем или по категории.
IconData listIcon(ItemList list) =>
    kListIcons[list.icon] ?? categoryIcon(list.category);

OutlineInputBorder _border(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(kFieldRadius),
      borderSide: BorderSide(color: c, width: 1),
    );

// ─────────────────────────────────────────────────────────────────────────────
// Заголовки и разделители
// ─────────────────────────────────────────────────────────────────────────────

class SpotAppBarDivider extends StatelessWidget implements PreferredSizeWidget {
  const SpotAppBarDivider({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(1);

  @override
  Widget build(BuildContext context) =>
      const Divider(height: 1, thickness: 1, color: AppColors.kBorder);
}

/// Крупный заголовок экрана, как «Menus» / «yoga» на макетах.
class LargeTitle extends StatelessWidget {
  const LargeTitle(this.text, {super.key, this.subtitle});
  final String text;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          text,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 36,
            height: 1.1,
            fontWeight: FontWeight.w800,
            letterSpacing: -1.0,
            color: AppColors.kText,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 6),
          Text(
            subtitle!,
            style: const TextStyle(fontSize: 15, color: AppColors.kDim),
          ),
        ],
      ],
    );
  }
}

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final label = Text(
      text.toUpperCase(),
      style: const TextStyle(
        fontSize: 12,
        letterSpacing: 0.8,
        fontWeight: FontWeight.w600,
        color: AppColors.kDim,
      ),
    );
    if (trailing == null) return label;
    return Row(children: [Expanded(child: label), trailing!]);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Карточки и иконки
// ─────────────────────────────────────────────────────────────────────────────

class SpotCard extends StatelessWidget {
  const SpotCard({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.padding = const EdgeInsets.all(18),
    this.color,
    this.radius = kRadius,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return Container(
      decoration: BoxDecoration(
        color: color ?? AppColors.kCard,
        borderRadius: r,
        border: Border.all(color: AppColors.kBorder, width: 1),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: r,
          onTap: onTap,
          onLongPress: onLongPress,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Иконка в круге (на карточках списков и в выборе иконки).
class IconCircle extends StatelessWidget {
  const IconCircle(
    this.icon, {
    super.key,
    this.size = 56,
    this.iconSize,
    this.color = AppColors.kSurfaceElevated,
    this.iconColor = AppColors.kAccentBright,
    this.borderColor,
  });

  final IconData icon;
  final double size;
  final double? iconSize;
  final Color color;
  final Color iconColor;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: borderColor == null
            ? null
            : Border.all(color: borderColor!, width: 1.5),
      ),
      child: Icon(icon, size: iconSize ?? size * 0.48, color: iconColor),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Бейджи
// ─────────────────────────────────────────────────────────────────────────────

class SpotAddressBadge extends StatelessWidget {
  const SpotAddressBadge({
    super.key,
    required this.address,
    this.onTap,
    this.showCopyIcon = false,
  });

  final String address;
  final VoidCallback? onTap;
  final bool showCopyIcon;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(8);
    return Container(
      decoration: BoxDecoration(
        color: AppColors.kSurfaceElevated,
        borderRadius: radius,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    address,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: kMonoFont,
                      fontSize: 12,
                      color: AppColors.kDim,
                    ),
                  ),
                ),
                if (showCopyIcon) ...[
                  const SizedBox(width: 8),
                  const Icon(Icons.copy_rounded,
                      size: 13, color: AppColors.kDim),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Зелёная пилюля «● NFC» — список привязан к метке.
class NfcStatusBadge extends StatelessWidget {
  const NfcStatusBadge({super.key, this.long = false});

  /// true — «Привязан к NFC», false — короткое «NFC».
  final bool long;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: tint(AppColors.kSuccess, 30),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: tint(AppColors.kSuccess, 70), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: AppColors.kSuccess,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            long ? tr('Привязан к NFC', 'Linked to NFC') : 'NFC',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.kSuccess,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Кнопки
// ─────────────────────────────────────────────────────────────────────────────

/// Круглая кнопка в шапке экрана (назад, +, …).
class CircleButton extends StatelessWidget {
  const CircleButton({
    super.key,
    this.icon,
    this.child,
    required this.onPressed,
    this.tooltip,
    this.size = 52,
  }) : assert(icon != null || child != null);

  final IconData? icon;
  final Widget? child;
  final VoidCallback? onPressed;
  final String? tooltip;
  final double size;

  @override
  Widget build(BuildContext context) {
    final button = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.kCard,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.kBorder, width: 1),
      ),
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: Center(
            child: child ??
                Icon(icon, size: size * 0.46, color: AppColors.kAccentBright),
          ),
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}

/// Кнопка-пилюля для шапок шторок: «Отмена» / «Добавить».
class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.primary = false,
  });

  final String label;
  final VoidCallback? onPressed;

  /// Белая заливка, когда кнопка активна (главное действие).
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final filled = primary && enabled;
    return SizedBox(
      height: 44,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          backgroundColor: filled ? AppColors.kAccentBright : AppColors.kCard,
          foregroundColor: filled ? AppColors.kBg : AppColors.kText,
          disabledForegroundColor: AppColors.kDim,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          shape: StadiumBorder(
            side: BorderSide(
              color: filled ? AppColors.kAccentBright : AppColors.kBorder,
              width: 1,
            ),
          ),
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

enum SpotButtonKind { primary, secondary, danger }

/// Большая кнопка на всю ширину (белая — главное действие).
class SpotButton extends StatelessWidget {
  const SpotButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.kind = SpotButtonKind.secondary,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final SpotButtonKind kind;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color fg;
    final Color border;
    switch (kind) {
      case SpotButtonKind.primary:
        bg = AppColors.kAccentBright;
        fg = AppColors.kBg;
        border = AppColors.kAccentBright;
        break;
      case SpotButtonKind.secondary:
        bg = AppColors.kSurfaceElevated;
        fg = AppColors.kText;
        border = AppColors.kSurfaceElevated;
        break;
      case SpotButtonKind.danger:
        bg = tint(AppColors.kDanger, 26);
        fg = AppColors.kDanger;
        border = tint(AppColors.kDanger, 60);
        break;
    }

    return SizedBox(
      width: expand ? double.infinity : null,
      height: 52,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          disabledBackgroundColor: AppColors.kSurfaceElevated,
          disabledForegroundColor: AppColors.kDim,
          elevation: 0,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          shape: StadiumBorder(side: BorderSide(color: border, width: 1)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 19),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SpotFab extends StatelessWidget {
  const SpotFab({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton.extended(
      onPressed: onPressed,
      icon: Icon(icon, size: 22),
      label: Text(label,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
      backgroundColor: AppColors.kAccentBright,
      foregroundColor: AppColors.kBg,
      elevation: 0,
      focusElevation: 0,
      hoverElevation: 0,
      highlightElevation: 0,
      shape: const StadiumBorder(),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Поля ввода
// ─────────────────────────────────────────────────────────────────────────────

class SpotTextField extends StatelessWidget {
  const SpotTextField({
    super.key,
    this.controller,
    this.hint,
    this.label,
    this.autofocus = false,
    this.mono = false,
    this.obscure = false,
    this.large = false,
    this.maxLines = 1,
    this.onSubmitted,
    this.onChanged,
    this.onEditingComplete,
    this.prefixIcon,
    this.errorText,
    this.textInputAction,
    this.suffix,
  });

  final TextEditingController? controller;
  final String? hint;

  /// Подпись над полем ВНУТРИ карточки (как «ИМЯ СЕТИ (SSID)» на макете).
  final String? label;
  final bool autofocus;
  final bool mono;
  final bool obscure;

  /// Крупный жирный текст (название списка).
  final bool large;
  final int maxLines;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;

  /// Если задан — Enter НЕ убирает фокус (нужно для ввода подряд).
  final VoidCallback? onEditingComplete;
  final IconData? prefixIcon;
  final String? errorText;
  final TextInputAction? textInputAction;
  final Widget? suffix;

  @override
  Widget build(BuildContext context) {
    final fontSize = large ? 22.0 : 16.0;
    final weight = large ? FontWeight.w700 : FontWeight.w500;
    final textStyle = TextStyle(
      color: AppColors.kText,
      fontSize: fontSize,
      fontWeight: weight,
      fontFamily: mono ? kMonoFont : null,
    );
    final hintStyle = textStyle.copyWith(color: AppColors.kDim);

    // Поле с подписью внутри карточки: «ПОДПИСЬ» сверху, текст под ней.
    if (label != null) {
      return Container(
        padding: const EdgeInsets.fromLTRB(18, 14, 6, 12),
        decoration: BoxDecoration(
          color: AppColors.kCard,
          borderRadius: BorderRadius.circular(kFieldRadius),
          border: Border.all(
            color: errorText == null ? AppColors.kBorder : AppColors.kDanger,
            width: 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label!.toUpperCase(),
              style: const TextStyle(
                fontSize: 11,
                letterSpacing: 0.8,
                fontWeight: FontWeight.w600,
                color: AppColors.kDim,
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    autofocus: autofocus,
                    obscureText: obscure,
                    maxLines: obscure ? 1 : maxLines,
                    minLines: 1,
                    onSubmitted: onSubmitted,
                    onChanged: onChanged,
                    onEditingComplete: onEditingComplete,
                    textInputAction: textInputAction,
                    cursorColor: AppColors.kAccentBright,
                    style: textStyle,
                    decoration: InputDecoration(
                      hintText: hint,
                      hintStyle: hintStyle,
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: const EdgeInsets.only(top: 8, bottom: 4),
                    ),
                  ),
                ),
                if (suffix != null) suffix!,
              ],
            ),
            if (errorText != null) ...[
              const SizedBox(height: 4),
              Text(errorText!,
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.kDanger)),
            ],
          ],
        ),
      );
    }

    return TextField(
      controller: controller,
      autofocus: autofocus,
      obscureText: obscure,
      maxLines: obscure ? 1 : maxLines,
      minLines: 1,
      onSubmitted: onSubmitted,
      onChanged: onChanged,
      onEditingComplete: onEditingComplete,
      textInputAction: textInputAction,
      cursorColor: AppColors.kAccentBright,
      style: textStyle,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: hintStyle,
        errorText: errorText,
        prefixIcon: prefixIcon == null
            ? null
            : Icon(prefixIcon, size: 22, color: AppColors.kDim),
        suffixIcon: suffix,
        filled: true,
        fillColor: AppColors.kCard,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
        border: _border(AppColors.kBorder),
        enabledBorder: _border(AppColors.kBorder),
        focusedBorder: _border(AppColors.kDim),
        errorBorder: _border(AppColors.kDanger),
        focusedErrorBorder: _border(AppColors.kDanger),
      ),
    );
  }
}

/// Поиск-«пилюля», которая висит внизу экрана.
class SpotSearchBar extends StatelessWidget {
  const SpotSearchBar({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      decoration: BoxDecoration(
        color: AppColors.kCard,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.kBorder, width: 1),
        boxShadow: const [
          BoxShadow(color: Colors.black54, blurRadius: 24, offset: Offset(0, 8)),
        ],
      ),
      padding: const EdgeInsets.only(left: 18, right: 6),
      child: Row(
        children: [
          const Icon(Icons.search_rounded, size: 24, color: AppColors.kDim),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              cursorColor: AppColors.kAccentBright,
              textInputAction: TextInputAction.search,
              style: const TextStyle(color: AppColors.kText, fontSize: 17),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle:
                    const TextStyle(color: AppColors.kDim, fontSize: 17),
                border: InputBorder.none,
                isDense: true,
              ),
            ),
          ),
          if (controller.text.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.cancel_rounded,
                  size: 20, color: AppColors.kDim),
              onPressed: () {
                controller.clear();
                onChanged('');
              },
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Пустое состояние
// ─────────────────────────────────────────────────────────────────────────────

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconCircle(icon, size: 72, iconColor: AppColors.kDim),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.kText,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, color: AppColors.kDim),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SnackBar
// ─────────────────────────────────────────────────────────────────────────────

enum SpotSnackKind { info, success, error }

void showSpotSnackOn(
  ScaffoldMessengerState messenger,
  String message, {
  SpotSnackKind kind = SpotSnackKind.info,
  IconData? icon,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  final Color color;
  final IconData defaultIcon;
  switch (kind) {
    case SpotSnackKind.success:
      color = AppColors.kSuccess;
      defaultIcon = Icons.check_circle_rounded;
      break;
    case SpotSnackKind.error:
      color = AppColors.kDanger;
      defaultIcon = Icons.error_rounded;
      break;
    case SpotSnackKind.info:
      color = AppColors.kAccentBright;
      defaultIcon = Icons.info_rounded;
      break;
  }

  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.kSurfaceElevated,
        elevation: 0,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        duration: Duration(seconds: onAction == null ? 3 : 7),
        action: onAction == null
            ? null
            : SnackBarAction(
                label: actionLabel ?? 'OK',
                textColor: AppColors.kAccentBright,
                onPressed: onAction,
              ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.kBorder, width: 1),
        ),
        content: Row(
          children: [
            Icon(icon ?? defaultIcon, color: color, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(color: AppColors.kText, fontSize: 15),
              ),
            ),
          ],
        ),
      ),
    );
}

void showSpotSnack(
  BuildContext context,
  String message, {
  SpotSnackKind kind = SpotSnackKind.info,
  IconData? icon,
}) =>
    showSpotSnackOn(ScaffoldMessenger.of(context), message,
        kind: kind, icon: icon);

// ─────────────────────────────────────────────────────────────────────────────
// Всплывающее меню (Edit / Archive / Delete, как на макете)
// ─────────────────────────────────────────────────────────────────────────────

class SpotMenuItem<T> {
  const SpotMenuItem({
    required this.value,
    required this.label,
    required this.icon,
    this.subtitle,
    this.destructive = false,
  });

  final T value;
  final String label;
  final IconData icon;
  final String? subtitle;
  final bool destructive;
}

/// Показывает меню рядом с виджетом [anchor] (обычно context кнопки/карточки).
Future<T?> showSpotMenu<T>(
  BuildContext anchor, {
  required List<SpotMenuItem<T>> items,
}) {
  final box = anchor.findRenderObject() as RenderBox?;
  final overlay =
      Overlay.of(anchor).context.findRenderObject() as RenderBox?;
  RelativeRect position = RelativeRect.fill;
  if (box != null && overlay != null) {
    final topLeft = box.localToGlobal(Offset.zero, ancestor: overlay);
    final bottomRight =
        box.localToGlobal(box.size.bottomRight(Offset.zero), ancestor: overlay);
    position = RelativeRect.fromRect(
      Rect.fromPoints(topLeft, bottomRight),
      Offset.zero & overlay.size,
    );
  }

  final entries = <PopupMenuEntry<T>>[];
  for (var i = 0; i < items.length; i++) {
    final item = items[i];
    final color = item.destructive ? AppColors.kDanger : AppColors.kText;
    if (i > 0) entries.add(const PopupMenuDivider(height: 1));
    entries.add(
      PopupMenuItem<T>(
        value: item.value,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
        height: item.subtitle == null ? 56 : 68,
        child: Row(
          children: [
            Icon(item.icon, size: 22, color: color),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.label,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: color,
                    ),
                  ),
                  if (item.subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      item.subtitle!,
                      style:
                          const TextStyle(fontSize: 13, color: AppColors.kDim),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  return showMenu<T>(
    context: anchor,
    position: position,
    items: entries,
    constraints: const BoxConstraints(minWidth: 220, maxWidth: 300),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Шторки (bottom sheets)
// ─────────────────────────────────────────────────────────────────────────────

Future<T?> showSpotSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool isDismissible = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: isDismissible,
    backgroundColor: AppColors.kBg,
    elevation: 0,
    barrierColor: Colors.black87,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      side: BorderSide(color: AppColors.kBorder, width: 1),
    ),
    builder: (ctx) {
      return Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: SingleChildScrollView(
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 5,
                      decoration: BoxDecoration(
                        color: AppColors.kSurfaceElevated,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  builder(ctx),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// Шапка шторки: «Отмена» · Заголовок · «Готово».
class SheetHeader extends StatelessWidget {
  const SheetHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
    this.cancelLabel,
  });

  final String title;
  final String? actionLabel;

  /// null — кнопка действия неактивна (серая), как «Add» на макете.
  final VoidCallback? onAction;
  final String? cancelLabel;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        PillButton(
          label: cancelLabel ?? tr('Отмена', 'Cancel'),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        Expanded(
          child: Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.kText,
            ),
          ),
        ),
        if (actionLabel != null)
          PillButton(label: actionLabel!, onPressed: onAction, primary: true)
        else
          // Пустое место той же ширины, чтобы заголовок был по центру.
          const SizedBox(width: 88),
      ],
    );
  }
}

class SheetTitle extends StatelessWidget {
  const SheetTitle(this.title, {super.key, this.subtitle});
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
            color: AppColors.kText,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 6),
          Text(subtitle!,
              style: const TextStyle(fontSize: 14, color: AppColors.kDim)),
        ],
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Выбор иконки (сетка кругов, как на макете «New Menu»)
// ─────────────────────────────────────────────────────────────────────────────

class IconPickerGrid extends StatelessWidget {
  const IconPickerGrid({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final keys = kListIcons.keys.toList();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.kCard,
        borderRadius: BorderRadius.circular(kRadius),
        border: Border.all(color: AppColors.kBorder, width: 1),
      ),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: keys.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 5,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
        ),
        itemBuilder: (context, i) {
          final key = keys[i];
          final isSelected = key == selected;
          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              onSelected(key);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected
                    ? AppColors.kAccentBright
                    : AppColors.kSurfaceElevated,
              ),
              child: Icon(
                kListIcons[key],
                size: 24,
                color: isSelected ? AppColors.kBg : AppColors.kAccentBright,
              ),
            ),
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Сегменты категорий (To-Do · Список · Wi-Fi)
// ─────────────────────────────────────────────────────────────────────────────

class CategorySegments extends StatelessWidget {
  const CategorySegments({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final SpotCategory value;
  final ValueChanged<SpotCategory> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final c in SpotCategory.values) ...[
          Expanded(
            child: GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                onChanged(c);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                height: 52,
                decoration: BoxDecoration(
                  color: c == value ? AppColors.kAccentBright : AppColors.kCard,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: c == value
                        ? AppColors.kAccentBright
                        : AppColors.kBorder,
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(categoryIcon(c),
                        size: 18,
                        color: c == value ? AppColors.kBg : AppColors.kDim),
                    const SizedBox(width: 6),
                    Text(
                      categoryLabel(c),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: c == value ? AppColors.kBg : AppColors.kDim,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (c != SpotCategory.values.last) const SizedBox(width: 8),
        ],
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Шторка ввода текста (новый пункт / переименование / редактирование)
// ─────────────────────────────────────────────────────────────────────────────

Future<String?> showTextInputSheet(
  BuildContext context, {
  required String title,
  required String confirmLabel,
  String? subtitle,
  String? hint,
  String initial = '',
}) {
  return showSpotSheet<String>(
    context,
    builder: (_) => _TextInputSheet(
      title: title,
      subtitle: subtitle,
      hint: hint,
      initial: initial,
      confirmLabel: confirmLabel,
    ),
  );
}

class _TextInputSheet extends StatefulWidget {
  const _TextInputSheet({
    required this.title,
    required this.confirmLabel,
    this.subtitle,
    this.hint,
    this.initial = '',
  });

  final String title;
  final String confirmLabel;
  final String? subtitle;
  final String? hint;
  final String initial;

  @override
  State<_TextInputSheet> createState() => _TextInputSheetState();
}

class _TextInputSheetState extends State<_TextInputSheet> {
  late final TextEditingController _c =
      TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  bool get _valid => _c.text.trim().isNotEmpty;

  void _submit() {
    if (!_valid) return;
    Navigator.of(context).pop(_c.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetHeader(
          title: widget.title,
          actionLabel: widget.confirmLabel,
          onAction: _valid ? _submit : null,
        ),
        if (widget.subtitle != null) ...[
          const SizedBox(height: 12),
          Text(
            widget.subtitle!,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, color: AppColors.kDim),
          ),
        ],
        const SizedBox(height: 20),
        SpotTextField(
          controller: _c,
          hint: widget.hint,
          autofocus: true,
          large: true,
          textInputAction: TextInputAction.done,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _submit(),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Шторка подтверждения
// ─────────────────────────────────────────────────────────────────────────────

Future<bool> showConfirmSheet(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = false,
}) async {
  final result = await showSpotSheet<bool>(
    context,
    builder: (ctx) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Center(
          child: IconCircle(
            destructive ? Icons.delete_rounded : Icons.help_rounded,
            size: 64,
            iconColor: destructive ? AppColors.kDanger : AppColors.kAccentBright,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppColors.kText,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 14, color: AppColors.kDim),
        ),
        const SizedBox(height: 24),
        SpotButton(
          label: confirmLabel,
          kind: destructive ? SpotButtonKind.danger : SpotButtonKind.primary,
          onPressed: () => Navigator.of(ctx).pop(true),
        ),
        const SizedBox(height: 10),
        SpotButton(
          label: tr('Отмена', 'Cancel'),
          onPressed: () => Navigator.of(ctx).pop(false),
        ),
      ],
    ),
  );
  return result ?? false;
}

// ─────────────────────────────────────────────────────────────────────────────
// NFC write sheet — реальная запись ссылки на метку (NfcService → MainActivity.kt)
// ─────────────────────────────────────────────────────────────────────────────

/// Открывает шторку записи. Возвращает подпись метки (например `NFC · 04A1B2C3`)
/// после успешной записи, или null, если пользователь отменил.
/// [wifiSsid] задан — пишется метка «Wi-Fi для гостей» (Android подключается сам).
Future<String?> showNfcWriteSheet(
  BuildContext context, {
  required String address,
  String? wifiSsid,
  String? wifiPassword,
}) {
  return showSpotSheet<String>(
    context,
    builder: (_) => _NfcWriteSheet(
      address: address,
      wifiSsid: wifiSsid,
      wifiPassword: wifiPassword,
    ),
  );
}

enum _WriteStage { checking, waiting, done, error, disabled, unsupported }

class _NfcWriteSheet extends StatefulWidget {
  const _NfcWriteSheet({
    required this.address,
    this.wifiSsid,
    this.wifiPassword,
  });
  final String address;
  final String? wifiSsid;
  final String? wifiPassword;

  bool get isWifi => (wifiSsid ?? '').trim().isNotEmpty;

  @override
  State<_NfcWriteSheet> createState() => _NfcWriteSheetState();
}

class _NfcWriteSheetState extends State<_NfcWriteSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2000),
  )..repeat();

  final NfcService _nfc = NfcService.instance;
  _WriteStage _stage = _WriteStage.checking;
  String _error = '';
  String _label = '';
  bool _wifiOnly = false;
  Timer? _closeTimer;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    setState(() => _stage = _WriteStage.checking);
    final status = await _nfc.status();
    if (!mounted) return;
    switch (status) {
      case NfcStatus.unsupported:
        setState(() => _stage = _WriteStage.unsupported);
        return;
      case NfcStatus.disabled:
        setState(() => _stage = _WriteStage.disabled);
        return;
      case NfcStatus.enabled:
        break;
    }

    setState(() => _stage = _WriteStage.waiting);
    if (!_pulse.isAnimating) _pulse.repeat();
    try {
      final String tagId;
      if (widget.isWifi) {
        final r = await _nfc.writeWifi(
          uri: widget.address,
          ssid: widget.wifiSsid!.trim(),
          password: widget.wifiPassword ?? '',
        );
        tagId = r.tagId;
        _wifiOnly = r.records == 1;
      } else {
        tagId = await _nfc.writeLink(widget.address);
      }
      if (!mounted) return;
      _label = tagId.isEmpty ? 'NFC' : 'NFC · ${_shortId(tagId)}';
      _finish();
    } on NfcWriteException catch (e) {
      if (!mounted || e.isCancelled) return;
      _pulse.stop();
      setState(() {
        _stage = _WriteStage.error;
        _error = _errorText(e.code);
      });
      HapticFeedback.heavyImpact();
    }
  }

  String _shortId(String hex) =>
      hex.length <= 8 ? hex : hex.substring(hex.length - 8);

  String _errorText(String code) => switch (code) {
        'read_only' => tr('Метка защищена от записи. Возьмите другую.',
            'This tag is read-only. Use another one.'),
        'too_small' => tr('На метке слишком мало памяти.',
            'Not enough memory on this tag.'),
        'not_ndef' => tr('Этот тип метки не поддерживается. Нужна NTAG213/215/216.',
            'Unsupported tag type. Use NTAG213/215/216.'),
        'nfc_unavailable' => tr('NFC недоступен.', 'NFC is unavailable.'),
        _ => tr('Метку убрали слишком рано. Держите телефон у метки 1–2 секунды.',
            'Tag moved away too early. Hold it for 1–2 seconds.'),
      };

  void _finish() {
    _pulse.stop();
    setState(() => _stage = _WriteStage.done);
    HapticFeedback.mediumImpact();
    _closeTimer = Timer(const Duration(milliseconds: 900), () {
      if (mounted) Navigator.of(context).pop(_label);
    });
  }

  /// Только для устройств без NFC (эмулятор): привязка без реальной метки.
  void _simulate() {
    final h = widget.address.hashCode.abs().toRadixString(16).toUpperCase();
    final padded = h.padLeft(6, '0');
    _label = '${tr('Симуляция', 'Simulated')} · ${padded.substring(padded.length - 6)}';
    _finish();
  }

  @override
  void dispose() {
    _closeTimer?.cancel();
    if (_stage == _WriteStage.waiting) _nfc.cancelWrite();
    _pulse.dispose();
    super.dispose();
  }

  (String, String) get _texts => switch (_stage) {
        _WriteStage.checking => (tr('Проверяем NFC…', 'Checking NFC…'), ''),
        _WriteStage.waiting => widget.isWifi
            ? (
                tr('Метка «Wi-Fi для гостей»', 'Guest Wi-Fi tag'),
                tr('Приложите метку и держите 1–2 секунды. Гости с Android подключатся к «${widget.wifiSsid}» без приложения.\n⚠️ Пароль на метке может прочитать любой — лучше используйте гостевую сеть.',
                    'Hold the tag for 1–2 seconds. Android guests will join “${widget.wifiSsid}” without the app.\n⚠️ Anyone can read the password from the tag — prefer a guest network.'),
              )
            : (
                tr('Запись на NFC-метку', 'Write to NFC tag'),
                tr('Приложите метку к задней панели телефона и держите 1–2 секунды',
                    'Hold the tag to the back of your phone for 1–2 seconds'),
              ),
        _WriteStage.done => (
            tr('Метка записана', 'Tag written'),
            _wifiOnly
                ? '$_label · ${tr('метка маленькая: записан только Wi-Fi', 'small tag: Wi-Fi only')}'
                : _label,
          ),
        _WriteStage.error => (tr('Не получилось записать', 'Write failed'), _error),
        _WriteStage.disabled => (
            tr('NFC выключен', 'NFC is off'),
            tr('Включите NFC в настройках телефона и вернитесь сюда.',
                'Turn on NFC in phone settings and come back.'),
          ),
        _WriteStage.unsupported => (
            tr('На этом устройстве нет NFC', 'This device has no NFC'),
            tr('Можно привязать список без метки — это симуляция для эмулятора.',
                'You can link without a tag — a simulation for the emulator.'),
          ),
      };

  @override
  Widget build(BuildContext context) {
    final (title, subtitle) = _texts;
    final done = _stage == _WriteStage.done;
    final failed = _stage == _WriteStage.error;
    final iconColor = done
        ? AppColors.kSuccess
        : failed
            ? AppColors.kDanger
            : AppColors.kSuccess;
    final icon = done
        ? Icons.check_rounded
        : failed
            ? Icons.close_rounded
            : Icons.nfc_rounded;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetTitle(title, subtitle: subtitle.isEmpty ? null : subtitle),
        const SizedBox(height: 12),
        SizedBox(
          height: 210,
          child: Center(
            child: AnimatedBuilder(
              animation: _pulse,
              builder: (context, _) {
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    if (_stage == _WriteStage.waiting)
                      for (var i = 0; i < 3; i++)
                        _ring((_pulse.value + i / 3) % 1.0),
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.kSurfaceElevated,
                        border: Border.all(
                          color: done
                              ? AppColors.kSuccess
                              : failed
                                  ? AppColors.kDanger
                                  : tint(AppColors.kSuccess, 90),
                          width: 1.5,
                        ),
                      ),
                      child: Icon(icon, size: 32, color: iconColor),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
        Center(child: SpotAddressBadge(address: widget.address)),
        const SizedBox(height: 20),
        ..._actions(),
      ],
    );
  }

  List<Widget> _actions() {
    final cancel = SpotButton(
      label: tr('Отмена', 'Cancel'),
      onPressed: () => Navigator.of(context).pop(),
    );
    switch (_stage) {
      case _WriteStage.done:
        return const [];
      case _WriteStage.error:
        return [
          SpotButton(
            label: tr('Попробовать ещё раз', 'Try again'),
            icon: Icons.refresh_rounded,
            kind: SpotButtonKind.primary,
            onPressed: _start,
          ),
          const SizedBox(height: 8),
          cancel,
        ];
      case _WriteStage.disabled:
        return [
          SpotButton(
            label: tr('Открыть настройки NFC', 'Open NFC settings'),
            icon: Icons.settings_rounded,
            kind: SpotButtonKind.primary,
            onPressed: _nfc.openSettings,
          ),
          const SizedBox(height: 8),
          SpotButton(
            label: tr('Я включил NFC', 'NFC is on now'),
            onPressed: _start,
          ),
          const SizedBox(height: 8),
          cancel,
        ];
      case _WriteStage.unsupported:
        return [
          SpotButton(
            label: tr('Привязать без метки (симуляция)', 'Link without tag (simulation)'),
            kind: SpotButtonKind.primary,
            onPressed: _simulate,
          ),
          const SizedBox(height: 8),
          cancel,
        ];
      case _WriteStage.checking:
      case _WriteStage.waiting:
        return [cancel];
    }
  }

  Widget _ring(double t) {
    final size = 72 + 120 * t;
    final alpha = ((1 - t) * 160).round().clamp(0, 255);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.kSuccess.withAlpha(alpha),
          width: 1.5,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Share sheet
// ─────────────────────────────────────────────────────────────────────────────

Future<void> showShareSheet(
  BuildContext context, {
  required String code,
  required String title,
}) {
  Clipboard.setData(ClipboardData(text: code));
  return showSpotSheet<void>(
    context,
    builder: (ctx) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetTitle(
          tr('Поделиться списком', 'Share list'),
          subtitle: tr(
              'Код скопирован в буфер обмена. Вставьте его через «Импорт по коду».',
              'Code copied to clipboard. Paste it via “Import by code”.'),
        ),
        const SizedBox(height: 16),
        Container(
          constraints: const BoxConstraints(maxHeight: 180),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.kSurfaceElevated,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.kBorder, width: 1),
          ),
          child: SingleChildScrollView(
            child: SelectableText(
              code,
              style: const TextStyle(
                fontFamily: kMonoFont,
                fontSize: 12,
                height: 1.4,
                color: AppColors.kAccentBright,
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        SpotButton(
          label: tr('Скопировать ещё раз', 'Copy again'),
          icon: Icons.copy_rounded,
          kind: SpotButtonKind.primary,
          onPressed: () {
            Clipboard.setData(ClipboardData(text: code));
            showSpotSnack(ctx, tr('Код скопирован', 'Code copied'),
                kind: SpotSnackKind.success);
          },
        ),
        const SizedBox(height: 8),
        SpotButton(
          label: tr('Закрыть', 'Close'),
          onPressed: () => Navigator.of(ctx).pop(),
        ),
      ],
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Тексты-счётчики
// ─────────────────────────────────────────────────────────────────────────────

/// «1 пункт / 3 пункта / 7 пунктов» или «1 item / 7 items».
String itemsCountLabel(int n) {
  if (!appState.isRu) return n == 1 ? '1 item' : '$n items';
  final mod10 = n % 10;
  final mod100 = n % 100;
  final String word;
  if (mod10 == 1 && mod100 != 11) {
    word = 'пункт';
  } else if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) {
    word = 'пункта';
  } else {
    word = 'пунктов';
  }
  return '$n $word';
}

// ─────────────────────────────────────────────────────────────────────────────
// Смена типа списка: перевести старые пункты в новый тип?
// ─────────────────────────────────────────────────────────────────────────────

/// Вызывать после смены категории «Список» ↔ «To-Do».
/// Если в списке есть пункты «не того» типа — спрашивает, что с ними сделать:
/// все сразу, выборочно или оставить как есть. Ничего не делает для Wi-Fi.
Future<void> offerItemTypeConversion(
    BuildContext context, ItemList list) async {
  if (list.category == SpotCategory.wifi) return;
  final toTodo = list.category == SpotCategory.todo;
  final mismatched = list.items.where((i) => i.isTodo != toTodo).toList();
  if (mismatched.isEmpty) return;

  final ids = await showSpotSheet<Set<String>>(
    context,
    builder: (_) => _ConvertItemsSheet(items: mismatched, toTodo: toTodo),
  );
  if (ids == null || ids.isEmpty) return;
  appState.setItemsTodo(list.id, ids, toTodo);
}

class _ConvertItemsSheet extends StatefulWidget {
  const _ConvertItemsSheet({required this.items, required this.toTodo});
  final List<Item> items;
  final bool toTodo;

  @override
  State<_ConvertItemsSheet> createState() => _ConvertItemsSheetState();
}

class _ConvertItemsSheetState extends State<_ConvertItemsSheet> {
  bool _picking = false;
  late final Set<String> _selected = widget.items.map((i) => i.id).toSet();

  @override
  Widget build(BuildContext context) {
    final n = widget.items.length;
    final title = widget.toTodo
        ? tr('Добавить галочки?', 'Add checkboxes?')
        : tr('Убрать галочки?', 'Remove checkboxes?');
    final message = widget.toTodo
        ? tr('Теперь это To-Do. ${itemsCountLabel(n)} пока без галочек — сделать их задачами?',
            'This is a To-Do now. ${itemsCountLabel(n)} have no checkbox yet — turn them into tasks?')
        : tr('Теперь это обычный список. Убрать галочки у ${itemsCountLabel(n)}?',
            'This is a plain list now. Remove checkboxes from ${itemsCountLabel(n)}?');

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 4),
        Center(
          child: IconCircle(
            widget.toTodo
                ? Icons.checklist_rounded
                : Icons.format_list_bulleted_rounded,
            size: 64,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppColors.kText,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 14, color: AppColors.kDim),
        ),
        const SizedBox(height: 18),
        if (!_picking) ...[
          SpotButton(
            label: tr('Да, все ($n)', 'Yes, all ($n)'),
            icon: Icons.done_all_rounded,
            kind: SpotButtonKind.primary,
            onPressed: () => Navigator.of(context).pop(_selected.toSet()),
          ),
          const SizedBox(height: 10),
          SpotButton(
            label: tr('Выбрать вручную', 'Choose items'),
            icon: Icons.checklist_rounded,
            onPressed: () => setState(() => _picking = true),
          ),
          const SizedBox(height: 10),
          SpotButton(
            label: tr('Оставить как есть', 'Keep as is'),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ] else ...[
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 320),
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final item in widget.items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: SpotCard(
                      radius: 18,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 14),
                      onTap: () => setState(() {
                        if (!_selected.remove(item.id)) {
                          _selected.add(item.id);
                        }
                      }),
                      child: Row(
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 140),
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(7),
                              color: _selected.contains(item.id)
                                  ? AppColors.kAccentBright
                                  : Colors.transparent,
                              border: Border.all(
                                color: _selected.contains(item.id)
                                    ? AppColors.kAccentBright
                                    : AppColors.kDim,
                                width: 1.6,
                              ),
                            ),
                            child: _selected.contains(item.id)
                                ? const Icon(Icons.check_rounded,
                                    size: 16, color: AppColors.kBg)
                                : null,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              item.text,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 15, color: AppColors.kText),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          SpotButton(
            label: tr('Применить (${_selected.length})',
                'Apply (${_selected.length})'),
            kind: SpotButtonKind.primary,
            onPressed: _selected.isEmpty
                ? null
                : () => Navigator.of(context).pop(_selected.toSet()),
          ),
          const SizedBox(height: 10),
          SpotButton(
            label: tr('Назад', 'Back'),
            onPressed: () => setState(() => _picking = false),
          ),
        ],
      ],
    );
  }
}
