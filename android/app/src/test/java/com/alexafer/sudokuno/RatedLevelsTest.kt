package com.alexafer.sudokuno

import com.alexafer.sudokuno.i18n.AppLanguage
import com.alexafer.sudokuno.i18n.L10n
import com.alexafer.sudokuno.kit.DayStamp
import com.alexafer.sudokuno.kit.Grader
import com.alexafer.sudokuno.kit.Grid
import com.alexafer.sudokuno.kit.Legends
import com.alexafer.sudokuno.kit.Level
import com.alexafer.sudokuno.kit.Puzzle
import com.alexafer.sudokuno.kit.PuzzleBank
import com.alexafer.sudokuno.kit.PuzzleCode
import com.alexafer.sudokuno.kit.PuzzleFactory
import com.alexafer.sudokuno.kit.Scoring
import com.alexafer.sudokuno.kit.coach.Tactic
import com.alexafer.sudokuno.model.AppModel
import com.alexafer.sudokuno.model.Challenge
import com.alexafer.sudokuno.model.CompletionSummary
import com.alexafer.sudokuno.model.GameMode
import com.alexafer.sudokuno.model.GameSession
import com.alexafer.sudokuno.model.GridRecord
import com.alexafer.sudokuno.model.HistoryEntry
import com.alexafer.sudokuno.model.LevelStats
import com.alexafer.sudokuno.model.LinkProblem
import com.alexafer.sudokuno.model.Move
import com.alexafer.sudokuno.model.PersistedState
import com.alexafer.sudokuno.model.Playback
import com.alexafer.sudokuno.model.RatedLevel
import com.alexafer.sudokuno.model.RatingText
import com.alexafer.sudokuno.model.Settings
import com.alexafer.sudokuno.model.StateStore
import com.alexafer.sudokuno.model.gridKey
import com.alexafer.sudokuno.model.gridLevel
import com.alexafer.sudokuno.model.label
import com.alexafer.sudokuno.model.searchLevel
import com.alexafer.sudokuno.services.LeaderboardId
import com.alexafer.sudokuno.ui.CodeCheck
import com.alexafer.sudokuno.ui.Router
import com.alexafer.sudokuno.ui.SandboxImport
import com.alexafer.sudokuno.ui.ShareContent
import kotlinx.coroutines.CoroutineDispatcher
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.delay
import kotlinx.coroutines.runBlocking
import kotlinx.serialization.json.Json
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertSame
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import java.io.File
import kotlin.coroutines.ContinuationInterceptor

/**
 * Niveaux notés : tirage dans la banque, codes `B` reçus, même grille en `C` et en `B`, note affichée, anciennes parties
 * (RatedLevelsTests.swift).
 */
class RatedLevelsTest {
    private val dir = TestSupport.tempDir("rated")
    private val main = File(dir, StateStore.STATE_FILE)
    private val json = Json { ignoreUnknownKeys = true; encodeDefaults = true; allowStructuredMapKeys = true }

    @Before fun french() = TestSupport.loadTranslations(AppLanguage.FR)

    // --- Outils ---

    private fun CoroutineScope.newModel(dir: File = this@RatedLevelsTest.dir, settings: Settings = TestSupport.settings(TestContext(dir))) =
        TestSupport.model(dir, settings, coroutineContext[ContinuationInterceptor] as CoroutineDispatcher)

    private fun fresh() = TestSupport.tempDir("rated")

    private suspend fun until(what: String, condition: () -> Boolean) {
        repeat(400) { if (condition()) return; delay(25) }
        throw AssertionError("délai dépassé : $what")
    }

    private fun bank(level: Level, seed: Int = 7): Puzzle = PuzzleBank.shared.draw(level, emptySet(), seed.toULong())!!.puzzle
    private fun tenths(code: PuzzleCode) = (code as PuzzleCode.Bank).tenths

    /** Une partie de niveau sur cette grille, comme si la banque venait de la donner. */
    private fun levelGame(p: Puzzle, m: AppModel): GameSession =
        m.resume(GameSession(p, GameMode.LevelGame, m.settings, strict = p.level.mistakeLimit == null, rating = p.rating).snapshot())

