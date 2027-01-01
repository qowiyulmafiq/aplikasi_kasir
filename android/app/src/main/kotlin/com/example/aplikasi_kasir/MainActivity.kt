package com.example.aplikasi_kasir

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.ClipData
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.hardware.usb.UsbConstants
import android.hardware.usb.UsbDevice
import android.hardware.usb.UsbDeviceConnection
import android.hardware.usb.UsbEndpoint
import android.hardware.usb.UsbInterface
import android.hardware.usb.UsbManager
import android.os.Build
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import android.view.WindowManager
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

class MainActivity : FlutterActivity() {
    private val keepAwakeChannel = "aplikasi_kasir/keep_awake"
    private val usbPrinterChannel = "aplikasi_kasir/usb_printer"
    private val fileShareChannel = "aplikasi_kasir/file_share"
    private val secureStorageChannel = "aplikasi_kasir/secure_storage"
    private val usbPermissionAction get() = "$packageName.USB_PERMISSION"

    private var usbPermissionResult: MethodChannel.Result? = null
    private var usbPermissionDevice: UsbDevice? = null
    private var usbPermissionBytes: ByteArray? = null
    private var usbPermissionReceiver: BroadcastReceiver? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, keepAwakeChannel)
            .setMethodCallHandler { call, result ->
                if (call.method == "setKeepScreenOn") {
                    val enabled = call.arguments as? Boolean ?: false
                    if (enabled) {
                        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    } else {
                        window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    }
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, usbPrinterChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "listDevices" -> result.success(listUsbDevices())
                    "writeBytes" -> handleWriteUsb(call.arguments, result)
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, fileShareChannel)
            .setMethodCallHandler { call, result ->
                if (call.method == "shareFile") {
                    handleShareFile(call.arguments, result)
                } else {
                    result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, secureStorageChannel)
            .setMethodCallHandler { call, result ->
                handleSecureStorage(call.method, call.arguments, result)
            }
    }

    override fun onDestroy() {
        clearPendingUsbPermission(
            "CANCELLED",
            "Aplikasi ditutup sebelum izin USB diberikan."
        )
        super.onDestroy()
    }

    // ==========================================
    // USB ESC/POS Printer (UsbManager + bulkTransfer)
    // ==========================================

    private fun listUsbDevices(): List<Map<String, Any>> {
        val manager = getSystemService(Context.USB_SERVICE) as? UsbManager
            ?: return emptyList()
        val items = mutableListOf<Map<String, Any>>()
        for (device in manager.deviceList.values) {
            if (findBulkOutInterface(device) == null) continue
            val label = try {
                val product = device.productName?.trim().orEmpty()
                val manufacturer = device.manufacturerName?.trim().orEmpty()
                when {
                    manufacturer.isNotEmpty() && product.isNotEmpty() &&
                        !product.contains(manufacturer, ignoreCase = true) ->
                        "$manufacturer $product"
                    product.isNotEmpty() -> product
                    manufacturer.isNotEmpty() -> manufacturer
                    else -> "Printer USB"
                }
            } catch (_: Exception) {
                "Printer USB"
            }
            items.add(
                mapOf(
                    "deviceName" to device.deviceName,
                    "label" to label,
                    "vendorId" to device.vendorId,
                    "productId" to device.productId,
                )
            )
        }
        return items
    }

    private fun handleWriteUsb(arguments: Any?, result: MethodChannel.Result) {
        val args = arguments as? Map<*, *>
        val deviceName = args?.get("deviceName") as? String
        val bytes = when (val raw = args?.get("bytes")) {
            is ByteArray -> raw
            is List<*> -> try {
                raw.map { (it as Number).toInt().toByte() }.toByteArray()
            } catch (_: Exception) {
                null
            }
            else -> null
        }

        if (deviceName.isNullOrEmpty() || bytes == null) {
            result.error("INVALID_ARGS", "Data printer USB tidak valid.", null)
            return
        }

        val manager = getSystemService(Context.USB_SERVICE) as? UsbManager
        if (manager == null) {
            result.error(
                "NO_USB_HOST",
                "Perangkat ini tidak mendukung USB host.",
                null
            )
            return
        }

        val device = manager.deviceList.values
            .firstOrNull { it.deviceName == deviceName }
        if (device == null) {
            result.error(
                "DEVICE_NOT_FOUND",
                "Printer USB tidak ditemukan. Periksa sambungan kabel USB.",
                null
            )
            return
        }

        if (manager.hasPermission(device)) {
            writeUsbBytes(manager, device, bytes, result)
        } else {
            if (usbPermissionResult != null) {
                result.error(
                    "BUSY",
                    "Masih menunggu izin akses printer USB. Selesaikan dialog yang muncul.",
                    null
                )
                return
            }
            requestUsbPermission(manager, device, bytes, result)
        }
    }

    private fun requestUsbPermission(
        manager: UsbManager,
        device: UsbDevice,
        bytes: ByteArray,
        result: MethodChannel.Result
    ) {
        usbPermissionResult = result
        usbPermissionDevice = device
        usbPermissionBytes = bytes

        val receiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                if (intent?.action != usbPermissionAction) return
                val grantedDevice = extractUsbDevice(intent)
                val granted =
                    intent.getBooleanExtra(UsbManager.EXTRA_PERMISSION_GRANTED, false) &&
                        (grantedDevice == null ||
                            grantedDevice.deviceName == device.deviceName)
                val pendingResult = usbPermissionResult
                val pendingDevice = usbPermissionDevice ?: device
                val pendingBytes = usbPermissionBytes
                clearPendingUsbPermission(null, null)

                if (granted && pendingResult != null && pendingBytes != null) {
                    writeUsbBytes(manager, pendingDevice, pendingBytes, pendingResult)
                } else {
                    pendingResult?.error(
                        "PERMISSION_DENIED",
                        "Izin akses printer USB ditolak.",
                        null
                    )
                }
            }
        }

        usbPermissionReceiver = receiver
        val filter = IntentFilter(usbPermissionAction)
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                registerReceiver(receiver, filter, Context.RECEIVER_NOT_EXPORTED)
            } else {
                registerReceiver(receiver, filter)
            }
        } catch (e: Exception) {
            usbPermissionReceiver = null
            result.error(
                "PERMISSION_REQUEST_FAILED",
                e.message ?: "Gagal meminta izin printer USB.",
                null
            )
            usbPermissionResult = null
            usbPermissionDevice = null
            usbPermissionBytes = null
            return
        }

        val flags = PendingIntent.FLAG_UPDATE_CURRENT or
            (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S)
                PendingIntent.FLAG_MUTABLE
            else 0)
        val permissionIntent = Intent(usbPermissionAction).setPackage(packageName)
        val pendingIntent = PendingIntent.getBroadcast(this, 0, permissionIntent, flags)
        try {
            manager.requestPermission(device, pendingIntent)
        } catch (e: Exception) {
            clearPendingUsbPermission(null, null)
            result.error(
                "PERMISSION_REQUEST_FAILED",
                e.message ?: "Gagal meminta izin printer USB.",
                null
            )
        }
    }

    private fun clearPendingUsbPermission(
        errorCode: String?,
        errorMessage: String?
    ) {
        val receiver = usbPermissionReceiver
        usbPermissionReceiver = null
        if (receiver != null) {
            try {
                unregisterReceiver(receiver)
            } catch (_: Exception) {
            }
        }
        val pendingResult = usbPermissionResult
        usbPermissionResult = null
        usbPermissionDevice = null
        usbPermissionBytes = null
        if (errorCode != null && pendingResult != null) {
            pendingResult.error(errorCode, errorMessage, null)
        }
    }

    private fun writeUsbBytes(
        manager: UsbManager,
        device: UsbDevice,
        data: ByteArray,
        result: MethodChannel.Result
    ) {
        Thread {
            var connection: UsbDeviceConnection? = null
            var usbInterface: UsbInterface? = null
            try {
                val target = findBulkOutInterface(device)
                if (target == null) {
                    postUsbError(
                        result,
                        "NO_ENDPOINT",
                        "Printer USB tidak memiliki endpoint tulis yang didukung."
                    )
                    return@Thread
                }
                val intf = target.first
                val endpoint = target.second
                usbInterface = intf

                val opened = manager.openDevice(device)
                if (opened == null) {
                    postUsbError(
                        result,
                        "OPEN_FAILED",
                        "Gagal membuka koneksi printer USB."
                    )
                    return@Thread
                }
                connection = opened
                if (!opened.claimInterface(intf, true)) {
                    postUsbError(
                        result,
                        "CLAIM_FAILED",
                        "Gagal mengakses antarmuka printer USB."
                    )
                    return@Thread
                }

                var offset = 0
                while (offset < data.size) {
                    val size = minOf(4096, data.size - offset)
                    val chunk = data.copyOfRange(offset, offset + size)
                    val sent = opened.bulkTransfer(endpoint, chunk, size, 5000)
                    if (sent <= 0) {
                        postUsbError(
                            result,
                            "WRITE_FAILED",
                            "Gagal mengirim data ke printer USB. Pastikan printer menyala dan kabel terhubung."
                        )
                        return@Thread
                    }
                    offset += sent
                }
                runOnUiThread { result.success(true) }
            } catch (e: Exception) {
                postUsbError(
                    result,
                    "WRITE_FAILED",
                    e.message ?: "Gagal mencetak lewat USB."
                )
            } finally {
                try {
                    if (connection != null && usbInterface != null) {
                        connection.releaseInterface(usbInterface)
                    }
                } catch (_: Exception) {
                }
                try {
                    connection?.close()
                } catch (_: Exception) {
                }
            }
        }.start()
    }

    private fun postUsbError(
        result: MethodChannel.Result,
        code: String,
        message: String
    ) {
        runOnUiThread { result.error(code, message, null) }
    }

    private fun findBulkOutInterface(
        device: UsbDevice
    ): Pair<UsbInterface, UsbEndpoint>? {
        var fallback: Pair<UsbInterface, UsbEndpoint>? = null
        for (i in 0 until device.interfaceCount) {
            val intf = device.getInterface(i)
            for (e in 0 until intf.endpointCount) {
                val endpoint = intf.getEndpoint(e)
                val isBulkOut =
                    endpoint.type == UsbConstants.USB_ENDPOINT_XFER_BULK &&
                        endpoint.direction == UsbConstants.USB_DIR_OUT
                if (!isBulkOut) continue
                when (intf.interfaceClass) {
                    UsbConstants.USB_CLASS_PRINTER ->
                        return Pair(intf, endpoint)
                    UsbConstants.USB_CLASS_VENDOR_SPEC,
                    UsbConstants.USB_CLASS_COMM,
                    UsbConstants.USB_CLASS_CDC_DATA ->
                        if (fallback == null) fallback = Pair(intf, endpoint)
                }
            }
        }
        return fallback
    }

    private fun extractUsbDevice(intent: Intent): UsbDevice? {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent.getParcelableExtra(UsbManager.EXTRA_DEVICE, UsbDevice::class.java)
        } else {
            @Suppress("DEPRECATION")
            intent.getParcelableExtra(UsbManager.EXTRA_DEVICE)
        }
    }

    // ==========================================
    // Native File Share (FileProvider + ACTION_SEND)
    // ==========================================

    private fun handleShareFile(arguments: Any?, result: MethodChannel.Result) {
        val args = arguments as? Map<*, *>
        val filePath = args?.get("filePath") as? String
        val mimeType = (args?.get("mimeType") as? String)?.takeIf { it.isNotBlank() } ?: "*/*"
        val subject = args?.get("subject") as? String ?: "Bagikan Berkas"
        val chooserTitle = (args?.get("chooserTitle") as? String)?.takeIf { it.isNotBlank() } ?: subject
        val text = args?.get("text") as? String

        if (filePath.isNullOrBlank()) {
            result.error("INVALID_ARGS", "Path file untuk dibagikan tidak valid.", null)
            return
        }

        try {
            val file = File(filePath).canonicalFile
            val allowedDir = File(cacheDir, "exports").canonicalFile
            val allowedPrefix = allowedDir.path + File.separator
            if (!file.path.startsWith(allowedPrefix) || !file.exists() || !file.isFile) {
                result.error("FILE_NOT_FOUND", "File ekspor tidak ditemukan.", null)
                return
            }

            val uri = FileProvider.getUriForFile(this, "$packageName.fileprovider", file)
            val sendIntent = Intent(Intent.ACTION_SEND).apply {
                type = mimeType
                putExtra(Intent.EXTRA_STREAM, uri)
                putExtra(Intent.EXTRA_SUBJECT, subject)
                if (!text.isNullOrBlank()) {
                    putExtra(Intent.EXTRA_TEXT, text)
                }
                clipData = ClipData.newRawUri(file.name, uri)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            val chooser = Intent.createChooser(sendIntent, chooserTitle)
            startActivity(chooser)
            result.success(null)
        } catch (e: Exception) {
            result.error(
                "SHARE_FAILED",
                e.message ?: "Gagal membuka menu bagikan.",
                null
            )
        }
    }

    // ==========================================
    // Android Keystore Secure Storage (AES/GCM)
    // ==========================================

    private fun handleSecureStorage(
        method: String,
        arguments: Any?,
        result: MethodChannel.Result
    ) {
        val args = arguments as? Map<*, *>
        val key = (args?.get("key") as? String)?.trim()
        if (key.isNullOrEmpty()) {
            result.error("INVALID_ARGS", "Key tidak valid.", null)
            return
        }

        val prefs = getSharedPreferences("kasir_kulo_secure_prefs", Context.MODE_PRIVATE)
        try {
            when (method) {
                "write" -> {
                    val value = args["value"] as? String ?: ""
                    val encrypted = encryptSecret(value)
                    prefs.edit().putString(key, encrypted).apply()
                    result.success(null)
                }
                "read" -> {
                    val stored = prefs.getString(key, null)
                    result.success(if (stored == null) null else decryptSecret(stored))
                }
                "delete" -> {
                    prefs.edit().remove(key).apply()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        } catch (e: Exception) {
            result.error("SECURE_STORAGE_ERROR", e.message ?: "Gagal mengakses penyimpanan aman.", null)
        }
    }

    private fun getOrCreateAesKey(): SecretKey {
        val alias = "kasir_kulo_secret_key"
        val keyStore = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        val existing = keyStore.getKey(alias, null) as? SecretKey
        if (existing != null) return existing

        val generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore")
        val spec = KeyGenParameterSpec.Builder(
            alias,
            KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT
        )
            .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setKeySize(256)
            .build()
        generator.init(spec)
        return generator.generateKey()
    }

    private fun encryptSecret(plainText: String): String {
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.ENCRYPT_MODE, getOrCreateAesKey())
        val iv = cipher.iv
        val cipherBytes = cipher.doFinal(plainText.toByteArray(Charsets.UTF_8))
        val combined = ByteArray(iv.size + cipherBytes.size)
        System.arraycopy(iv, 0, combined, 0, iv.size)
        System.arraycopy(cipherBytes, 0, combined, iv.size, cipherBytes.size)
        return Base64.encodeToString(combined, Base64.NO_WRAP)
    }

    private fun decryptSecret(encoded: String): String? {
        return try {
            val combined = Base64.decode(encoded, Base64.NO_WRAP)
            if (combined.size <= 12) return null
            val iv = combined.copyOfRange(0, 12)
            val cipherBytes = combined.copyOfRange(12, combined.size)
            val cipher = Cipher.getInstance("AES/GCM/NoPadding")
            cipher.init(Cipher.DECRYPT_MODE, getOrCreateAesKey(), GCMParameterSpec(128, iv))
            String(cipher.doFinal(cipherBytes), Charsets.UTF_8)
        } catch (_: Exception) {
            null
        }
    }
}
