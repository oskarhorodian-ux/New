package com.chesshelper

import android.app.Service
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.pm.ServiceInfo
import android.os.Build
import android.content.Intent
import android.graphics.PixelFormat
import android.graphics.Color
import android.graphics.drawable.GradientDrawable
import android.os.IBinder
import android.os.Handler
import android.os.Looper
import android.view.*
import android.widget.*

class OverlayService : Service() {
    companion object { @Volatile var running = false }
    private lateinit var wm: WindowManager
    private var bubble: View? = null
    private var panel: View? = null
    private var hints = false
    @Volatile private var ownWhite = true
    @Volatile private var whiteToMove = true
    @Volatile private var turnKnown = false
    private var latestFen = ""
    @Volatile private var latestObservedPlacement = ""
    @Volatile private var latestBestMove: String? = null
    // Avoid starting the same Stockfish analysis repeatedly for an unchanged position.
    private var lastAnalyzedFen = ""
    // Requires three stable frames before accepting a board transition.
    private var stableBoardPlacement: String? = null
    private var candidateBoardPlacement: String? = null
    private var candidatePlacementFrames = 0
    private val moveTracker = BoardMoveTracker()
    private var isOwnTurn = false
    @Volatile private var recognitionLabelsAllowed = false
    private var autoMoves = false
    private var engineStatus: TextView? = null
    @Volatile private var engineMessage = "Запуск Stockfish 19…"
    @Volatile private var engineReady = false
    private var analysisStatus: TextView? = null
    private var fenInput: EditText? = null
    private val mainHandler = Handler(Looper.getMainLooper())
    private var capture: ScreenCapturePipeline? = null
    private var hintOverlay: MoveHintOverlay? = null
    private var captureStatus: TextView? = null
    @Volatile private var capturePaused = false
    @Volatile private var lastCaptureAnalysisAt = 0L