    private fun empties(s: GameSession) = (0 until 81).filter { s.values[it] == 0 }
    private fun put(s: GameSession, i: Int, d: Int) { s.select(i); s.input(d) }

    private fun finish(m: AppModel, s: GameSession): HistoryEntry {
        repeat(700) { s.tick() }
        for (i in 0 until 81) if (s.values[i] != s.puzzle.solution[i]) put(s, i, s.puzzle.solution[i])
        if (s.canValidate) s.validate()
        assertTrue(s.isComplete)
        m.complete(s)
        return m.state.history[0]
    }

    private fun title(e: HistoryEntry) = GameMode.title(e.mode, e.puzzleCode, e.levelValue, e.rating)
    private fun ids(m: AppModel, level: Level) = m.state.givenPuzzles.filter { PuzzleBank.level(it) == level }.toSet()
    private fun write(state: PersistedState) = main.writeText(json.encodeToString(PersistedState.serializer(), state))

    // --- 1. Tirage ---

    @Test fun newGamesComeFromTheBankWithoutRepeats() = runBlocking {
        val m = newModel()
        for (level in Level.generated) {
            val s = m.newLevelGame(level)
            assertTrue("code B attendu", s.puzzle.code is PuzzleCode.Bank)
            val t = tenths(s.puzzle.code)
            assertEquals(level, s.puzzle.level)
            assertEquals(level.ordinal, t / 10 - 1)
            assertEquals(t, s.rating)
            assertEquals(GameMode.LevelGame, s.mode)
            assertEquals(1, ids(m, level).size)
            assertEquals(1, m.state.stats[level.ordinal]?.started)
        }
        for (n in 2..40) {
            m.newLevelGame(Level.FACILE)
            assertEquals("une grille déjà donnée est revenue", n, ids(m, Level.FACILE).size)
        }
        assertEquals("gardé au relancement", m.state.givenPuzzles, newModel().state.givenPuzzles)
    }

    /** Une grille préparée d'avance n'est pas « donnée » tant que la partie n'a pas commencé. */
    @Test fun preparedPuzzleIsNotGiven() = runBlocking {
        val m = newModel()
        m.prepareLevels().join()
        assertTrue(m.state.givenPuzzles.isEmpty())
        m.newLevelGame(Level.MOYEN)
        assertEquals(1, ids(m, Level.MOYEN).size)
        assertEquals(1, m.state.givenPuzzles.size)
    }

    /** Une grille préparée est donnée entre-temps (il n'en restait qu'une) : elle n'est pas rejouée. */
    @Test fun preparedPuzzleGivenMeanwhileIsNotUsed() = runBlocking {
        val all = allIds(Level.FACILE)
        val last = all.random()
        write(PersistedState(givenPuzzles = (all - last).toMutableSet()))
        val m = newModel()
        m.prepareLevels().join() // prépare `last`
        m.state.givenPuzzles.add(last) // donnée entre-temps (sauvegarde retrouvée)
        m.newLevelGame(Level.FACILE)
        assertEquals("grille préparée refusée, niveau recommencé", 1, ids(m, Level.FACILE).size)
    }

    /** Niveau épuisé : on recommence, sans toucher aux autres niveaux. */
    @Test fun exhaustedLevelRestarts() = runBlocking {
        val all = allIds(Level.EXPERT)
        val other = PuzzleBank.shared.draw(Level.MOYEN, emptySet(), 1uL)!!.id
        write(PersistedState(givenPuzzles = (all + other).toMutableSet()))
        val m = newModel()
        val s = m.newLevelGame(Level.EXPERT)
        assertEquals(Level.EXPERT, s.puzzle.level)
        assertEquals(1, ids(m, Level.EXPERT).size)
        assertEquals(setOf(other), ids(m, Level.MOYEN))
        m.newLevelGame(Level.EXPERT)
        assertEquals(2, ids(m, Level.EXPERT).size)
    }

    private fun allIds(level: Level): Set<Int> {
        val first = PuzzleBank.shared.draw(level, emptySet(), 1uL)!!.id / 10_000 * 10_000
        val all = (first until first + PuzzleBank.shared.count(level)).toSet()
        assertEquals(2_000, all.size)
        assertTrue(PuzzleBank.shared.draw(level, all, 1uL)!!.restarted)
        return all
    }

