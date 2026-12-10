package com.chesshelper

/** Pseudo-legal attack map for visual tactical markers (not a legal-move generator). */
object ChessThreatAnalyzer {
    data class Marker(val file: Int, val rank: Int, val kind: Kind)
    enum class Kind { ATTACKED_ENEMY, HANGING_ENEMY, DEFENDED_OWN }

    fun markers(fen: String, ownWhite: Boolean): List<Marker> {
        val fields = fen.trim().split(Regex("\\s+"))
        if (fields.size != 6) return emptyList()
        val rows = fields[0].split("/")
        if (rows.size != 8) return emptyList()
        val board = Array(8) { arrayOfNulls<Char>(8) }
        for (r in 0..7) {
            var file = 0
            for (ch in rows[r]) {
                if (ch in '1'..'8') file += ch.digitToInt()
                else if (ch in "pnbrqkPNBRQK" && file < 8) board[7-r][file++] = ch
            }
            if (file != 8) return emptyList()
        }
        val own = if (ownWhite) "PNBRQK" else "pnbrqk"
        val enemy = if (ownWhite) "pnbrqk" else "PNBRQK"
        val ownAttacks = attacks(board, ownWhite)
        val enemyAttacks = attacks(board, !ownWhite)
        val out = mutableListOf<Marker>()
        for (rank in 0..7) for (file in 0..7) {
            val piece = board[rank][file] ?: continue
            if (piece in enemy && ownAttacks[rank][file]) {
                out += Marker(file, rank, if (enemyAttacks[rank][file]) Kind.ATTACKED_ENEMY else Kind.HANGING_ENEMY)
            } else if (piece in own && ownAttacks[rank][file]) {
                // A friendly square is protected only if another friendly unit attacks it.
                out += Marker(file, rank, Kind.DEFENDED_OWN)
            }
        }
        return out
    }

    private fun attacks(board: Array<Array<Char?>>, white: Boolean): Array<BooleanArray> {
        val map = Array(8) { BooleanArray(8) }
        val knight = arrayOf(1 to 2, 2 to 1, -1 to 2, -2 to 1, 1 to -2, 2 to -1, -1 to -2, -2 to -1)
        val king = arrayOf(-1 to -1, 0 to -1, 1 to -1, -1 to 0, 1 to 0, -1 to 1, 0 to 1, 1 to 1)
        val orth = arrayOf(1 to 0, -1 to 0, 0 to 1, 0 to -1)
        val diag = arrayOf(1 to 1, 1 to -1, -1 to 1, -1 to -1)
        fun inside(f: Int, r: Int) = f in 0..7 && r in 0..7
        for (r in 0..7) for (f in 0..7) {
            val p = board[r][f] ?: continue
            if (p.isUpperCase() != white) continue
            when (p.lowercaseChar()) {
                'p' -> {
                    val nr = r + if (white) 1 else -1
                    for (df in intArrayOf(-1, 1)) if (inside(f+df, nr)) map[nr][f+df] = true
                }
                'n' -> knight.forEach { (df,dr) -> if (inside(f+df,r+dr)) map[r+dr][f+df] = true }
                'k' -> king.forEach { (df,dr) -> if (inside(f+df,r+dr)) map[r+dr][f+df] = true }
                'b' -> ray(board,map,f,r,diag)
                'r' -> ray(board,map,f,r,orth)
                'q' -> ray(board,map,f,r,orth + diag)
            }
        }
        return map
    }

    private fun ray(board: Array<Array<Char?>>, map: Array<BooleanArray>, f: Int, r: Int, dirs: Array<Pair<Int,Int>>) {
        for ((df,dr) in dirs) {
            var x=f+df; var y=r+dr
            while (x in 0..7 && y in 0..7) {
                map[y][x]=true
                if (board[y][x] != null) break
                x+=df; y+=dr
            }
        }
    }
}
