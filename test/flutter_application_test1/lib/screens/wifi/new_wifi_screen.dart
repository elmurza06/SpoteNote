import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/config/env.dart';
import '../../core/constants/app_colors.dart';
import '../../models/page_format.dart';
import '../../services/pages_service.dart';
import '../../widgets/app_widgets.dart';
import '../pages/published_page_view.dart';

/// v2 (M2): «Wi-Fi для гостей» — веб-страница + метка.
///
/// Публикация: `pages(format='wifi', title, data{ssid, password, security, hidden})`
/// по контракту B1 (design/data-contract.md). На метку пишется
/// Wi-Fi-запись (Android подключается сам) + ссылка на страницу
/// (iPhone открывает её: там пароль и QR для камеры).
class NewWifiScreen extends StatefulWidget {
  const NewWifiScreen({super.key});

  @override
  State<NewWifiScreen> createState() => _NewWifiScreenState();
}

class _NewWifiScreenState extends State<NewWifiScreen> {
  final _titleCtrl = TextEditingController();
  final _ssidCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  bool _open = false; // сеть без пароля (security = nopass)
  bool _showPass = false;
  bool _publishing = false;
  String? _error;
  PublishedPage? _published;

  @override
  void initState() {
    super.initState();
    for (final c in [_ssidCtrl, _passCtrl]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _ssidCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  String get _ssid => _ssidCtrl.text.trim();
  String get _password => _passCtrl.text; // пробелы в пароле значимы
  String get _title {
    final t = _titleCtrl.text.trim();
    return t.isEmpty ? tr('Wi-Fi для гостей', 'Guest Wi-Fi') : t;
  }

  /// Ошибка ввода (null — всё в порядке). Правила из контракта B1.
  String? get _validation {
    if (_ssid.isEmpty) return null; // кнопка просто неактивна
    if (_ssid.length > 32) {
      return tr('Имя сети — не больше 32 символов', 'Network name: max 32 characters');
    }
    if (!_open) {
      if (_password.isEmpty) return null;
      if (_password.length < 8) {
        return tr('Пароль WPA — минимум 8 символов', 'WPA password: at least 8 characters');
      }
      if (_password.length > 63) {
        return tr('Пароль — не больше 63 символов', 'Password: max 63 characters');
      }
    }
    return null;
  }

  bool get _canPublish =>
      Env.isConfigured &&
      !_publishing &&
      _ssid.isNotEmpty &&
      (_open || _password.isNotEmpty) &&
      _validation == null;

  Future<void> _publish() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _publishing = true;
      _error = null;
    });
    try {
      final page = await PagesService.instance.publishPage(
        format: PageFormat.wifi,
        title: _title,
        data: {
          'ssid': _ssid,
          'password': _open ? null : _password,
          'security': _open ? 'nopass' : 'WPA',
          'hidden': false,
        },
      );
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      setState(() => _published = page);
    } on PagesException catch (e) {
      if (!mounted) return;
      setState(() => _error =
          e.status == 0 ? e.message : '${e.message} (HTTP ${e.status})');
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  /// Метка: Wi-Fi-запись + ссылка на страницу (существующий канал startWriteWifi).
  Future<String?> _writeTag(BuildContext context) {
    final page = _published!;
    return showNfcWriteSheet(
      context,
      address: page.url,
      wifiSsid: _ssid,
      wifiPassword: _open ? '' : _password,
    );
  }

  void _startOver() {
    setState(() {
      _published = null;
      _error = null;
      _open = false;
      _showPass = false;
      _titleCtrl.clear();
      _ssidCtrl.clear();
      _passCtrl.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final published = _published;
    return Scaffold(
      backgroundColor: AppColors.kBg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
              kScreenPadding, 8, kScreenPadding, 32),
          children: [
            Row(
              children: [
                CircleButton(
                  icon: Icons.arrow_back_ios_new_rounded,
                  tooltip: tr('Назад', 'Back'),
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ],
            ),
            const SizedBox(height: 18),
            LargeTitle(
              published == null
                  ? tr('Wi-Fi для гостей', 'Guest Wi-Fi')
                  : tr('Wi-Fi готов', 'Wi-Fi is ready'),
              subtitle: published == null
                  ? tr('Android подключится касанием, iPhone откроет страницу с паролем и QR',
                      'Android joins by tap, iPhone opens a page with password and QR')
                  : null,
            ),
            const SizedBox(height: 24),
            if (!Env.isConfigured) ...[
              _Banner(
                text: tr(
                    'Сборка без ключей: ${Env.missing.join(', ')}. Соберите с --dart-define-from-file=env.json.',
                    'Built without keys: ${Env.missing.join(', ')}. Build with --dart-define-from-file=env.json.'),
                color: AppColors.kWarning,
              ),
              const SizedBox(height: 20),
            ],
            if (published == null)
              ..._form()
            else
              PublishedPageView(
                page: published,
                title: _title,
                preview: _WifiPreview(
                  title: _title,
                  ssid: _ssid,
                  open: _open,
                ),
                writeTag: _writeTag,
                onNew: _startOver,
                newLabel: tr('Ещё одна сеть', 'Another network'),
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _form() {
    final validation = _validation;
    return [
      SectionLabel(tr('Сеть', 'Network')),
      const SizedBox(height: 8),
      SpotTextField(
        controller: _ssidCtrl,
        hint: tr('Имя сети (SSID)', 'Network name (SSID)'),
        mono: true,
        textInputAction: TextInputAction.next,
        prefixIcon: Icons.wifi_rounded,
      ),
      const SizedBox(height: 20),
      SectionLabel(tr('Пароль', 'Password')),
      const SizedBox(height: 8),
      if (!_open)
        SpotTextField(
          controller: _passCtrl,
          hint: tr('Пароль сети', 'Network password'),
          mono: true,
          obscure: !_showPass,
          prefixIcon: Icons.key_rounded,
          suffix: IconButton(
            tooltip: _showPass
                ? tr('Скрыть', 'Hide')
                : tr('Показать', 'Show'),
            icon: Icon(
              _showPass
                  ? Icons.visibility_off_rounded
                  : Icons.visibility_rounded,
              color: AppColors.kDim,
              size: 20,
            ),
            onPressed: () => setState(() => _showPass = !_showPass),
          ),
        ),
      const SizedBox(height: 10),
      SpotCard(
        padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
        child: Row(
          children: [
            Expanded(
              child: Text(tr('Сеть без пароля', 'Open network'),
                  style: const TextStyle(
                      fontSize: 16, color: AppColors.kText)),
            ),
            Switch(
              value: _open,
              activeThumbColor: AppColors.kBg,
              activeTrackColor: AppColors.kAccentBright,
              onChanged: _publishing
                  ? null
                  : (v) => setState(() {
                        _open = v;
                        if (v) _passCtrl.clear();
                      }),
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),
      SectionLabel(tr('Подпись на странице', 'Page title')),
      const SizedBox(height: 8),
      SpotTextField(
        controller: _titleCtrl,
        hint: tr('Wi-Fi для гостей', 'Guest Wi-Fi'),
        textInputAction: TextInputAction.done,
      ),
      const SizedBox(height: 16),
      _Banner(
        text: tr(
            'Пароль будет виден всем, кто приложит телефон к метке или откроет ссылку. Ссылка случайная — угадать её нельзя.',
            'Anyone who taps the tag or opens the link will see the password. The link is random and can’t be guessed.'),
        color: AppColors.kDim,
        icon: Icons.info_outline_rounded,
      ),
      if (validation != null) ...[
        const SizedBox(height: 16),
        _Banner(text: validation, color: AppColors.kDanger),
      ],
      if (_error != null) ...[
        const SizedBox(height: 16),
        _Banner(text: _error!, color: AppColors.kDanger),
      ],
      const SizedBox(height: 28),
      SpotButton(
        label: _publishing
            ? tr('Публикую…', 'Publishing…')
            : tr('Опубликовать', 'Publish'),
        icon: Icons.cloud_upload_rounded,
        kind: SpotButtonKind.primary,
        onPressed: _canPublish ? _publish : null,
      ),
      if (_publishing) ...[
        const SizedBox(height: 16),
        const LinearProgressIndicator(
          minHeight: 3,
          color: AppColors.kSuccess,
          backgroundColor: AppColors.kCard,
        ),
      ],
    ];
  }
}

/// Превью опубликованной сети (пароль не показываем повторно).
class _WifiPreview extends StatelessWidget {
  const _WifiPreview(
      {required this.title, required this.ssid, required this.open});
  final String title;
  final String ssid;
  final bool open;

  @override
  Widget build(BuildContext context) {
    return SpotCard(
      child: Row(
        children: [
          const IconCircle(Icons.wifi_rounded, size: 56),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: AppColors.kText)),
                const SizedBox(height: 4),
                Text(
                  '$ssid · ${open ? tr('без пароля', 'open') : 'WPA'}',
                  style: const TextStyle(
                      fontFamily: kMonoFont,
                      fontSize: 14,
                      color: AppColors.kDim),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({
    required this.text,
    required this.color,
    this.icon = Icons.error_outline_rounded,
  });
  final String text;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text,
                style: const TextStyle(fontSize: 14, color: AppColors.kText)),
          ),
        ],
      ),
    );
  }
}