    /** Sauvegarde illisible au lancement, puis retrouvée : les identifiants des deux côtés sont réunis. */
    @Test fun givenPuzzlesAreMergedWithTheSave() = runBlocking {
        val before = PuzzleBank.shared.draw(Level.FACILE, emptySet(), 1uL)!!.id
        write(PersistedState(givenPuzzles = mutableSetOf(before)))
        main.setReadable(false, false)
        val m = newModel()
        assertTrue(m.storageBlocked)
        m.newLevelGame(Level.MOYEN)
        main.setReadable(true, true)
        m.retryStorage()
        assertEquals(setOf(before), ids(m, Level.FACILE))
        assertEquals(1, ids(m, Level.MOYEN).size)
    }

    /** Fusion : la même grille en `C` dans la sauvegarde et en `B` jouée entre-temps n'est qu'une grille. */
    @Test fun mergeKnowsBothCodesOfAGrid() = runBlocking {
        val p = bank(Level.FACILE)
        val c = PuzzleCode.Custom(p.givens)
        val won = HistoryEntry(code = c.string, mode = GameMode.Shared(null), level = 0, seconds = 600, hints = 0, mistakes = 0,
            hintsEnabled = true, completedAt = 1)
        write(PersistedState(history = mutableListOf(won), receivedGrids = mutableListOf(GridRecord(c.string, 1))))
        main.setReadable(false, false)
        val m = newModel()
        val s = m.sharedGame(p.code, null)
        assertEquals(listOf(p.code.string), m.state.receivedGrids.map { it.code })
        assertNotNull("rien ne dit encore qu'elle est connue", finish(m, levelGame(p, m)).boards)
        m.save(s)
        main.setReadable(true, true)
        m.retryStorage()
        assertEquals("déjà réussie en C : entraînement", true, m.state.history.first { it.code == p.code.string }.practice)
        assertEquals(1, m.state.receivedGrids.size)
        assertEquals(true, m.state.saved[c.string]?.practice)
    }

    /** Partie de la banque reprise après un relancement : même grille, même note, même niveau. */
    @Test fun bankGameResumes() = runBlocking {
        val m = newModel()
        val s = m.newLevelGame(Level.DIFFICILE)
        put(s, empties(s)[0], s.puzzle.solution[empties(s)[0]])
        val again = newModel()
        val saved = again.lastInProgress!!
        val r = again.resume(saved)
        assertEquals(s.puzzle, r.puzzle)
        assertEquals(s.values.toList(), r.values.toList())
        assertEquals(s.rating, r.rating)
        assertEquals(GameMode.LevelGame, r.mode)
        assertEquals(Level.DIFFICILE.label(s.rating), saved.title)
        again.abandon(r)
        assertEquals(s.rating, again.state.history[0].rating)
        assertEquals(s.rating, again.resumeAbandoned(again.state.history[0])?.rating)
    }

    // --- Anciennes sauvegardes ---

    @Test fun saveFrom1016KeepsItsLevelsAndHasNoRating() = runBlocking {
        val text = TestSupport.resource("state-1.0.16-android.json")
        assertFalse(text.contains("givenPuzzles"))
        main.writeText(text)
        val m = newModel()
        assertNull(m.storageNotice)
        assertTrue(m.state.givenPuzzles.isEmpty())
        val saved = m.state.saved.getValue("SKN1-M-0000-0003-NQK8-NE")
        assertEquals("Défi · Moyen", saved.title)
        val s = m.resume(saved)
        assertNull(s.rating)
        assertEquals(Level.MOYEN, s.puzzle.level)
        val entry = finish(m, s)
        assertEquals("SKN1-M-0000-0003-NQK8-NE", entry.code)
        assertEquals(Level.MOYEN, entry.levelValue)
        assertNull(entry.rating)
        assertEquals("Défi · Moyen", title(entry))
    }

