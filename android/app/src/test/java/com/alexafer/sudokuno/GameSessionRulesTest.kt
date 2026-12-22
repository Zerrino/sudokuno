package com.alexafer.sudokuno

import com.alexafer.sudokuno.kit.Hint
import com.alexafer.sudokuno.kit.PuzzleCode
import com.alexafer.sudokuno.kit.PuzzleFactory
import com.alexafer.sudokuno.model.GameMode
import com.alexafer.sudokuno.model.GameSession
import com.alexafer.sudokuno.model.Move
import com.alexafer.sudokuno.model.SavedGame
import com.alexafer.sudokuno.model.Settings
import kotlinx.serialization.json.Json
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Règles de partie décidées le 21/12/2026 (audit 04-ux-ui) : I4 (effacer la case de l'indice ferme le bandeau), I5 (indice
 * gratuit quand l'erreur est déjà en rouge), C11 (une seule erreur par case tant qu'elle n'a pas reçu son chiffre juste).
 * Mêmes cas que `GameplayRulesSessionTests` (iOS).
 */
class GameSessionRulesTest {
    private val settings: Settings = TestSupport.settings(TestContext(TestSupport.tempDir("rules")))
    private val puzzle = PuzzleFactory.make(PuzzleCode.parse("SKN1-M-0000-0000-00C1-SS")!!)
    private val empties = (0 until 81).filter { puzzle.givens[it] == 0 }
    private val cell = empties[0]
    private val other = empties[1]
    private val json = Json { ignoreUnknownKeys = true; encodeDefaults = true; allowStructuredMapKeys = true }

    private fun session(strict: Boolean = false, saved: SavedGame? = null) =
        GameSession(puzzle, GameMode.LevelGame, settings, strict = strict, saved = saved)
    private fun wrong(i: Int, k: Int = 1) = (puzzle.solution[i] + k - 1) % 9 + 1
    private fun GameSession.put(i: Int, d: Int) { select(i); input(d) }
    private fun GameSession.wrongMoves() = snapshot().moves!!.mapNotNull { Move.unpack(it) }
        .count { it.kind == Move.Kind.PLAYER && it.digit != 0 && it.digit != puzzle.solution[it.cell] }

    // MARK: I4

    @Test fun erasingTheHintedCellClosesTheHint() {
        val s = session()
        s.put(cell, wrong(cell))
        s.advanceHint()
        assertEquals(Hint.Kind.MISTAKE, s.activeHint?.kind)
        assertEquals(cell, s.activeHint?.cell)
        // Effacer une autre case ne change rien.
        s.put(other, puzzle.solution[other])
        s.select(other); s.erase()
        assertNotNull(s.activeHint)
        s.select(cell); s.erase()
        assertNull("le bandeau d'indice se ferme", s.activeHint)
        assertEquals(0, s.hintStage)
    }

    @Test fun erasingTheNotesOfTheHintedCellClosesTheHint() {
        val s = session()
        s.select(cell); s.notesMode = true; s.input(wrong(cell)); s.notesMode = false
        s.advanceHint()
        assertEquals(Hint.Kind.NOTE_MISTAKE, s.activeHint?.kind)
        s.erase()
        assertNull(s.activeHint)
    }

    // MARK: I5

    @Test fun hintOnAVisibleMistakeIsFree() {
        settings.showMistakes = true
        val s = session()
        s.put(cell, wrong(cell))
        s.advanceHint()
        assertEquals(Hint.Kind.MISTAKE, s.activeHint?.kind)
        assertEquals(0, s.hintsUsed)
        assertEquals(GameSession.MAX_HINTS, s.hintsRemaining)
        s.advanceHint(); s.advanceHint()
        assertNull(s.activeHint)
        assertEquals(0, s.values[cell])
        assertEquals(0, s.hintsUsed)
        assertEquals(0, s.snapshot().hintsUsed)
        // Le réglage « Indices » s'applique encore : l'indice gratuit ne l'a pas figé.
        settings.hintsEnabled = false
        assertFalse(s.hintsAvailable)
        assertFalse(s.hintsEnabled)
    }

    @Test fun hintOnAHiddenMistakeCounts() {
        settings.showMistakes = false
        val s = session()
        s.put(cell, wrong(cell))
        s.advanceHint()
        assertEquals(Hint.Kind.MISTAKE, s.activeHint?.kind)
        assertEquals(1, s.hintsUsed)
    }

    @Test fun hintInValidationModeCounts() {
        settings.showMistakes = true
        val s = session(strict = true)
        s.put(cell, wrong(cell))
        s.advanceHint()
        assertEquals(Hint.Kind.MISTAKE, s.activeHint?.kind)
        assertEquals("mode validation : l'indice qui révèle une erreur reste décompté", 1, s.hintsUsed)
    }

    @Test fun wrongNoteAndPlacementHintsStillCount() {
        settings.showMistakes = true
        val s = session()
        s.select(cell); s.notesMode = true; s.input(wrong(cell)); s.notesMode = false
        s.advanceHint()
        assertEquals(Hint.Kind.NOTE_MISTAKE, s.activeHint?.kind)
        assertEquals(1, s.hintsUsed)
        s.advanceHint(); s.advanceHint()
        s.advanceHint()
        assertEquals(Hint.Kind.PLACEMENT, s.activeHint?.kind)
        assertEquals(2, s.hintsUsed)
    }

    // MARK: C11

    @Test fun repeatedMistakesInOneCellCountOnce() {
        val s = session() // Moyen : 3 erreurs tolérées
        for (k in 1..2) s.put(cell, wrong(cell, k))
        s.select(cell); s.erase()
        for (k in 3..4) s.put(cell, wrong(cell, k))
        assertEquals(1, s.mistakes)
        assertFalse("4 chiffres faux dans la même case ne font pas perdre la partie", s.isFailed)
        assertEquals("le journal garde tous les coups", 4, s.wrongMoves())
        // Le bon chiffre résout la case ; un chiffre faux par-dessus est une nouvelle erreur.
        s.put(cell, puzzle.solution[cell])
        assertEquals(1, s.mistakes)
        s.put(cell, wrong(cell))
        assertEquals(2, s.mistakes)
        s.put(cell, wrong(cell, 2))
        assertEquals(2, s.mistakes)
        // Chaque case compte : deux autres cases fausses dépassent la limite (3).
        s.put(other, wrong(other))
        assertEquals(3, s.mistakes)
        assertFalse(s.isFailed)
        s.put(empties[2], wrong(empties[2]))
        assertEquals(4, s.mistakes)
        assertTrue(s.isFailed)
    }

    @Test fun validationCountsOneMistakePerWrongCell() {
        val s = session(strict = true)
        for (k in 1..3) s.put(cell, wrong(cell, k))
        s.put(other, wrong(other))
        assertEquals("rien n'est compté avant validate()", 0, s.mistakes)
        for (i in empties.drop(2)) s.put(i, puzzle.solution[i])
        assertTrue(s.canValidate)
        s.validate()
        assertTrue(s.isFailed)
        assertEquals(2, s.mistakes)
        // Grille ratée continuée : une case déjà comptée ne l'est pas de nouveau.
        s.continueAfterFailure()
        s.put(cell, wrong(cell, 4))
        assertEquals(2, s.mistakes)
        s.put(empties[2], wrong(empties[2]))
        assertEquals(3, s.mistakes)
    }

    @Test fun savedGameKeepsCountedCells() {
        val s = session()
        s.put(cell, wrong(cell))
        val saved = json.decodeFromString(SavedGame.serializer(), json.encodeToString(SavedGame.serializer(), s.snapshot()))
        assertEquals(listOf(cell), saved.mistakeCells)
        val resumed = session(saved = saved)
        resumed.put(cell, wrong(cell, 2))
        resumed.select(cell); resumed.erase()
        resumed.put(cell, wrong(cell, 3))
        assertEquals(1, resumed.mistakes)
    }

    /** Sauvegarde de la 1.0.16 : sans `mistakeCells`, chaque chiffre faux était compté. */
    @Test fun oldSaveIsReadWithTheNewRule() {
        val s = session()
        for (k in 1..3) s.put(cell, wrong(cell, k))
        val raw = json.parseToJsonElement(json.encodeToString(SavedGame.serializer(), s.snapshot().copy(mistakes = 3)))
        val old = kotlinx.serialization.json.JsonObject(raw as Map<String, kotlinx.serialization.json.JsonElement> - "mistakeCells")
        val saved = json.decodeFromString(SavedGame.serializer(), old.toString())
        assertNull(saved.mistakeCells)
        val resumed = session(saved = saved)
        assertEquals("ramené à la règle : une erreur par case", 1, resumed.mistakes)
        resumed.put(cell, wrong(cell, 4))
        assertEquals(1, resumed.mistakes)
        resumed.put(other, wrong(other))
        assertEquals(2, resumed.mistakes)
        // Sans journal : les chiffres faux de la grille sont déjà comptés, le compteur est gardé.
        val noLog = session(saved = saved.copy(moves = null))
        assertEquals(3, noLog.mistakes)
        noLog.put(cell, wrong(cell, 5))
        assertEquals(3, noLog.mistakes)
    }

    @Test fun real1016StateStillLoadsAndPlays() {
        val root = json.parseToJsonElement(TestSupport.resource("state-1.0.16-android.json")) as Map<*, *>
        val games = root["saved"] as Map<*, *>
        assertTrue(games.isNotEmpty())
        for (g in games.values) {
            val saved = json.decodeFromString(SavedGame.serializer(), g.toString())
            assertNull(saved.mistakeCells)
            val s = GameSession.fromSaved(saved, settings)
            assertEquals(saved.mistakes, s.mistakes)
            assertNotNull(s.snapshot().mistakeCells)
        }
    }
}
