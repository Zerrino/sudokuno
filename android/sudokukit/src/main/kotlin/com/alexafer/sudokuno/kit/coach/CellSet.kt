package com.alexafer.sudokuno.kit.coach

import com.alexafer.sudokuno.kit.Sudoku

/**
 * Ensemble de cases (0…80) sur deux mots de 64 bits : les intersections de zones deviennent immédiates.
 * Traduction fidèle de CellSet.swift.
 */
data class CellSet(val lo: Long = 0L, val hi: Long = 0L) {
    operator fun contains(c: Int): Boolean = if (c < 64) lo and (1L shl c) != 0L else hi and (1L shl (c - 64)) != 0L

    val isEmpty: Boolean get() = lo or hi == 0L
    val count: Int get() = java.lang.Long.bitCount(lo) + java.lang.Long.bitCount(hi)

    /** Plus petite case de l'ensemble (qui ne doit pas être vide). */
    val first: Int
        get() = if (lo != 0L) java.lang.Long.numberOfTrailingZeros(lo) else 64 + java.lang.Long.numberOfTrailingZeros(hi)

    // Attention : en Kotlin, `-` passe avant `and` et `or` (l'inverse de Swift). Toujours mettre des parenthèses.
    infix fun and(b: CellSet) = CellSet(lo and b.lo, hi and b.hi)
    infix fun or(b: CellSet) = CellSet(lo or b.lo, hi or b.hi)
    operator fun minus(b: CellSet) = CellSet(lo and b.lo.inv(), hi and b.hi.inv())
    fun isSubsetOf(b: CellSet): Boolean = (lo and b.lo.inv()) or (hi and b.hi.inv()) == 0L

    /** Parcourt les cases dans l'ordre croissant, sans rien allouer. */
    inline fun forEachCell(body: (Int) -> Unit) {
        var m = lo
        while (m != 0L) { body(java.lang.Long.numberOfTrailingZeros(m)); m = m and (m - 1) }
        m = hi
        while (m != 0L) { body(64 + java.lang.Long.numberOfTrailingZeros(m)); m = m and (m - 1) }
    }

    /** Les cases, dans l'ordre croissant. */
    val cells: List<Int>
        get() {
            val out = ArrayList<Int>(count)
            forEachCell { out.add(it) }
            return out
        }

    /** Les cases qui voient toutes celles de l'ensemble. */
    val seenByAll: CellSet
        get() {
            var l = ALL.lo
            var h = ALL.hi
            forEachCell { val p = peers[it]; l = l and p.lo; h = h and p.hi }
            return CellSet(l, h)
        }

    /** Les unités qui contiennent tout l'ensemble (ligne, colonne, bloc). */
    val commonUnits: List<Int>
        get() = if (isEmpty) emptyList() else Sudoku.unitsOfCell[first].filter { isSubsetOf(units[it]) }

    /** La première de `commonUnits`, ou -1. */
    val firstCommonUnit: Int
        get() {
            if (!isEmpty) for (u in Sudoku.unitsOfCell[first]) if (isSubsetOf(units[u])) return u
            return -1
        }

    companion object {
        val EMPTY = CellSet()
        val ALL = CellSet(-1L, (1L shl 17) - 1)

        fun single(c: Int): CellSet = if (c < 64) CellSet(1L shl c, 0L) else CellSet(0L, 1L shl (c - 64))

        fun of(cells: Iterable<Int>): CellSet {
            var l = 0L
            var h = 0L
            for (c in cells) if (c < 64) l = l or (1L shl c) else h = h or (1L shl (c - 64))
            return CellSet(l, h)
        }

        /** Les 27 unités, comme `Sudoku.units`. */
        val units: List<CellSet> = Sudoku.units.map { of(it.asList()) }

        /** Les 20 cases vues par chaque case. */
        val peers: List<CellSet> = Sudoku.peers.map { of(it.asList()) }
    }
}
