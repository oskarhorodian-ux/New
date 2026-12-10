package com.chesshelper

import android.graphics.Bitmap
import android.graphics.Color
import kotlin.math.abs

/**
 * Validates a calibrated board crop using samples near square corners.
 * Corner sampling is less likely than center sampling to be covered by pieces.
 * This is geometry/contrast validation only; it does not identify pieces or create FEN.
 */
object BoardFrameAnalyzer {
    data class Result(
        val looksLikeBoard: Boolean,
        val lightDarkContrast: Double,
        val message: String,
        val sampledSquares: Int = 0
    )

    fun inspect(frame: Bitmap, left: Float, top: Float, right: Float, bottom: Float): Result {
        if (frame.width < 1 || frame.height < 1) {
            return Result(false, 0.0, "Пустой кадр экрана")
        }
        val l = (left * frame.width).toInt().coerceIn(0, frame.width - 1)
        val t = (top * frame.height).toInt().coerceIn(0, frame.height - 1)
        val r = (right * frame.width).toInt().coerceIn(l + 1, frame.width)
        val b = (bottom * frame.height).toInt().coerceIn(t + 1, frame.height)
        val boardWidth = r - l
        val boardHeight = b - t

        if (boardWidth < 160 || boardHeight < 160 ||
            abs(boardWidth - boardHeight) > maxOf(boardWidth, boardHeight) * 0.12
        ) {
            return Result(false, 0.0, "Рамка должна охватывать всю квадратную доску")
        }

        val lightSamples = ArrayList<Double>(32)
        val darkSamples = ArrayList<Double>(32)
        val offsets = floatArrayOf(0.22f, 0.78f)

        for (row in 0 until 8) {
            for (col in 0 until 8) {
                val squareSamples = ArrayList<Double>(4)
                for (oy in offsets) {
                    for (ox in offsets) {
                        val px = (l + (col + ox) * boardWidth / 8f).toInt().coerceIn(l, r - 1)
                        val py = (t + (row + oy) * boardHeight / 8f).toInt().coerceIn(t, b - 1)
                        squareSamples += luminance(frame.getPixel(px, py))
                    }
                }
                // Median suppresses a single highlight, cursor, or piece-edge sample.
                squareSamples.sort()
                val median = (squareSamples[1] + squareSamples[2]) / 2.0
                if ((row + col) % 2 == 0) lightSamples += median else darkSamples += median
            }
        }

        val parityA = lightSamples.average()
        val parityB = darkSamples.average()
        val contrast = abs(parityA - parityB)
        val valid = contrast >= 10.0
        return Result(
            valid,
            contrast,
            if (valid) "Рисунок 8×8 найден. Фигуры пока не распознаются."
            else "Не удалось уверенно найти клетки 8×8. Проверь границы доски и контраст.",
            64
        )
    }

    private fun luminance(color: Int): Double =
        Color.red(color) * 0.299 + Color.green(color) * 0.587 + Color.blue(color) * 0.114
}
