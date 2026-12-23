package com.haselati.haselati_app

import android.content.ContentValues
import android.content.Intent
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterActivity() {
    private val channelName = "com.haselati.haselati_app/native"
    private val dataFileName = "haselati_data.json"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "readData" -> {
                        try {
                            val file = File(filesDir, dataFileName)
                            if (file.exists()) {
                                result.success(file.readText(Charsets.UTF_8))
                            } else {
                                result.success(null)
                            }
                        } catch (e: Exception) {
                            result.error("READ_ERROR", e.message, null)
                        }
                    }

                    "writeData" -> {
                        try {
                            val content = call.argument<String>("content") ?: ""
                            val file = File(filesDir, dataFileName)
                            val tmp = File(filesDir, "$dataFileName.tmp")
                            tmp.writeText(content, Charsets.UTF_8)
                            if (!tmp.renameTo(file)) {
                                file.writeText(content, Charsets.UTF_8)
                                tmp.delete()
                            }
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("WRITE_ERROR", e.message, null)
                        }
                    }

                    "shareText" -> {
                        try {
                            val text = call.argument<String>("text") ?: ""
                            val subject = call.argument<String>("subject") ?: "تقرير حصيلتي"
                            val intent = Intent(Intent.ACTION_SEND).apply {
                                type = "text/plain"
                                putExtra(Intent.EXTRA_SUBJECT, subject)
                                putExtra(Intent.EXTRA_TEXT, text)
                            }
                            startActivity(Intent.createChooser(intent, "مشاركة التقرير عبر"))
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("SHARE_ERROR", e.message, null)
                        }
                    }

                    "saveExportFile" -> {
                        try {
                            val fileName = call.argument<String>("fileName") ?: "haselati_report.csv"
                            val content = call.argument<String>("content") ?: ""
                            val mimeType = call.argument<String>("mimeType") ?: "text/csv"
                            val bytes = content.toByteArray(Charsets.UTF_8)

                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                                val values = ContentValues().apply {
                                    put(MediaStore.Downloads.DISPLAY_NAME, fileName)
                                    put(MediaStore.Downloads.MIME_TYPE, mimeType)
                                    put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS + "/Haselati")
                                }
                                val uri = contentResolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                                if (uri != null) {
                                    contentResolver.openOutputStream(uri)?.use { out ->
                                        out.write(bytes)
                                    }
                                    result.success("التنزيلات/Haselati/$fileName")
                                } else {
                                    result.error("SAVE_ERROR", "تعذر إنشاء الملف", null)
                                }
                            } else {
                                val dir = getExternalFilesDir(Environment.DIRECTORY_DOCUMENTS) ?: filesDir
                                if (!dir.exists()) dir.mkdirs()
                                val outFile = File(dir, fileName)
                                FileOutputStream(outFile).use { it.write(bytes) }
                                result.success(outFile.absolutePath)
                            }
                        } catch (e: Exception) {
                            result.error("SAVE_ERROR", e.message, null)
                        }
                    }

                    else -> result.notImplemented()
                }
            }
    }
}
