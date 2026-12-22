package com.alexafer.sudokuno

import com.alexafer.sudokuno.kit.Hint
import com.alexafer.sudokuno.kit.Legends
import com.alexafer.sudokuno.kit.Level
import com.alexafer.sudokuno.kit.PuzzleCode
import com.alexafer.sudokuno.kit.Sudoku
import com.alexafer.sudokuno.model.Challenge
import com.alexafer.sudokuno.model.GameMode
import com.alexafer.sudokuno.model.GameSession
import com.alexafer.sudokuno.model.LinkProblem
import com.alexafer.sudokuno.model.Move
import com.alexafer.sudokuno.ui.ShareContent
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Lien vers une partie en cours, défi d'une grille du jour, parties commencées, indices en Légende, indice de note
 * (AppModelLinkTests.swift).
 */
class AppModelLinkTest {
    private val m = PuzzleCode.parse("SKN1-M-0000-0003-NQK8-NE")!!
    private val dir = TestSupport.tempDir("links")

    private fun started(model: com.alexafer.sudokuno.model.AppModel, level: Level) = model.state.stats[level.ordinal]?.started ?: 0

    /** Joue quelques coups : un chiffre juste, un faux, des notes, du temps. */
    private fun play(s: GameSession) {
        val empties = (0 until 81).filter { s.values[it] == 0 }
        s.select(empties[0]); s.input(s.puzzle.solution[empties[0]])
        s.select(empties[1]); s.input(s.puzzle.solution[empties[1]] % 9 + 1)
        s.notesMode = true
        s.select(empties[2]); s.input(1); s.input(4)
        s.notesMode = false
        repeat(7) { s.tick() }
    }

    /** Problème 3 : un lien vers une grille en cours avec un autre défi (ou sans défi) reprend la partie telle quelle. */
    @Test fun linkToGameInProgressKeepsTheGame() = runBlocking {
        val model = TestSupport.model(dir)
        val first = model.sharedGame(m, Challenge(300, 0))
        play(first)
        model.save(first)
        assertEquals(1, first.mistakes)

        val other = model.sharedGame(m, Challenge(999, 3))
        assertEquals("les cases restent", first.values.toList(), other.values.toList())
        assertEquals("les notes restent", first.notes.toList(), other.notes.toList())
        assertEquals("le temps reste", 7, other.elapsed)
        assertEquals("un lien n'efface pas les erreurs", 1, other.mistakes)
        assertEquals("le défi reçu remplace l'ancien", Challenge(999, 3), other.challenge)
        assertEquals(GameMode.Shared(Challenge(999, 3)), model.state.saved[m.string]?.mode)

        val noChallenge = model.sharedGame(m, null)
        assertEquals(first.values.toList(), noChallenge.values.toList())
        assertEquals(1, noChallenge.mistakes)
        assertEquals("sans défi dans le lien, on garde celui de la sauvegarde", Challenge(999, 3), noChallenge.challenge)

        // Après relance de l'app : même chose depuis le fichier.
        val again = TestSupport.model(dir).sharedGame(m, null)
        assertEquals(first.values.toList(), again.values.toList())
        assertEquals(1, again.mistakes)
        assertEquals(Challenge(999, 3), again.challenge)
    }

    /** Problème 4 : un lien du jour avec défi ouvre la grille du jour ET le défi, sans toucher à la série ni aux résultats. */
    @Test fun dailyLinkKeepsTheChallenge() = runBlocking {
        val model = TestSupport.model(dir)
        // Lundi de cette semaine (Facile, rapide à générer) : aujourd'hui ou un jour passé.
        val day = model.today.adding(-model.today.weekday)
        val challenge = Challenge(402, 1)
        val session = model.sharedGame(PuzzleCode.Daily(day), challenge)
        assertEquals(GameMode.Daily, session.mode)
        assertEquals(challenge, session.challenge)
        play(session)
        model.save(session)
        assertEquals(challenge, model.state.saved[PuzzleCode.Daily(day).string]?.challenge)
        assertNull(model.dailyResult(day))
        assertEquals(0, model.state.streak.current)
        assertEquals("pas de partie commencée pour la grille du jour", 0, started(model, Level.FACILE))

        // Rouvert depuis l'accueil (sans lien) : le défi reste affiché ; un autre lien le remplace.
        val resumed = model.dailyGame(day)
        assertEquals(challenge, resumed.challenge)
        assertEquals(session.values.toList(), resumed.values.toList())
        val replaced = model.sharedGame(PuzzleCode.Daily(day), Challenge(500, 0))
        assertEquals(Challenge(500, 0), replaced.challenge)
        assertEquals(session.mistakes, replaced.mistakes)
        assertEquals(GameMode.Daily, replaced.mode)
    }

