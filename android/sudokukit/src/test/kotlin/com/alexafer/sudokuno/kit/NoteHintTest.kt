package com.alexafer.sudokuno.kit

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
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

    @Test fun firstHintIsNakedSingleInL2C7() {
        val values = puzzle.givens.cells.copyOf()
        val h = HintEngine.hint(values, puzzle.solution)!!
        assertEquals(Hint.Kind.PLACEMENT, h.kind)
        assertEquals(Technique.NAKED_SINGLE, h.technique)
        assertEquals(l2c7, h.cell)
        assertEquals(2, h.digit)
        // La nouvelle fonction, notes vides : même indice.
        assertEquals(h, HintEngine.hint(values, IntArray(81), puzzle.solution))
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
