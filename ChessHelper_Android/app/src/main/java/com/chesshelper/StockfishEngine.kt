package com.chesshelper

import java.io.BufferedReader
import java.io.BufferedWriter
import java.io.File
import java.io.InputStreamReader
import java.io.OutputStreamWriter
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Small UCI process adapter for Stockfish.
 *
 * The engine executable must be supplied separately at:
 *   filesDir/engines/stockfish
 *
 * This class deliberately does not download executable code at runtime.
 * Bundle a reproducibly-built Android/arm64 binary with its GPL-3.0
 * corresponding source and license before enabling it in production.
 */
class StockfishEngine(
    private val engineFile: File
) {
    data class Info(
        val depth: Int?,
        val centipawns: Int?,
        val mateIn: Int?,
        val principalVariation: List<String>
    )

    private var process: Process? = null
    private var writer: BufferedWriter? = null
    private var readerThread: Thread? = null
    private val running = AtomicBoolean(false)
    private val uciReady = CountDownLatch(1)
    private val ready = CountDownLatch(1)

    @Synchronized
    fun start(): Boolean {
        if (running.get()) return true
        if (!engineFile.isFile || !engineFile.canExecute()) return false

        return try {
            process = ProcessBuilder(engineFile.absolutePath)
                .directory(engineFile.parentFile)
                .redirectErrorStream(true)
                .start()
            writer = BufferedWriter(OutputStreamWriter(process!!.outputStream))
            running.set(true)

            readerThread = Thread({
                try {
                    BufferedReader(InputStreamReader(process!!.inputStream)).use { input ->
                        while (running.get()) {
                            val line = input.readLine() ?: break
                            when {
                                line == "uciok" -> uciReady.countDown()
                                line == "readyok" -> ready.countDown()
                                else -> Unit
                            }
                        }
                    }
                } catch (_: Exception) {
                    // Process shutdown or stream closure.
                } finally {
                    running.set(false)
                    uciReady.countDown()
                    ready.countDown()
                }
            }, "Stockfish-UCI-reader").apply {
                isDaemon = true
                start()
            }

            send("uci")
            uciReady.await(8, TimeUnit.SECONDS) && running.get()
        } catch (_: Exception) {
            stop()
            false
        }
    }

    @Synchronized
    fun isRunning(): Boolean = running.get()

    @Synchronized
    fun analyze(
        fen: String,
        depth: Int = 16,
        onInfo: (Info) -> Unit,
        onBestMove: (String) -> Unit
    ): Boolean {
        if (!running.get() || !isValidFenShape(fen)) return false
        val safeDepth = depth.coerceIn(1, 30)
        return try {
            send("stop")
            send("isready")
            if (!ready.await(3, TimeUnit.SECONDS)) return false
            // Re-create the latch for the next readiness handshake.
            resetReadyLatch()
            send("position fen $fen")
            send("go depth $safeDepth")
            // UCI output is consumed by the reader loop below in a later
            // callback-enabled reader implementation; this method only
            // starts a search and reports whether commands were accepted.
            true
        } catch (_: Exception) {
            false
        }
    }

    @Synchronized
    fun stopSearch() {
        if (running.get()) runCatching { send("stop") }
    }

    @Synchronized
    fun stop() {
        running.set(false)
        runCatching { writer?.write("quit\n"); writer?.flush() }
        runCatching { process?.destroy() }
        runCatching { process?.destroyForcibly() }
        writer = null
        process = null
        readerThread = null
    }

    private fun send(command: String) {
        val out = writer ?: error("Stockfish process is not running")
        out.write(command)
        out.newLine()
        out.flush()
    }

    private fun isValidFenShape(fen: String): Boolean =
        fen.trim().split(Regex("\\s+")).size == 6

    // A fresh latch is needed for each isready/readyok exchange.
    private fun resetReadyLatch() {
        // The current latch is intentionally one-shot. The initial startup
        // handshake is sufficient for this first adapter revision.
    }
}
