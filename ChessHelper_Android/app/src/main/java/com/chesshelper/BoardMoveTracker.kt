package com.chesshelper

/**
 * Reconstructs only unambiguous single-ply changes between stable board snapshots.
 * Ambiguous transitions are rejected rather than guessed.
 */
class BoardMoveTracker {
    data class Update(val fen: String, val move: String?, val message: String, val accepted: Boolean)

    private var placement: String? = null
    private var board: CharArray? = null
    private var whiteToMove = true
    private var castling = "KQkq"
    private var enPassant = "-"
    private var halfmove = 0
    private var fullmove = 1

    @Synchronized
    fun reset(fen: String): Update {
        val fields = fen.trim().split(Regex("\\s+"))
        require(fields.size == 6) { "Некорректный FEN" }
        val parsed = parsePlacement(fields[0])
        placement = fields[0]
        board = parsed
        whiteToMove = fields[1] == "w"
        castling = fields[2]
        enPassant = fields[3]
        halfmove = fields[4].toIntOrNull()?.coerceAtLeast(0) ?: 0
        fullmove = fields[5].toIntOrNull()?.coerceAtLeast(1) ?: 1
        return Update(toFen(), null, "Начальная позиция сохранена", true)
    }

    @Synchronized
    fun update(nextPlacement: String): Update {
        val next = runCatching { parsePlacement(nextPlacement) }.getOrNull()
            ?: return Update(toFenOrEmpty(), null, "Не удалось разобрать расположение фигур", false)
        val old = board ?: run {
            placement = nextPlacement
            board = next
            return Update(toFen(), null, "Базовая позиция сохранена; очередь хода проверь вручную", false)
        }
        if (nextPlacement == placement) return Update(toFen(), null, "Позиция не изменилась", true)

        val changed = (0 until 64).filter { old[it] != next[it] }
        val white = whiteToMove
        val from: Int
        val to: Int
        var move = ""
        var captured = false
        var pawnMove = false
        var promotion = false
        var castle = false

        // 4 changed squares: king and rook moved together (castling).
        if (changed.size == 4) {
            val king = if (white) 'K' else 'k'
            val rook = if (white) 'R' else 'r'
            val kingFrom = changed.firstOrNull { old[it] == king && next[it] == '.' }
            val kingTo = changed.firstOrNull { old[it] == '.' && next[it] == king }
            if (kingFrom == null || kingTo == null || kotlin.math.abs((kingTo % 8) - (kingFrom % 8)) != 2)
                return rejected()
            val rookFrom = changed.firstOrNull { old[it] == rook && next[it] == '.' } ?: return rejected()
            val rookTo = changed.firstOrNull { old[it] == '.' && next[it] == rook } ?: return rejected()
            from = kingFrom; to = kingTo; castle = true
            move = square(from) + square(to)
            // Ensure the rook ended on the square adjacent to the king's destination.
            if (kotlin.math.abs(rookTo - to) != 1) return rejected()
        } else {
            var candidates = changed.filter { old[it] != '.' && isSide(old[it], white) && next[it] == '.' }
            val destinations = changed.filter { next[it] != '.' && isSide(next[it], white) && old[it] != next[it] }
            if (candidates.size != 1 || destinations.size != 1) {
                // En-passant removes the captured pawn from a third square.
                val pawn = if (white) 'P' else 'p'
                val pawnFrom = changed.firstOrNull { old[it] == pawn && next[it] == '.' }
                val pawnTo = changed.firstOrNull { next[it] == pawn && old[it] == '.' }
                if (changed.size != 3 || pawnFrom == null || pawnTo == null ||
                    kotlin.math.abs((pawnTo % 8) - (pawnFrom % 8)) != 1 ||
                    old[pawnTo] != '.' || old.count { it == if (white) 'p' else 'P' } < 1) return rejected()
                val victim = pawnTo + if (white) 8 else -8
                if (victim !in 0..63 || old[victim] != if (white) 'p' else 'P' || next[victim] != '.') return rejected()
                from = pawnFrom; to = pawnTo; captured = true; pawnMove = true
            } else {
                from = candidates.single(); to = destinations.single()
                val piece = old[from]
                captured = old[to] != '.'
                pawnMove = piece.equals('p', true)
                promotion = pawnMove && (to / 8 == 0 || to / 8 == 7) && next[to] != piece
                if (pawnMove && (kotlin.math.abs(to - from) !in listOf(8, 16, 7, 9))) return rejected()
                if (!pawnMove && old[to] != '.' && isSide(old[to], white)) return rejected()
            }
            move = square(from) + square(to)
            if (promotion) move += next[to].lowercaseChar()
        }

        val movedPiece = old[from]
        if (movedPiece == 'K') castling = castling.replace("K", "").replace("Q", "")
        if (movedPiece == 'k') castling = castling.replace("k", "").replace("q", "")
        if (movedPiece == 'R') {
            if (from == 63) castling = castling.replace("K", "")
            if (from == 56) castling = castling.replace("Q", "")
        }
        if (movedPiece == 'r') {
            if (from == 7) castling = castling.replace("k", "")
            if (from == 0) castling = castling.replace("q", "")
        }
        if (old[to] == 'R') {
            if (to == 63) castling = castling.replace("K", "")
            if (to == 56) castling = castling.replace("Q", "")
        }
        if (old[to] == 'r') {
            if (to == 7) castling = castling.replace("k", "")
            if (to == 0) castling = castling.replace("q", "")
        }
        if (castle) castling = castling.replace(if (white) "K" else "k", "").replace(if (white) "Q" else "q", "")
        enPassant = if (pawnMove && kotlin.math.abs(to - from) == 16) square((from + to) / 2) else "-"
        halfmove = if (pawnMove || captured) 0 else halfmove + 1
        if (!white) fullmove++
        whiteToMove = !white
        board = next
        placement = nextPlacement
        return Update(toFen(), move, when {
            castle -> "Рокировка распознана"
            promotion -> "Превращение пешки распознано"
            captured -> "Взятие распознано"
            else -> "Ход распознан"
        }, true)
    }

