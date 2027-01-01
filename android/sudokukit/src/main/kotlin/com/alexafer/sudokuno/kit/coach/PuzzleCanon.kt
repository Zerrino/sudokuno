package com.alexafer.sudokuno.kit.coach

import com.alexafer.sudokuno.kit.Grid

/**
 * Forme canonique d'une grille : deux grilles qui ne diffèrent que par les chiffres, l'ordre des lignes et des colonnes
 * (dans leur bande, et bandes entre elles) ou une transposition ont la même. La note est calculée sur cette forme :
 * toutes les variantes d'une grille reçoivent donc exactement la même note. Traduction de PuzzleCanon.swift.
 */
object PuzzleCanon {
    class Canonical(val puzzle: Grid, val solution: Grid)

    /**
     * `solution` : la seule solution de `puzzle`. Parmi toutes les présentations, on garde celle dont la solution est la
     * plus petite dans l'ordre de lecture ; en cas d'égalité (solution symétrique), celle dont la grille est la plus petite.
     */
    fun canonical(puzzle: Grid, solution: Grid): Canonical {
        var best = IntArray(81) { 9 }
        var bestPuzzle: IntArray? = null
        var candidate = IntArray(81)
        val rows = IntArray(9)
        val map = IntArray(10)
        for (transposed in listOf(false, true)) {
            val sol = if (transposed) transpose(solution.cells) else solution.cells
            val given = if (transposed) transpose(puzzle.cells) else puzzle.cells
            for (cols in columnOrders) for (top in 0 until 9) {
                for (c in 0 until 9) map[sol[top * 9 + cols[c]]] = c + 1
                // La première colonne fixe l'ordre des autres lignes : ses neuf chiffres sont différents.
                fun first(r: Int): Int = map[sol[r * 9 + cols[0]]]
                val band = top / 3
                var m0 = band * 3 + if (top % 3 == 0) 1 else 0
                var m1 = band * 3 + if (top % 3 == 2) 1 else 2
                if (first(m1) < first(m0)) { val m = m0; m0 = m1; m1 = m }
                // La deuxième ligne suffit presque toujours à écarter la présentation.
                var second = 0
                for (c in 0 until 9) {
                    val v = map[sol[m0 * 9 + cols[c]]]
                    if (v != best[9 + c]) { second = if (v < best[9 + c]) -1 else 1; break }
                }
                if (second == 1) continue
                val others = (0 until 3).filter { it != band }
                    .map { b -> (0 until 3).map { b * 3 + it }.sortedBy { first(it) } }
                    .sortedBy { first(it[0]) }
                rows[0] = top; rows[1] = m0; rows[2] = m1
                for (k in 0 until 3) { rows[3 + k] = others[0][k]; rows[6 + k] = others[1][k] }

                var order = 0 // -1 : plus petite que la meilleure, 0 : égale jusqu'ici, 1 : plus grande
                scan@ for (r in 0 until 9) for (c in 0 until 9) {
                    val v = map[sol[rows[r] * 9 + cols[c]]]
                    val k = r * 9 + c
                    candidate[k] = v
                    if (order == 0 && v != best[k]) order = if (v < best[k]) -1 else 1
                    if (order == 1) break@scan
                }
                if (order == 1) continue
                val p = IntArray(81) { map[given[rows[it / 9] * 9 + cols[it % 9]]] }
                val kept = bestPuzzle
                if (order == 0 && kept != null && !precedes(p, kept)) continue
                val previous = best
                best = candidate
                candidate = previous
                bestPuzzle = p
            }
        }
        return Canonical(Grid(bestPuzzle!!), Grid(best))
    }

    private fun transpose(cells: IntArray) = IntArray(81) { cells[it % 9 * 9 + it / 9] }

    /** Ordre de lecture strict, comme `lexicographicallyPrecedes`. */
    private fun precedes(a: IntArray, b: IntArray): Boolean {
        for (i in a.indices) if (a[i] != b[i]) return a[i] < b[i]
        return false
    }

    /** Les 1 296 ordres de colonnes permis. */
    private val columnOrders: List<IntArray> = run {
        val p = listOf(listOf(0, 1, 2), listOf(0, 2, 1), listOf(1, 0, 2), listOf(1, 2, 0), listOf(2, 0, 1), listOf(2, 1, 0))
        val out = ArrayList<IntArray>(1296)
        for (s in p) for (a in p) for (b in p) for (c in p) {
            out.add((a.map { s[0] * 3 + it } + b.map { s[1] * 3 + it } + c.map { s[2] * 3 + it }).toIntArray())
        }
        out
    }
}
