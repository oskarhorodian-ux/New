package com.chesshelper

/** Interprets Stockfish mate scores from the user's side to move. */
object MateDefense {
    data class Assessment(
        val forcedMateAgainstUser: Boolean,
        val movesUntilMate: Int?,
        val message: String
    )

    fun assess(info: StockfishEngine.Info, maxMoves: Int = 5): Assessment {
        val mate = info.mateIn
        if (mate != null && mate < 0 && kotlin.math.abs(mate) <= maxMoves) {
            val distance = kotlin.math.abs(mate)
            return Assessment(
                forcedMateAgainstUser = true,
                movesUntilMate = distance,
                message = "MATE DEFENSE: Stockfish обнаружил форсированный мат против тебя примерно за $distance ход(ов). Показан лучший найденный защитный ход."
            )
        }
        return Assessment(
            forcedMateAgainstUser = false,
            movesUntilMate = null,
            message = "В найденной линии Stockfish нет подтверждённого мата против тебя в пределах $maxMoves ходов."
        )
    }
}
