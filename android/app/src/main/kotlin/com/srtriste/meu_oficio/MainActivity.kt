package com.srtriste.meu_oficio

import android.Manifest
import android.app.Activity
import android.app.KeyguardManager
import android.content.Context
import android.os.Bundle
import android.view.WindowManager
import android.content.ClipData
import android.content.ContentValues
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream
import java.util.concurrent.Executors

/** Public PDFs in Documents/Meu Ofício; MediaStore on Q+, legacy permission on P-. */
class MainActivity : FlutterActivity() {
    private val channelName = "com.srtriste.meu_oficio/public_documents"
    private val folderName = "Meu Ofício"
    private val requestCode = 8136
    private val io = Executors.newSingleThreadExecutor()
    private var pendingPermission: Pair<MethodCall, MethodChannel.Result>? = null

    private val securityChannel = "com.srtriste.meu_oficio/device_lock"
    private val credentialRequest = 8137
    private data class CredentialOperation(
        val enable: Boolean?, val result: MethodChannel.Result
    )
    private var pendingCredential: CredentialOperation? = null
    private val lockPrefs by lazy {
        getSharedPreferences("oficio_device_protection", Context.MODE_PRIVATE)
    }
    private val keyguard by lazy {
        getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
    }

    private fun lockEnabled() = lockPrefs.getBoolean("enabled", false)

