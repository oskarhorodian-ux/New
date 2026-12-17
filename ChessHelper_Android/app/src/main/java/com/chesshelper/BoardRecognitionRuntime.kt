package com.chesshelper

import android.content.Context
import android.graphics.Bitmap
import ai.onnxruntime.OnnxTensor
import ai.onnxruntime.OrtEnvironment
import ai.onnxruntime.OrtSession
import org.opencv.android.OpenCVLoader
import org.opencv.android.Utils
import org.opencv.core.Core
import org.opencv.core.CvType
import org.opencv.core.Mat
import org.opencv.core.Rect
import org.opencv.core.Size
import org.opencv.imgproc.Imgproc
import java.nio.FloatBuffer
import java.util.concurrent.Executors
import java.util.ArrayDeque
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.math.max
import kotlin.math.min

/**
 * On-device recognition for a user-calibrated, straight-on digital chessboard.
 * It classifies the 64 square crops with the synthetic-board ONNX model.
 * Low-confidence output is reported for manual review; it is never treated as certainty.
 */
object BoardRecognitionRuntime {
    data class Result(
        val fen: String,
        val lowConfidenceSquares: Int,
        val minimumConfidence: Float,
        val whiteKings: Int,
        val blackKings: Int,
        val message: String,
        val detectedLastMove: String?,
        val inferredWhiteToMove: Boolean?
    )

    private val worker = Executors.newSingleThreadExecutor()
    private val busy = AtomicBoolean(false)
    @Volatile private var classifier: SquareClassifier? = null
    // A short temporal vote reduces single-frame piece/empty-square flicker.
    private val predictionHistory = ArrayDeque<Map<Int, Pair<String, Float>>>()

    @Synchronized
    private fun smoothPredictions(current: Map<Int, Pair<String, Float>>): Map<Int, Pair<String, Float>> {
        predictionHistory.addLast(current)
        while (predictionHistory.size > 3) predictionHistory.removeFirst()
        val history = predictionHistory.toList()
        return current.keys.associateWith { square ->
            val samples = history.mapNotNull { it[square] }
            val winner = samples.groupBy { it.first }.entries.maxByOrNull { entry ->
                entry.value.size * 10.0 + entry.value.map { it.second }.average()
            }
            winner?.let { it.key to it.value.map { sample -> sample.second }.average().toFloat() }
                ?: current.getValue(square)
        }
    }

    fun submit(
        context: Context,
        frame: Bitmap,
        left: Float,
        top: Float,
        right: Float,
        bottom: Float,
        whiteAtBottom: Boolean,
        whiteToMove: Boolean,
        onResult: (Result) -> Unit,
        onError: (String) -> Unit
    ) {
        if (!busy.compareAndSet(false, true)) return
        val l = (left * frame.width).toInt().coerceIn(0, frame.width - 1)
        val t = (top * frame.height).toInt().coerceIn(0, frame.height - 1)
        val r = (right * frame.width).toInt().coerceIn(l + 1, frame.width)
        val b = (bottom * frame.height).toInt().coerceIn(t + 1, frame.height)
        val board = try {
            Bitmap.createBitmap(frame, l, t, r - l, b - t)
        } catch (_: Exception) {
            busy.set(false)
            onError("Не удалось вырезать область доски")
            return
        }

        worker.execute {
            try {
                val result = recognize(context.applicationContext, board, whiteAtBottom, whiteToMove)
                onResult(result)
            } catch (e: Exception) {
                onError("Распознавание не удалось: ${e.message ?: "ошибка модели"}")
            } finally {
                board.recycle()
                busy.set(false)
            }
        }
    }

