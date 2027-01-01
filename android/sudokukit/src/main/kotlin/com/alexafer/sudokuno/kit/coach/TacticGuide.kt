package com.alexafer.sudokuno.kit.coach

import com.alexafer.sudokuno.kit.Grid
import com.alexafer.sudokuno.kit.Solver

/**
 * La fiche d'une technique : de quoi l'apprendre sans attendre qu'elle se présente dans une partie. Traduction de
 * TacticGuide.swift. Les textes viennent de `tools/coach/` (voir `tools/coach/fiches.py`, qui écrit `TacticGuides.kt`).
 */
class TacticGuide internal constructor(
    /** L'idée, en une phrase. */
    val idea: Say,
    /** À quel moment y penser. */
    val whenToLook: Say,
    /** Comment la repérer, geste par geste. */
    val spotting: List<Say>,
    val why: Say,
    /** L'erreur courante. */
    val trap: Say,
    val example: CoachExample?,
)

/**
 * Une vraie grille où la technique s'applique. Seul l'état est enregistré : le coup et son explication sont recalculés par
 * le moteur, ils suivent donc ses phrases et ses images. `candidates` : deux signes par case en base 32 (bit 0 = chiffre 1).
 */
class CoachExample internal constructor(givens: String, values: String, candidates: String) {
    val givens: Grid = Grid.parse(givens)!!
    val values: IntArray = Grid.parse(values)!!.cells
    val candidates: IntArray = IntArray(81) { (candidates[it * 2].digitToInt(32) shl 5) or candidates[it * 2 + 1].digitToInt(32) }

    /** Le coup de cette technique dans cet état, avec la solution de la grille. Peut prendre un instant : hors de l'écran. */
    fun step(tactic: Tactic): Pair<CoachedStep, Grid>? {
        val solution = Solver.solutions(givens, limit = 2)?.singleOrNull() ?: return null
        val step = CoachSolver(values, candidates, givens).step(tactic, solution) ?: return null
        return CoachedStep(values, candidates, step, null) to solution
    }
}

/** `null` : technique ajoutée au moteur avant sa fiche (un test le signale). */
val Tactic.guide: TacticGuide? get() = writtenGuide(id)
