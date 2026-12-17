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
 * UCI process adapter. The Android Stockfish executable must be installed at
 * filesDir/engines/stockfish. The executable and its matching GPL-3.0 source
 * must be packaged together before this engine is enabled for users.
 */
class StockfishEngine(private val engineFile: File) {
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
    @Volatile private var uciReady = CountDownLatch(1)
    @Volatile private var ready = CountDownLatch(1)
    @Volatile private var infoCallback: ((Info) -> Unit)? = null
    @Volatile private var bestMoveCallback: ((String) -> Unit)? = null
    @Volatile private var searching = false
    @Volatile private var searchFinished = CountDownLatch(0)

    @Synchronized
    fun start(): Boolean {
        if (running.get()) return true
        if (!engineFile.isFile || !engineFile.canExecute()) return false

        return try {
            uciReady = CountDownLatch(1)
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
                                line.startsWith("info ") ->
                                    parseInfo(line)?.let { infoCallback?.invoke(it) }
                                line.startsWith("bestmove ") -> {
                                    line.split(Regex("\\s+")).getOrNull(1)
                                        ?.takeIf { it != "(none)" }
                                        ?.let { bestMoveCallback?.invoke(it) }
                                    searching = false
                                    searchFinished.countDown()
                                }
                            }
                        }
                    }
                } catch (_: Exception) {
                    // Expected when the process is stopped.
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
            if (!uciReady.await(8, TimeUnit.SECONDS) || !running.get()) {
                stop()
                return false
            }

            // Mobile profile: avoid starving screen recognition and the UI.
            send("setoption name Threads value 2")
            send("setoption name Hash value 32")
            send("setoption name MultiPV value 1")
            send("setoption name Skill Level value 20")
            send("setoption name UCI_LimitStrength value false")
            send("setoption name UCI_ShowWDL value true")

            ready = CountDownLatch(1)
            send("isready")
            if (!ready.await(8, TimeUnit.SECONDS) || !running.get()) {
                stop()
                return false
            }
            true
        } catch (_: Exception) {
            stop()
            false
        }
    }

    fun isRunning(): Boolean = running.get()

    @Synchronized
    fun analyze(
        fen: String,
        moveTimeMs: Int = 1000,
        onInfo: (Info) -> Unit,
        onBestMove: (String) -> Unit
    ): Boolean {
        if (!running.get() || !isValidFenShape(fen)) return false
        return try {
            // Finish the previous search before replacing its callbacks. Otherwise
            // an old bestmove can be mistaken for the new position's recommendation.
            if (searching) {
                send("stop")
                if (!searchFinished.await(2500, TimeUnit.MILLISECONDS)) return false
            }
            ready = CountDownLatch(1)
            send("isready")
            if (!ready.await(1500, TimeUnit.MILLISECONDS)) return false
            infoCallback = onInfo
            bestMoveCallback = onBestMove
            searchFinished = CountDownLatch(1)
            searching = true
            send("position fen ${fen.trim()}")
            send("go movetime ${moveTimeMs.coerceIn(250, 2500)}")
            true
        } catch (_: Exception) {
            searching = false
            false
        }
    }

    @Synchronized
    fun stopSearch() {
        if (running.get() && searching) {
            runCatching { send("stop") }
            runCatching { searchFinished.await(1500, TimeUnit.MILLISECONDS) }
        }
    }

    @Synchronized
    fun stop() {
        running.set(false)
        runCatching { writer?.write("quit"); writer?.newLine(); writer?.flush() }
        runCatching { process?.destroy() }
        runCatching { process?.destroyForcibly() }
        writer = null
        process = null
        readerThread = null
        infoCallback = null
        bestMoveCallback = null
        searching = false
        searchFinished.countDown()
    }

    private fun send(command: String) {
        val out = writer ?: error("Stockfish process is not running")
        out.write(command)
        out.newLine()
        out.flush()
    }

    private fun isValidFenShape(fen: String): Boolean {
        val fields = fen.trim().split(Regex("\\s+"))
        if (fields.size != 6) return false
        if (fields[1] != "w" && fields[1] != "b") return false
        if (!fields[2].matches(Regex("(KQ?k?q?|Qk?q?|kq?|q|-|KQkq)"))) return false
        if (!fields[3].matches(Regex("-|[a-h][36]"))) return false
        if (fields[4].toIntOrNull()?.let { it >= 0 } != true) return false
        if (fields[5].toIntOrNull()?.let { it >= 1 } != true) return false
        val ranks = fields[0].split("/")
        if (ranks.size != 8) return false
        return ranks.all { rank ->
            var files = 0
            for (ch in rank) {
                if (ch in '1'..'8') files += ch.digitToInt()
                else if (ch in "pnbrqkPNBRQK") files++
                else return@all false
            }
            files == 8
        }
    }

    private fun parseInfo(line: String): Info? {
        val tokens = line.trim().split(Regex("\\s+"))
        fun valueAfter(key: String): String? =
            tokens.indexOf(key).takeIf { it >= 0 && it + 1 < tokens.size }
                ?.let { tokens[it + 1] }

        val depth = valueAfter("depth")?.toIntOrNull()
        val cpIndex = tokens.indexOf("cp")
        val mateIndex = tokens.indexOf("mate")
        val cp = if (cpIndex >= 0) tokens.getOrNull(cpIndex + 1)?.toIntOrNull() else null
        val mate = if (mateIndex >= 0) tokens.getOrNull(mateIndex + 1)?.toIntOrNull() else null
        val pvIndex = tokens.indexOf("pv")
        val pv = if (pvIndex >= 0) tokens.drop(pvIndex + 1) else emptyList()
        if (depth == null && cp == null && mate == null && pv.isEmpty()) return null
        return Info(depth, cp, mate, pv)
    }
}
