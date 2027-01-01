package com.alexafer.sudokuno.kit.coach

import com.alexafer.sudokuno.kit.Grid
import com.alexafer.sudokuno.kit.Sudoku
import com.alexafer.sudokuno.kit.popcount

/**
 * Le déroulé d'une grille tel que le Coach le joue, réduit à ce qui fait sa difficulté : les tours de chiffres
 * faciles et les passages difficiles entre eux. Lecture seule : n'influence ni les codes, ni `Grader`, ni le score.
 * Traduction de PuzzleProfile.swift.
 */
class PuzzleProfile internal constructor(
    val givens: Int,
    val rounds: List<Round>,
    val passages: List<Passage>,
    /** Chiffres que le Coach n'a pas su déduire (jamais vu à ce jour). */
    val reveals: Int,
) {
    /** Un tour : tous les chiffres qu'on peut poser d'un coup avec le genre de singleton le plus simple présent. */
    class Round(
        val kind: Kind,
        /** Chiffres posés à ce tour. */
        val placed: Int,
        /** Tous les chiffres trouvables à ce moment-là, tous genres de singletons confondus. */
        val options: Int,
        /** Cases vides au début du tour. */
        val empty: Int,
    ) {
        enum class Kind { BOX, LINE, NAKED }
    }

    /** Un passage difficile : plus aucun chiffre évident, jusqu'au prochain chiffre trouvé. */
    class Passage(
        val tactics: List<Tactic>,
        /** Temps d'explication, tous coups du passage. */
        val beats: Int,
        val empty: Int,
    ) {
        val hardest: Tactic get() = tactics.max()
    }

    val hardest: Tactic? get() = passages.maxOfOrNull { it.hardest }

    /** Une case qu'on peut remplir tout de suite, avec la façon la plus simple de la trouver. */
    internal class Single(val cell: Int, val digit: Int, val kind: Round.Kind)

    companion object {
        /** `solution` : la seule solution de `puzzle`. Sans les techniques d'unicité : la grille doit se résoudre sans elles. */
        fun of(puzzle: Grid, solution: Grid): PuzzleProfile {
            val canon = PuzzleCanon.canonical(puzzle, solution)
            return asPresented(canon.puzzle, canon.solution)
        }

        /** Sans passer par la forme canonique : pour mesurer ce que la présentation change. */
        fun asPresented(grid: Grid, solution: Grid): PuzzleProfile {
            val solver = CoachSolver(grid, uniqueness = false)
            val rounds = ArrayList<Round>()
            val passages = ArrayList<Passage>()
            var tactics = ArrayList<Tactic>()
            var beats = 0
            var passageEmpty = 0
            var reveals = 0
            while (!solver.isSolved) {
                val empty = solver.values.count { it == 0 }
                val found = singles(solver)
                if (found.isNotEmpty()) {
                    if (tactics.isNotEmpty()) {
                        passages.add(Passage(tactics, beats, passageEmpty))
                        tactics = ArrayList()
                        beats = 0
                    }
                    val kind = found.minOf { it.kind }
                    val now = found.filter { it.kind == kind }
                    rounds.add(Round(kind, placed = now.size, options = found.size, empty = empty))
                    for (f in now) solver.place(f.cell, f.digit)
                    continue
                }
                val step = solver.nextStep(solution = solution)
                if (step != null) {
                    if (tactics.isEmpty()) passageEmpty = empty
                    tactics.add(step.tactic)
                    beats += step.beats.size
                    solver.apply(step)
                } else {
                    val cell = solver.mostConstrainedCell()
                    reveals++
                    solver.place(cell, solution[cell])
                }
            }
            // Un passage qui pose lui-même le dernier chiffre.
            if (tactics.isNotEmpty()) passages.add(Passage(tactics, beats, passageEmpty))
            return PuzzleProfile(grid.clueCount, rounds, passages, reveals)
        }

        /** Nombre de cases qu'on peut remplir tout de suite avec un singleton. */
        fun singleCount(s: CoachSolver): Int = singles(s).size

        /** Chaque case qu'on peut remplir tout de suite, dans l'ordre des cases, avec la façon la plus simple de la trouver. */
        internal fun singles(s: CoachSolver): List<Single> {
            val kinds = arrayOfNulls<Round.Kind>(81)
            val digits = IntArray(81)
            fun note(cell: Int, mask: Int, kind: Round.Kind) {
                val k = kinds[cell]
                if (k != null && k <= kind) return
                kinds[cell] = kind
                digits[cell] = Integer.numberOfTrailingZeros(mask) + 1
            }
            for (u in 0 until 27) {
                var once = 0
                var twice = 0
                var empty = 0
                for (c in Sudoku.units[u]) {
                    if (s.values[c] != 0) continue
                    twice = twice or (once and s.candidates[c])
                    once = once or s.candidates[c]
                    empty++
                }
                once = once and twice.inv()
                if (once == 0) continue
                for (c in Sudoku.units[u]) {
                    if (s.values[c] != 0) continue
                    val m = s.candidates[c] and once
                    // Dernière case libre d'une unité : aussi simple qu'une recherche dans un bloc.
                    if (popcount(m) == 1) note(c, m, if (u >= 18 || empty == 1) Round.Kind.BOX else Round.Kind.LINE)
                }
            }
            for (c in 0 until 81) if (s.values[c] == 0 && popcount(s.candidates[c]) == 1) note(c, s.candidates[c], Round.Kind.NAKED)
            return (0 until 81).mapNotNull { c -> kinds[c]?.let { Single(c, digits[c], it) } }
        }
    }
}
