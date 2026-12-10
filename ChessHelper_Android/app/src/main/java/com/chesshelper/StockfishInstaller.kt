package com.chesshelper

import android.content.Context
import java.io.File

/**
 * Installs the arm64-v8a Stockfish executable from app assets into private
 * app storage. The asset must be built from the matching official sf_19
 * source and placed at app/src/main/assets/engine/stockfish.
 */
object StockfishInstaller {
    data class Result(val executable: File?, val message: String) {
        val isReady: Boolean get() = executable?.canExecute() == true
    }

    fun install(context: Context): Result {
        val assetName = "engine/stockfish"
        val engineDir = File(context.filesDir, "engines")
        val target = File(engineDir, "stockfish")
        val temp = File(engineDir, "stockfish.tmp")

        return try {
            if (!engineDir.exists() && !engineDir.mkdirs()) {
                return Result(null, "Cannot create private engine directory")
            }

            // Keep a valid installed copy; replace it only when the packaged asset exists.
            val packaged = runCatching {
                context.assets.open(assetName).use { input ->
                    temp.outputStream().use { output -> input.copyTo(output) }
                }
            }

            if (packaged.isFailure) {
                temp.delete()
                if (target.isFile && target.canExecute()) {
                    return Result(target, "Using previously installed Stockfish executable")
                }
                return Result(null, "Stockfish 19 binary is not packaged yet")
            }

            if (target.exists() && !target.delete()) {
                temp.delete()
                return Result(null, "Cannot replace previous engine")
            }
            if (!temp.renameTo(target)) {
                temp.delete()
                return Result(null, "Cannot install Stockfish executable")
            }
            if (!target.setExecutable(true, true) || !target.canExecute()) {
                target.delete()
                return Result(null, "Android could not mark Stockfish executable")
            }
            Result(target, "Stockfish executable installed")
        } catch (error: Exception) {
            temp.delete()
            Result(null, "Engine installation failed: ${error.javaClass.simpleName}")
        }
    }
}
