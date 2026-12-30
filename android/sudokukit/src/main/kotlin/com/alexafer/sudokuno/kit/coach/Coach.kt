package com.alexafer.sudokuno.kit.coach

import com.alexafer.sudokuno.kit.CandidateRef
import com.alexafer.sudokuno.kit.Grid
import com.alexafer.sudokuno.kit.Placement
import com.alexafer.sudokuno.kit.popcount

/** Une étape du Coach : l'état de la grille AVANT le coup, puis le coup et son explication (Coach.swift). */
class CoachedStep(
    val values: IntArray,
    val candidates: IntArray,
    /** `null` : aucune technique ne s'applique, on pose un chiffre de la solution (`reveal`). Jamais vu à ce jour. */
    val step: CoachStep?,
    val reveal: Placement?,
) {
    val tactic: Tactic? get() = step?.tactic
    val placements: List<Placement> get() = step?.placements ?: listOfNotNull(reveal)
    val eliminations: List<CandidateRef> get() = step?.eliminations ?: emptyList()
    /** Un coup qui demande plus qu'un singleton : c'est là que la grille se joue. */
    val isKey: Boolean get() = tactic?.let { !it.isPlacement } ?: true
}

/** Résolution complète expliquée par le Coach. */
class CoachedSolution(
    val steps: List<CoachedStep>,
    /** Techniques utilisées, de la plus simple à la plus difficile, avec leur nombre de coups. */
    val tactics: List<Pair<Tactic, Int>>,
    val reveals: Int,
)

object Coach {
    /**
     * Explique la résolution de `grid`, la technique la plus simple d'abord. `solution` doit être sa seule solution.
     * `null` si la grille contredit la solution, ou si `onStep` a demandé l'arrêt (en rendant `false`).
     */
    fun explain(grid: Grid, solution: Grid, uniqueness: Boolean = true, onStep: ((CoachedStep) -> Boolean)? = null): CoachedSolution? {
        if ((0 until 81).any { grid[it] != 0 && grid[it] != solution[it] }) return null
        val solver = CoachSolver(grid, uniqueness)
        val steps = ArrayList<CoachedStep>()
        val counts = IntArray(Tactic.entries.size)
        var reveals = 0
        while (!solver.isSolved) {
            val step = solver.nextStep(solution = solution)
            val next: CoachedStep
            if (step != null) {
                next = CoachedStep(solver.values.copyOf(), solver.candidates.copyOf(), step, null)
                counts[step.tactic.ordinal]++
                solver.apply(step)
            } else {
                val cell = (0 until 81).filter { solver.values[it] == 0 }.minBy { popcount(solver.candidates[it]) }
                next = CoachedStep(solver.values.copyOf(), solver.candidates.copyOf(), null, Placement(cell, solution[cell]))
                reveals++
                solver.place(cell, solution[cell])
            }
            steps.add(next)
            if (onStep != null && !onStep(next)) return null
        }
        return CoachedSolution(steps, Tactic.entries.filter { counts[it.ordinal] > 0 }.map { it to counts[it.ordinal] }, reveals)
    }
}
