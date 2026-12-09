package com.smar.smar

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.provider.MediaStore
import android.provider.OpenableColumns
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

class MainActivity : FlutterActivity() {
    companion object {
        private const val SECURE_CHANNEL = "com.smar.smar/secure_storage"
        private const val PICKER_CHANNEL = "com.smar.smar/media_picker"
        private const val KEY_ALIAS = "smar_api_key_master"
        private const val PREFS_NAME = "smar_secure_keys"
        private const val REQ_CAMERA = 4101
        private const val REQ_FILES = 4102
    }

    private var pendingPickerResult: MethodChannel.Result? = null
    private var pendingCameraFile: File? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SECURE_CHANNEL)
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "setKey" -> {
                            val id = call.argument<String>("id") ?: ""
                            val value = call.argument<String>("value") ?: ""
                            saveEncryptedKey(id, value)
                            result.success(null)
                        }
                        "getKey" -> {
                            val id = call.argument<String>("id") ?: ""
                            result.success(readEncryptedKey(id))
                        }
                        "deleteKey" -> {
                            val id = call.argument<String>("id") ?: ""
                            deleteEncryptedKey(id)
                            result.success(null)
                        }
                        "getAllKeys" -> {
                            result.success(readAllEncryptedKeys())
                        }
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("SECURE_STORAGE_ERROR", e.message, null)
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, PICKER_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "takePhoto" -> {
                        if (pendingPickerResult != null) {
                            result.error("BUSY", "Another picker operation is active", null)
                            return@setMethodCallHandler
                        }
                        launchCamera(result)
                    }
                    "pickFiles" -> {
                        if (pendingPickerResult != null) {
                            result.error("BUSY", "Another picker operation is active", null)
                            return@setMethodCallHandler
                        }
                        launchFilePicker(result)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun getOrCreateMasterKey(): SecretKey {
        val keyStore = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        val existing = keyStore.getKey(KEY_ALIAS, null) as? SecretKey
        if (existing != null) return existing

        val generator = KeyGenerator.getInstance(
            KeyProperties.KEY_ALGORITHM_AES,
            "AndroidKeyStore"
        )
        val spec = KeyGenParameterSpec.Builder(
            KEY_ALIAS,
            KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT
        )
            .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setKeySize(256)
            .build()
        generator.init(spec)
        return generator.generateKey()
    }

    private fun saveEncryptedKey(id: String, value: String) {
        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        if (value.isEmpty()) {
            prefs.edit().remove(id).apply()
            return
        }
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.ENCRYPT_MODE, getOrCreateMasterKey())
        val iv = cipher.iv
        val encrypted = cipher.doFinal(value.toByteArray(Charsets.UTF_8))
        val payload = Base64.encodeToString(iv, Base64.NO_WRAP) + ":" +
            Base64.encodeToString(encrypted, Base64.NO_WRAP)
        prefs.edit().putString(id, payload).apply()
    }

    private fun readEncryptedKey(id: String): String {
        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val payload = prefs.getString(id, null) ?: return ""
        return decryptPayload(payload)
    }

    private fun deleteEncryptedKey(id: String) {
        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        prefs.edit().remove(id).apply()
    }

    private fun readAllEncryptedKeys(): Map<String, String> {
        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val out = mutableMapOf<String, String>()
        for ((k, v) in prefs.all) {
            if (v is String) {
                val decoded = decryptPayload(v)
                if (decoded.isNotEmpty()) out[k] = decoded
            }
        }
        return out
    }

    private fun decryptPayload(payload: String): String {
        val parts = payload.split(":")
        if (parts.size != 2) return ""
        return try {
            val iv = Base64.decode(parts[0], Base64.NO_WRAP)
            val encrypted = Base64.decode(parts[1], Base64.NO_WRAP)
            val cipher = Cipher.getInstance("AES/GCM/NoPadding")
            cipher.init(Cipher.DECRYPT_MODE, getOrCreateMasterKey(), GCMParameterSpec(128, iv))
            String(cipher.doFinal(encrypted), Charsets.UTF_8)
        } catch (_: Exception) {
            ""
        }
    }

    private fun launchCamera(result: MethodChannel.Result) {
        try {
            val dir = File(cacheDir, "attachments").apply { mkdirs() }
            val photoFile = File(dir, "photo_${System.currentTimeMillis()}.jpg")
            val uri = FileProvider.getUriForFile(
                this,
                "${applicationContext.packageName}.fileprovider",
                photoFile
            )
            val intent = Intent(MediaStore.ACTION_IMAGE_CAPTURE).apply {
                putExtra(MediaStore.EXTRA_OUTPUT, uri)
                addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION or Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            if (intent.resolveActivity(packageManager) == null) {
                result.error("NO_CAMERA", "No camera app available on this device", null)
                return
            }
            pendingCameraFile = photoFile
            pendingPickerResult = result
            @Suppress("DEPRECATION")
            startActivityForResult(intent, REQ_CAMERA)
        } catch (e: Exception) {
            pendingCameraFile = null
            pendingPickerResult = null
            result.error("CAMERA_ERROR", e.message, null)
        }
    }

    private fun launchFilePicker(result: MethodChannel.Result) {
        try {
            val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                addCategory(Intent.CATEGORY_OPENABLE)
                type = "*/*"
                putExtra(
                    Intent.EXTRA_MIME_TYPES,
                    arrayOf("image/*", "application/pdf", "text/*")
                )
                putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            pendingPickerResult = result
            @Suppress("DEPRECATION")
            startActivityForResult(intent, REQ_FILES)
        } catch (e: Exception) {
            pendingPickerResult = null
            result.error("PICKER_ERROR", e.message, null)
        }
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)

        if (requestCode == REQ_CAMERA) {
            val res = pendingPickerResult
            val file = pendingCameraFile
            pendingPickerResult = null
            pendingCameraFile = null
            if (res == null) return
            if (resultCode == Activity.RESULT_OK && file != null && file.exists() && file.length() > 0) {
                res.success(
                    mapOf(
                        "name" to file.name,
                        "path" to file.absolutePath,
                        "mimeType" to "image/jpeg",
                        "sizeBytes" to file.length()
                    )
                )
            } else {
                file?.delete()
                res.success(null)
            }
            return
        }

        if (requestCode == REQ_FILES) {
            val res = pendingPickerResult
            pendingPickerResult = null
            if (res == null) return
            if (resultCode != Activity.RESULT_OK || data == null) {
                res.success(emptyList<Map<String, Any>>())
                return
            }
            val uris = mutableListOf<Uri>()
            val clip = data.clipData
            if (clip != null) {
                for (i in 0 until clip.itemCount) {
                    clip.getItemAt(i).uri?.let { uris.add(it) }
                }
            } else {
                data.data?.let { uris.add(it) }
            }
            val copied = uris.mapNotNull { copyUriToCache(it) }
            res.success(copied)
        }
    }

    private fun copyUriToCache(uri: Uri): Map<String, Any>? {
        return try {
            val name = queryDisplayName(uri) ?: "attachment_${System.currentTimeMillis()}"
            val mimeType = contentResolver.getType(uri) ?: guessMimeType(name)
            val dir = File(cacheDir, "attachments").apply { mkdirs() }
            val safeName = name.replace(Regex("[^A-Za-z0-9._-]"), "_")
            val dest = File(dir, "${System.currentTimeMillis()}_$safeName")
            contentResolver.openInputStream(uri)?.use { input ->
                FileOutputStream(dest).use { output ->
                    input.copyTo(output)
                }
            } ?: return null
            mapOf(
                "name" to name,
                "path" to dest.absolutePath,
                "mimeType" to mimeType,
                "sizeBytes" to dest.length()
            )
        } catch (_: Exception) {
            null
        }
    }

    private fun queryDisplayName(uri: Uri): String? {
        contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { cursor ->
            if (cursor.moveToFirst()) {
                val idx = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                if (idx >= 0) return cursor.getString(idx)
            }
        }
        return uri.lastPathSegment
    }

    private fun guessMimeType(name: String): String {
        val lower = name.lowercase()
        return when {
            lower.endsWith(".png") -> "image/png"
            lower.endsWith(".jpg") || lower.endsWith(".jpeg") -> "image/jpeg"
            lower.endsWith(".webp") -> "image/webp"
            lower.endsWith(".pdf") -> "application/pdf"
            lower.endsWith(".md") -> "text/markdown"
            lower.endsWith(".txt") -> "text/plain"
            else -> "application/octet-stream"
        }
    }
}