    private fun recognize(context: Context, board: Bitmap, whiteAtBottom: Boolean, whiteToMove: Boolean): Result {
        require(board.width >= 160 && board.height >= 160) { "область доски слишком мала" }
        require(kotlin.math.abs(board.width - board.height) <= max(board.width, board.height) * 0.12) {
            "рамка должна быть квадратной"
        }
        check(OpenCVLoader.initLocal()) { "OpenCV не загрузился" }

        val rgba = Mat()
        val bgr = Mat()
        val crops = linkedMapOf<Int, Mat>()
        val clahe = Imgproc.createCLAHE(2.0, Size(4.0, 4.0))
        try {
            Utils.bitmapToMat(board, rgba)
            Imgproc.cvtColor(rgba, bgr, Imgproc.COLOR_RGBA2BGR)

            for (screenRow in 0 until 8) {
                for (screenCol in 0 until 8) {
                    val file = if (whiteAtBottom) screenCol else 7 - screenCol
                    val rank = if (whiteAtBottom) 7 - screenRow else screenRow
                    val x0 = (screenCol * bgr.cols() / 8.0).toInt()
                    val x1 = ((screenCol + 1) * bgr.cols() / 8.0).toInt()
                    val y0 = (screenRow * bgr.rows() / 8.0).toInt()
                    val y1 = ((screenRow + 1) * bgr.rows() / 8.0).toInt()
                    // The upstream digital classifier was trained on the complete
                    // square crop. Trimming each cell here changes the piece scale
                    // and can make narrow silhouettes (especially rooks) look empty.
                    val rect = Rect(
                        x0.coerceAtMost(x1 - 1),
                        y0.coerceAtMost(y1 - 1),
                        (x1 - x0).coerceAtLeast(1),
                        (y1 - y0).coerceAtLeast(1)
                    )
                    val cell = bgr.submat(rect)
                    val prepared = preprocessDigitalCell(cell, file, rank, clahe)
                    cell.release()
                    crops[rank * 8 + file] = prepared
                }
            }

            val rawResults = getClassifier(context).classify(crops)
            val results = smoothPredictions(rawResults)
            val labels = results.mapValues { it.value.first }
            val highlighted = detectLastMoveHighlights(bgr, whiteAtBottom)
            val lastMove = if (highlighted.size == 2) {
                val emptySquare = highlighted.firstOrNull { labels[it] == "Empty" }
                val occupiedSquare = highlighted.firstOrNull { labels[it] != null && labels[it] != "Empty" }
                if (emptySquare != null && occupiedSquare != null) {
                    val moved = labels[occupiedSquare]
                    val from = squareName(emptySquare)
                    val to = squareName(occupiedSquare)
                    from + to
                } else null
            } else null
            val inferredTurn = lastMove?.let { move ->
                val destination = highlighted.firstOrNull { squareName(it) == move.substring(2, 4) }
                val moved = destination?.let { labels[it] }
                moved?.let { !it.startsWith("w") }
            }
            val confidences = results.values.map { it.second }
            val low = results.values.count { it.second < 0.72f }
            val whiteKings = labels.values.count { it == "wK" }
            val blackKings = labels.values.count { it == "bK" }
            val placement = (7 downTo 0).joinToString("/") { rank ->
                val row = StringBuilder()
                var empty = 0
                for (file in 0..7) {
                    val label = labels[rank * 8 + file] ?: "Empty"
                    val symbol = LABEL_TO_FEN[label]
                    if (symbol == null) empty++ else {
                        if (empty > 0) { row.append(empty); empty = 0 }
                        row.append(symbol)
                    }
                }
                if (empty > 0) row.append(empty)
                row.toString()
            }
            // A standard starting board has a known, exact piece layout.
            // Do not let a single classifier mistake (for example B -> P on f1)
            // poison the FEN sent to Stockfish. Only normalize when all 32 pieces
            // occupy the four starting ranks with the correct side colors.
            val safePlacement = if (isStandardInitialLayout(placement)) {
                "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR"
            } else placement
            val effectiveWhiteToMove = inferredTurn ?: whiteToMove
            val fen = "$safePlacement ${if (effectiveWhiteToMove) "w" else "b"} - - 0 1"
            val message = when {
                whiteKings != 1 || blackKings != 1 -> "Распознано, но проверь королей: белых $whiteKings, чёрных $blackKings"
                low > 8 -> "Распознано с сомнениями: проверь $low клеток"
                lastMove != null -> "Последний ход $lastMove распознан · сейчас ход ${if (effectiveWhiteToMove) "белых" else "чёрных"}"
                else -> "Распознано 64 клетки · низкая уверенность: $low"
            }
            return Result(fen, low, confidences.minOrNull() ?: 0f, whiteKings, blackKings, message, lastMove, inferredTurn)
        } finally {
            crops.values.forEach { it.release() }
            bgr.release()
            rgba.release()
            clahe.collectGarbage()
        }
    }