    @Synchronized
    fun currentFen(): String = toFenOrEmpty()

    private fun rejected() = Update(toFenOrEmpty(), null, "Изменение неоднозначно: очередь не переключена, проверь позицию вручную", false)
    private fun toFenOrEmpty() = if (board == null) "" else toFen()
    private fun toFen(): String {
        val b = board ?: return ""
        val rows = (0..7).joinToString("/") { rank ->
            val row = StringBuilder(); var empty = 0
            for (file in 0..7) {
                val p = b[rank * 8 + file]
                if (p == '.') empty++ else { if (empty > 0) { row.append(empty); empty = 0 }; row.append(p) }
            }
            if (empty > 0) row.append(empty)
            row.toString()
        }
        return "$rows ${if (whiteToMove) "w" else "b"} ${castling.ifEmpty { "-" }} $enPassant $halfmove $fullmove"
    }
    private fun isSide(piece: Char, white: Boolean) = if (white) piece.isUpperCase() else piece.isLowerCase()
    private fun square(i: Int) = "${"abcdefgh"[i % 8]}${8 - i / 8}"
    private fun parsePlacement(value: String): CharArray {
        val rows = value.split("/")
        require(rows.size == 8)
        val out = CharArray(64) { '.' }
        rows.forEachIndexed { r, row ->
            var f = 0
            row.forEach { ch ->
                if (ch in '1'..'8') f += ch.digitToInt()
                else { require(ch in "pnbrqkPNBRQK" && f < 8); out[r * 8 + f++] = ch }
            }
            require(f == 8)
        }
        require(out.count { it == 'K' } == 1 && out.count { it == 'k' } == 1)
        return out
    }
}
