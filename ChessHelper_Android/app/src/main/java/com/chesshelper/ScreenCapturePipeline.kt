package com.chesshelper

import android.content.Context
import android.graphics.Bitmap
import android.graphics.PixelFormat
import android.hardware.display.DisplayManager
import android.hardware.display.VirtualDisplay
import android.media.Image
import android.media.ImageReader
import android.media.projection.MediaProjection
import android.media.projection.MediaProjectionManager
import android.os.Handler
import android.os.HandlerThread

/**
 * User-consented screen capture. Frames are delivered as immutable ARGB bitmaps.
 * The caller must stop this pipeline when the overlay service is destroyed.
 */
class ScreenCapturePipeline(
    context: Context,
    private val resultCode: Int,
    private val data: android.content.Intent,
    private val onFrame: (Bitmap) -> Unit,
    private val onError: (String) -> Unit
) {
    private val thread = HandlerThread("ChessHelper-Capture").apply { start() }
    private val handler = Handler(thread.looper)
    private val appContext = context.applicationContext
    private val manager = appContext.getSystemService(Context.MEDIA_PROJECTION_SERVICE) as MediaProjectionManager
    private var projection: MediaProjection? = null
    private var reader: ImageReader? = null
    private var display: VirtualDisplay? = null
    private var closed = false
    private var resourcesReleased = false
    private var lastFrameAt = 0L
    private val projectionCallback = object : MediaProjection.Callback() {
        override fun onStop() {
            closed = true
            onError("Трансляция экрана остановлена Android")
        }
    }

    fun start(): Boolean {
        return try {
            val metrics = android.util.DisplayMetrics()
            @Suppress("DEPRECATION")
            (appContext.getSystemService(Context.WINDOW_SERVICE) as android.view.WindowManager).defaultDisplay.getRealMetrics(metrics)
            val width = metrics.widthPixels.coerceAtLeast(1)
            val height = metrics.heightPixels.coerceAtLeast(1)
            projection = manager.getMediaProjection(resultCode, data)
            projection?.registerCallback(projectionCallback, handler)
            reader = ImageReader.newInstance(width, height, PixelFormat.RGBA_8888, 2)
            reader?.setOnImageAvailableListener({ source ->
                val image = source.acquireLatestImage() ?: return@setOnImageAvailableListener
                try {
                    val now = android.os.SystemClock.elapsedRealtime()
                    if (now - lastFrameAt < 500L) return@setOnImageAvailableListener
                    lastFrameAt = now
                    val bitmap = imageToBitmap(image)
                    if (!closed) onFrame(bitmap)
                    else bitmap.recycle()
                } catch (_: Exception) {
                    onError("Не удалось прочитать кадр экрана")
                } finally {
                    image.close()
                }
            }, handler)
            display = projection?.createVirtualDisplay(
                "ChessHelperScreen", width, height, metrics.densityDpi,
                DisplayManager.VIRTUAL_DISPLAY_FLAG_AUTO_MIRROR,
                reader?.surface, null, handler
            )
            display != null
        } catch (_: SecurityException) {
            onError("Android отклонил разрешение захвата экрана")
            false
        } catch (_: Exception) {
            onError("Не удалось запустить захват экрана")
            false
        }
    }

    private fun imageToBitmap(image: Image): Bitmap {
        val plane = image.planes[0]
        val buffer = plane.buffer
        val pixelStride = plane.pixelStride
        val rowStride = plane.rowStride
        val rowPadding = rowStride - pixelStride * image.width
        val paddedWidth = image.width + rowPadding / pixelStride
        val padded = Bitmap.createBitmap(paddedWidth, image.height, Bitmap.Config.ARGB_8888)
        buffer.rewind()
        padded.copyPixelsFromBuffer(buffer)
        val result = Bitmap.createBitmap(padded, 0, 0, image.width, image.height)
        padded.recycle()
        return result
    }

    fun stop() {
        if (resourcesReleased) return
        resourcesReleased = true
        closed = true
        runCatching { display?.release() }
        runCatching { reader?.close() }
        runCatching { projection?.unregisterCallback(projectionCallback) }
        runCatching { projection?.stop() }
        display = null
        reader = null
        projection = null
        thread.quitSafely()
    }
}