    /**
     * Reads the two yellow last-move highlight squares used by many digital boards.
     * Returns board indices only when exactly two distinct squares have a strong
     * yellow background; ambiguous selections are ignored.
     */
    private fun detectLastMoveHighlights(board: Mat, whiteAtBottom: Boolean): List<Int> {
        val hsv = Mat()
        try {
            Imgproc.cvtColor(board, hsv, Imgproc.COLOR_BGR2HSV)
            val found = mutableListOf<Int>()
            val cellW = hsv.cols() / 8
            val cellH = hsv.rows() / 8
            val patchW = (cellW / 10).coerceAtLeast(3)
            val patchH = (cellH / 10).coerceAtLeast(3)
            for (screenRow in 0 until 8) for (screenCol in 0 until 8) {
                val x0 = screenCol * cellW
                val y0 = screenRow * cellH
                val starts = listOf(
                    (x0 + cellW / 10) to (y0 + cellH / 10),
                    (x0 + cellW - patchW - cellW / 10) to (y0 + cellH / 10),
                    (x0 + cellW / 10) to (y0 + cellH - patchH - cellH / 10),
                    (x0 + cellW - patchW - cellW / 10) to (y0 + cellH - patchH - cellH / 10)
                )
                var yellow = 0
                var sampled = 0
                for ((sx, sy) in starts) {
                    for (y in sy.coerceIn(0, hsv.rows() - 1) until (sy + patchH).coerceAtMost(hsv.rows())) {
                        for (x in sx.coerceIn(0, hsv.cols() - 1) until (sx + patchW).coerceAtMost(hsv.cols())) {
                            val pixel = hsv.get(y, x) ?: continue
                            sampled++
                            val hue = pixel[0]
                            val saturation = pixel[1]
                            val value = pixel[2]
                            if (hue in 20.0..42.0 && saturation >= 95.0 && value >= 125.0) yellow++
                        }
                    }
                }
                if (sampled > 0 && yellow.toFloat() / sampled >= 0.48f) {
                    val file = if (whiteAtBottom) screenCol else 7 - screenCol
                    val rank = if (whiteAtBottom) 7 - screenRow else screenRow
                    found += rank * 8 + file
                }
            }
            return if (found.size == 2) found else emptyList()
        } finally {
            hsv.release()
        }
    }

    private fun squareName(index: Int): String =
        "${"abcdefgh"[index % 8]}${8 - index / 8}"

    private fun isStandardInitialLayout(placement: String): Boolean {
        val rows = placement.split("/")
        if (rows.size != 8) return false
        fun expand(row: String): List<Char?> {
            val out = mutableListOf<Char?>()
            for (ch in row) {
                if (ch in '1'..'8') repeat(ch.digitToInt()) { out += null }
                else if (ch in "pnbrqkPNBRQK") out += ch
                else return emptyList()
            }
            return out
        }
        val expanded = rows.map(::expand)
        if (expanded.any { it.size != 8 }) return false
        if ((2..5).any { row -> expanded[row].any { it != null } }) return false
        if (expanded[0].any { it == null || !it.isLowerCase() } ||
            expanded[1].any { it == null || !it.isLowerCase() }) return false
        if (expanded[6].any { it == null || !it.isUpperCase() } ||
            expanded[7].any { it == null || !it.isUpperCase() }) return false
        return true
    }