    /** Ancienne partie de niveau (graine) en cours à la mise à jour : toujours classée à son niveau. */
    @Test fun oldLevelGameStaysRankedAtItsLevel() = runBlocking {
        val m = newModel()
        val puzzle = m.generate(PuzzleCode.parse("SKN1-D-0000-0003-NQK8-NN")!!)
        val entry = finish(m, levelGame(puzzle, m))
        assertEquals("Difficile", title(entry))
        assertNull(entry.rating)
        assertEquals(listOf(LeaderboardId.level(Level.DIFFICILE), LeaderboardId.BEST), entry.boards)
    }

    /** Un ancien Moyen (paires, pointage) est un Difficile d'aujourd'hui : dit dans le détail, jamais écrit ni converti. */
    @Test fun oldHistoryIsNotConverted() = runBlocking {
        val code = PuzzleCode.parse("SKN1-M-0000-0003-NQK8-NE")!!
        val puzzle = PuzzleFactory.make(code)
        val old = HistoryEntry(code = code.string, mode = GameMode.LevelGame, level = Level.MOYEN.ordinal, seconds = 600, hints = 0, mistakes = 0,
            hintsEnabled = true, completedAt = 1, playback = Playback(puzzle.givens.string, puzzle.solution.string, emptyList()))
        write(PersistedState(history = mutableListOf(old), stats = mutableMapOf(Level.MOYEN.ordinal to LevelStats(1, 1, 600, 600))))
        val m = newModel()
        m.rescoring?.join()
        val entry = m.state.history[0]
        val today = RatedLevel.of(puzzle.givens)!!
        assertEquals(Level.DIFFICILE, today.level)
        assertEquals(3, today.tenths!! / 10)
        assertEquals(Level.MOYEN, entry.levelValue)
        assertNull(entry.rating)
        assertEquals("Moyen", title(entry))
        assertEquals(1, m.state.stats[Level.MOYEN.ordinal]?.won)
        assertNull(m.state.stats[Level.DIFFICILE.ordinal])
        // Rejouée : même grille, même code, même niveau, en entraînement.
        val again = m.replay(entry)
        assertTrue(again.practice)
        assertEquals(code, again.puzzle.code)
        assertEquals(Level.MOYEN, again.puzzle.level)
        assertNull(again.rating)
    }

    // --- 2. Codes B reçus ---

    @Test fun trueBankLinkKeepsItsRating() = runBlocking {
        val m = newModel()
        val p = bank(Level.DIFFICILE)
        val challenge = Challenge(402, 1)
        val link = ShareContent.parseUrl(ShareContent.url(p.code, challenge))!!
        assertEquals(p.code, link.code)
        assertNull(m.problem(link))
        val ready = m.check(link.code)!!
        assertEquals(p, ready.puzzle)
        assertEquals(tenths(p.code), ready.rating)
        val s = m.sharedGame(link.code, link.challenge)
        assertEquals(p, s.puzzle)
        assertEquals(challenge, s.challenge)
        assertEquals("Grille partagée · " + Level.DIFFICILE.label(tenths(p.code)), GameMode.title(GameMode.Shared(null), s.puzzle.code, s.puzzle.level, s.rating))
        assertEquals(listOf(p.code.string), m.state.receivedGrids.map { it.code })
        assertTrue(m.state.givenPuzzles.isEmpty())
        assertNull("une grille partagée n'est jamais classée", finish(m, s).boards)
    }

    /** Note fausse, code bien formé : grille créée, avec la vraie note, partout (partie, Mes grilles, historique). */
    @Test fun falseRatingIsPlayedAsACreatedPuzzle() = runBlocking {
        val m = newModel()
        val p = bank(Level.FACILE)
        val fake = PuzzleCode.Bank(p.givens, 55)
        assertEquals(fake, PuzzleCode.parse(fake.string))
        // Ce que montre « Entrer un code », une fois la grille vérifiée.
        val checked = m.check(fake)!!
        assertEquals(PuzzleCode.Custom(p.givens), checked.puzzle.code)
        assertEquals(Level.FACILE, checked.puzzle.level)
        val s = m.sharedGame(fake, null)
        assertEquals(PuzzleCode.Custom(p.givens), s.puzzle.code)
        assertEquals(Level.FACILE, s.puzzle.level)
        assertEquals(tenths(p.code), s.rating)
        assertEquals("la note fausse n'entre nulle part", listOf(PuzzleCode.Custom(p.givens).string), m.state.receivedGrids.map { it.code })
        // Rouvert avec le même code truqué : la partie en cours reprend.
        put(s, empties(s)[0], s.puzzle.solution[empties(s)[0]])
        val again = m.sharedGame(fake, null)
        assertEquals(s.values.toList(), again.values.toList())
        assertEquals(1, m.inProgress.size)
        val entry = finish(m, again)
        assertEquals(PuzzleCode.Custom(p.givens).string, entry.code)
        assertNull(entry.boards)
        assertTrue(title(entry), title(entry).startsWith("Grille créée · Facile 1,"))
    }

