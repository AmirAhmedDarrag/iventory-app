package com.khazanti.office

import android.content.ActivityNotFoundException
import android.content.ClipData
import android.content.Intent
import android.net.Uri
import android.os.Build
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private var scan: MethodChannel.Result? = null

    @Deprecated("The replacement needs a different kind of activity")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != SCAN) return
        val waiting = scan ?: return
        scan = null
        if (resultCode == ScanActivity.NO_CAMERA) waiting.error("camera", null, null)
        else waiting.success(data?.getStringExtra(ScanActivity.TEXT))
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "khazanti/camera")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "model" -> result.success(Build.MODEL.take(60))
                    "scan" -> {
                        scan?.success(null)
                        scan = result
                        startActivityForResult(
                            Intent(this, ScanActivity::class.java)
                                .putExtra(ScanActivity.HINT, call.argument<String>("hint")), SCAN)
                    }
                    else -> result.notImplemented()
                }
            }
        // Papers leave the application only through what Android itself offers:
        // "share" lists the applications that take the file, "open" shows it in a
        // reader, which is where it is printed from.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "khazanti/files")
            .setMethodCallHandler { call, result ->
                if (call.method == "link") {
                    val url = call.argument<String>("url")
                    if (url == null || !url.startsWith("https://")) {
                        result.error("arguments", null, null)
                        return@setMethodCallHandler
                    }
                    try {
                        startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)))
                        result.success(true)
                    } catch (_: ActivityNotFoundException) {
                        result.success(false)
                    }
                    return@setMethodCallHandler
                }
                val path = call.argument<String>("path")
                val type = call.argument<String>("type")
                if (path == null || type == null) {
                    result.error("arguments", null, null)
                    return@setMethodCallHandler
                }
                val uri = FileProvider.getUriForFile(this, "$packageName.files", File(path))
                val intent = when (call.method) {
                    "share" -> Intent.createChooser(
                        Intent(Intent.ACTION_SEND).apply {
                            this.type = type
                            putExtra(Intent.EXTRA_STREAM, uri)
                            call.argument<String>("text")?.let { putExtra(Intent.EXTRA_TEXT, it) }
                            clipData = ClipData.newRawUri(null, uri)
                            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                        }, null)
                    "open" -> Intent(Intent.ACTION_VIEW).apply {
                        setDataAndType(uri, type)
                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                    }
                    else -> {
                        result.notImplemented()
                        return@setMethodCallHandler
                    }
                }
                try {
                    startActivity(intent)
                    result.success(true)
                } catch (_: ActivityNotFoundException) {
                    result.success(false)
                }
            }
    }

    private companion object {
        const val SCAN = 1
    }
}