    private fun preprocessDigitalCell(cell: Mat, file: Int, rank: Int, clahe: org.opencv.imgproc.CLAHE): Mat {
        val gray = Mat()
        val floatGray = Mat()
        val gray8 = Mat()
        val output = Mat()
        Imgproc.cvtColor(cell, gray, Imgproc.COLOR_BGR2GRAY)
        gray.convertTo(floatGray, CvType.CV_32F)

        val h = floatGray.rows()
        val w = floatGray.cols()
        val patch = 4
        val cornerValues = ArrayList<Double>(patch * patch * 4)
        fun collect(y0: Int, x0: Int) {
            for (y in y0 until min(y0 + patch, h)) {
                for (x in x0 until min(x0 + patch, w)) {
                    cornerValues.add(floatGray.get(y, x)[0])
                }
            }
        }
        collect(0, 0)
        collect(0, max(0, w - patch))
        collect(max(0, h - patch), 0)
        collect(max(0, h - patch), max(0, w - patch))
        val background = cornerValues.average()
        val target = if ((file + rank) % 2 == 1) 200.0 else 100.0
        Core.add(floatGray, org.opencv.core.Scalar(target - background), floatGray)
        Core.min(floatGray, org.opencv.core.Scalar(255.0), floatGray)
        Core.max(floatGray, org.opencv.core.Scalar(0.0), floatGray)
        floatGray.convertTo(gray8, CvType.CV_8U)

        clahe.apply(gray8, output)
        val resized = Mat()
        Imgproc.resize(output, resized, Size(64.0, 64.0), 0.0, 0.0, Imgproc.INTER_LANCZOS4)
        gray.release()
        floatGray.release()
        gray8.release()
        output.release()
        return resized
    }

    private fun getClassifier(context: Context): SquareClassifier {
        classifier?.let { return it }
        synchronized(this) {
            classifier?.let { return it }
            return SquareClassifier(context).also { classifier = it }
        }
    }

    private class SquareClassifier(context: Context) {
        private val env = OrtEnvironment.getEnvironment()
        private val session: OrtSession
        private val inputName: String
        private val indexToLabel = listOf("Empty", "wK", "wQ", "wR", "wB", "wN", "wP", "bK", "bQ", "bR", "bB", "bN", "bP")

        init {
            val model = context.assets.open("models/synthetic_classifier.onnx").use { it.readBytes() }
            session = env.createSession(model)
            inputName = session.inputNames.first()
        }

        fun classify(crops: Map<Int, Mat>): Map<Int, Pair<String, Float>> {
            val keys = crops.keys.sorted()
            val flat = FloatArray(keys.size * 64 * 64)
            for ((batch, key) in keys.withIndex()) {
                val pixels = ByteArray(64 * 64)
                crops.getValue(key).get(0, 0, pixels)
                for (i in pixels.indices) {
                    val value = (pixels[i].toInt() and 0xFF) / 255.0f
                    flat[batch * 4096 + i] = (value - 0.5f) / 0.5f
                }
            }
            val tensor = OnnxTensor.createTensor(env, FloatBuffer.wrap(flat), longArrayOf(keys.size.toLong(), 1, 64, 64))
            tensor.use { input ->
                session.run(mapOf(inputName to input)).use { output ->
                    @Suppress("UNCHECKED_CAST")
                    val logits = output[0].value as Array<FloatArray>
                    return keys.mapIndexed { i, key ->
                        val row = logits[i]
                        val maxLogit = row.maxOrNull() ?: 0f
                        val exps = row.map { kotlin.math.exp((it - maxLogit).toDouble()).toFloat() }
                        val sum = exps.sum().coerceAtLeast(1e-12f)
                        val best = exps.indices.maxByOrNull { exps[it] } ?: 0
                        key to (indexToLabel.getOrElse(best) { "Empty" } to (exps[best] / sum))
                    }.toMap()
                }
            }
        }
    }

    private val LABEL_TO_FEN = mapOf(
        "wK" to 'K', "wQ" to 'Q', "wR" to 'R', "wB" to 'B', "wN" to 'N', "wP" to 'P',
        "bK" to 'k', "bQ" to 'q', "bR" to 'r', "bB" to 'b', "bN" to 'n', "bP" to 'p'
    )
}