    @Test fun damagedAndUnplayableBankCodes() = runBlocking {
        val m = newModel()
        val p = bank(Level.MOYEN)
        val s = p.code.string
        val typo = s.dropLast(1) + if (s.last() == '7') "8" else "7"
        assertNull(ShareContent.parseUrl("sudokuno://p/$typo"))
        assertEquals(LinkProblem.Invalid, m.problem(null))
        assertNull(CodeCheck.problem(s, submitted = true))
        assertNull("code B en cours de frappe : rien à signaler", CodeCheck.problem(s.take(30), submitted = false))
        assertEquals(CodeCheck.MISTYPED, CodeCheck.problem(s.take(30), submitted = true))
        assertEquals(CodeCheck.MISTYPED, CodeCheck.problem(typo, submitted = true))

        // Deux solutions ou plus, ou aucune : le code se lit, la grille ne s'ouvre pas ; dans le bac à sable, elle se montre.
        val open = Grid(p.givens.cells.copyOf()).also { for (c in 0 until 40) it[c] = 0 }
        val dead = Grid().also { for (c in 0 until 8) it[c] = c + 1; it[17] = 9 }
        val router = Router(this)
        val playing = levelGame(p, m)
        for (bad in listOf(open, dead)) for (code in listOf(PuzzleCode.Bank(bad, 25), PuzzleCode.Custom(bad))) {
            assertEquals(code, PuzzleCode.parse(code.string))
            assertNull(m.check(code))
            assertEquals(bad, SandboxImport.grid("Code : ${code.string}"))
            router.activeGame = playing
            router.linkProblem = null
            router.open("sudokuno://p/${code.string}", m)
            assertEquals(LinkProblem.NotPlayable, router.linkProblem)
            assertSame("la partie en cours reste ouverte", playing, router.activeGame)
            router.linkProblem = null
            router.openLink(ShareContent.Link(code, null), m)
            until("touche Entrée avant la fin de la vérification") { router.linkProblem != null }
            assertSame(playing, router.activeGame)
        }
        assertTrue(m.state.receivedGrids.isEmpty())
    }

    // --- Même grille, deux codes ---

    /** Apprise avec son code `C` (réussie, ratée ou abandonnée), la grille ne se rejoue plus classée avec son code `B`. */
    @Test fun puzzleLearnedAsCIsNotRankedAsB() = runBlocking {
        for ((k, end) in listOf("réussie", "ratée", "abandonnée").withIndex()) {
            val m = newModel(fresh())
            val p = bank(Level.FACILE, k)
            val learn = m.sharedGame(PuzzleCode.Custom(p.givens), null)
            when (k) {
                0 -> finish(m, learn)
                1 -> {
                    for (i in empties(learn).take(6)) put(learn, i, p.solution[i] % 9 + 1)
                    assertTrue(learn.isFailed)
                    m.fail(learn)
                }
                else -> m.abandon(learn)
            }
            val again = levelGame(p, m)
            assertFalse("sauvegarde d'avant l'apprentissage : pas encore marquée", again.practice)
            // Avant de finir la partie `B` : ensuite, l'historique contiendrait aussi ce code.
            assertTrue("$end en C : déjà jouée", m.sharedGame(p.code, null, record = false).practice)
            assertNull("$end en C, puis classée en B", finish(m, again).boards)
        }
    }

    /** Témoin : sans apprentissage, la même partie est classée. */
    @Test fun freshBankGameIsRanked() = runBlocking {
        val m = newModel()
        val entry = finish(m, m.newLevelGame(Level.FACILE))
        assertEquals(listOf(LeaderboardId.level(Level.FACILE), LeaderboardId.BEST), entry.boards)
        assertEquals(1, entry.rating!! / 10)
    }

