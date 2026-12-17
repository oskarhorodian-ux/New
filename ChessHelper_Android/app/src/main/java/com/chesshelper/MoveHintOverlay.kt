package com.chesshelper

import android.content.Context
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import android.view.View
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.sin

/** Transparent annotation layer aligned to the calibrated board rectangle. */
class MoveHintOverlay(context: Context) : View(context) {
    @Volatile private var move: String? = null
    @Volatile var whiteAtBottom: Boolean = true
    @Volatile private var markers: List<ChessThreatAnalyzer.Marker> = emptyList()
    @Volatile private var recognizedPlacement: String = ""
    @Volatile private var recognitionBadgesVisible: Boolean = false

    private val linePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = 0xFFE0B7FF.toInt()
        strokeWidth = 9f
        style = Paint.Style.STROKE
        strokeCap = Paint.Cap.ROUND
    }
    private val headPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = 0xFFE0B7FF.toInt()
        style = Paint.Style.FILL
    }
    private val markerPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeWidth = 6f
    }
    private val shieldPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = 0xFF75D9FF.toInt()
        style = Paint.Style.FILL
    }
    private val badgeFill = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = 0xE620182C.toInt()
        style = Paint.Style.FILL
    }
    private val badgeStroke = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = 0xFFF0DFFF.toInt()
        style = Paint.Style.STROKE
        strokeWidth = 2f
    }
    private val badgeText = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = android.graphics.Color.WHITE
        textAlign = Paint.Align.CENTER
        typeface = android.graphics.Typeface.create("serif", android.graphics.Typeface.BOLD)
    }
    private val fromPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = 0x99C17BFF.toInt()
        style = Paint.Style.STROKE
        strokeWidth = 5f
    }

    fun setPosition(fen: String, ownWhite: Boolean) {
        whiteAtBottom = ownWhite
        recognizedPlacement = fen.substringBefore(' ')
        // Recognition badges belong to the initial board layout only.
        // Do not depend on FEN clocks/castling metadata: the recognizer may omit or
        // normalize those fields even when all 32 starting pieces are recognized.
        val initialOccupancy = isInitialOccupancy(recognizedPlacement)
        // Show piece labels on the starting setup even if the classifier confuses
        // a rook/knight symbol; hide them as soon as any piece changes square.
        recognitionBadgesVisible = initialOccupancy
        // Do not display tactical warnings against the untouched initial setup.
        markers = if (initialOccupancy) emptyList()
            else ChessThreatAnalyzer.markers(fen, ownWhite)
        postInvalidate()
    }

    fun setBestMove(uci: String?) {
        move = uci?.takeIf {
            it.length >= 4 &&
                it.substring(0, 2).matches(Regex("[a-h][1-8]")) &&
                it.substring(2, 4).matches(Regex("[a-h][1-8]"))
        }
        postInvalidate()
    }

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        val l = BoardCalibration.left * width
        val t = BoardCalibration.top * height
        val r = BoardCalibration.right * width
        val b = BoardCalibration.bottom * height
        val boardW = r - l
        val boardH = b - t
        if (boardW <= 0f || boardH <= 0f) return
        val cellW = boardW / 8f
        val cellH = boardH / 8f

        drawTacticalMarkers(canvas, l, t, cellW, cellH)
        if (recognitionBadgesVisible) drawRecognitionBadges(canvas, l, t, cellW, cellH)

        val uci = move ?: return
        val from = center(uci.substring(0, 2), l, t, cellW, cellH)
        val to = center(uci.substring(2, 4), l, t, cellW, cellH)
        canvas.drawCircle(from.first, from.second, boardW / 25f, fromPaint)
        canvas.drawLine(from.first, from.second, to.first, to.second, linePaint)
        val angle = atan2(to.second - from.second, to.first - from.first)
        val len = boardW / 18f
        val path = Path().apply {
            moveTo(to.first, to.second)
            lineTo(to.first - len * cos(angle - 0.55f), to.second - len * sin(angle - 0.55f))
            lineTo(to.first - len * cos(angle + 0.55f), to.second - len * sin(angle + 0.55f))
            close()
        }
        canvas.drawPath(path, headPaint)
    }

    private fun drawTacticalMarkers(canvas: Canvas, l: Float, t: Float, cellW: Float, cellH: Float) {
        for (marker in markers) {
            val screenFile = if (whiteAtBottom) marker.file else 7 - marker.file
            val screenRank = if (whiteAtBottom) marker.rank else 7 - marker.rank
            val cx = l + (screenFile + 0.5f) * cellW
            val cy = t + (screenRank + 0.5f) * cellH
            val radius = minOf(cellW, cellH) * 0.34f
            when (marker.kind) {
                ChessThreatAnalyzer.Kind.SHIELD -> drawShield(canvas, cx + radius * 0.62f, cy - radius * 0.62f, radius * 0.48f)
                ChessThreatAnalyzer.Kind.OWN_UNPROTECTED -> {
                    markerPaint.color = 0xFFFF4545.toInt()
                    canvas.drawCircle(cx, cy, radius, markerPaint)
                }
                ChessThreatAnalyzer.Kind.ENEMY_MATE_TRAP -> {
                    markerPaint.color = 0xFFFF4545.toInt()
                    canvas.drawRect(cx - radius, cy - radius, cx + radius, cy + radius, markerPaint)
                }
                ChessThreatAnalyzer.Kind.ENEMY_UNDEFENDED -> {
                    markerPaint.color = 0xFF45E58A.toInt()
                    canvas.drawRect(cx - radius, cy - radius, cx + radius, cy + radius, markerPaint)
                }
                ChessThreatAnalyzer.Kind.ENEMY_FAVORABLE -> {
                    markerPaint.color = 0xFF45E58A.toInt()
                    canvas.drawCircle(cx, cy, radius, markerPaint)
                }
            }
        }
    }

    private fun drawShield(canvas: Canvas, cx: Float, cy: Float, size: Float) {
        val path = Path().apply {
            moveTo(cx, cy - size)
            lineTo(cx + size * 0.82f, cy - size * 0.58f)
            lineTo(cx + size * 0.68f, cy + size * 0.35f)
            lineTo(cx, cy + size)
            lineTo(cx - size * 0.68f, cy + size * 0.35f)
            lineTo(cx - size * 0.82f, cy - size * 0.58f)
            close()
        }
        canvas.drawPath(path, shieldPaint)
    }

    private fun isInitialOccupancy(placement: String): Boolean {
        val rows = placement.split("/")
        if (rows.size != 8) return false
        return rows.withIndex().all { (rank, row) ->
            var occupied = 0
            var empty = 0
            for (ch in row) {
                if (ch in '1'..'8') empty += ch.digitToInt() else occupied++
            }
            val expectedOccupied = if (rank == 0 || rank == 1 || rank == 6 || rank == 7) 8 else 0
            occupied == expectedOccupied && empty == 8 - expectedOccupied
        }
    }

    /** Shows a small circled symbol for the classifier's current piece prediction. */
    private fun drawRecognitionBadges(canvas: Canvas, l: Float, t: Float, cellW: Float, cellH: Float) {
        val rows = recognizedPlacement.split("/")
        if (rows.size != 8) return
        val glyphs = mapOf(
            'K' to "♔", 'Q' to "♕", 'R' to "♖", 'B' to "♗", 'N' to "♘", 'P' to "♙",
            'k' to "♚", 'q' to "♛", 'r' to "♜", 'b' to "♝", 'n' to "♞", 'p' to "♟︎"
        )
        for (rank in 0..7) {
            var file = 0
            for (token in rows[rank]) {
                if (token in '1'..'8') {
                    file += token.digitToInt()
                    continue
                }
                if (file !in 0..7) break
                val screenFile = if (whiteAtBottom) file else 7 - file
                val screenRank = if (whiteAtBottom) rank else 7 - rank
                val cx = l + (screenFile + 0.78f) * cellW
                val cy = t + (screenRank + 0.22f) * cellH
                val radius = minOf(cellW, cellH) * 0.17f
                canvas.drawCircle(cx, cy, radius, badgeFill)
                canvas.drawCircle(cx, cy, radius, badgeStroke)
                badgeText.textSize = radius * 1.45f
                val symbol = glyphs[token] ?: token.toString()
                canvas.drawText(symbol, cx, cy - (badgeText.ascent() + badgeText.descent()) / 2f, badgeText)
                file++
            }
        }
    }

    private fun center(square: String, l: Float, t: Float, cellW: Float, cellH: Float): Pair<Float, Float> {
        var file = square[0] - 'a'
        var rank = 8 - square[1].digitToInt()
        if (!whiteAtBottom) {
            file = 7 - file
            rank = 7 - rank
        }
        return Pair(l + (file + 0.5f) * cellW, t + (rank + 0.5f) * cellH)
    }
}
