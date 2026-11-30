package dev.example.flutteragenticstarter

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Matrix
import android.graphics.Paint
import android.graphics.Rect
import io.flutter.plugin.common.MethodCall
import java.nio.FloatBuffer
import kotlin.math.roundToInt

/** In-memory camera conversion, with no image files or diagnostics. */
internal class BanknoteFrame(
    private val width: Int,
    private val height: Int,
    private val rotation: Int,
    private val planes: List<Plane>,
) {
    fun prepare(size: Int): BanknoteInput {
        val pixels = IntArray(width * height)
        val (luma, uPlane, vPlane) = planes
        for (row in 0 until height) for (column in 0 until width) {
            val y = 298 * (luma.sample(row, column) - 16).coerceAtLeast(0)
            val u = uPlane.sample(row / 2, column / 2) - 128
            val v = vPlane.sample(row / 2, column / 2) - 128
            fun channel(value: Int) = ((value + 128) shr 8).coerceIn(0, 255)
            pixels[row * width + column] = Color.rgb(
                channel(y + 409 * v), channel(y - 100 * u - 208 * v), channel(y + 516 * u),
            )
        }
        val source = Bitmap.createBitmap(pixels, width, height, Bitmap.Config.ARGB_8888)
        val upright = if (rotation == 0) source else try {
            Bitmap.createBitmap(source, 0, 0, width, height,
                Matrix().apply { setRotate(rotation.toFloat()) }, false)
        } finally { source.recycle() }
        try {
            val ratio = minOf(size.toDouble() / upright.width, size.toDouble() / upright.height)
            val scaledWidth = (upright.width * ratio).roundToInt().coerceIn(1, size)
            val scaledHeight = (upright.height * ratio).roundToInt().coerceIn(1, size)
            val left = (size - scaledWidth) / 2
            val top = (size - scaledHeight) / 2
            val boxed = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
            try {
                val canvas = Canvas(boxed)
                canvas.drawColor(Color.rgb(114, 114, 114))
                canvas.drawBitmap(upright, null,
                    Rect(left, top, left + scaledWidth, top + scaledHeight),
                    Paint(Paint.FILTER_BITMAP_FLAG))
                val rgb = IntArray(size * size)
                boxed.getPixels(rgb, 0, size, 0, 0, size, size)
                val planeSize = size * size
                val tensor = FloatArray(planeSize * 3)
                for (index in rgb.indices) {
                    tensor[index] = Color.red(rgb[index]) / 255f
                    tensor[planeSize + index] = Color.green(rgb[index]) / 255f
                    tensor[planeSize * 2 + index] = Color.blue(rgb[index]) / 255f
                }
                return BanknoteInput(FloatBuffer.wrap(tensor), left, top, scaledWidth, scaledHeight)
            } finally { boxed.recycle() }
        } finally { upright.recycle() }
    }

    internal class Plane(private val bytes: ByteArray, private val rowStride: Int,
        private val pixelStride: Int) {
        fun sample(row: Int, column: Int) = bytes[row * rowStride + column * pixelStride].toInt() and 255
        fun fits(width: Int, height: Int) = (width - 1).toLong() * pixelStride < rowStride &&
            (height - 1).toLong() * rowStride + (width - 1).toLong() * pixelStride < bytes.size
        companion object {
            fun from(value: Any?): Plane {
                val plane = value as? Map<*, *> ?: throw IllegalArgumentException()
                val bytes = plane["bytes"] as? ByteArray ?: throw IllegalArgumentException()
                val stride = plane["rowStride"] as? Int ?: throw IllegalArgumentException()
                val pixel = plane["pixelStride"] as? Int ?: throw IllegalArgumentException()
                require(stride > 0 && pixel > 0)
                return Plane(bytes, stride, pixel)
            }
        }
    }
    companion object {
        fun from(call: MethodCall): BanknoteFrame {
            val width = call.argument<Int>("width") ?: throw IllegalArgumentException()
            val height = call.argument<Int>("height") ?: throw IllegalArgumentException()
            val rotation = call.argument<Int>("rotation") ?: throw IllegalArgumentException()
            require(width > 0 && height > 0 && width.toLong() * height <= 16_000_000)
            require(rotation in listOf(0, 90, 180, 270))
            val planes = call.argument<List<*>>("planes")?.map(Plane::from)
                ?: throw IllegalArgumentException()
            require(planes.size == 3 && planes[0].fits(width, height) &&
                planes[1].fits((width + 1) / 2, (height + 1) / 2) &&
                planes[2].fits((width + 1) / 2, (height + 1) / 2))
            return BanknoteFrame(width, height, rotation, planes)
        }
    }
}

internal data class BanknoteInput(val pixels: FloatBuffer, val left: Int, val top: Int,
    val scaledWidth: Int, val scaledHeight: Int)
