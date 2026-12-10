package com.chesshelper

/** Normalized board rectangle within the captured screen frame. */
object BoardCalibration {
    @Volatile var left: Float = 0.10f
    @Volatile var top: Float = 0.18f
    @Volatile var right: Float = 0.90f
    @Volatile var bottom: Float = 0.56f

    fun setFromPixels(x: Int, y: Int, width: Int, height: Int, screenWidth: Int, screenHeight: Int) {
        if (screenWidth <= 0 || screenHeight <= 0) return
        left = (x.toFloat() / screenWidth).coerceIn(0f, 0.98f)
        top = (y.toFloat() / screenHeight).coerceIn(0f, 0.98f)
        right = ((x + width).toFloat() / screenWidth).coerceIn(left + 0.01f, 1f)
        bottom = ((y + height).toFloat() / screenHeight).coerceIn(top + 0.01f, 1f)
    }
}