    /** Partie `C` entamée avec une erreur, puis supprimée : hors classement en `B` aussi, sans que rien ne le dise. */
    @Test fun deletedCGameUnranksB() = runBlocking {
        val m = newModel(settings = TestSupport.settings(TestContext(dir)).apply { hardMode = true })
        val p = bank(Level.FACILE)
        val s = m.sharedGame(PuzzleCode.Custom(p.givens), null)
        assertTrue(s.strict)
        put(s, empties(s)[0], p.solution[empties(s)[0]] % 9 + 1)
        m.deleteSaved(m.inProgress.single())
        assertTrue(m.inProgress.isEmpty())
        val again = levelGame(p, m)
        assertFalse("l'annoncer dirait qu'il y avait une erreur", again.practice)
        assertEquals(0, again.mistakes)
        val won = finish(m, again)
        assertNull(won.boards)
        assertFalse(won.practice)
    }

    /** Un lien `C` vers une partie `B` en cours (ou l'inverse) la reprend : jamais deux parties de la même grille. */
    @Test fun eitherCodeResumesTheSameGame() = runBlocking {
        val p = bank(Level.DIFFICILE)
        val c = PuzzleCode.Custom(p.givens)
        for ((first, second) in listOf(p.code to c, c to p.code, p.code to PuzzleCode.Bank(p.givens, 15))) {
            val m = newModel(fresh())
            val s = m.sharedGame(first, null)
            put(s, empties(s)[0], p.solution[empties(s)[0]])
            val other = m.sharedGame(second, Challenge(300, 0))
            assertEquals(s.values.toList(), other.values.toList())
            assertEquals(first, other.puzzle.code)
            assertEquals(1, m.inProgress.size)
            assertEquals("une seule ligne dans Mes grilles", 1, m.state.receivedGrids.size)
            assertTrue(m.isInProgress(first) && m.isInProgress(second))
            assertEquals(s.values.toList(), m.openGrid(second).values.toList())
            finish(m, other)
            assertTrue(m.inProgress.isEmpty())
            assertNotNull(m.bestTime(c))
            assertEquals(m.bestTime(first), m.bestTime(second))
        }
    }

    /** Abandonnée en `C`, en cours en `B` : reprendre l'une demande l'accord du joueur, comme avec un seul code. */
    @Test fun abandonedCConflictsWithBInProgress() = runBlocking {
        val m = newModel()
        val p = bank(Level.FACILE)
        m.abandon(m.sharedGame(PuzzleCode.Custom(p.givens), null))
        val entry = m.state.history[0]
        m.save(levelGame(p, m))
        assertEquals(p.code.string, m.gameInProgress(entry)?.code)
        assertNull(m.resumeAbandoned(entry))
        assertNotNull(m.resumeAbandoned(entry, replacing = true))
        assertEquals(1, m.inProgress.size)
    }

    /** Une grille que j'ai créée ne rejoint pas « Reçues », même si elle revient avec un code `B`. */
    @Test fun myCreationComesBackAsB() = runBlocking {
        val m = newModel()
        val p = bank(Level.FACILE)
        m.recordCreated(PuzzleCode.Custom(p.givens))
        m.sharedGame(p.code, null)
        assertTrue(m.state.receivedGrids.isEmpty())
        assertEquals(1, m.state.createdGrids.size)
    }

    /** Le total des scores compte une grille une fois, quel que soit son code. */
    @Test fun totalCountsAPuzzleOnce() = runBlocking {
        val p = bank(Level.FACILE)
        val moves = (0 until 81).filter { p.givens[it] == 0 }.mapIndexed { k, i -> Move(i, p.solution[i], Move.Kind.PLAYER, 5 * k).packed }
        fun win(code: PuzzleCode) = HistoryEntry(code = code.string, mode = GameMode.Shared(null), level = 0, seconds = 600, hints = 0,
            mistakes = 0, hintsEnabled = true, completedAt = 1, playback = Playback(p.givens.string, p.solution.string, moves), scorePending = true)
        write(PersistedState(history = mutableListOf(win(p.code), win(PuzzleCode.Custom(p.givens)))))
        val m = newModel()
        m.rescoring?.join()
        assertEquals(1, m.state.scoredCodes.size)
        assertEquals(m.state.history[0].score?.total, m.state.scoreTotal)
    }