    override fun onCreate() {
        super.onCreate()
        running = true
        startCaptureForeground()
        wm = getSystemService(WINDOW_SERVICE) as WindowManager
        BoardCalibration.load(this)
        showBubble()
        StockfishRuntime.start(this) { ready, message ->
            mainHandler.post {
                engineReady = ready
                engineMessage = message
                engineStatus?.text = if (ready) "● $message" else "○ $message"
                engineStatus?.setTextColor(if (ready) Color.rgb(125, 235, 170) else Color.LTGRAY)
                // If the board was recognized before Stockfish finished loading,
                // start its pending analysis now instead of leaving that FEN marked as done.
                if (ready && hints && turnKnown && isOwnTurn && latestFen.isNotBlank() && latestBestMove == null) {
                    lastAnalyzedFen = ""
                    analyzeFen(latestFen)
                }
            }
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val grantData = CaptureGrant.data
        if (CaptureGrant.resultCode == android.app.Activity.RESULT_OK && grantData != null && capture == null) {
            capture = ScreenCapturePipeline(this, CaptureGrant.resultCode, grantData,
                onFrame = { frame ->
                    val now = android.os.SystemClock.elapsedRealtime()
                    if (!capturePaused && now - lastCaptureAnalysisAt >= 400L) {
                        lastCaptureAnalysisAt = now
                        val result = BoardFrameAnalyzer.inspect(frame, BoardCalibration.left, BoardCalibration.top, BoardCalibration.right, BoardCalibration.bottom)
                        mainHandler.post {
                            captureStatus?.text = if (result.looksLikeBoard) "Доска найдена · контраст ${"%.0f".format(result.lightDarkContrast)}" else "Экран захвачен · ${result.message}"
                        }
                        if (result.looksLikeBoard) {
                            BoardRecognitionRuntime.submit(
                                context = this,
                                frame = frame,
                                left = BoardCalibration.left,
                                top = BoardCalibration.top,
                                right = BoardCalibration.right,
                                bottom = BoardCalibration.bottom,
                                whiteAtBottom = ownWhite,
                                whiteToMove = whiteToMove,
                                onResult = { recognized ->
                                    mainHandler.post {
                                        val placement = recognized.fen.substringBefore(' ')
                                        latestObservedPlacement = placement
                                        var recognizedFen = latestFen
                                        var transitionMessage = recognized.message
                                        if (recognized.whiteKings == 1 && recognized.blackKings == 1 && recognized.lowConfidenceSquares <= 8) {
                                            if (placement == candidateBoardPlacement) candidatePlacementFrames++
                                            else {
                                                candidateBoardPlacement = placement
                                                candidatePlacementFrames = 1
                                            }
                                            if (candidatePlacementFrames >= 3 && stableBoardPlacement != placement) {
                                                if (stableBoardPlacement == null) {
                                                    val isStandardStart = placement == "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR"
                                                    val inferredTurn = recognized.inferredWhiteToMove
                                                    val initialRights = if (isStandardStart) "KQkq" else "-"
                                                    if (isStandardStart || isInitialChessOccupancy(placement)) {
                                                        // The classifier can confuse piece identities while still
                                                        // correctly seeing the untouched 32-piece starting layout.
                                                        // In that one unambiguous case, the first move is White's.
                                                        whiteToMove = true
                                                        turnKnown = true
                                                    } else if (inferredTurn != null) {
                                                        whiteToMove = inferredTurn
                                                        turnKnown = true
                                                    } else {
                                                        turnKnown = false
                                                    }
                                                    val seed = "$placement ${if (whiteToMove) "w" else "b"} $initialRights - 0 1"
                                                    val baseline = moveTracker.reset(seed)
                                                    recognitionLabelsAllowed = isInitialChessOccupancy(placement)
                                                    recognizedFen = baseline.fen
                                                    stableBoardPlacement = placement
                                                    transitionMessage = when {
                                                        isStandardStart -> "Начальная позиция · ход белых"
                                                        inferredTurn != null -> "Последний ход ${recognized.detectedLastMove} · ход ${if (whiteToMove) "белых" else "чёрных"}"
                                                        else -> "Позиция сохранена · ожидаю ход для определения очереди"
                                                    }
                                                } else if (!turnKnown) {
                                                    // Joining a game already in progress: infer the mover by
                                                    // validating this transition for both possible sides.
                                                    val bootstrap = moveTracker.bootstrapFromTransition(
                                                        stableBoardPlacement!!, placement
                                                    )
                                                    if (bootstrap.accepted && bootstrap.move != null) {
                                                        recognizedFen = bootstrap.fen
                                                        whiteToMove = bootstrap.fen.split(" ").getOrNull(1) == "w"
                                                        turnKnown = true
                                                        stableBoardPlacement = placement
                                                        transitionMessage = "Первый ход распознан: ${bootstrap.move}"
                                                    } else {
                                                        transitionMessage = "Первый ход не удалось определить · укажи очередь вручную"
                                                        recognizedFen = latestFen
                                                    }
                                                } else {
                                                    val update = moveTracker.update(placement)
                                                    transitionMessage = update.message
                                                    if (update.accepted && update.move != null) {
                                                        recognitionLabelsAllowed = false
                                                        stableBoardPlacement = placement
                                                        whiteToMove = update.fen.split(" ").getOrNull(1) == "w"
                                                        recognizedFen = update.fen
                                                    } else if (update.accepted) {
                                                        recognizedFen = update.fen
                                                        stableBoardPlacement = placement
                                                    } else {
                                                        recognizedFen = moveTracker.currentFen().ifBlank { latestFen }
                                                    }
                                                }
                                            } else if (stableBoardPlacement == placement) {
                                                recognizedFen = moveTracker.currentFen().ifBlank { latestFen }
                                            }
                                        } else {
                                            candidateBoardPlacement = null
                                            candidatePlacementFrames = 0
                                            transitionMessage = "Низкая уверенность: ход не подтверждён"
                                        }
                                        if (recognizedFen.isBlank()) {
                                            val turn = if (whiteToMove) "w" else "b"
                                            recognizedFen = "$placement $turn - - 0 1"
                                        }
                                        if (latestFen.isNotBlank() && latestFen != recognizedFen) {
                                            StockfishRuntime.stopSearch()
                                            latestBestMove = null
                                            hintOverlay?.setBestMove(null)
                                        }
                                        latestFen = recognizedFen
                                        isOwnTurn = turnKnown && whiteToMove == ownWhite
                                        fenInput?.setText(recognizedFen)
                                        captureStatus?.text = "$transitionMessage · min %.0f%%".format(recognized.minimumConfidence * 100f)
                                        if (hints) {
                                            // Keep the current arrow while the same position is being
                                            // recognized again. Clearing it on every camera frame made
                                            // Stockfish's arrow disappear before the next frame arrived.
                                            hintOverlay?.setPosition(recognizedFen, ownWhite, placement, recognitionLabelsAllowed)
                                            updateHintVisibility()
                                            if (turnKnown && isOwnTurn && recognized.whiteKings == 1 && recognized.blackKings == 1 && recognized.lowConfidenceSquares <= 8 && lastAnalyzedFen != recognizedFen) {
                                                analyzeFen(recognizedFen)
                                            }
                                        }
                                    }
                                },
                                onError = { message -> mainHandler.post { captureStatus?.text = message } }
                            )
                        }
                    }
                    frame.recycle()
                },
                onError = { message -> mainHandler.post { captureStatus?.text = message } }
            )
            if (!capture!!.start()) captureStatus?.text = "Захват экрана не запустился"
        } else if (grantData == null) {
            captureStatus?.text = "Сначала разреши трансляцию экрана в главном окне"
        }
        return START_NOT_STICKY
    }

    private fun startCaptureForeground() {
        val channelId = "chess_helper_capture"
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(channelId, "Chess Helper screen capture", NotificationManager.IMPORTANCE_LOW)
            getSystemService(NotificationManager::class.java).createNotificationChannel(channel)
        }
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) Notification.Builder(this, channelId) else Notification.Builder(this)
        val notification = builder.setContentTitle("Chess Helper активен").setContentText("Захват экрана после твоего разрешения").setSmallIcon(android.R.drawable.ic_menu_view).setOngoing(true).build()
        if (Build.VERSION.SDK_INT >= 29) startForeground(41, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PROJECTION) else startForeground(41, notification)
    }
    private fun params(w: Int, h: Int, focusable: Boolean = false) = WindowManager.LayoutParams(
        w, h, WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
        (if (focusable) 0 else WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE) or WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
        PixelFormat.TRANSLUCENT
    )

    private fun bg(color: Int, radius: Float = 24f) = GradientDrawable().apply {
        setColor(color); cornerRadius = radius
        setStroke(2, Color.rgb(153, 92, 255))
    }

    private fun showBubble() {
        val b = TextView(this).apply {
            text = "♞"; textSize = 36f; gravity = Gravity.CENTER
            setTextColor(Color.WHITE); background = bg(Color.rgb(48, 28, 76), 80f)
            setOnClickListener { if (panel == null) showPanel() else closePanel() }
        }
        bubble = b
        val bubbleSize = (76f * resources.displayMetrics.density).toInt()
        val p = params(bubbleSize, bubbleSize).apply { gravity = Gravity.TOP or Gravity.START; x = 14; y = 110 }
        wm.addView(b, p)
        b.setOnTouchListener(object : View.OnTouchListener {
            var sx=0f; var sy=0f; var ox=0; var oy=0; var moved=false
            override fun onTouch(v: View, e: MotionEvent): Boolean {
                val lp = v.layoutParams as WindowManager.LayoutParams
                when(e.action) {
                    MotionEvent.ACTION_DOWN -> { sx=e.rawX; sy=e.rawY; ox=lp.x; oy=lp.y; moved=false; return true }
                    MotionEvent.ACTION_MOVE -> { val dx=(e.rawX-sx).toInt(); val dy=(e.rawY-sy).toInt(); if(kotlin.math.abs(dx)+kotlin.math.abs(dy)>8)moved=true; lp.x=ox+dx;lp.y=oy+dy;wm.updateViewLayout(v,lp);return true }
                    MotionEvent.ACTION_UP -> { if(!moved) { if(panel==null)showPanel() else closePanel() }; return true }
                }
                return false
            }
        })
    }

    private fun textButton(label: String, action: () -> Unit): TextView = TextView(this).apply {
        text = label
        textSize = 14f
        gravity = Gravity.CENTER
        textAlignment = View.TEXT_ALIGNMENT_CENTER
        setTextColor(Color.WHITE)
        background = bg(Color.rgb(48, 34, 70), 14f)
        setPadding(12, 12, 12, 12)
        minHeight = 52
        isClickable = true
        isFocusable = true
        setOnClickListener { action() }
    }

    private fun sectionLabel(label: String): TextView = TextView(this).apply {
        text = label
        textSize = 13f
        setTextColor(Color.rgb(190, 155, 255))
        setPadding(4, 14, 4, 5)
        typeface = android.graphics.Typeface.DEFAULT_BOLD
    }

    private fun showPanel() {
        val density = resources.displayMetrics.density
        val screenWidth = resources.displayMetrics.widthPixels
        val screenHeight = resources.displayMetrics.heightPixels
        val panelWidth = (screenWidth - (24 * density).toInt()).coerceAtMost((380 * density).toInt())
        val maxPanelHeight = (screenHeight * 0.72f).toInt()

        val content = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(14, 12, 14, 14)
            background = bg(Color.rgb(18, 14, 29), 20f)
        }
        val scroll = object : ScrollView(this) {
            override fun onMeasure(widthMeasureSpec: Int, heightMeasureSpec: Int) {
                val cappedHeight = MeasureSpec.makeMeasureSpec(maxPanelHeight, MeasureSpec.AT_MOST)
                super.onMeasure(widthMeasureSpec, cappedHeight)
            }
        }.apply {
            isFillViewport = false
            clipToPadding = true
            setPadding(0, 0, 0, 0)
            addView(content, android.view.ViewGroup.LayoutParams(-1, -2))
        }

        val header = TextView(this).apply {
            text = "CHESS HELPER"
            textSize = 17f
            gravity = Gravity.CENTER
            setTextColor(Color.WHITE)
            typeface = android.graphics.Typeface.DEFAULT_BOLD
            setPadding(4, 4, 4, 10)
        }
        content.addView(header)

        val top = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER
        }
        top.addView(textButton("Свернуть") { closePanel() },
            LinearLayout.LayoutParams(0, 46, 1f).apply { rightMargin = 4 })
        top.addView(textButton(if (capturePaused) "Продолжить" else "Пауза") {
            capturePaused = !capturePaused
            if (capturePaused) StockfishRuntime.stopSearch()
            captureStatus?.text = if (capturePaused) "Захват экрана приостановлен" else "Захват экрана продолжен"
            closePanel()
            showPanel()
        }, LinearLayout.LayoutParams(0, 46, 1f).apply { leftMargin = 4; rightMargin = 4 })
        top.addView(textButton("Закрыть") { stopSelf() },
            LinearLayout.LayoutParams(0, 46, 1f).apply { leftMargin = 4 })
        content.addView(top)

        engineStatus = TextView(this).apply {
            text = if (engineReady) "● Stockfish 19: готов" else "○ Stockfish 19: запускается"
            textSize = 13f
            setTextColor(if (engineReady) Color.rgb(125, 235, 170) else Color.rgb(235, 220, 255))
            gravity = Gravity.CENTER
            setPadding(4, 12, 4, 6)
        }
        content.addView(engineStatus)

        captureStatus = TextView(this).apply {
            text = if (capturePaused) "Захват экрана приостановлен" else "Захват экрана: ожидание данных"
            textSize = 12f
            setTextColor(Color.rgb(225, 218, 238))
            gravity = Gravity.CENTER
            setPadding(4, 4, 4, 10)
        }
        content.addView(captureStatus)

        content.addView(sectionLabel("1. ПОЗИЦИЯ"))
        val fenLabel = TextView(this).apply {
            text = "FEN — текстовое описание шахматной позиции. Если доска ещё не распознана, сюда можно вставить FEN вручную."
            textSize = 12f
            setTextColor(Color.rgb(218, 210, 230))
            setPadding(4, 0, 4, 8)
        }
        content.addView(fenLabel)

        fenInput = EditText(this).apply {
            hint = "Вставь FEN позиции сюда"
            textSize = 12f
            setTextColor(Color.WHITE)
            setHintTextColor(Color.rgb(185, 174, 202))
            setSingleLine(false)
            minLines = 2
            maxLines = 3
            setPadding(12, 10, 12, 10)
            background = bg(Color.rgb(39, 31, 54), 12f)
            setText(latestFen.ifBlank { "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1" })
        }
        content.addView(fenInput, LinearLayout.LayoutParams(-1, -2))

        content.addView(textButton(if (ownWhite) "Моя сторона: белые  ·  изменить" else "Моя сторона: чёрные  ·  изменить") {
            ownWhite = !ownWhite
            isOwnTurn = latestFen.split(" ").getOrNull(1) == if (ownWhite) "w" else "b"
            lastAnalyzedFen = ""
            hintOverlay?.setPosition(latestFen, ownWhite)
            hintOverlay?.setBestMove(null)
            closePanel()
            showPanel()
            if (hints && latestFen.isNotBlank() && isOwnTurn) analyzeFen(latestFen)
        }, LinearLayout.LayoutParams(-1, -2).apply { topMargin = 8 })

        content.addView(textButton(if (!turnKnown) "Ход: определится автоматически · указать вручную" else if (whiteToMove) "Сейчас ход белых  ·  изменить" else "Сейчас ход чёрных  ·  изменить") {
            whiteToMove = !whiteToMove
            turnKnown = true
            val parts = latestFen.split(" ").toMutableList()
            if (parts.size >= 2) {
                parts[1] = if (whiteToMove) "w" else "b"
                latestFen = parts.joinToString(" ")
                runCatching { moveTracker.reset(latestFen) }
                stableBoardPlacement = latestFen.substringBefore(" ")
                candidateBoardPlacement = stableBoardPlacement
                candidatePlacementFrames = 3
                fenInput?.setText(latestFen)
                isOwnTurn = whiteToMove == ownWhite
                hintOverlay?.setPosition(latestFen, ownWhite)
                hintOverlay?.setBestMove(null)
            }
            closePanel()
            showPanel()
            if (hints && latestFen.isNotBlank() && isOwnTurn) analyzeFen(latestFen)
        }, LinearLayout.LayoutParams(-1, -2).apply { topMargin = 8 })

        content.addView(textButton("АНАЛИЗИРОВАТЬ ЭТУ ПОЗИЦИЮ") { runPositionAnalysis() },
            LinearLayout.LayoutParams(-1, -2).apply { topMargin = 8 })

        analysisStatus = TextView(this).apply {
            text = "Результат анализа появится здесь."
            textSize = 12f
            setTextColor(Color.rgb(235, 228, 245))
            setPadding(5, 10, 5, 8)
        }
        content.addView(analysisStatus)

        content.addView(sectionLabel("2. ПОДСКАЗКИ"))
        content.addView(textButton(if (hints) "Подсказки: ВКЛЮЧЕНЫ" else "Включить подсказки") {
            hints = !hints
            updateHintVisibility()
            closePanel()
            showPanel()
            if (hints && latestFen.isNotBlank() && isOwnTurn && lastAnalyzedFen != latestFen) analyzeFen(latestFen)
        }, LinearLayout.LayoutParams(-1, -2).apply { topMargin = 4 })

        val autoHint = TextView(this).apply {
            text = "Автоходы пока не работают: приложение показывает рекомендацию, но не нажимает фигуры за тебя."
            textSize = 12f
            setTextColor(Color.rgb(218, 210, 230))
            setPadding(5, 8, 5, 4)
        }
        content.addView(autoHint)

        content.addView(sectionLabel("3. НАСТРОЙКА ДОСКИ"))
        content.addView(textButton("Настроить область шахматной доски") {
            closePanel()
            showResizeGuide()
        },
            LinearLayout.LayoutParams(-1, -2).apply { topMargin = 4 })

        val footer = TextView(this).apply {
            text = "Подсказки появляются поверх открытой шахматной площадки. Для точного распознавания выровняй рамку по всей доске."
            textSize = 11f
            setTextColor(Color.rgb(190, 180, 207))
            setPadding(5, 12, 5, 2)
        }
        content.addView(footer)

        panel = scroll
        val p = params(panelWidth, WindowManager.LayoutParams.WRAP_CONTENT, focusable = true).apply {
            gravity = Gravity.TOP or Gravity.CENTER_HORIZONTAL
            x = 0
            y = (12 * density).toInt()
        }
        wm.addView(scroll, p)
    }

    private fun runPositionAnalysis() {
        val fen = fenInput?.text?.toString()?.trim().orEmpty()
        if (fen.isBlank()) {
            analysisStatus?.text = "Введи FEN позиции"
            return
        }
        latestFen = fen
        latestBestMove = null
        turnKnown = true
        whiteToMove = fen.split(" ").getOrNull(1) == "w"
        isOwnTurn = whiteToMove == ownWhite
        if (hints) updateHintVisibility()
        latestObservedPlacement = fen.substringBefore(' ')
        hintOverlay?.setPosition(fen, ownWhite, latestObservedPlacement)
        analyzeFen(fen)
    }

    private fun analyzeFen(fen: String) {
        latestFen = fen
        turnKnown = true
        whiteToMove = fen.split(" ").getOrNull(1) == "w"
        isOwnTurn = whiteToMove == ownWhite
        lastAnalyzedFen = fen
        latestBestMove = null
        analysisStatus?.text = "Stockfish анализирует позицию…"
        StockfishRuntime.analyze(
            fen = fen,
            moveTimeMs = 600,
            onInfo = { info ->
                mainHandler.post {
                    val score = when {
                        info.mateIn != null -> "мат по расчёту за ${kotlin.math.abs(info.mateIn)} ход(ов)"
                        info.centipawns != null -> "оценка ${"%.2f".format(info.centipawns / 100.0)}"
                        else -> "оценка вычисляется"
                    }
                    val line = info.principalVariation.take(16).joinToString(" ")
                    val heading = if (info.mateIn != null) "Линия форсированного мата (расчёт движка)" else "Лучшая найденная линия"
                    val mateDefense = if (isOwnTurn) MateDefense.assess(info, 5) else null
                    val defenseText = if (mateDefense?.forcedMateAgainstUser == true) "\n⚠ ${mateDefense.message}" else ""
                    analysisStatus?.text = "Глубина ${info.depth ?: "—"} · $score$defenseText\n$heading: $line"
                    // Show the current principal-variation move immediately; do not
                    // wait for the final bestmove response at depth 24.
                    val pvMove = info.principalVariation.firstOrNull()
                    if (pvMove != null && hints && isOwnTurn) {
                        latestBestMove = pvMove
                        hintOverlay?.setBestMove(pvMove)
                        updateHintVisibility()
                    }
                }
            },
            onBestMove = { move ->
                mainHandler.post {
                    analysisStatus?.text = "${analysisStatus?.text?.toString().orEmpty()}\nЛучший ход: $move"
                    latestBestMove = move
                    hintOverlay?.setBestMove(if (hints && isOwnTurn) move else null)
                    updateHintVisibility()
                }
            },
            onError = { message -> mainHandler.post {
                analysisStatus?.text = message
                latestBestMove = null
                hintOverlay?.setBestMove(null)
                // Allow a later frame or the ready callback to retry this position.
                lastAnalyzedFen = ""
            } }
        )
    }

    private fun updateHintVisibility() {
        if (hints) {
            if (hintOverlay == null) {
                val view = MoveHintOverlay(this)
                val p = WindowManager.LayoutParams(WindowManager.LayoutParams.MATCH_PARENT, WindowManager.LayoutParams.MATCH_PARENT, WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY, WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE or WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN, PixelFormat.TRANSLUCENT)
                hintOverlay = view
                if (latestFen.isNotBlank()) view.setPosition(latestFen, ownWhite, latestObservedPlacement.ifBlank { latestFen.substringBefore(' ') })
                wm.addView(view, p)
            }
            hintOverlay?.setBestMove(if (isOwnTurn) latestBestMove else null)
            hintOverlay?.visibility = View.VISIBLE
        } else { hintOverlay?.visibility = View.GONE }
    }
    private fun showResizeGuide() {
        val metrics = android.util.DisplayMetrics()
        @Suppress("DEPRECATION")
        wm.defaultDisplay.getRealMetrics(metrics)
        val screenW = metrics.widthPixels
        val screenH = metrics.heightPixels
        val density = metrics.density
        val topBar = (38f * density).toInt()
        val bottomBar = (48f * density).toInt()
        val minBoard = (180f * density).toInt()
        val maxBoard = minOf(screenW, screenH - topBar - bottomBar)

        var boardW = ((BoardCalibration.right - BoardCalibration.left) * screenW).toInt()
        var boardH = ((BoardCalibration.bottom - BoardCalibration.top) * screenH).toInt()
        var size = ((boardW + boardH) / 2).coerceIn(minBoard, maxBoard)
        var x = ((BoardCalibration.left + BoardCalibration.right) * 0.5f * screenW - size / 2f).toInt()
            .coerceIn(0, screenW - size)
        var y = ((BoardCalibration.top + BoardCalibration.bottom) * 0.5f * screenH - size / 2f).toInt()
            .coerceIn(0, screenH - size - bottomBar)

        hintOverlay?.visibility = View.GONE
        val root = FrameLayout(this).apply { setBackgroundColor(Color.TRANSPARENT) }
        val outline = View(this).apply {
            background = GradientDrawable().apply {
                setColor(0x223D2366)
                setStroke((3f * density).toInt(), 0xFFE0B7FF.toInt())
            }
        }
        val instruction = TextView(this).apply {
            text = "Совмести рамку со всей доской"
            textSize = 12f
            gravity = Gravity.CENTER
            setTextColor(Color.WHITE)
            setPadding(8, 6, 8, 6)
            background = bg(Color.rgb(48, 28, 76), 12f)
        }
        val handle = TextView(this).apply {
            text = "↘"
            textSize = 24f
            gravity = Gravity.CENTER
            setTextColor(Color.WHITE)
            background = bg(Color.rgb(92, 48, 145), 12f)
        }
        val controls = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER
            setPadding(4, 3, 4, 3)
            background = bg(Color.rgb(18, 14, 29), 14f)
        }
        fun control(label: String, action: () -> Unit): TextView =
            TextView(this).apply {
                text = label
                textSize = 11f
                gravity = Gravity.CENTER
                setTextColor(Color.WHITE)
                setPadding(10, 8, 10, 8)
                background = bg(Color.rgb(48, 34, 70), 10f)
                setOnClickListener { action() }
            }

        val windowParams = params(size, size + topBar + bottomBar, focusable = true).apply {
            gravity = Gravity.TOP or Gravity.START
            this.x = x
            this.y = (y - topBar).coerceAtLeast(0)
        }
        root.addView(outline, FrameLayout.LayoutParams(-1, size).apply { topMargin = topBar })
        root.addView(instruction, FrameLayout.LayoutParams(-1, topBar).apply { gravity = Gravity.TOP })
        root.addView(handle, FrameLayout.LayoutParams((48f * density).toInt(), (48f * density).toInt()).apply {
            gravity = Gravity.TOP or Gravity.RIGHT
            topMargin = topBar + size - (48f * density).toInt()
        })
        root.addView(controls, FrameLayout.LayoutParams(-1, bottomBar).apply { gravity = Gravity.BOTTOM })
        controls.addView(control("Сброс", {
            size = (screenW * 0.96f).toInt().coerceIn(minBoard, maxBoard)
            x = (screenW - size) / 2
            y = (screenH * 0.32f).toInt().coerceIn(0, screenH - size - bottomBar)
            windowParams.x = x
            windowParams.y = (y - topBar).coerceAtLeast(0)
            windowParams.width = size
            windowParams.height = size + topBar + bottomBar
            root.updateLayoutChildren(size, topBar, bottomBar, density)
            wm.updateViewLayout(root, windowParams)
        }), LinearLayout.LayoutParams(0, -1, 1f).apply { rightMargin = 4 })
        controls.addView(control("Отмена", {
            wm.removeView(root)
            updateHintVisibility()
            showPanel()
        }), LinearLayout.LayoutParams(0, -1, 1f).apply { leftMargin = 4; rightMargin = 4 })
        controls.addView(control("Сохранить", {
            BoardCalibration.setFromPixels(
                this@OverlayService, windowParams.x, windowParams.y + topBar,
                windowParams.width, windowParams.height - topBar - bottomBar,
                screenW, screenH
            )
            wm.removeView(root)
            if (latestFen.isNotBlank()) hintOverlay?.setPosition(latestFen, ownWhite)
            hintOverlay?.setBestMove(if (isOwnTurn) latestBestMove else null)
            updateHintVisibility()
            showPanel()
        }), LinearLayout.LayoutParams(0, -1, 1f).apply { leftMargin = 4 })

        wm.addView(root, windowParams)

        var downX = 0f
        var downY = 0f
        var startX = 0
        var startY = 0
        var startSize = size
        val dragResize = View.OnTouchListener { v, e ->
            when (e.action) {
                MotionEvent.ACTION_DOWN -> {
                    downX = e.rawX
                    downY = e.rawY
                    startX = windowParams.x
                    startY = windowParams.y
                    startSize = size
                    true
                }
                MotionEvent.ACTION_MOVE -> {
                    val dx = (e.rawX - downX).toInt()
                    val dy = (e.rawY - downY).toInt()
                    if (v === handle) {
                        size = (startSize + (dx + dy) / 2).coerceIn(minBoard, maxBoard)
                        windowParams.width = size
                        windowParams.height = size + topBar + bottomBar
                        windowParams.x = startX.coerceIn(0, screenW - size)
                        windowParams.y = startY.coerceIn(0, screenH - windowParams.height)
                        root.updateLayoutChildren(size, topBar, bottomBar, density)
                    } else {
                        windowParams.x = (startX + dx).coerceIn(0, screenW - windowParams.width)
                        windowParams.y = (startY + dy).coerceIn(0, screenH - windowParams.height)
                    }
                    wm.updateViewLayout(root, windowParams)
                    true
                }
                MotionEvent.ACTION_UP -> true
                else -> false
            }
        }
        outline.setOnTouchListener(dragResize)
        handle.setOnTouchListener(dragResize)
    }

    private fun FrameLayout.updateLayoutChildren(size: Int, topBar: Int, bottomBar: Int, density: Float) {
        val outline = getChildAt(0)
        (outline.layoutParams as FrameLayout.LayoutParams).apply { width = -1; height = size; topMargin = topBar }
            .also { outline.layoutParams = it }
        val instruction = getChildAt(1)
        (instruction.layoutParams as FrameLayout.LayoutParams).apply { width = -1; height = topBar }
            .also { instruction.layoutParams = it }
        val handle = getChildAt(2)
        (handle.layoutParams as FrameLayout.LayoutParams).apply {
            width = (48f * density).toInt()
            height = (48f * density).toInt()
            topMargin = topBar + size - height
        }.also { handle.layoutParams = it }
    }

    private fun isInitialChessOccupancy(placement: String): Boolean {
        val rows = placement.split("/")
        if (rows.size != 8) return false
        return rows.withIndex().all { (rank, row) ->
            var files = 0
            var occupied = 0
            for (ch in row) {
                if (ch in '1'..'8') files += ch.digitToInt()
                else if (ch in "pnbrqkPNBRQK") { files++; occupied++ }
                else return@all false
            }
            val shouldBeOccupied = rank == 0 || rank == 1 || rank == 6 || rank == 7
            files == 8 && (if (shouldBeOccupied) occupied == 8 else occupied == 0)
        }
    }

    private fun inferMoverIsWhite(previous: String, next: String): Boolean? {
        fun cells(placement: String): CharArray? {
            val rows = placement.split("/")
            if (rows.size != 8) return null
            val out = CharArray(64) { '.' }
            return try {
                rows.forEachIndexed { rowIndex, row ->
                    var file = 0
                    row.forEach { ch ->
                        if (ch in '1'..'8') file += ch.digitToInt()
                        else {
                            if (ch !in "pnbrqkPNBRQK" || file !in 0..7) return null
                            out[rowIndex * 8 + file] = ch
                            file++
                        }
                    }
                    if (file != 8) return null
                }
                out
            } catch (_: Exception) { null }
        }
        val before = cells(previous) ?: return null
        val after = cells(next) ?: return null
        val removedSides = (0 until 64).filter { before[it] != '.' && after[it] == '.' }.map { before[it].isUpperCase() }.distinct()
        if (removedSides.size == 1) return removedSides.single()
        val addedSides = (0 until 64).filter { before[it] == '.' && after[it] != '.' }.map { after[it].isUpperCase() }.distinct()
        return addedSides.singleOrNull()
    }

    private fun closePanel() { panel?.let { wm.removeView(it) }; panel=null }
    override fun onDestroy() { capture?.stop(); capture = null; hintOverlay?.let { wm.removeView(it) }; hintOverlay = null; StockfishRuntime.stop(); closePanel(); bubble?.let { wm.removeView(it) }; bubble=null; running=false; super.onDestroy() }
    override fun onBind(intent: Intent?): IBinder? = null
}
