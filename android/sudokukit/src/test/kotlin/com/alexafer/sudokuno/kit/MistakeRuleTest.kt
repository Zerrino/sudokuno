package com.alexafer.sudokuno.kit

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** Score v4 : une case ne compte qu'une erreur tant qu'elle n'a pas reçu son chiffre juste (audit C11). Voir MistakeRuleTests.swift. */
class MistakeRuleTest {
    private val grid = Grid.parse(".1.9..5..6.3.58...89.41..36.59.214..1..3.58...82.497..56..8...4...56...1.37..2.5.")!!
    private val solution = Solver.solutions(grid, 2)!!.first()
    private fun wrong(cell: Int, k: Int) = (solution[cell] + k - 1) % 9 + 1

    @Test fun counterCountsOneMistakePerCellUntilSolved() {
        val cell = (0 until 81).first { grid[it] == 0 }
        val c = MistakeCounter(solution)
        assertTrue(c.record(cell, wrong(cell, 1)))
        assertFalse(c.record(cell, wrong(cell, 2)))
        assertFalse(c.record(cell, 0))
        assertFalse(c.record(cell, wrong(cell, 3)))
        assertFalse(c.record(cell, wrong(cell, 4)))
        assertEquals(1, c.count)
        assertEquals(listOf(cell), c.pendingCells)
        // Le bon chiffre résout la case ; un chiffre faux posé ensuite par-dessus est une nouvelle erreur.
        assertFalse(c.record(cell, solution[cell]))
        assertTrue(c.pendingCells.isEmpty())
        assertTrue(c.record(cell, wrong(cell, 5)))
        assertEquals(2, c.count)
        // Validation : une case déjà comptée ne l'est pas deux fois.
        assertFalse(c.markWrong(cell))
        val other = (0 until 81).last { grid[it] == 0 }
        assertTrue(c.markWrong(other))
        assertEquals(3, c.count)
        // Reprise d'une sauvegarde.
        val resumed = MistakeCounter(solution, c.count, c.pendingCells)
        assertEquals(c.count, resumed.count)
        assertEquals(c.pendingCells, resumed.pendingCells)
    }

    @Test fun scorePenalizesOneMistakePerCell() {
        val cell = (0 until 81).first { grid[it] == 0 }
        val moves = listOf(1, 2, 3, 4).map { ScoredMove(cell, wrong(cell, it), false) } +
            (0 until 81).filter { grid[it] == 0 }.map { ScoredMove(it, solution[it], false) }
        val tracker = ScoreTracker(grid, solution, Level.FACILE)
        for (m in moves) tracker.record(m)
        assertEquals(1, tracker.mistakes)
        assertEquals(1, Scoring.countedMistakes(solution, moves))
        val clean = Scoring.score(grid, solution, Level.FACILE, moves, 0).total
        val old = Scoring.score(grid, solution, Level.FACILE, moves, 4)
        assertEquals(clean - Scoring.MISTAKE_PENALTY, old.total)
        assertEquals(4, old.version)
        // Le replay garde tous les coups : chaque chiffre faux reste jugé « erreur ».
        assertEquals(4, Scoring.analyze(grid, solution, Level.FACILE, moves).count { it.judgement == MoveJudgement.Mistake })
    }
}
