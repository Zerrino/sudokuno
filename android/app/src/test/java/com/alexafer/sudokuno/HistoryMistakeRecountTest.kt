package com.alexafer.sudokuno

import com.alexafer.sudokuno.kit.Grid
import com.alexafer.sudokuno.kit.Level
import com.alexafer.sudokuno.kit.PuzzleCode
import com.alexafer.sudokuno.kit.PuzzleFactory
import com.alexafer.sudokuno.kit.Scoring
import com.alexafer.sudokuno.model.AppModel
import com.alexafer.sudokuno.model.GameMode
import com.alexafer.sudokuno.model.HistoryEntry
import com.alexafer.sudokuno.model.Move
import com.alexafer.sudokuno.model.Playback
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Historique recalculé au lancement quand `Scoring.version` change (`AppModel.rescored`), mêmes cas que
 * `HistoryRescoreTests.swift` : les erreurs deviennent min(enregistrées, `Scoring.countedMistakes`) quand le journal existe
 * (4 erreurs dans la même case → 1 ; mode validation 0 → 0 ; sans journal 4 → 4), le score est calculé avec cette valeur,
 * et une partie recalculée ne l'est plus une seconde fois.
 */
class HistoryMistakeRecountTest {
    private val code = PuzzleCode.parse("SKN1-M-0000-0003-NQK8-NE")!!
    private val puzzle = PuzzleFactory.make(code)
    private val level = puzzle.level
    private val empties = (0 until 81).filter { puzzle.givens[it] == 0 }

    private fun text(g: Grid) = (0 until 81).joinToString("") { if (g[it] == 0) "." else "${g[it]}" }

    /** Partie gagnée : quatre chiffres faux dans la même case (effacée entre deux), puis toute la grille juste. */
    private val playback: Playback = run {
        val first = empties[0]
        val wrong = (1..9).filter { it != puzzle.solution[first] }
        val moves = arrayListOf(
            Move(first, wrong[0], Move.Kind.PLAYER, 3), Move(first, 0, Move.Kind.PLAYER, 4),
            Move(first, wrong[1], Move.Kind.PLAYER, 5), Move(first, wrong[2], Move.Kind.PLAYER, 6),
            Move(first, 0, Move.Kind.PLAYER, 7), Move(first, wrong[3], Move.Kind.PLAYER, 8),
        )
        empties.forEachIndexed { k, cell -> moves.add(Move(cell, puzzle.solution[cell], Move.Kind.PLAYER, 10 + 6 * k)) }
        Playback(text(puzzle.givens), text(puzzle.solution), moves.map { it.packed })
    }

    private fun entry(mistakes: Int, playback: Playback?) = HistoryEntry(
        code = code.string, mode = GameMode.LevelGame, level = level.ordinal, seconds = 600, hints = 0,
        mistakes = mistakes, hintsEnabled = true, completedAt = 0L, playback = playback,
    )

    @Test fun oldEntryWithFourMistakesInOneCellIsRecountedToOne() {
        // Ancienne entrée (sans score de la version courante) : 4 erreurs, une par chiffre faux.
        val old = entry(4, playback)
        assertEquals(4, playback.decoded.count { playback.isMistake(it, playback.solutionGrid) })
        assertTrue(AppModel.needsRescore(old))

        val updated = AppModel.rescored(old)
        assertEquals("une seule erreur par case", 1, updated.mistakes)
        assertNotNull(updated.score)
        val score = updated.score!!
        assertTrue(score.isCurrent)
        val moves = playback.decoded.map { it.scored }
        val expected = Scoring.score(playback.givensGrid, playback.solutionGrid, level, moves, 1)
        assertEquals("score calculé avec l'erreur recomptée", expected.total, score.total)
        val perfect = Scoring.score(playback.givensGrid, playback.solutionGrid, level, moves, 0)
        assertEquals("−25 pour une seule erreur", maxOf(0, perfect.total - Scoring.MISTAKE_PENALTY), score.total)
        // Le replay affiche max(entry.mistakes, countedMistakes) : 1.
        assertEquals(1, maxOf(updated.mistakes, Scoring.countedMistakes(playback.solutionGrid, moves)))

        // Pas de second recalcul : la partie recalculée n'est plus « à recalculer ».
        assertFalse(AppModel.needsRescore(updated))
        assertEquals(updated, AppModel.rescored(updated).copy(score = updated.score))
    }

    @Test fun strictModeEntryStaysAtZero() {
        // Mode validation : les chiffres faux corrigés avant validate() ne comptaient pas (0 enregistré) : jamais gonflé.
        val strict = entry(0, playback)
        assertEquals(0, AppModel.recountedMistakes(strict))
        assertEquals(0, AppModel.rescored(strict).mistakes)
    }

    @Test fun withoutJournalTheStoredValueIsKept() {
        val noJournal = entry(4, null)
        assertEquals(4, AppModel.recountedMistakes(noJournal))
        assertEquals(4, AppModel.rescored(noJournal).mistakes)
        assertFalse("sans journal, rien à recalculer", AppModel.needsRescore(noJournal))
    }
}
