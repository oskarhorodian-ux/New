package com.chesshelper

/** Normalized board rectangle within the captured screen frame. */
object BoardCalibration {
    private const val PREFS = "chess_helper_board_calibration"

    fun load(context: android.content.Context) {
        val prefs = context.getSharedPreferences(PREFS, android.content.Context.MODE_PRIVATE)
        val savedLeft = prefs.getFloat("left", left)
        val savedTop = prefs.getFloat("top", top)
        val savedRight = prefs.getFloat("right", right)
        val savedBottom = prefs.getFloat("bottom", bottom)
        val wasOldBrokenDefault = kotlin.math.abs(savedLeft - 0.10f) < 0.002f &&
            kotlin.math.abs(savedTop - 0.18f) < 0.002f &&
            kotlin.math.abs(savedRight - 0.90f) < 0.002f &&
            kotlin.math.abs(savedBottom - 0.56f) < 0.002f
        if (!wasOldBrokenDefault) {
            left = savedLeft
            top = savedTop
            right = savedRight
            bottom = savedBottom
        } else {
            prefs.edit().putFloat("left", left).putFloat("top", top)
                .putFloat("right", right).putFloat("bottom", bottom).apply()
        }
    }
    // Approximately square in pixels on a typical portrait phone display.
    @Volatile var left: Float = 0.02f
    @Volatile var top: Float = 0.33f
    @Volatile var right: Float = 0.98f
    @Volatile var bottom: Float = 0.78f

    fun setFromPixels(context: android.content.Context, x: Int, y: Int, width: Int, height: Int, screenWidth: Int, screenHeight: Int) {
        if (screenWidth <= 0 || screenHeight <= 0) return
        left = (x.toFloat() / screenWidth).coerceIn(0f, 0.98f)
        top = (y.toFloat() / screenHeight).coerceIn(0f, 0.98f)
        right = ((x + width).toFloat() / screenWidth).coerceIn(left + 0.01f, 1f)
        bottom = ((y + height).toFloat() / screenHeight).coerceIn(top + 0.01f, 1f)
        context.getSharedPreferences(PREFS, android.content.Context.MODE_PRIVATE).edit()
            .putFloat("left", left).putFloat("top", top).putFloat("right", right).putFloat("bottom", bottom).apply()
    }
}
