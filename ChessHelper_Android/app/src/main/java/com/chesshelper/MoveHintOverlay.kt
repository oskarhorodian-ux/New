package com.chesshelper

import android.content.Context
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Path
import android.view.View
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.sin

/** Transparent, non-interactive arrow layer aligned to the calibrated board rectangle. */
class MoveHintOverlay(context: Context) : View(context) {
    @Volatile private var move: String? = null
    @Volatile var whiteAtBottom: Boolean = true
    @Volatile private var markers: List<ChessThreatAnalyzer.Marker> = emptyList()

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
    private val threatPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { style = Paint.Style.STROKE; strokeWidth = 6f }
    private val shieldPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0xFF75D9FF.toInt(); style = Paint.Style.STROKE; strokeWidth = 5f }
    private val circlePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = 0x99C17BFF.toInt()
        style = Paint.Style.STROKE
        strokeWidth = 5f
    }

    fun setPosition(fen: String, ownWhite: Boolean) {
        whiteAtBottom = ownWhite
        markers = ChessThreatAnalyzer.markers(fen, ownWhite)
        postInvalidate()
    }

    fun setBestMove(uci: String?) {
        move = uci?.takeIf { it.length >= 4 && it.substring(0, 4).all { ch -> ch in 'a'..'h' || ch in '1'..'8' } }
        postInvalidate()
    }

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        val uci = move
        val l = BoardCalibration.left * width
        val t = BoardCalibration.top * height
        val r = BoardCalibration.right * width
        val b = BoardCalibration.bottom * height
        val boardW = r - l
        val boardH = b - t
        if (boardW <= 0f || boardH <= 0f) return
        fun center(square: String): Pair<Float, Float> {
            var file = square[0] - 'a'
            var rank = square[1] - '1'
            if (!whiteAtBottom) { file = 7 - file; rank = 7 - rank }
            return Pair(l + (file + 0.5f) * boardW / 8f, b - (rank + 0.5f) * boardH / 8f)
        }
        val cell = boardW / 8f
        for (marker in markers) {
            val file = if (whiteAtBottom) marker.file else 7 - marker.file
            val rank = if (whiteAtBottom) marker.rank else 7 - marker.rank
            val x = l + (file + 0.5f) * boardW / 8f
            val y = b - (rank + 0.5f) * boardH / 8f
            when (marker.kind) {
                ChessThreatAnalyzer.Kind.ATTACKED_ENEMY -> {
                    threatPaint.color = 0xFFFF5656.toInt()
                    canvas.drawCircle(x, y, cell * 0.34f, threatPaint)
                }
                ChessThreatAnalyzer.Kind.HANGING_ENEMY -> {
                    threatPaint.color = 0xFF53E58B.toInt()
                    canvas.drawCircle(x, y, cell * 0.39f, threatPaint)
                }
                ChessThreatAnalyzer.Kind.DEFENDED_OWN -> {
                    canvas.drawCircle(x, y, cell * 0.30f, shieldPaint)
                }
            }
        }
        if (uci == null) return
        val from = center(uci.substring(0, 2))
        val to = center(uci.substring(2, 4))
        canvas.drawCircle(from.first, from.second, boardW / 25f, circlePaint)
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
}
