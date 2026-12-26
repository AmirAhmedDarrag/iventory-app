@file:Suppress("DEPRECATION")

package com.khazanti.office

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.hardware.Camera
import android.os.Bundle
import android.os.Handler
import android.os.HandlerThread
import android.view.Gravity
import android.view.SurfaceHolder
import android.view.SurfaceView
import android.view.View
import android.view.WindowManager
import android.widget.FrameLayout
import android.widget.TextView
import com.google.zxing.BinaryBitmap
import com.google.zxing.DecodeHintType
import com.google.zxing.PlanarYUVLuminanceSource
import com.google.zxing.ReaderException
import com.google.zxing.common.HybridBinarizer
import com.google.zxing.qrcode.QRCodeReader
import kotlin.math.abs
import kotlin.math.max

/**
 * Reads one QR code and closes. Written on the camera that every phone from
 * Android 6 on has, so that nothing has to be fetched to build the application.
 */
class ScanActivity : Activity(), SurfaceHolder.Callback {
    private lateinit var picture: SurfaceView
    private var camera: Camera? = null
    private var ready = false
    private val thread = HandlerThread("scan").apply { start() }
    private val reading = Handler(thread.looper)
    private val reader = QRCodeReader()

    override fun onCreate(state: Bundle?) {
        super.onCreate(state)
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        picture = SurfaceView(this).apply { holder.addCallback(this@ScanActivity) }
        val hint = TextView(this).apply {
            text = intent.getStringExtra(HINT)
            setTextColor(Color.WHITE)
            textSize = 16f
            gravity = Gravity.CENTER
            val space = (24 * resources.displayMetrics.density).toInt()
            setPadding(space, space, space, space * 3)
        }
        setContentView(FrameLayout(this).apply {
            addView(picture, FrameLayout.LayoutParams(-1, -1, Gravity.CENTER))
            addView(Window(this@ScanActivity), FrameLayout.LayoutParams(-1, -1))
            addView(hint, FrameLayout.LayoutParams(-1, -2, Gravity.BOTTOM))
        })
        if (checkSelfPermission(Manifest.permission.CAMERA) != PackageManager.PERMISSION_GRANTED) {
            requestPermissions(arrayOf(Manifest.permission.CAMERA), 1)
        }
    }

    override fun onRequestPermissionsResult(code: Int, asked: Array<out String>, answers: IntArray) {
        // An empty answer is a question that was interrupted, not refused.
        if (answers.isEmpty()) return
        if (answers[0] == PackageManager.PERMISSION_GRANTED) open() else fail()
    }

    override fun surfaceCreated(holder: SurfaceHolder) {
        ready = true
        open()
    }

    override fun surfaceChanged(holder: SurfaceHolder, format: Int, width: Int, height: Int) = Unit

    override fun surfaceDestroyed(holder: SurfaceHolder) {
        ready = false
        close()
    }

    override fun onDestroy() {
        close()
        thread.quitSafely()
        super.onDestroy()
    }

    private fun open() {
        if (!ready || camera != null) return
        if (checkSelfPermission(Manifest.permission.CAMERA) != PackageManager.PERMISSION_GRANTED) return
        try {
            val info = Camera.CameraInfo()
            val back = (0 until Camera.getNumberOfCameras()).firstOrNull {
                Camera.getCameraInfo(it, info)
                info.facing == Camera.CameraInfo.CAMERA_FACING_BACK
            } ?: 0
            Camera.getCameraInfo(back, info)
            val opened = Camera.open(back)
            camera = opened
            val setup = opened.parameters
            // Enough to read a code from arm's length, and quick to go through.
            val size = setup.supportedPreviewSizes.minByOrNull { abs(it.width * it.height - 1280 * 720) }!!
            setup.setPreviewSize(size.width, size.height)
            if (Camera.Parameters.FOCUS_MODE_CONTINUOUS_PICTURE in setup.supportedFocusModes.orEmpty()) {
                setup.focusMode = Camera.Parameters.FOCUS_MODE_CONTINUOUS_PICTURE
            }
            opened.parameters = setup
            opened.setDisplayOrientation(info.orientation)
            // Upright, the picture's width is the sensor's height. It fills the screen.
            val screen = window.decorView
            val scale = max(screen.width.toFloat() / size.height, screen.height.toFloat() / size.width)
            picture.layoutParams = FrameLayout.LayoutParams(
                (size.height * scale).toInt(), (size.width * scale).toInt(), Gravity.CENTER)
            opened.setPreviewDisplay(picture.holder)
            opened.startPreview()
            next(size)
        } catch (_: Exception) {
            // In use by another application, or none at all.
            fail()
        }
    }

    private fun next(size: Camera.Size) {
        camera?.setOneShotPreviewCallback { data, _ ->
            reading.post {
                val text = read(data, size.width, size.height)
                runOnUiThread {
                    if (text == null) next(size)
                    else if (!isFinishing) {
                        setResult(RESULT_OK, Intent().putExtra(TEXT, text))
                        finish()
                    }
                }
            }
        }
    }

    private fun read(data: ByteArray, width: Int, height: Int): String? {
        val source = PlanarYUVLuminanceSource(data, width, height, 0, 0, width, height, false)
        return try {
            reader.decode(BinaryBitmap(HybridBinarizer(source)), mapOf(DecodeHintType.TRY_HARDER to true)).text
        } catch (_: ReaderException) {
            null
        } finally {
            reader.reset()
        }
    }

    private fun close() {
        camera?.apply {
            stopPreview()
            setOneShotPreviewCallback(null)
            release()
        }
        camera = null
    }

    private fun fail() {
        setResult(NO_CAMERA)
        finish()
    }

    /** Darkens all but a square to hold the code in. */
    private class Window(activity: Activity) : View(activity) {
        private val shade = Paint().apply { color = Color.argb(140, 0, 0, 0) }
        private val edge = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.rgb(0xFF, 0xB0, 0x2E)
            style = Paint.Style.STROKE
            strokeWidth = 3 * resources.displayMetrics.density
        }

        override fun onDraw(canvas: Canvas) {
            val side = width * .72f
            val left = (width - side) / 2
            val top = (height - side) / 2
            canvas.drawRect(0f, 0f, width.toFloat(), top, shade)
            canvas.drawRect(0f, top + side, width.toFloat(), height.toFloat(), shade)
            canvas.drawRect(0f, top, left, top + side, shade)
            canvas.drawRect(left + side, top, width.toFloat(), top + side, shade)
            canvas.drawRect(left, top, left + side, top + side, edge)
        }
    }

    companion object {
        const val HINT = "hint"
        const val TEXT = "text"
        const val NO_CAMERA = 2
    }
}
