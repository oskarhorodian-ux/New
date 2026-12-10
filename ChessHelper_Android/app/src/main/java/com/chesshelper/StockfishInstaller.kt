package com.chesshelper

import android.content.Context
import java.io.File

/**
 * Resolves the arm64-v8a Stockfish executable packaged as libstockfish.so.
 * Android extracts jniLibs into nativeLibraryDir, an executable location;
 * app filesDir is not used because modern Android may mount it noexec.
 */
object StockfishInstaller {
    data class Result(val executable: File?, val message: String) {
        val isReady: Boolean get() = executable?.isFile == true && executable.canExecute()
    }

    fun install(context: Context): Result {
        val engine = File(context.applicationInfo.nativeLibraryDir, "libstockfish.so")
        return if (engine.isFile && engine.canExecute()) {
            Result(engine, "Stockfish 19 ARM64 is ready")
        } else {
            Result(null, "Stockfish 19 ARM64 is not present in this APK")
        }
    }
}