    /** Problème 11 : ouvrir un lien sans jouer ne compte pas une partie commencée ; le premier chiffre posé la compte, une fois. */
    @Test fun startCountedAtFirstDigit() = runBlocking {
        val model = TestSupport.model(dir)
        val s = model.sharedGame(m, Challenge(300, 0))
        model.save(s) // fermeture de la partie sans jouer
        assertEquals(0, started(model, Level.MOYEN))
        model.sharedGame(m, Challenge(400, 0))
        assertEquals(0, started(model, Level.MOYEN))
        // Des notes seules ne comptent pas.
        s.notesMode = true; s.select((0 until 81).first { s.values[it] == 0 }); s.input(3); s.notesMode = false
        assertEquals(0, started(model, Level.MOYEN))

        // Rouverte plus tard (après relance), puis jouée : comptée une fois.
        val reloaded = TestSupport.model(dir)
        val again = reloaded.sharedGame(m, null)
        val empty = (0 until 81).first { again.values[it] == 0 }
        again.select(empty); again.input(again.puzzle.solution[empty])
        assertEquals(1, started(reloaded, Level.MOYEN))
        val next = (0 until 81).first { again.values[it] == 0 }
        again.select(next); again.input(again.puzzle.solution[next])
        reloaded.sharedGame(m, Challenge(999, 0))
        assertEquals(1, started(TestSupport.model(dir), Level.MOYEN))
    }

    /** Un entraînement (grille déjà dans l'historique) ne compte jamais comme commencé. */
    @Test fun practiceNeverCountsAStart() = runBlocking {
        val model = TestSupport.model(dir)
        val s = model.sharedGame(m, null)
        model.abandon(s)
        val practice = model.sharedGame(m, null)
        assertTrue(practice.practice)
        assertFalse(practice.startPending)
        val empty = (0 until 81).first { practice.values[it] == 0 }
        practice.select(empty); practice.input(practice.puzzle.solution[empty])
        assertEquals(0, started(model, Level.MOYEN))
    }

    /** Lien illisible, grille du jour à venir, grille sans solution unique : un message, jamais le silence. */
    @Test fun linkProblems() {
        val model = TestSupport.model(dir)
        assertEquals(LinkProblem.Invalid, model.problem(ShareContent.parseUrl("sudokuno://p/SKN1-D-0000-0003-NQK8-?t=402&h=1")))
        val tomorrow = model.today.adding(1)
        assertEquals(LinkProblem.FutureDaily(tomorrow), model.problem(ShareContent.parseUrl("sudokuno://p/${PuzzleCode.Daily(tomorrow).string}")))
        val multiple = PuzzleCode.Custom(com.alexafer.sudokuno.kit.Grid.parse("1" + "0".repeat(80))!!)
        assertEquals(LinkProblem.NotPlayable, model.problem(ShareContent.Link(multiple, null)))
        assertNull(model.problem(ShareContent.parseUrl("https://sudokuno.app/p/?c=${m.string}&t=300&h=0")))
        assertNull(model.problem(ShareContent.parseUrl("https://zerrino.github.io/sudokuno/p/?c=${m.string}&t=300&h=0")))
        // Hôte ou chemin inconnu : lien illisible, donc alerte.
        assertEquals(LinkProblem.Invalid, model.problem(ShareContent.parseUrl("https://example.com/p/?c=${m.string}")))
        assertEquals(LinkProblem.Invalid, model.problem(ShareContent.parseUrl("https://sudokuno.app/x/?c=${m.string}")))
        TestSupport.loadTranslations()
        assertTrue(LinkProblem.FutureDaily(tomorrow).message, LinkProblem.FutureDaily(tomorrow).message.contains("${tomorrow.date.year}"))
    }

