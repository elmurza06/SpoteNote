import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Состояние NFC на устройстве.
enum NfcStatus {
  /// NFC есть и включён — можно читать и писать метки.
  enabled,

  /// NFC есть, но выключен в настройках.
  disabled,

  /// NFC нет (эмулятор, старый телефон, web) — работает только симуляция.
  unsupported,
}

/// Ошибка записи метки. [code] — один из:
/// `cancelled`, `nfc_unavailable`, `read_only`, `too_small`, `not_ndef`, `io_error`.
class NfcWriteException implements Exception {
  NfcWriteException(this.code, [this.message]);
  final String code;
  final String? message;

  bool get isCancelled => code == 'cancelled';

  @override
  String toString() => 'NfcWriteException($code, $message)';
}

/// Мост к нативному NFC-коду Android (MainActivity.kt) через platform channel.
///
/// На метку пишется только ссылка вида `spotnote://list/<id>`,
/// сам список хранится файлом на телефоне (см. StorageService).
class NfcService {
  NfcService._();
  static final NfcService instance = NfcService._();

  static const MethodChannel _channel = MethodChannel('spotnote/nfc');

  final StreamController<String?> _taps = StreamController<String?>.broadcast();

  /// Касание метки (или открытие по ссылке) пока приложение запущено.
  /// Значение — ссылка с метки, либо null, если на метке нет ссылки.
  Stream<String?> get taps => _taps.stream;

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  bool _initialized = false;

  void init() {
    if (_initialized) return;
    _initialized = true;
    if (!_isAndroid) return;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onTap') {
        final args = call.arguments;
        final link = args is Map ? args['link'] as String? : null;
        _taps.add(link);
      }
      return null;
    });
  }

  Future<NfcStatus> status() async {
    if (!_isAndroid) return NfcStatus.unsupported;
    try {
      final s = await _channel.invokeMethod<String>('getStatus');
      return switch (s) {
        'enabled' => NfcStatus.enabled,
        'disabled' => NfcStatus.disabled,
        _ => NfcStatus.unsupported,
      };
    } on MissingPluginException {
      return NfcStatus.unsupported;
    } on PlatformException {
      return NfcStatus.unsupported;
    }
  }

  /// Ссылка, по которой открыли приложение (если открыли касанием метки).
  /// Возвращается один раз.
  Future<String?> takeInitialLink() async {
    if (!_isAndroid) return null;
    try {
      return await _channel.invokeMethod<String>('getInitialLink');
    } on MissingPluginException {
      return null;
    }
  }

  /// Ждёт, пока пользователь приложит метку, и записывает на неё [uri].
  /// Возвращает ID метки (hex), например `04A1B2C3D4E5F6`.
  Future<String> writeLink(String uri) async {
    if (!_isAndroid) throw NfcWriteException('nfc_unavailable', 'unsupported');
    try {
      final tagId = await _channel.invokeMethod<String>('startWrite', {'uri': uri});
      return tagId ?? '';
    } on PlatformException catch (e) {
      throw NfcWriteException(e.code, e.message);
    } on MissingPluginException {
      throw NfcWriteException('nfc_unavailable', 'unsupported');
    }
  }

  Future<void> cancelWrite() async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod<void>('cancelWrite');
    } catch (_) {}
  }

  /// Открывает системные настройки NFC.
  Future<void> openSettings() async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod<void>('openSettings');
    } catch (_) {}
  }
}
