package com.chesshelper

import android.content.Context
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * Owns the Stockfish process for the overlay service.
 * Position input will be supplied by the upcoming screen-recognition module.
 */
object StockfishRuntime {
    private val worker: ExecutorService = Executors.newSingleThreadExecutor()
    @Volatile private var engine: StockfishEngine? = null
    @Volatile private var starting = false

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
        depth: Int = 24,
        onInfo: (StockfishEngine.Info) -> Unit,
        onBestMove: (String) -> Unit,
        onError: (String) -> Unit = {}
    ) {
        worker.execute {
            val active = engine
            if (active == null) onError("Stockfish не запущен")
            else if (!active.analyze(fen, depth, onInfo, onBestMove)) onError("Проверь FEN: позиция некорректна или движок не готов")
        }
    }

    fun stopSearch() {
        worker.execute { engine?.stopSearch() }
    }

    fun stop() {
        worker.execute {
            engine?.stop()
            engine = null
            starting = false
        }
    }
}
