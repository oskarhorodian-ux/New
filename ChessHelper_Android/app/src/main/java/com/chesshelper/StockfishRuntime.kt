package com.chesshelper

import android.content.Context
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicLong

/**
 * Owns the Stockfish process for the overlay service.
 * Position input will be supplied by the upcoming screen-recognition module.
 */
object StockfishRuntime {
    private val worker: ExecutorService = Executors.newSingleThreadExecutor()
    @Volatile private var engine: StockfishEngine? = null
    @Volatile private var starting = false
    private val analysisGeneration = AtomicLong(0)

    fun start(context: Context, onReady: (Boolean, String) -> Unit) {
        if (engine?.isRunning() == true) {
            onReady(true, "Stockfish 19 готов")
            return
        }
        if (starting) return
        starting = true
        val appContext = context.applicationContext
        worker.execute {
            val result = StockfishInstaller.install(appContext)
            val executable = result.executable
            val instance = if (executable != null) StockfishEngine(executable) else null
            val started = instance?.start() == true
            if (started) engine = instance
            else instance?.stop()
            starting = false
            onReady(started, if (started) "Stockfish 19 готов к анализу" else result.message)
        }
    }

    fun analyze(
        fen: String,
        moveTimeMs: Int = 1000,
        onInfo: (StockfishEngine.Info) -> Unit,
        onBestMove: (String) -> Unit,
        onError: (String) -> Unit = {}
    ) {
        val generation = analysisGeneration.incrementAndGet()
        worker.execute {
            val active = engine
            if (active == null) {
                if (analysisGeneration.get() == generation) onError("Stockfish не запущен")
            } else {
                val started = active.analyze(
                    fen = fen,
                    moveTimeMs = moveTimeMs,
                    onInfo = { info -> if (analysisGeneration.get() == generation) onInfo(info) },
                    onBestMove = { move -> if (analysisGeneration.get() == generation) onBestMove(move) }
                )
                if (!started && analysisGeneration.get() == generation)
                    onError("Проверь FEN или перезапусти анализатор")
            }
        }
    }

    fun stopSearch() {
        analysisGeneration.incrementAndGet()
        worker.execute { engine?.stopSearch() }
    }

    fun stop() {
        analysisGeneration.incrementAndGet()
        worker.execute {
            engine?.stop()
            engine = null
            starting = false
        }
    }
}