    /** Point 8 : aucun indice au niveau Légende, quel que soit le réglage, même après « Continuer sans compter ». */
    @Test fun noHintsInLegend() = runBlocking {
        val model = TestSupport.model(dir)
        val s = model.newLegendGame(Legends.all.first())
        assertEquals(Level.LEGENDE, s.puzzle.level)
        assertTrue(s.strict)
        assertFalse(s.hintsAvailable)
        assertEquals(0, s.hintsRemaining)
        assertFalse("Légende : « sans aide »", s.hintsEnabled)
        s.advanceHint()
        assertNull(s.activeHint)
        assertEquals(0, s.hintsUsed)

        // Grille pleine avec une erreur, validée : ratée, puis continuée sans compter : toujours pas d'indice.
        val empties = (0 until 81).filter { s.values[it] == 0 }
        empties.forEachIndexed { k, i -> s.select(i); s.input(if (k == 0) s.puzzle.solution[i] % 9 + 1 else s.puzzle.solution[i]) }
        s.validate()
        assertTrue(s.isFailed)
        s.continueAfterFailure()
        assertFalse(s.hintsAvailable)
        s.advanceHint()
        assertEquals(0, s.hintsUsed)

        // Légende reçue par lien, en entraînement : pas d'indice non plus.
        val practice = GameSession(s.puzzle, GameMode.Shared(null), model.settings, strict = true, practice = true)
        assertFalse(practice.hintsAvailable)

        // Ancienne sauvegarde de Légende qui avait utilisé des indices : le compte reste, plus aucun indice.
        val saved = GameSession(s.puzzle, GameMode.LevelGame, model.settings, strict = true).snapshot().copy(hintsUsed = 2)
        val old = GameSession(s.puzzle, GameMode.LevelGame, model.settings, strict = true, saved = saved)
        assertEquals(2, old.hintsUsed)
        assertTrue("le compte reste pour l'historique et le partage", old.hintsEnabled)
        assertFalse(old.hintsAvailable)
        old.advanceHint()
        assertEquals(2, old.hintsUsed)
    }

    /** Point 8 : hors Légende, les indices restent proposés, y compris en mode validation (Diabolique, Mode difficile). */
    @Test fun hintsStayOutsideLegend() = runBlocking {
        val model = TestSupport.model(dir)
        val z = model.generate(PuzzleCode.parse("SKN1-Z-0000-0003-NQK8-N4")!!)
        val diabolique = GameSession(z, GameMode.LevelGame, model.settings, strict = true)
        assertTrue(diabolique.hintsAvailable)
        diabolique.advanceHint()
        assertEquals(1, diabolique.hintsUsed)

        model.settings.hardMode = true
        val hard = model.sharedGame(PuzzleCode.parse("SKN1-F-0000-0003-NQK8-N7")!!, null, record = false)
        assertTrue(hard.strict)
        assertTrue(hard.hintsAvailable)
        model.settings.hintsEnabled = false
        assertFalse("le réglage compte", GameSession(z, GameMode.LevelGame, model.settings, strict = true).hintsAvailable)
    }

    /** Point 9 : indice « note fausse » en trois étapes ; il ajoute le bon chiffre aux notes, au journal, et coûte un indice. */
    @Test fun noteMistakeHintFixesTheNote() = runBlocking {
        val model = TestSupport.model(dir)
        val s = model.sharedGame(PuzzleCode.parse("SKN1-M-0000-0000-00C1-SS")!!, null, record = false)
        val cell = 9 + 6 // L2C7 : singleton nu, le 2
        s.notesMode = true
        s.select(cell)
        for (d in listOf(1, 5, 7)) s.input(d)
        s.notesMode = false
        s.advanceHint()
        val hint = s.activeHint!!
        assertEquals(Hint.Kind.NOTE_MISTAKE, hint.kind)
        assertEquals(cell, hint.cell)
        assertEquals(2, hint.digit)
        assertEquals(1, s.hintsUsed)
        assertEquals(1, s.hintStage)
        s.advanceHint()
        assertEquals(2, s.hintStage)
        s.advanceHint()
        assertNull(s.activeHint)
        assertEquals(Sudoku.bit(1) or Sudoku.bit(2) or Sudoku.bit(5) or Sudoku.bit(7), s.notes[cell])
        assertEquals(0, s.values[cell])
        // La note ajoutée est au journal (replay).
        val last = s.playback!!.moves.mapNotNull { Move.unpack(it) }.last()
        assertEquals(Move(cell, 2, Move.Kind.NOTE_ON, last.time), last)
        // Indice suivant : la note est juste, c'est le placement.
        s.advanceHint()
        assertEquals(Hint.Kind.PLACEMENT, s.activeHint!!.kind)
        assertEquals(2, s.hintsUsed)
    }
}