    /** Anciennes clés (codes `C` et graines) : toujours les mêmes. */
    @Test fun gridKeyKeepsOldKeys() {
        val p = bank(Level.EXPERT)
        val c = PuzzleCode.Custom(p.givens).string
        for (s in listOf("SKN1-D-0000-0003-NQK8-NN", "SKN1-J-20261110", c)) {
            assertEquals(s, PuzzleCode.parse(s)?.gridKey)
            assertEquals(s, GridRecord(s, 0).gridKey)
        }
        assertEquals(c, p.code.gridKey)
        assertEquals(c, GridRecord(p.code.string, 0).gridKey)
        assertEquals(c, PuzzleCode.Bank(p.givens, 15).gridKey)
        assertNotEquals(p.code.gridKey, bank(Level.EXPERT, 8).code.gridKey)
        assertNotEquals(p.code.gridKey, PuzzleCode.Daily(DayStamp.today()).gridKey)
        assertNotEquals(PuzzleCode.LevelSeed(Level.FACILE, 1uL).gridKey, PuzzleCode.LevelSeed(Level.FACILE, 2uL).gridKey)
    }

    // --- 3. Note affichée ---

    @Test fun ratingText() {
        for ((language, text) in listOf(AppLanguage.FR to "Difficile 3,4", AppLanguage.EN to "Hard 3.4", AppLanguage.NL to "Moeilijk 3,4",
            AppLanguage.PT to "Difícil 3,4", AppLanguage.ZH to "困难 3.4")) {
            L10n.apply(language)
            assertEquals(text, Level.DIFFICILE.label(34))
            assertEquals("toujours une décimale", "30", Level.DIFFICILE.label(30).filter { it.isDigit() })
        }
        L10n.apply(AppLanguage.FR)
        for (t in 10..69) assertEquals("${t / 10},${t % 10}", RatingText.number(t))
        assertEquals("Moyen", Level.MOYEN.label(null))
        assertEquals(3, RatingText.explanation.split(". ").size)
    }

    @Test fun sharedTextCarriesTheRating() {
        val p = bank(Level.EXPERT)
        val t = tenths(p.code)
        val name = "Expert ${t / 10},${t % 10}"
        val summary = CompletionSummary(402, 0, 0, true, Level.EXPERT, p.code, GameMode.LevelGame, rating = t)
        val result = ShareContent.resultMessage(summary, 0)
        assertTrue(result, result.startsWith("Sudokuno · $name\n"))
        assertEquals(ShareContent.Link(p.code, Challenge(402, 0)), ShareContent.parse(result))
        val invite = ShareContent.inviteMessage(p.code, Level.EXPERT.label(t))
        assertTrue(invite, invite.contains("($name)"))
        assertEquals(p.code, ShareContent.parse(invite)?.code)
        assertTrue(ShareContent.resultMessage(summary.copy(rating = null), 0).startsWith("Sudokuno · Expert\n"))
    }

    /** Légende : les huit grilles célèbres gardent leur chemin, sans note. */
    @Test fun legendsAreUnchanged() = runBlocking {
        val m = newModel()
        val legend = Legends.all[0]
        val s = m.newLegendGame(legend)
        assertEquals(PuzzleCode.Custom(legend.givens), s.puzzle.code)
        assertEquals(Level.LEGENDE, s.puzzle.level)
        assertNull(s.rating)
        assertTrue(m.legendInProgress(legend))
        assertTrue(m.state.givenPuzzles.isEmpty())
        val entry = finish(m, s)
        assertEquals(listOf(LeaderboardId.level(Level.LEGENDE), LeaderboardId.BEST), entry.boards)
        assertEquals(legend.name, title(entry))
        assertNotNull(m.legendBest(legend))
    }

