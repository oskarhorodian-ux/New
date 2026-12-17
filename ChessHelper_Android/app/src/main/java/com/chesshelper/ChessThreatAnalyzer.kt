package com.chesshelper

/**
 * Tactical overlay markers derived from the recognized position.
 * Attack maps are pseudo-legal (pinned pieces are included); Stockfish remains
 * the authority for legal moves and mate evaluation.
 */
object ChessThreatAnalyzer {
    data class Marker(val file: Int, val rank: Int, val kind: Kind)
    enum class Kind { SHIELD, OWN_UNPROTECTED, ENEMY_MATE_TRAP, ENEMY_UNDEFENDED, ENEMY_FAVORABLE }

    fun markers(fen: String, ownWhite: Boolean): List<Marker> {
        val board = parseBoard(fen) ?: return emptyList()
        val out = mutableListOf<Marker>()

        // Count only captures that leave the attacking side's own king safe.
        // This includes every real defender (queen, rook, bishop, knight and pawn),
        // while excluding pinned pieces that cannot legally capture the target.
        for (rank in 0..7) for (file in 0..7) {
            val piece = board[rank][file]
            if (piece == '.' || piece.lowercaseChar() == 'k') continue
            val isOwn = piece.isUpperCase() == ownWhite
            val ownCount = legalCaptureCount(board, file, rank, ownWhite)
            val enemyCount = legalCaptureCount(board, file, rank, !ownWhite)
            if (isOwn) {
                if (enemyCount > 0 && ownCount > 0) out += Marker(file, rank, Kind.SHIELD)
                else if (enemyCount > 0) out += Marker(file, rank, Kind.OWN_UNPROTECTED)
            } else if (ownCount > 0) {
                if (enemyCount == 0) out += Marker(file, rank, Kind.ENEMY_UNDEFENDED)
                else if (staticExchangeGain(board, file, rank, ownWhite) >= 2) {
                    out += Marker(file, rank, Kind.ENEMY_FAVORABLE)
                }
            }
        }
        return out
    }

    private fun parseBoard(fen: String): Array<CharArray>? {
        val fields = fen.trim().split(Regex("\\s+"))
        if (fields.size != 6) return null
        val rows = fields[0].split("/")
        if (rows.size != 8) return null
        val board = Array(8) { CharArray(8) { '.' } }
        for (rank in 0..7) {
            var file = 0
            for (ch in rows[rank]) {
                if (ch in '1'..'8') file += ch.digitToInt()
                else if (ch in "pnbrqkPNBRQK" && file < 8) board[rank][file++] = ch
                else return null
            }
            if (file != 8) return null
        }
        return board
    }

    /**
     * Number of pieces of the given side that can legally capture the occupied
     * target square without exposing their own king. This deliberately checks
     * all piece types; it does not stop after finding a pawn or the first defender.
     */
    private fun legalCaptureCount(
        board: Array<CharArray>, targetFile: Int, targetRank: Int, byWhite: Boolean
    ): Int {
        var count = 0
        for (rank in 0..7) for (file in 0..7) {
            val piece = board[rank][file]
            if (piece == '.' || piece.isUpperCase() != byWhite) continue
            if (!attacksSquare(board, file, rank, targetFile, targetRank, piece)) continue
            val next = Array(8) { board[it].clone() }
            next[rank][file] = '.'
            next[targetRank][targetFile] = piece
            if (!isKingInCheck(next, byWhite)) count++
        }
        return count
    }

    private fun isKingInCheck(board: Array<CharArray>, white: Boolean): Boolean {
        var kingFile = -1
        var kingRank = -1
        for (rank in 0..7) for (file in 0..7) {
            if (board[rank][file] == if (white) 'K' else 'k') {
                kingFile = file
                kingRank = rank
            }
        }
        if (kingFile < 0) return true
        for (rank in 0..7) for (file in 0..7) {
            val piece = board[rank][file]
            if (piece == '.' || piece.isUpperCase() == white) continue
            if (attacksSquare(board, file, rank, kingFile, kingRank, piece)) return true
        }
        return false
    }

    private fun attackCounts(board: Array<CharArray>, white: Boolean): Array<IntArray> {
        val counts = Array(8) { IntArray(8) }
        for (rank in 0..7) for (file in 0..7) {
            val piece = board[rank][file]
            if (piece == '.' || piece.isUpperCase() != white) continue
            for ((targetFile, targetRank) in attackedSquares(board, file, rank, piece)) {
                counts[targetRank][targetFile]++
            }
        }
        return counts
    }

