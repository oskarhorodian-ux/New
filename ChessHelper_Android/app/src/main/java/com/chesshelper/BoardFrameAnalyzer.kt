package com.chesshelper

import android.graphics.Bitmap
import android.graphics.Color
import kotlin.math.abs

/**
 * Lightweight board-region sanity detector. It validates an 8x8 alternating
 * square pattern; it deliberately does not guess piece identities or emit FEN.
 */
object BoardFrameAnalyzer {
    data class Result(val looksLikeBoard: Boolean, val lightDarkContrast: Double, val message: String)

    fun inspect(frame: Bitmap, left: Float, top: Float, right: Float, bottom: Float): Result {
        val l = (left * frame.width).toInt().coerceIn(0, frame.width - 1)
        val t = (top * frame.height).toInt().coerceIn(0, frame.height - 1)
        val r = (right * frame.width).toInt().coerceIn(l + 1, frame.width)
        val b = (bottom * frame.height).toInt().coerceIn(t + 1, frame.height)
        val width = r - l
        val height = b - t
        if (width < 160 || height < 160 || abs(width - height) > maxOf(width, height) * 0.18) {
            return Result(false, 0.0, "Область должна охватывать квадратную доску целиком")
        }
        val means = mutableListOf<Double>()
        for (row in 0 until 8) for (col in 0 until 8) {
            val cx = l + ((col + 0.5) * width / 8).toInt()
            val cy = t + ((row + 0.5) * height / 8).toInt()
            var total = 0.0
            var count = 0
            for (dy in -2..2) for (dx in -2..2) {
                val color = frame.getPixel((cx + dx).coerceIn(l, r - 1), (cy + dy).coerceIn(t, b - 1))
                total += (Color.red(color) * 0.299 + Color.green(color) * 0.587 + Color.blue(color) * 0.114)
                count++
            }
            means += total / count
        }
        val light = means.filterIndexed { i, _ -> ((i / 8) + (i % 8)) % 2 == 0 }.average()
        val dark = means.filterIndexed { i, _ -> ((i / 8) + (i % 8)) % 2 == 1 }.average()
        val contrast = abs(light - dark)
        val ok = contrast >= 12.0
        return Result(ok, contrast, if (ok) "Шахматный рисунок найден. Фигуры ещё не распознаны." else "Не вижу чёткий рисунок 8×8. Проверь рамку доски.")
    }
}