    /** Grille créée : le même niveau dans le bac à sable, Mes grilles et la partie. */
    @Test fun createdPuzzlePlaysAtItsRatedLevel() = runBlocking {
        // Ancien Diabolique (AIC), cinq coups d'intersections et de paires aujourd'hui : 3,4 (niveaux.md, section 3).
        val grid = Grid.parse("1...3...8.8..67....2.5...4....3896..3.......7..6742....6...5.1....81..7.5...7...9")!!
        assertEquals(Level.DIABOLIQUE, Grader.grade(grid))
        assertEquals(34, RatedLevel.of(grid)?.tenths)
        val m = newModel()
        val s = m.sharedGame(PuzzleCode.Custom(grid), null)
        assertEquals(Level.DIFFICILE, s.puzzle.level)
        assertEquals(34, s.rating)
        assertFalse(s.strict)
        assertEquals("Grille créée · Difficile 3,4", s.snapshot().title)
        // Partie commencée avant la mise à jour : elle garde son niveau.
        val old = m.resume(s.snapshot().copy(level = Level.DIABOLIQUE.ordinal, rating = null))
        assertEquals(Level.DIABOLIQUE, old.puzzle.level)
        assertNull(old.rating)
    }

    /** Une grille créée qui bloque l'ancien moteur garde la recherche longue du score, même notée sous Légende. */
    @Test fun scoreSearchOfCreatedPuzzles() {
        val legend = Legends.all[0].givens
        val easy = bank(Level.FACILE).givens
        assertEquals(Level.LEGENDE, Scoring.searchLevel(PuzzleCode.Custom(legend), Level.DIABOLIQUE, legend))
        assertEquals(Level.FACILE, Scoring.searchLevel(PuzzleCode.Custom(easy), Level.FACILE, easy))
        assertEquals(Level.FACILE, Scoring.searchLevel(PuzzleCode.LevelSeed(Level.FACILE, 1uL), Level.FACILE, legend))
    }

    /** Le score enregistré, et celui affiché en jouant, suivent cette règle. */
    @Test fun scoreOfAStuckCreatedPuzzleUsesTheLongSearch() = runBlocking {
        val grid = Legends.all[0].givens
        val code = PuzzleCode.Custom(grid)
        val solution = PuzzleFactory.make(code).solution
        val first = (0 until 81).filter { grid[it] == 0 }.take(4)
        val moves = first.mapIndexed { k, i -> Move(i, solution[i], Move.Kind.PLAYER, 5 * k) }
        val long = Scoring.score(grid, solution, Level.LEGENDE, moves.map { it.scored }, 0)
        val short = Scoring.score(grid, solution, Level.EXPERT, moves.map { it.scored }, 0)
        assertNotEquals("les deux recherches doivent différer sur cette grille", long.total, short.total)
        val entry = HistoryEntry(code = code.string, mode = GameMode.Shared(null), level = Level.EXPERT.ordinal, seconds = 600, hints = 0, mistakes = 0,
            hintsEnabled = true, completedAt = 1, playback = Playback(grid.string, solution.string, moves.map { it.packed }))
        assertEquals(long.total, AppModel.scoreRecord(entry)?.total)
        val live = GameSession(Puzzle(code, Level.EXPERT, grid, solution), GameMode.Shared(null), TestSupport.settings(TestContext(dir)), strict = false)
        for (i in first) put(live, i, solution[i])
        val tracker = com.alexafer.sudokuno.kit.ScoreTracker(grid, solution, Level.LEGENDE)
        for (i in first) tracker.record(com.alexafer.sudokuno.kit.ScoredMove(i, solution[i], false, 0))
        until("score en direct") { live.liveScore == tracker.earned }
    }

    @Test fun techniqueLevelsFollowTheNewLevels() {
        for ((t, level) in listOf(Tactic.HIDDEN_SINGLE_BOX to Level.FACILE, Tactic.NAKED_SINGLE to Level.MOYEN, Tactic.POINTING to Level.DIFFICILE,
            Tactic.NAKED_PAIR to Level.DIFFICILE, Tactic.NAKED_TRIPLE to Level.DIFFICILE, Tactic.X_WING to Level.EXPERT, Tactic.SKYSCRAPER to Level.EXPERT,
            Tactic.FINNED_X_WING to Level.DIABOLIQUE, Tactic.AIC to Level.DIABOLIQUE)) assertEquals(t.id, level, t.gridLevel)
    }
}