    private fun applyPrivacyFlag() {
        if (lockEnabled()) {
            window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        } else {
            window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        // Apply before the first Flutter frame, including after process death.
        super.onCreate(savedInstanceState)
        applyPrivacyFlag()
    }

    @Suppress("DEPRECATION")
    private fun confirmCredential(enable: Boolean?, result: MethodChannel.Result) {
        if (pendingCredential != null) {
            result.error("BUSY", "Confirmação em andamento.", null)
            return
        }
        if (!keyguard.isDeviceSecure) {
            result.error("NO_DEVICE_LOCK", "Configure PIN, padrão ou senha nas configurações do Android.", null)
            return
        }
        val intent = keyguard.createConfirmDeviceCredentialIntent(
            "Meu Ofício", "Confirme o bloqueio de tela do aparelho."
        )
        if (intent == null) {
            result.error("NO_DEVICE_LOCK", "Bloqueio de tela indisponível.", null)
            return
        }
        try {
            pendingCredential = CredentialOperation(enable, result)
            startActivityForResult(intent, credentialRequest)
        } catch (e: Exception) {
            pendingCredential = null
            result.error("AUTH_ERROR", "Não foi possível abrir o bloqueio de tela.", null)
        }
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != credentialRequest) return
        val op = pendingCredential ?: return
        pendingCredential = null
        if (resultCode != Activity.RESULT_OK) {
            op.result.success(false)
            return
        }
        if (op.enable != null) {
            if (!lockPrefs.edit().putBoolean("enabled", op.enable).commit()) {
                op.result.error("SAVE_ERROR", "Não foi possível salvar a proteção.", null)
                return
            }
            applyPrivacyFlag()
        }
        op.result.success(true)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, securityChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "status" -> result.success(mapOf(
                        "enabled" to lockEnabled(), "secure" to keyguard.isDeviceSecure
                    ))
                    "authenticate" -> confirmCredential(null, result)
                    "setEnabled" -> {
                        val enabled = call.argument<Boolean>("enabled")
                        if (enabled == null) {
                            result.error("INVALID", "Configuração inválida.", null)
                        } else {
                            confirmCredential(enabled, result)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "savePdf", "listPdfs" -> {
                        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q &&
                            checkSelfPermission(Manifest.permission.WRITE_EXTERNAL_STORAGE) !=
                            PackageManager.PERMISSION_GRANTED
                        ) {
                            if (pendingPermission != null) {
                                result.error("BUSY", "Autorização de armazenamento em andamento.", null)
                                return@setMethodCallHandler
                            }
                            pendingPermission = Pair(call, result)
                            requestPermissions(
                                arrayOf(Manifest.permission.WRITE_EXTERNAL_STORAGE),
                                requestCode
                            )
                        } else {
                            doStorageCall(call, result)
                        }
                    }
                    "sharePdf" -> sharePdf(call, result)
                    else -> result.notImplemented()
                }
            }
    }

    private fun doStorageCall(call: MethodCall, result: MethodChannel.Result) {
        io.execute {
            try {
                val value: Any = when (call.method) {
                    "savePdf" -> {
                        val filename = call.argument<String>("name")
                            ?: throw IllegalArgumentException("Nome do documento ausente.")
                        val bytes = call.argument<ByteArray>("bytes")
                            ?: throw IllegalArgumentException("Conteúdo do PDF ausente.")
                        if (bytes.size < 4 || !bytes.copyOfRange(0, 4)
                                .contentEquals(byteArrayOf(37, 80, 68, 70))) {
                            throw IllegalArgumentException("Arquivo PDF inválido.")
                        }
                        savePdf(filename, bytes)
                    }
                    "listPdfs" -> listPdfs()
                    else -> throw IllegalArgumentException("Método desconhecido.")
                }
                runOnUiThread { result.success(value) }
            } catch (e: Exception) {
                runOnUiThread {
                    result.error("PUBLIC_PDF_ERROR", e.message ?: "Falha ao acessar Documentos.", null)
                }
            }
        }
    }

    private fun safeName(name: String): String {
        val filename = name.replace(Regex("[^a-zA-Z0-9_.-]"), "_")
        require(filename.isNotBlank() && filename.length <= 180 &&
                filename.endsWith(".pdf", ignoreCase = true)) {
            "Nome de documento inválido."
        }
        return "${System.currentTimeMillis()}_${filename}"
    }

    private fun publicDir(): File =
        File(Environment.getExternalStoragePublicDirectory(
            Environment.DIRECTORY_DOCUMENTS), folderName)

    private fun savePdf(name: String, bytes: ByteArray): Map<String, String> {
        val displayName = safeName(name)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val collection = MediaStore.Files.getContentUri(
                MediaStore.VOLUME_EXTERNAL_PRIMARY)
            val values = ContentValues().apply {
                put(MediaStore.MediaColumns.DISPLAY_NAME, displayName)
                put(MediaStore.MediaColumns.MIME_TYPE, "application/pdf")
                put(MediaStore.MediaColumns.RELATIVE_PATH,
                    Environment.DIRECTORY_DOCUMENTS + "/" + folderName + "/")
                put(MediaStore.MediaColumns.IS_PENDING, 1)
            }
            val resolver = contentResolver
            val uri = resolver.insert(collection, values)
                ?: throw IllegalStateException("Não foi possível criar o PDF na pasta Documentos.")
            try {
                resolver.openOutputStream(uri, "w")?.use { stream ->
                    stream.write(bytes)
                    stream.flush()
                } ?: throw IllegalStateException("Não foi possível escrever o PDF.")
                val published = resolver.update(uri, ContentValues().apply {
                    put(MediaStore.MediaColumns.IS_PENDING, 0)
                }, null, null)
                if (published != 1) {
                    throw IllegalStateException(
                        "O Android não confirmou a publicação do PDF.")
                }
            } catch (e: Exception) {
                resolver.delete(uri, null, null)
                throw e
            }
            return mapOf("name" to displayName, "uri" to uri.toString())
        }

        val directory = publicDir()
        if (!directory.exists() && !directory.mkdirs()) {
            throw IllegalStateException("Não foi possível criar a pasta Documentos/Meu Ofício.")
        }
        val target = File(directory, displayName)
        val temp = File(directory, ".$displayName.tmp")
        try {
            FileOutputStream(temp).use { it.write(bytes); it.fd.sync() }
            if (!temp.renameTo(target)) {
                throw IllegalStateException("Não foi possível finalizar o documento.")
            }
        } finally {
            if (temp.exists()) temp.delete()
        }
        android.media.MediaScannerConnection.scanFile(
            this, arrayOf(target.absolutePath), arrayOf("application/pdf"), null
        )
        return mapOf("name" to displayName, "uri" to Uri.fromFile(target).toString())
    }

    private fun listPdfs(): List<Map<String, String>> {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val collection = MediaStore.Files.getContentUri(
                MediaStore.VOLUME_EXTERNAL_PRIMARY)
            val results = mutableListOf<Map<String, String>>()
            contentResolver.query(
                collection,
                arrayOf(MediaStore.Files.FileColumns._ID,
                    MediaStore.MediaColumns.DISPLAY_NAME),
                "${MediaStore.MediaColumns.RELATIVE_PATH}=? AND " +
                    "${MediaStore.MediaColumns.MIME_TYPE}=? AND " +
                    "${MediaStore.MediaColumns.IS_PENDING}=0",
                arrayOf(Environment.DIRECTORY_DOCUMENTS + "/" + folderName + "/",
                    "application/pdf"),
                "${MediaStore.MediaColumns.DATE_ADDED} DESC"
            )?.use { cursor ->
                val idIndex = cursor.getColumnIndexOrThrow(MediaStore.Files.FileColumns._ID)
                val nameIndex = cursor.getColumnIndexOrThrow(MediaStore.MediaColumns.DISPLAY_NAME)
                while (cursor.moveToNext()) {
                    val uri = android.content.ContentUris.withAppendedId(
                        collection, cursor.getLong(idIndex))
                    results.add(mapOf("name" to cursor.getString(nameIndex),
                        "uri" to uri.toString()))
                }
            }
            return results
        }
        val directory = publicDir()
        return directory.listFiles()
            ?.filter { it.isFile && it.name.endsWith(".pdf", ignoreCase = true) }
            ?.sortedByDescending { it.lastModified() }
            ?.map { mapOf("name" to it.name, "uri" to Uri.fromFile(it).toString()) }
            ?: emptyList()
    }

    private fun sharePdf(call: MethodCall, result: MethodChannel.Result) {
        try {
            val raw = call.argument<String>("uri")
                ?: throw IllegalArgumentException("Documento não informado.")
            val uri = Uri.parse(raw)
            val shared: Uri = when (uri.scheme) {
                "content" -> {
                    require(uri.authority == MediaStore.AUTHORITY) {
                        "O arquivo não pertence à pasta pública."
                    }
                    uri
                }
                "file" -> {
                    val allowedDir = publicDir().canonicalFile
                    val target = File(uri.path ?: "").canonicalFile
                    require(target.parentFile == allowedDir &&
                        target.name.endsWith(".pdf", ignoreCase = true) &&
                        target.isFile) {
                        "Documento não encontrado na pasta pública."
                    }
                    FileProvider.getUriForFile(
                        this, "${applicationContext.packageName}.public_documents", target)
                }
                else -> throw IllegalArgumentException("Endereço do documento inválido.")
            }
            val intent = Intent(Intent.ACTION_SEND).apply {
                type = "application/pdf"
                putExtra(Intent.EXTRA_STREAM, shared)
                clipData = ClipData.newUri(contentResolver, "PDF Meu Ofício", shared)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            startActivity(Intent.createChooser(intent, "Compartilhar documento"))
            result.success(null)
        } catch (e: Exception) {
            result.error("PUBLIC_SHARE_ERROR", e.message ?: "Falha ao compartilhar PDF.", null)
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != this.requestCode) return
        val operation = pendingPermission ?: return
        pendingPermission = null
        if (grantResults.isNotEmpty() &&
            grantResults[0] == PackageManager.PERMISSION_GRANTED) {
            doStorageCall(operation.first, operation.second)
        } else {
            operation.second.error("PERMISSION_DENIED",
                "Permita salvar documentos no armazenamento do aparelho.", null)
        }
    }

    override fun onDestroy() {
        pendingCredential?.result?.success(false)
        pendingCredential = null
        io.shutdown()
        super.onDestroy()
    }
}
