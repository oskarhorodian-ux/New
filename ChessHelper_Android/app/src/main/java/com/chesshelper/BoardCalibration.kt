package com.chesshelper

/** Normalized board rectangle within the captured screen frame. */
object BoardCalibration {
    private const val PREFS = "chess_helper_board_calibration"

    fun load(context: android.content.Context) {
        val prefs = context.getSharedPreferences(PREFS, android.content.Context.MODE_PRIVATE)
        left = prefs.getFloat("left", left)
        top = prefs.getFloat("top", top)
        right = prefs.getFloat("right", right)
        bottom = prefs.getFloat("bottom", bottom)
    }
    // Approximately square in pixels on a typical portrait phone display.
    @Volatile var left: Float = 0.08f
    @Volatile var top: Float = 0.32f
    @Volatile var right: Float = 0.92f
    @Volatile var bottom: Float = 0.70f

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
