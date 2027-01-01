package com.alexafer.sudokuno.kit

import com.alexafer.sudokuno.kit.coach.CoachBoard
import com.alexafer.sudokuno.kit.coach.CoachSolver
import com.alexafer.sudokuno.kit.coach.Tactic
import com.alexafer.sudokuno.kit.coach.guardianResult
import com.alexafer.sudokuno.kit.coach.openRectangles
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** Règles des gardiens, essayées sur le motif impossible le plus fréquent : le rectangle unique (GuardiansTests.swift). */
class GuardiansTest {
    @Test fun conclusionsAreTrueOnRealGrids() {
        val rng = SeededRandom(4242uL)
        val hits = IntArray(5)
        repeat(150) {
            val (puzzle, solution) = Generator.minimalPuzzle(rng)
            val solver = CoachSolver(puzzle)
            while (!solver.isSolved) {
                val step = solver.nextStep(limit = Tactic.AIC) ?: break
                if (!step.tactic.isPlacement) {
                    val board = CoachBoard(solver)
                    for (r in board.openRectangles()) for (t in 1..4) {
                        val g = board.guardianResult(r.cells, Sudoku.bit(r.a) or Sudoku.bit(r.b), t..t) ?: continue
                        hits[t]++
                        assertTrue(g.type == t && g.eliminations.isNotEmpty())
                        for (e in g.eliminations) {
                            assertTrue("type $t, ${puzzle.string}", solution[e.cell] != e.digit && solver.candidates[e.cell] and Sudoku.bit(e.digit) != 0)
                        }
                    }
                }
                solver.apply(step)
            }
        }
        assertEquals("sorties par type : ${hits.drop(1)}", 0, hits.drop(1).count { it == 0 })
    }

    /** Sans gardien, le motif serait complet : rien à conclure ici, la grille est fausse. */
    @Test fun noGuardianNoConclusion() {
        assertNull(CoachBoard(CoachSolver(Grid())).guardianResult(listOf(0, 1), Sudoku.ALL_DIGITS))
    }
}
