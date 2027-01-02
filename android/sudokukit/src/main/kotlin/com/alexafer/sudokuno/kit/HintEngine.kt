package com.alexafer.sudokuno.kit

import com.alexafer.sudokuno.kit.coach.CoachSolver
import com.alexafer.sudokuno.kit.coach.Tactic

/** Un indice en 3 étapes : 1. zone et technique ; 2. case et motif ; 3. coup appliqué. */
data class Hint(
    val kind: Kind,
    val cell: Int,
    val digit: Int,
    val technique: Tactic?,
    val supportingTechnique: Tactic?,
    val region: List<Int>,
    val focus: List<Int>,
) {
    /**
     * `MISTAKE` : chiffre faux posé. `NOTE_MISTAKE` : notes d'une case vide sans le bon chiffre (`digit` = le chiffre
     * de la solution, à ajouter aux notes). `PLACEMENT` : coup logique. `REVELATION` : case révélée.
     */
    enum class Kind { MISTAKE, NOTE_MISTAKE, PLACEMENT, REVELATION }
}

object HintEngine {
    /** Indice calculé sur l'état ACTUEL de la grille du joueur (sans ses notes). */
    fun hint(values: IntArray, solution: Grid, uniqueness: Boolean = true, givens: Grid? = null): Hint? =
        hint(values, IntArray(81), solution, uniqueness, givens)

    /**
     * Indice calculé sur l'état ACTUEL de la grille du joueur et de ses notes (`notes[i]` = masque `Sudoku.bit(d)` des
     * chiffres notés dans la case i). Priorité : chiffre faux, puis note fausse (première case vide, dans l'ordre 0…80,
     * dont les notes ne sont pas vides et n'ont pas le chiffre de la solution), puis placement, puis révélation.
     * Le placement vient du moteur du Coach (`uniqueness` : techniques qui supposent une solution unique).
     * `givens` : chiffres de départ. Sans eux, les techniques qui en dépendent (symétries, rectangles évitables…) ne sortent pas.
     */
    fun hint(values: IntArray, notes: IntArray, solution: Grid, uniqueness: Boolean = true, givens: Grid? = null): Hint? {
        val wrong = (0 until 81).firstOrNull { values[it] != 0 && values[it] != solution[it] }
        if (wrong != null) {
            return Hint(Hint.Kind.MISTAKE, wrong, solution[wrong], null, null,
                Sudoku.units[18 + Sudoku.box(wrong)].toList(), listOf(wrong))
        }
        if (values.none { it == 0 }) return null
        val noted = (0 until 81).firstOrNull { values[it] == 0 && notes[it] != 0 && notes[it] and Sudoku.bit(solution[it]) == 0 }
        if (noted != null) {
            return Hint(Hint.Kind.NOTE_MISTAKE, noted, solution[noted], null, null,
                Sudoku.units[18 + Sudoku.box(noted)].toList(), listOf(noted))
        }

        val solver = CoachSolver(values, givens, uniqueness)
        var supporting: Tactic? = null
        while (true) {
            val step = solver.nextStep() ?: break
            val p = step.placements.firstOrNull()
            if (p != null) {
                // Une seule unité en jeu : c'est elle qu'on montre. Sinon, le bloc de la case.
                val region = Sudoku.units[step.overview.units.singleOrNull() ?: (18 + Sudoku.box(p.cell))].toList()
                return Hint(Hint.Kind.PLACEMENT, p.cell, p.digit, step.tactic, supporting, region, step.overview.cells)
            }
            supporting = if (supporting == null || step.tactic > supporting) step.tactic else supporting
            solver.apply(step)
        }
        val cell = solver.mostConstrainedCell()
        return Hint(Hint.Kind.REVELATION, cell, solution[cell], null, null,
            Sudoku.units[18 + Sudoku.box(cell)].toList(), listOf(cell))
    }
}

/** Analyse en direct d'une grille en cours de création (PuzzleAnalysis.swift). */
data class PuzzleAnalysis(val clueCount: Int, val status: Status) {
    sealed interface Status {
        data class Conflict(val cells: List<Int>) : Status
        data object NoSolution : Status
        data class MultipleSolutions(val suggestion: Placement) : Status
        data class Unique(val level: Level, val hardest: Technique?, val solution: Grid) : Status
        data object Undetermined : Status
    }

    val isPlayable: Boolean get() = status is Status.Unique

    companion object {
        fun analyze(grid: Grid): PuzzleAnalysis {
            val clues = grid.clueCount
            val conflicts = sortedSetOf<Int>()
            for (unit in Sudoku.units) for (a in unit) {
                if (grid[a] == 0) continue
                for (b in unit) if (b != a && grid[b] == grid[a]) conflicts.add(a)
            }
            if (conflicts.isNotEmpty()) return PuzzleAnalysis(clues, Status.Conflict(conflicts.toList()))
            val sols = Solver.solutions(grid, 2) ?: return PuzzleAnalysis(clues, Status.Undetermined)
            return when (sols.size) {
                0 -> PuzzleAnalysis(clues, Status.NoSolution)
                1 -> {
                    val (solved, hardest) = LogicalSolver(grid).solve()
                    val level = if (solved) hardest?.level ?: Level.FACILE else Level.LEGENDE
                    PuzzleAnalysis(clues, Status.Unique(level, if (solved) hardest else null, sols[0]))
                }
                else -> {
                    val i = (0 until 81).first { sols[0][it] != sols[1][it] }
                    PuzzleAnalysis(clues, Status.MultipleSolutions(Placement(i, sols[0][i])))
                }
            }
        }

        /**
         * Chiffres superflus d'une grille valide : chacun peut être retiré seul sans que la solution cesse d'être unique.
         * Une grille sans chiffre superflu est « minimale », ce que recherchent les créateurs de grilles.
         */
        fun redundantClues(grid: Grid): List<Int> = (0 until 81).filter { i ->
            if (grid[i] == 0) return@filter false
            val g = Grid(grid.cells.copyOf())
            g[i] = 0
            Solver.solutions(g, 2)?.size == 1
        }

        /**
         * Complète une grille à plusieurs solutions en ajoutant les chiffres suggérés jusqu'à ce qu'il n'en reste qu'une.
         * `null` si la grille est en conflit, impossible ou trop vide pour conclure.
         */
        fun completed(grid: Grid): Grid? {
            val g = Grid(grid.cells.copyOf())
            while (true) {
                when (val s = analyze(g).status) {
                    is Status.Unique -> return g
                    is Status.MultipleSolutions -> g[s.suggestion.cell] = s.suggestion.digit
                    else -> return null
                }
            }
        }

        /** Le motif des chiffres est-il symétrique par demi-tour (la symétrie classique des grilles publiées) ? */
        fun isSymmetric(grid: Grid): Boolean = (0 until 81).all { (grid[it] == 0) == (grid[80 - it] == 0) }

        /** La grille écrite dans ce code (`C` ou `B`) peut-elle être jouée (solution unique) ? */
        fun isPlayable(code: PuzzleCode): Boolean = code.grid?.let { analyze(it).isPlayable } ?: true
    }
}
