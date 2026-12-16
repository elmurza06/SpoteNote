package com.example.flutter_application_test1

import android.content.Intent
import android.nfc.NdefMessage
import android.nfc.NdefRecord
import android.nfc.NfcAdapter
import android.nfc.Tag
import android.nfc.tech.Ndef
import android.nfc.tech.NdefFormatable
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Нативная часть SpotNote: работа с NFC через platform channel "spotnote/nfc".
 *
 * Логика как у ссылок на папки: на метку пишется только ссылка
 * `spotnote://list/<id>`, а сам список хранится файлом на телефоне.
 *
 * - Пока приложение открыто, включён reader mode: каждое касание метки
 *   либо записывает ссылку (если идёт запись), либо читает её и отправляет во Flutter.
 * - Если приложение закрыто, Android сам открывает его по метке
 *   (intent-filter NDEF_DISCOVERED + Android Application Record).
 *
 * Методы для Dart: getStatus, getInitialLink, startWrite(uri),
 * startWriteWifi(uri, ssid, password), cancelWrite, openUrl(url), openSettings.
 * События в Dart: onTap({link}) — касание метки или открытие по ссылке.
 */
class MainActivity : FlutterActivity(), NfcAdapter.ReaderCallback {

    private var channel: MethodChannel? = null
    private var nfcAdapter: NfcAdapter? = null
    private val mainHandler = Handler(Looper.getMainLooper())

    /** Ссылка, по которой приложение было запущено (холодный старт от метки). */
    private var initialLink: String? = null