    private fun attackedSquares(board: Array<CharArray>, file: Int, rank: Int, piece: Char): List<Pair<Int, Int>> {
        val out = mutableListOf<Pair<Int, Int>>()
        fun add(f: Int, r: Int) { if (f in 0..7 && r in 0..7) out += f to r }
        val kind = piece.lowercaseChar()
        val directions = when (kind) {
            'n' -> listOf(1 to 2, 2 to 1, -1 to 2, -2 to 1, 1 to -2, 2 to -1, -1 to -2, -2 to -1)
            'k' -> listOf(-1 to -1, 0 to -1, 1 to -1, -1 to 0, 1 to 0, -1 to 1, 0 to 1, 1 to 1)
            'b' -> listOf(1 to 1, 1 to -1, -1 to 1, -1 to -1)
            'r' -> listOf(1 to 0, -1 to 0, 0 to 1, 0 to -1)
            'q' -> listOf(1 to 0, -1 to 0, 0 to 1, 0 to -1, 1 to 1, 1 to -1, -1 to 1, -1 to -1)
            'p' -> {
                val dr = if (piece.isUpperCase()) -1 else 1
                add(file - 1, rank + dr); add(file + 1, rank + dr)
                return out
            }
            else -> emptyList()
        }
        for ((df, dr) in directions) {
            var f = file + df
            var r = rank + dr
            while (f in 0..7 && r in 0..7) {
                add(f, r)
                if (board[r][f] != '.' || kind == 'n' || kind == 'k') break
                f += df; r += dr
            }
        }
        return out
    }

    /** Static exchange estimate; pinned pieces are not filtered here. */
    private fun staticExchangeGain(board: Array<CharArray>, targetFile: Int, targetRank: Int, sideWhite: Boolean): Int {
        val victim = board[targetRank][targetFile]
        if (victim == '.' || victim.lowercaseChar() == 'k') return 0
        return see(Array(8) { board[it].clone() }, targetFile, targetRank, sideWhite, pieceValue(victim), 0)
    }

    private fun see(
        board: Array<CharArray>, targetFile: Int, targetRank: Int,
        sideWhite: Boolean, victimValue: Int, depth: Int
    ): Int {
        if (depth >= 20) return 0
        val attacker = leastValuableAttacker(board, targetFile, targetRank, sideWhite) ?: return 0
        val movingPiece = board[attacker.second][attacker.first]
        val next = Array(8) { board[it].clone() }
        next[attacker.second][attacker.first] = '.'
        next[targetRank][targetFile] = movingPiece
        val reply = see(next, targetFile, targetRank, !sideWhite, pieceValue(movingPiece), depth + 1)
        return maxOf(0, victimValue - reply)
    }

    private fun leastValuableAttacker(
        board: Array<CharArray>, targetFile: Int, targetRank: Int, white: Boolean
    ): Pair<Int, Int>? {
        var best: Pair<Int, Int>? = null
        var bestValue = Int.MAX_VALUE
        for (rank in 0..7) for (file in 0..7) {
            val piece = board[rank][file]
            if (piece == '.' || piece.isUpperCase() != white || piece.lowercaseChar() == 'k') continue
            if (attacksSquare(board, file, rank, targetFile, targetRank, piece)) {
                val value = pieceValue(piece)
                if (value < bestValue) { bestValue = value; best = file to rank }
            }
        }
        return best
    }

    private fun attacksSquare(
        board: Array<CharArray>, fromFile: Int, fromRank: Int,
        toFile: Int, toRank: Int, piece: Char
    ): Boolean {
        val df = toFile - fromFile
        val dr = toRank - fromRank
        return when (piece.lowercaseChar()) {
            'p' -> kotlin.math.abs(df) == 1 && dr == if (piece.isUpperCase()) -1 else 1
            'n' -> (kotlin.math.abs(df) == 1 && kotlin.math.abs(dr) == 2) ||
                (kotlin.math.abs(df) == 2 && kotlin.math.abs(dr) == 1)
            'k' -> maxOf(kotlin.math.abs(df), kotlin.math.abs(dr)) == 1
            'b' -> kotlin.math.abs(df) == kotlin.math.abs(dr) && clearRay(board, fromFile, fromRank, toFile, toRank)
            'r' -> (df == 0 || dr == 0) && clearRay(board, fromFile, fromRank, toFile, toRank)
            'q' -> (df == 0 || dr == 0 || kotlin.math.abs(df) == kotlin.math.abs(dr)) &&
                clearRay(board, fromFile, fromRank, toFile, toRank)
            else -> false
        }
    }

    private fun clearRay(board: Array<CharArray>, fromFile: Int, fromRank: Int, toFile: Int, toRank: Int): Boolean {
        val stepFile = (toFile - fromFile).compareTo(0)
        val stepRank = (toRank - fromRank).compareTo(0)
        var f = fromFile + stepFile
        var r = fromRank + stepRank
        while (f != toFile || r != toRank) {
            if (board[r][f] != '.') return false
            f += stepFile; r += stepRank
        }
        return true
    }

    private fun pieceValue(piece: Char): Int = when (piece.lowercaseChar()) {
        'p' -> 1
        'n', 'b' -> 3
        'r' -> 5
        'q' -> 9
        else -> 100
    }
}
