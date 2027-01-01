package com.alexafer.sudokuno.kit.coach

import com.alexafer.sudokuno.kit.Sudoku

/*
 * Lot UnChiffre, traduction de Coach/Patterns/UnChiffre.swift. À PORTER : tant qu'une recherche rend `null`, le Coach saute cette
 * technique. Les fonctions ci-dessous sont appelées par les fichiers communs : garder leur signature.
 * `digitPatterns` est déjà porté : le lot Poissons s'en sert aussi.
 */

/** Aile brisée. */
internal fun CoachBoard.brokenWing(): CoachStep? = null

// --- Gabarits à un chiffre ---

/**
 * Toutes les façons de placer un chiffre dans la grille entière : nombre de gabarits (0 : la grille est contradictoire),
 * cases vides prises par au moins un gabarit, cases vides prises par tous.
 */
internal data class DigitPatterns(val count: Int, val possible: CellSet, val certain: CellSet)

/**
 * Les gabarits de `d` : neuf cases, une par ligne, par colonne et par bloc, dont toutes celles où d est posé, les autres
 * parmi ses places encore possibles.
 *
 * Preuve. Les neuf d de la solution forment un gabarit. Une place qui n'est dans aucun est donc fausse, une place qui
 * est dans tous est vraie. C'est tout ce qu'un chiffre seul peut donner : tout retrait d'une autre technique à un chiffre
 * (poisson, coloriage, X-Chain, aile brisée) est hors de `possible`.
 *
 * Calcul : ligne après ligne. Ce qui reste à faire ne dépend que des colonnes prises et des blocs pris dans la bande en
 * cours : chaque situation n'est comptée qu'une fois.
 */
internal fun CoachBoard.digitPatterns(d: Int): DigitPatterns {
    val rows = List(9) { r ->
        val fixed = (0 until 9).firstOrNull { values[r * 9 + it] == d }
        if (fixed != null) listOf(fixed) else (0 until 9).filter { r * 9 + it in places[d] }
    }
    val known = IntArray(9 * 4096) { -1 }
    val used = BooleanArray(81)
    fun count(r: Int, columns: Int, boxes: Int): Int {
        if (r == 9) return 1
        val key = (r * 512 + columns) * 8 + boxes
        if (known[key] >= 0) return known[key]
        var total = 0
        for (c in rows[r]) {
            if (columns shr c and 1 != 0 || boxes shr (c / 3) and 1 != 0) continue
            val below = count(r + 1, columns or (1 shl c), if (r % 3 == 2) 0 else boxes or (1 shl (c / 3)))
            if (below > 0) { used[r * 9 + c] = true; total += below }
        }
        known[key] = total
        return total
    }
    val total = count(0, 0, 0)
    val all = CellSet.of(used.indices.filter { used[it] })
    val possible = all and empty
    // Un gabarit a une case par ligne : une case est dans tous quand elle est la seule utilisée de sa ligne.
    val certain = CellSet.of(possible.cells.filter { (all and CellSet.units[Sudoku.row(it)]).count == 1 })
    return DigitPatterns(total, possible, certain)
}

/** Gabarits à un chiffre. */
internal fun CoachBoard.digitTemplates(): CoachStep? = null
