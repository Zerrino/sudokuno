package com.alexafer.sudokuno.kit

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import com.alexafer.sudokuno.kit.coach.CoachSolver
import com.alexafer.sudokuno.kit.coach.Tactic
import org.junit.Assert.assertTrue
import org.junit.Test

/** Indice « note fausse » : contrat commun avec HintEngine.swift. */
class NoteHintTest {
    private val puzzle = PuzzleFactory.make(PuzzleCode.parse("SKN1-M-0000-0000-00C1-SS")!!)
    private val l2c7 = 9 + 6

    /** Candidats d'une case d'après les chiffres posés dans sa ligne, sa colonne et son bloc. */
    private fun candidates(values: IntArray, i: Int): Int {
        var used = 0
        for (p in Sudoku.peers[i]) if (values[p] != 0) used = used or Sudoku.bit(values[p])
        return used.inv() and Sudoku.ALL_DIGITS
    }

    @Test fun firstHintIsTheSimplestStep() {
        val values = puzzle.givens.cells.copyOf()
        val h = HintEngine.hint(values, puzzle.solution)!!
        assertEquals(Hint.Kind.PLACEMENT, h.kind)
        assertEquals(CoachSolver(puzzle.givens).nextStep()!!.tactic, h.technique)
        assertEquals(puzzle.solution[h.cell], h.digit)
        assertTrue(h.cell in h.region && h.cell in h.focus)
        // La nouvelle fonction, notes vides : même indice.
        assertEquals(h, HintEngine.hint(values, IntArray(81), puzzle.solution))
    }

    /** Tous les indices d'une grille à chaînes, dans l'ordre : même suite que sur iOS (HintNoteTests.swift). */
    @Test fun hintSequenceMatchesSwift() {
        val grid = Grid.parse("9..31..8.....7...586.5.4..16.......2...84....3....7.....1...2...8....37..9.....18")!!
        val solution = Solver.solutions(grid, 2)!!.single()
        val values = grid.cells.copyOf()
        val out = StringBuilder()
        var count = 0
        while (true) {
            val h = HintEngine.hint(values, solution) ?: break
            assertEquals(solution[h.cell], h.digit)
            out.append("${h.cell}=${h.digit}:${h.technique?.id}:${h.supportingTechnique?.id ?: "-"}:${h.region[0]}.${h.region[8]};")
            values[h.cell] = h.digit
            count++
        }
        var fnv = -0x340d631b7bdddcdbL
        for (b in out.toString().toByteArray()) fnv = (fnv xor (b.toLong() and 0xff)) * 0x100000001b3L
        assertEquals("56-51a506e18357e3cc", "$count-" + java.lang.Long.toUnsignedString(fnv, 16).padStart(16, '0'))
    }

    /** Les techniques des indices successifs, selon que le moteur reçoit ou non les chiffres de départ. */
    private fun hintTactics(grid: Grid, givens: Grid?): Set<Tactic> {
        val solution = Solver.solutions(grid, 2)!!.single()
        val values = grid.cells.copyOf()
        val out = HashSet<Tactic>()
        while (true) {
            val h = HintEngine.hint(values, solution, givens = givens) ?: return out
            assertEquals(solution[h.cell], h.digit)
            out.addAll(listOfNotNull(h.technique, h.supportingTechnique))
            values[h.cell] = h.digit
        }
    }

    /** Une technique qui part des chiffres de départ ne sort que si l'indice les reçoit. */
    @Test fun hintsUseTheGivens() {
        val grid = Grid.parse("51.64......95.3.4..3.........1....3..2......43.71...56...7.1.9..8..2.3..1..3....5")!!
        val startOnly = setOf(Tactic.CLUE_COVER, Tactic.GURTH_SYMMETRY, Tactic.ANTI_GURTH, Tactic.REVERSE_BUG, Tactic.REVERSE_BUG_LITE)
        assertTrue(hintTactics(grid, grid).any { it in startOnly })
        assertTrue(hintTactics(grid, null).none { it in startOnly })
    }

    /** Même règle avec le rectangle évitable. */
    @Test fun avoidableRectangleNeedsTheGivens() {
        val grid = Grid.parse("2..459.7..9.21.....6.......7.....8...5...4..6.2.....5.......9.1..832......59...2.")!!
        assertTrue(Tactic.AVOIDABLE_RECTANGLE in hintTactics(grid, grid))
        assertTrue(Tactic.AVOIDABLE_RECTANGLE !in hintTactics(grid, null))
    }

    @Test fun noteWithoutTheSolutionDigitIsANoteMistake() {
        val values = puzzle.givens.cells.copyOf()
        val notes = IntArray(81)
        // Toutes les cases vides annotées avec leurs candidats : rien de faux, l'indice reste le placement.
        for (i in 0 until 81) if (values[i] == 0) notes[i] = candidates(values, i)
        assertEquals(Hint.Kind.PLACEMENT, HintEngine.hint(values, notes, puzzle.solution)!!.kind)

        // Singleton nu : d'après les chiffres posés, L2C7 n'a que le 2 comme candidat.
        assertEquals(Sudoku.bit(2), notes[l2c7])
        // Le joueur a noté tous les chiffres, puis effacé le 2 : la note est fausse.
        notes[l2c7] = Sudoku.ALL_DIGITS and Sudoku.bit(2).inv()
        val h = HintEngine.hint(values, notes, puzzle.solution)!!
        assertEquals(Hint.Kind.NOTE_MISTAKE, h.kind)
        assertEquals(l2c7, h.cell)
        assertEquals(2, h.digit)
        assertNull(h.technique)
        assertNull(h.supportingTechnique)
        assertEquals(Sudoku.units[18 + Sudoku.box(l2c7)].toList(), h.region)
        assertEquals(listOf(l2c7), h.focus)
    }

    @Test fun priorityMistakeThenFirstNoteMistakeThenPlacement() {
        val values = puzzle.givens.cells.copyOf()
        val notes = IntArray(81)
        val empties = (0 until 81).filter { values[it] == 0 }
        // Deux cases aux notes fausses : la première dans l'ordre 0…80 l'emporte.
        val a = empties[3]; val b = empties[10]
        notes[b] = Sudoku.bit(puzzle.solution[b] % 9 + 1)
        notes[a] = Sudoku.bit(puzzle.solution[a] % 9 + 1)
        assertEquals(a, HintEngine.hint(values, notes, puzzle.solution)!!.cell)
        // Une case vide sans note n'est jamais une note fausse.
        notes[a] = 0
        assertEquals(b, HintEngine.hint(values, notes, puzzle.solution)!!.cell)
        // Un chiffre faux posé passe avant tout.
        val w = empties[20]
        values[w] = puzzle.solution[w] % 9 + 1
        val h = HintEngine.hint(values, notes, puzzle.solution)!!
        assertEquals(Hint.Kind.MISTAKE, h.kind)
        assertEquals(w, h.cell)
        // Notes d'une case remplie (juste) : ignorées.
        values[w] = puzzle.solution[w]
        notes[b] = 0
        notes[w] = Sudoku.bit(puzzle.solution[w] % 9 + 1)
        assertEquals(Hint.Kind.PLACEMENT, HintEngine.hint(values, notes, puzzle.solution)!!.kind)
    }
}
