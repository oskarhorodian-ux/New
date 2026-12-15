package com.chesshelper

/**
 * Tactical overlay markers derived from the recognized position.
 *
 * Attack maps are pseudo-legal (pinned pieces are included); Stockfish remains
 * the authority for legal moves and mate evaluation.
 */
object ChessThreatAnalyzer {
    data class Marker(val file: Int, val rank: Int, val kind: Kind)
    enum class Kind {
        SHIELD,
        OWN_UNPROTECTED,
        ENEMY_MATE_TRAP,
        ENEMY_UNDEFENDED,
        ENEMY_FAVORABLE
    }

    private data class PieceAt(val file: Int, val rank: Int, val piece: Char) {
        val white: Boolean get() = piece.isUpperCase()
        val value: Int get() = pieceValue(piece)
    }

    fun markers(fen: String, ownWhite: Boolean): List<Marker> {
        val board = parseBoard(fen) ?: return emptyList()
        val ownAttacks = attackCounts(board, ownWhite)
        val enemyAttacks = attackCounts(board, !ownWhite)
        val out = mutableListOf<Marker>()

        for (rank in 0..7) for (file in 0..7) {
            val piece = board[rank][file] ?: continue
            val ownSide = piece.isUpperCase() == ownWhite
            val ownCount = ownAttacks[rank][file]
            val enemyCount = enemyAttacks[rank][file]

            if (ownSide) {
                // A shield appears only when the piece is actually attacked
                // and another friendly piece protects its square.
                if (enemyCount > 0 && ownCount > 0) {
                    out += Marker(file, rank, Kind.SHIELD)
                } else if (enemyCount > 0 && ownCount == 0) {
                    out += Marker(file, rank, Kind.OWN_UNPROTECTED)
                }
            } else if (ownCount > 0) {
                if (enemyCount == 0) {
                    out += Marker(file, rank, Kind.ENEMY_UNDEFENDED)
                } else {
                    val gain = staticExchangeGain(board, file, rank, ownWhite)
                    if (gain >= 2) out += Marker(file, rank, Kind.ENEMY_FAVORABLE)
                }
            }
        }
        return out
    }

    private fun parseBoard(fen: String): Array<CharArray?>? {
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
        return board.map { it }.toTypedArray()
    }

    private fun attackCounts(board: Array<CharArray?>, white: Boolean): Array<IntArray> {
        val counts = Array(8) { IntArray(8) }
        for (rank in 0..7) for (file in 0..7) {
            val piece = board[rank]?.get(file) ?: '.'
            if (piece == '.' || piece.isUpperCase() != white) continue
            for ((targetFile, targetRank) in attackedSquares(board, file, rank, piece)) {
                counts[targetRank][targetFile]++
            }
        }
        return counts
    }

    private fun attackedSquares(
        board: Array<CharArray?>,
        file: Int,
        rank: Int,
        piece: Char
    ): List<Pair<Int, Int>> {
        val out = mutableListOf<Pair<Int, Int>>()
        val kind = piece.lowercaseChar()
        fun add(f: Int, r: Int) {
            if (f in 0..7 && r in 0..7) out += f to r
        }
        val directions = when (kind) {
            'n' -> listOf(1 to 2, 2 to 1, -1 to 2, -2 to 1, 1 to -2, 2 to -1, -1 to -2, -2 to -1)
            'k' -> listOf(-1 to -1, 0 to -1, 1 to -1, -1 to 0, 1 to 0, -1 to 1, 0 to 1, 1 to 1)
            'b' -> listOf(1 to 1, 1 to -1, -1 to 1, -1 to -1)
            'r' -> listOf(1 to 0, -1 to 0, 0 to 1, 0 to -1)
            'q' -> listOf(1 to 0, -1 to 0, 0 to 1, 0 to -1, 1 to 1, 1 to -1, -1 to 1, -1 to -1)
            'p' -> {
                val dr = if (piece.isUpperCase()) -1 else 1
                add(file - 1, rank + dr)
                add(file + 1, rank + dr)
                return out
            }
            else -> emptyList()
        }
        for ((df, dr) in directions) {
            var f = file + df
            var r = rank + dr
            while (f in 0..7 && r in 0..7) {
                add(f, r)
                val blocker = board[r]?.get(f) ?: '.'
                if (blocker != '.' || kind == 'n' || kind == 'k') break
                f += df
                r += dr
            }
        }
        return out
    }

    /**
     * Static exchange estimate for a capture on one square. It alternates
     * least-valuable attackers and allows either side to stop the exchange.
     * This is a tactical estimate, not a substitute for full legal search.
     */
    private fun staticExchangeGain(
        source: Array<CharArray?>,
        targetFile: Int,
        targetRank: Int,
        capturingWhite: Boolean
    ): Int {
        val target = source[targetRank]?.get(targetFile) ?: return 0
        if (target == '.' || target.lowercaseChar() == 'k') return 0
        val board = Array(8) { r -> source[r]?.clone() ?: CharArray(8) { '.' } }
        val gain = see(board, targetFile, targetRank, capturingWhite, pieceValue(target), 0)
        return gain
    }

    private fun see(
        board: Array<CharArray>,
        targetFile: Int,
        targetRank: Int,
        sideWhite: Boolean,
        victimValue: Int,
        depth: Int
    ): Int {
        if (depth >= 20) return 0
        val attacker = leastValuableAttacker(board, targetFile, targetRank, sideWhite) ?: return 0
        val next = Array(8) { board[it].clone() }
        val occupant = next[targetRank][targetFile]
        next[attacker.second][attacker.first] = '.'
        next[targetRank][targetFile] = next[attacker.second][attacker.first].let { attackerPiece ->
            // The source square was cleared above; recover the attacker from the original board.
            attackerPiece
        }
        // Rebuild the target occupant from the selected source on the original board.
        val movingPiece = board[attacker.second][attacker.first]
        next[targetRank][targetFile] = movingPiece
        val reply = see(next, targetFile, targetRank, !sideWhite, pieceValue(movingPiece), depth + 1)
        return maxOf(0, victimValue - reply)
    }

    private fun leastValuableAttacker(
        board: Array<CharArray>,
        targetFile: Int,
        targetRank: Int,
        white: Boolean
    ): Pair<Int, Int>? {
        var best: Pair<Int, Int>? = null
        var bestValue = Int.MAX_VALUE
        for (rank in 0..7) for (file in 0..7) {
            val piece = board[rank][file]
            if (piece == '.' || piece.isUpperCase() != white || piece.lowercaseChar() == 'k') continue
            if (attacksSquare(board, file, rank, targetFile, targetRank, piece)) {
                val value = pieceValue(piece)
                if (value < bestValue) {
                    bestValue = value
                    best = file to rank
                }
            }
        }
        return best
    }

    private fun attacksSquare(
        board: Array<CharArray>,
        fromFile: Int,
        fromRank: Int,
        toFile: Int,
        toRank: Int,
        piece: Char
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

    private fun clearRay(
        board: Array<CharArray>,
        fromFile: Int,
        fromRank: Int,
        toFile: Int,
        toRank: Int
    ): Boolean {
        val stepFile = (toFile - fromFile).compareTo(0)
        val stepRank = (toRank - fromRank).compareTo(0)
        var f = fromFile + stepFile
        var r = fromRank + stepRank
        while (f != toFile || r != toRank) {
            if (board[r][f] != '.') return false
            f += stepFile
            r += stepRank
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