    /**
     * Если не null — следующая приложенная метка будет записана.
     * Варианты сообщения от «полного» к «минимальному»: пишется первый,
     * который помещается в память метки (NTAG213 ≈ 137 байт).
     */
    @Volatile
    private var pendingMessages: List<NdefMessage>? = null
    private var pendingWriteResult: MethodChannel.Result? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        nfcAdapter = NfcAdapter.getDefaultAdapter(this)
        initialLink = extractLink(intent)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val ch = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        ch.setMethodCallHandler { call, result ->
            when (call.method) {
                "getStatus" -> result.success(status())

                "getInitialLink" -> {
                    result.success(initialLink)
                    initialLink = null
                }

                "startWrite" -> {
                    val uri = call.argument<String>("uri")
                    when {
                        uri.isNullOrBlank() ->
                            result.error("bad_args", "uri is required", null)
                        status() != "enabled" ->
                            result.error("nfc_unavailable", status(), null)
                        else -> {
                            // Отменяем предыдущую незавершённую запись, если была.
                            finishWrite { it.error("cancelled", "Replaced by a new write", null) }
                            pendingWriteResult = result
                            pendingMessages = linkMessages(uri)
                        }
                    }
                }

                // Метка «Wi-Fi для гостей»: Android подключается к сети без приложения.
                "startWriteWifi" -> {
                    val uri = call.argument<String>("uri")
                    val ssid = call.argument<String>("ssid")
                    val password = call.argument<String>("password") ?: ""
                    when {
                        uri.isNullOrBlank() || ssid.isNullOrBlank() ->
                            result.error("bad_args", "uri and ssid are required", null)
                        status() != "enabled" ->
                            result.error("nfc_unavailable", status(), null)
                        else -> {
                            finishWrite { it.error("cancelled", "Replaced by a new write", null) }
                            pendingWriteResult = result
                            pendingMessages = wifiMessages(uri, ssid, password)
                        }
                    }
                }

                "cancelWrite" -> {
                    finishWrite { it.error("cancelled", "Cancelled by user", null) }
                    result.success(null)
                }

                // v2: открыть веб-ссылку с метки-открытки в браузере.
                "openUrl" -> {
                    val url = call.argument<String>("url")
                    if (url.isNullOrBlank() || !isWebLink(url)) {
                        result.error("bad_args", "http(s) url is required", null)
                    } else {
                        try {
                            startActivity(
                                Intent(Intent.ACTION_VIEW, android.net.Uri.parse(url))
                                    .addCategory(Intent.CATEGORY_BROWSABLE)
                            )
                            result.success(null)
                        } catch (e: Exception) {
                            result.error("no_browser", e.message, null)
                        }
                    }
                }

                "openSettings" -> {
                    try {
                        startActivity(Intent(Settings.ACTION_NFC_SETTINGS))
                    } catch (ignored: Exception) {
                        startActivity(Intent(Settings.ACTION_SETTINGS))
                    }
                    result.success(null)
                }

                else -> result.notImplemented()
            }
        }
        channel = ch
    }

    override fun onResume() {
        super.onResume()
        val adapter = nfcAdapter ?: return
        if (!adapter.isEnabled) return
        try {
            adapter.enableReaderMode(
                this,
                this,
                NfcAdapter.FLAG_READER_NFC_A or
                    NfcAdapter.FLAG_READER_NFC_B or
                    NfcAdapter.FLAG_READER_NFC_F or
                    NfcAdapter.FLAG_READER_NFC_V,
                null,
            )
        } catch (ignored: Exception) {
            // На некоторых устройствах reader mode недоступен — тогда работают intent'ы.
        }
    }

    override fun onPause() {
        super.onPause()
        try {
            nfcAdapter?.disableReaderMode(this)
        } catch (ignored: Exception) {
        }
    }

    /** Приложение уже запущено, а Android передал ему метку или ссылку. */
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        val link = extractLink(intent) ?: return
        channel?.invokeMethod("onTap", mapOf("link" to link))
    }

    /** Вызывается в фоновом потоке, когда к телефону приложили метку (reader mode). */
    override fun onTagDiscovered(tag: Tag) {
        val messages = pendingMessages
        if (messages != null) {
            val (error, written) = writeTag(tag, messages)
            val tagId = tag.id?.joinToString("") { "%02X".format(it) } ?: ""
            mainHandler.post {
                finishWrite { result ->
                    if (error == null) {
                        // tagId|число записей на метке (для Wi-Fi: 3 — всё, 1 — только Wi-Fi)
                        result.success("$tagId|${written?.records?.size ?: 0}")
                    } else {
                        result.error(error.first, error.second, null)
                    }
                }
            }
        } else {
            val link = readLink(tag)
            mainHandler.post {
                channel?.invokeMethod("onTap", mapOf("link" to link))
            }
        }
    }

    // ── helpers ──────────────────────────────────────────────────────────────

    private fun status(): String {
        val adapter = nfcAdapter ?: return "unsupported"
        return if (adapter.isEnabled) "enabled" else "disabled"
    }

    /** Достаёт ссылку из intent'а, которым открыли приложение (метка или adb/браузер). */
    private fun extractLink(intent: Intent?): String? {
        if (intent == null) return null
        return when (intent.action) {
            NfcAdapter.ACTION_NDEF_DISCOVERED, Intent.ACTION_VIEW -> intent.data?.toString()
            else -> null
        }
    }

    private fun finishWrite(block: (MethodChannel.Result) -> Unit) {
        val result = pendingWriteResult
        pendingWriteResult = null
        pendingMessages = null
        if (result != null) block(result)
    }

    /**
     * Обычная метка: ссылка на список + «открыть приложение SpotNote».
     * Веб-ссылка (открытка v2, `https://…/p/<slug>`): только ссылка, без записи
     * приложения — иначе Android открыл бы SpotNote вместо браузера.
     */
    private fun linkMessages(uri: String): List<NdefMessage> =
        if (isWebLink(uri)) {
            listOf(NdefMessage(arrayOf(NdefRecord.createUri(uri))))
        } else {
            listOf(
                NdefMessage(arrayOf(NdefRecord.createUri(uri), NdefRecord.createApplicationRecord(packageName))),
                NdefMessage(arrayOf(NdefRecord.createUri(uri))),
            )
        }

    private fun isWebLink(uri: String): Boolean =
        uri.startsWith("https://", ignoreCase = true) || uri.startsWith("http://", ignoreCase = true)

    /**
     * Метка Wi-Fi: 1) Wi-Fi-запись (стандарт Wi-Fi Alliance, Android подключается сам,
     * без приложения), 2) ссылка на список, 3) запись приложения.
     * Android обрабатывает Wi-Fi-запись раньше остальных. Если всё не помещается —
     * пишем меньше записей, Wi-Fi остаётся всегда.
     */
    private fun wifiMessages(uri: String, ssid: String, password: String): List<NdefMessage> {
        val wifi = NdefRecord.createMime("application/vnd.wfa.wsc", wifiPayload(ssid, password))
        val link = NdefRecord.createUri(uri)
        // v2 (веб-страница Wi-Fi): без AAR — iPhone берёт первую URI-запись
        // и открывает страницу, Android подключается по Wi-Fi-записи.
        if (isWebLink(uri)) {
            return listOf(
                NdefMessage(arrayOf(wifi, link)),
                NdefMessage(arrayOf(wifi)),
            )
        }
        val aar = NdefRecord.createApplicationRecord(packageName)
        return listOf(
            NdefMessage(arrayOf(wifi, link, aar)),
            NdefMessage(arrayOf(wifi, link)),
            NdefMessage(arrayOf(wifi)),
        )
    }

    /** Wi-Fi Simple Configuration «Configuration Token» (TLV, big-endian). */
    private fun wifiPayload(ssid: String, password: String): ByteArray {
        fun tlv(out: java.io.ByteArrayOutputStream, type: Int, value: ByteArray) {
            out.write((type shr 8) and 0xFF); out.write(type and 0xFF)
            out.write((value.size shr 8) and 0xFF); out.write(value.size and 0xFF)
            out.write(value)
        }
        fun u16(v: Int) = byteArrayOf(((v shr 8) and 0xFF).toByte(), (v and 0xFF).toByte())

        val open = password.isEmpty()
        val credential = java.io.ByteArrayOutputStream()
        tlv(credential, 0x1026, byteArrayOf(1))                               // Network Index
        tlv(credential, 0x1045, ssid.toByteArray(Charsets.UTF_8))            // SSID
        tlv(credential, 0x1003, u16(if (open) 0x0001 else 0x0020))           // Auth: Open / WPA2-Personal
        tlv(credential, 0x100F, u16(if (open) 0x0001 else 0x0008))           // Encryption: None / AES
        if (!open) tlv(credential, 0x1027, password.toByteArray(Charsets.UTF_8)) // Network Key
        tlv(credential, 0x1020, ByteArray(6) { 0xFF.toByte() })              // MAC: any

        val out = java.io.ByteArrayOutputStream()
        tlv(out, 0x104A, byteArrayOf(0x10))                                  // Version 1.0
        tlv(out, 0x100E, credential.toByteArray())                           // Credential
        return out.toByteArray()
    }

    /**
     * Пишет первый вариант сообщения, который помещается на метку.
     * Возвращает (ошибка или null, записанное сообщение).
     */
    private fun writeTag(tag: Tag, candidates: List<NdefMessage>): Pair<Pair<String, String>?, NdefMessage?> {
        try {
            val ndef = Ndef.get(tag)
            if (ndef != null) {
                ndef.connect()
                try {
                    if (!ndef.isWritable) return ("read_only" to "Tag is read-only") to null
                    val message = candidates.firstOrNull { it.byteArrayLength <= ndef.maxSize }
                        ?: return ("too_small" to "Tag holds ${ndef.maxSize} bytes, need ${candidates.last().byteArrayLength}") to null
                    ndef.writeNdefMessage(message)
                    return null to message
                } finally {
                    try { ndef.close() } catch (ignored: Exception) {}
                }
            }

            // Новая, ещё не размеченная метка — форматируем её сразу с нашим сообщением.
            val formatable = NdefFormatable.get(tag)
                ?: return ("not_ndef" to "Tag does not support NDEF") to null
            var lastError: Exception? = null
            for (message in candidates) {
                try {
                    formatable.connect()
                    formatable.format(message)
                    return null to message
                } catch (e: Exception) {
                    lastError = e
                } finally {
                    try { formatable.close() } catch (ignored: Exception) {}
                }
            }
            return ("io_error" to (lastError?.message ?: "format failed")) to null
        } catch (e: Exception) {
            return ("io_error" to (e.message ?: e.javaClass.simpleName)) to null
        }
    }

    /** Первая URI-запись на метке или null, если её нет (пустая/чужая метка). */
    private fun readLink(tag: Tag): String? {
        val message = Ndef.get(tag)?.cachedNdefMessage ?: return null
        for (record in message.records) {
            val uri = record.toUri() ?: continue
            return uri.toString()
        }
        return null
    }

    companion object {
        private const val CHANNEL = "spotnote/nfc"
    }
}
