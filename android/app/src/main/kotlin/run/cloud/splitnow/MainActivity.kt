package run.cloud.splitnow

import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import com.google.mlkit.vision.barcode.common.Barcode
import com.google.mlkit.vision.codescanner.GmsBarcodeScannerOptions
import com.google.mlkit.vision.codescanner.GmsBarcodeScanning
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.nio.charset.StandardCharsets
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

class MainActivity : FlutterActivity() {
    private val channelName = "run.cloud.splitnow/intent"
    private val keyAlias = "splitnow_session_aes_key"
    private val sessionFileName = "splitnow_session.enc"
    private var methodChannel: MethodChannel? = null
    private var initialLink: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        initialLink = intent?.dataString
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val link = intent.dataString
        if (!link.isNullOrBlank()) {
            initialLink = link
            methodChannel?.invokeMethod("onLink", link)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
        methodChannel = channel
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "getInitialLink" -> {
                    val out = initialLink
                    initialLink = null
                    result.success(out)
                }
                "openUrl" -> {
                    val url = call.argument<String>("url")
                    if (url.isNullOrBlank()) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    try {
                        val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url))
                        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(intent)
                        result.success(true)
                    } catch (_: Exception) {
                        result.success(false)
                    }
                }
                "shareText" -> {
                    val text = call.argument<String>("text") ?: ""
                    val subject = call.argument<String>("subject") ?: "SplitNow"
                    try {
                        val shareIntent = Intent(Intent.ACTION_SEND).apply {
                            type = "text/plain"
                            putExtra(Intent.EXTRA_SUBJECT, subject)
                            putExtra(Intent.EXTRA_TEXT, text)
                        }
                        startActivity(Intent.createChooser(shareIntent, subject))
                        result.success(true)
                    } catch (_: Exception) {
                        result.success(false)
                    }
                }
                "getStorageDir" -> {
                    result.success(filesDir.absolutePath)
                }
                "secureWrite" -> {
                    val value = call.argument<String>("value") ?: ""
                    try {
                        encryptAndStore(value)
                        // Remove legacy plaintext file if present
                        val legacy = File(filesDir, "splitnow_session.json")
                        if (legacy.exists()) legacy.delete()
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("SECURE_WRITE_FAILED", e.message, null)
                    }
                }
                "secureRead" -> {
                    try {
                        result.success(readAndDecrypt())
                    } catch (_: Exception) {
                        result.success(null)
                    }
                }
                "secureDelete" -> {
                    try {
                        val f = File(filesDir, sessionFileName)
                        if (f.exists()) f.delete()
                        val legacy = File(filesDir, "splitnow_session.json")
                        if (legacy.exists()) legacy.delete()
                        result.success(true)
                    } catch (_: Exception) {
                        result.success(false)
                    }
                }
                "scanQr" -> {
                    try {
                        val options = GmsBarcodeScannerOptions.Builder()
                            .setBarcodeFormats(Barcode.FORMAT_QR_CODE)
                            .build()
                        val scanner = GmsBarcodeScanning.getClient(this@MainActivity, options)
                        scanner.startScan()
                            .addOnSuccessListener { barcode ->
                                val raw = barcode?.rawValue
                                result.success(raw ?: "")
                            }
                            .addOnCanceledListener {
                                result.success(null)
                            }
                            .addOnFailureListener { err ->
                                result.error(
                                    "QR_SCAN_FAILED",
                                    err.message ?: "QR scanner unavailable. Please enter the invite code manually.",
                                    null
                                )
                            }
                    } catch (t: Throwable) {
                        result.error(
                            "QR_SCAN_UNAVAILABLE",
                            "QR scanner is unavailable on this device. Please paste the invite code or link.",
                            null
                        )
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun getOrCreateKey(): SecretKey {
        val ks = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        val existing = ks.getEntry(keyAlias, null) as? KeyStore.SecretKeyEntry
        if (existing != null) return existing.secretKey
        val gen = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore")
        val spec = KeyGenParameterSpec.Builder(
            keyAlias,
            KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT
        )
            .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setKeySize(256)
            .build()
        gen.init(spec)
        return gen.generateKey()
    }

    private fun encryptAndStore(plainText: String) {
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.ENCRYPT_MODE, getOrCreateKey())
        val iv = cipher.iv
        val cipherBytes = cipher.doFinal(plainText.toByteArray(StandardCharsets.UTF_8))
        val encoded = Base64.encodeToString(iv, Base64.NO_WRAP) + ":" +
            Base64.encodeToString(cipherBytes, Base64.NO_WRAP)
        File(filesDir, sessionFileName).writeText(encoded, StandardCharsets.UTF_8)
    }

    private fun readAndDecrypt(): String? {
        val encFile = File(filesDir, sessionFileName)
        if (!encFile.exists()) return null
        val content = encFile.readText(StandardCharsets.UTF_8)
        val parts = content.split(":", limit = 2)
        if (parts.size != 2) return null
        val iv = Base64.decode(parts[0], Base64.NO_WRAP)
        val cipherBytes = Base64.decode(parts[1], Base64.NO_WRAP)
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.DECRYPT_MODE, getOrCreateKey(), GCMParameterSpec(128, iv))
        val plain = cipher.doFinal(cipherBytes)
        return String(plain, StandardCharsets.UTF_8)
    }
}
