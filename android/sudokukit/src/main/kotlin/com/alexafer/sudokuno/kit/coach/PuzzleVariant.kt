package com.alexafer.sudokuno.kit.coach

import com.alexafer.sudokuno.kit.Grid
import com.alexafer.sudokuno.kit.SeededRandom

/**
 * Transformation d'une grille de la banque avant de la donner au joueur : chiffres, lignes, colonnes, transposition.
 * Comme `GridTransform` (figé), mais le motif des chiffres donnés reste symétrique par demi-tour s'il l'était :
 * les lignes 1 à 3 et 7 à 9 bougent en miroir. 1 152 présentations × 362 880 numérotations.
 * Traduction de PuzzleVariant.swift : mêmes tirages, dans le même ordre.
 */
class PuzzleVariant(rng: SeededRandom) {
    private val digitMap: IntArray
    private val rows: IntArray
    private val cols: IntArray
    private val transpose: Boolean

    init {
        val digits = IntArray(9) { it + 1 }
        rng.shuffle(digits)
        digitMap = intArrayOf(0) + digits
        fun lines(): IntArray {
            val outer = intArrayOf(0, 1, 2)
            rng.shuffle(outer)
            val middle = if (rng.nextBool()) intArrayOf(3, 4, 5) else intArrayOf(5, 4, 3)
            val order = outer + middle + IntArray(3) { 8 - outer[2 - it] }
            return if (rng.nextBool()) IntArray(9) { 8 - order[it] } else order
        }
        rows = lines()
        cols = lines()
        transpose = rng.nextBool()
    }

    fun apply(grid: Grid): Grid {
        val out = Grid()
        for (r in 0 until 9) for (c in 0 until 9) {
            out[if (transpose) c * 9 + r else r * 9 + c] = digitMap[grid[rows[r] * 9 + cols[c]]]
        }
        return out
    }
}
