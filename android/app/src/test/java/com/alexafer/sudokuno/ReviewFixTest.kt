package com.alexafer.sudokuno

import com.alexafer.sudokuno.kit.DayStamp
import com.alexafer.sudokuno.kit.Legends
import com.alexafer.sudokuno.kit.Level
import com.alexafer.sudokuno.kit.PuzzleCode
import com.alexafer.sudokuno.model.AppModel
import com.alexafer.sudokuno.model.Challenge
import com.alexafer.sudokuno.model.GameSession
import com.alexafer.sudokuno.model.HistoryEntry
import com.alexafer.sudokuno.model.LinkProblem
import com.alexafer.sudokuno.model.PersistedState
import com.alexafer.sudokuno.model.Settings
import com.alexafer.sudokuno.model.StateStore
import com.alexafer.sudokuno.model.StorageNotice
import com.alexafer.sudokuno.services.LeaderboardId
import com.alexafer.sudokuno.ui.RelativeDate
import com.alexafer.sudokuno.ui.Router
import com.alexafer.sudokuno.ui.ShareContent
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.CoroutineDispatcher
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.cancel
import kotlinx.coroutines.delay
import kotlinx.coroutines.runBlocking
import kotlinx.serialization.json.Json
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertSame
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File
import java.time.ZoneId
import kotlin.coroutines.ContinuationInterceptor

/** Défauts trouvés à la relecture de la 1.1.0 : un test au moins par correction (ReviewFixTests.swift). */
class ReviewFixTest {
    private val dir = TestSupport.tempDir("review")
    private val main = File(dir, StateStore.STATE_FILE)
    private val backup = File(dir, StateStore.BACKUP_FILE)
    private val json = Json { ignoreUnknownKeys = true; encodeDefaults = true; allowStructuredMapKeys = true }

    private fun empties(s: GameSession) = (0 until 81).filter { s.puzzle.givens[it] == 0 }
    private fun wrong(s: GameSession, i: Int) = s.puzzle.solution[i] % 9 + 1
    private fun put(s: GameSession, i: Int, d: Int) { s.select(i); s.input(d) }

    private fun finish(m: AppModel, s: GameSession, seconds: Int = 700): HistoryEntry {
        repeat(seconds) { s.tick() }
        for (i in empties(s)) if (s.values[i] != s.puzzle.solution[i]) put(s, i, s.puzzle.solution[i])
        if (s.canValidate) s.validate()
        assertTrue(s.isComplete)
        m.complete(s)
        return m.state.history[0]
    }

    /** Modèle dont les calculs reviennent sur le fil du test, comme sur le fil principal dans l'app. */
    private fun CoroutineScope.newModel(dir: File, settings: Settings = TestSupport.settings(TestContext(dir))) =
        TestSupport.model(dir, settings, coroutineContext[ContinuationInterceptor] as CoroutineDispatcher)

    /** Attend la condition (le score se calcule sur un autre fil). */
    private suspend fun until(what: String, condition: () -> Boolean) {
        repeat(200) { if (condition()) return; delay(50) }
        throw AssertionError("délai dépassé : $what")
    }

    @Test fun phonesStayInPortrait() {
        val portrait = android.content.pm.ActivityInfo.SCREEN_ORIENTATION_PORTRAIT
        assertEquals(portrait, MainActivity.orientationFor(360))
        assertEquals(portrait, MainActivity.orientationFor(599))
        assertEquals(android.content.pm.ActivityInfo.SCREEN_ORIENTATION_UNSPECIFIED, MainActivity.orientationFor(600))
    }

    /** Niveaux ouverts : gagner en Facile peut atteindre d'un coup les paliers Moyen et Difficile. */
    @Test fun oneWinCanReachSeveralMilestones() = runBlocking {
        val m = newModel(dir)
        repeat(4) { m.state.progress.recordWin(Level.FACILE) }
        repeat(20) { m.state.progress.recordWin(Level.MOYEN) }
        assertFalse(m.state.progress.isUnlocked(Level.MOYEN))
        val s = m.newLevelGame(Level.FACILE)
        repeat(700) { s.tick() }
        for (i in empties(s)) put(s, i, s.puzzle.solution[i])
        val summary = m.complete(s)
        assertEquals(Level.DIFFICILE, summary.levelMilestone)
    }

    private suspend fun daily(m: AppModel) = m.dailyGame(m.today)

    // --- 4. Classement « parfait »

    @Test fun deletedGameWithMistakeOrHintIsNotRanked() = runBlocking {
        for (hint in listOf(false, true)) {
            val m = newModel(TestSupport.tempDir("deleted"))
            val s = daily(m)
            if (hint) s.advanceHint() else put(s, empties(s)[0], wrong(s, empties(s)[0]))
            assertEquals(1, s.hintsUsed + s.mistakes)
            m.save(s)
            m.deleteSaved(m.state.saved.values.single())
            assertNull(finish(m, daily(m)).boards)
            assertEquals(false, m.dailyResult(m.today)?.ranked)
        }
    }

    @Test fun deletedCleanGameStaysRanked() = runBlocking {
        val m = newModel(dir)
        val s = daily(m)
        put(s, empties(s)[0], s.puzzle.solution[empties(s)[0]])
        m.save(s)
        m.deleteSaved(m.state.saved.values.single())
        assertNotNull(finish(m, daily(m)).boards)
    }

    @Test fun abandonedThenResumedIsNotRanked() = runBlocking {
        val m = newModel(dir)
        val s = daily(m)
        put(s, empties(s)[0], s.puzzle.solution[empties(s)[0]])
        m.abandon(s)
        assertNull(finish(m, m.resumeAbandoned(m.state.history[0])!!).boards)
    }

    /** Mode validation : un chiffre faux dans la partie supprimée retire du classement, sans que rien ne le montre. */
    @Test fun strictDeletedGameWithWrongDigitIsSilentlyUnranked() = runBlocking {
        val settings = TestSupport.settings(TestContext(dir)).apply { hardMode = true }
        val m = newModel(dir, settings)
        val s = daily(m)
        assertTrue(s.strict)
        put(s, empties(s)[0], wrong(s, empties(s)[0]))
        assertEquals(0, s.mistakes)
        m.save(s)
        m.deleteSaved(m.state.saved.values.single())
        val again = daily(m)
        assertFalse("un entraînement annoncé dirait qu'il y avait une erreur", again.practice)
        assertEquals(0, again.mistakes)
        assertNull(finish(m, again).boards)
    }

    /** Une sauvegarde de la 1.0.16 se lit sans perte, sans `unrankedCodes`. */
    @Test fun saveFrom1016HasNoUnrankedCodes() {
        val text = TestSupport.resource("state-1.0.16-android.json")
        assertFalse(text.contains("unrankedCodes"))
        val state = json.decodeFromString(PersistedState.serializer(), text)
        assertTrue(state.unrankedCodes.isEmpty())
        assertEquals(1, state.saved.size)
        state.unrankedCodes.add("SKN1-J-20261201")
        val again = json.decodeFromString(PersistedState.serializer(), json.encodeToString(PersistedState.serializer(), state))
        assertEquals(setOf("SKN1-J-20261201"), again.unrankedCodes)
    }

    // --- 5. Score coupé par la fermeture de l'app

    @Test fun interruptedScoreIsCreditedOnceAfterTwoRelaunches() = runBlocking {
        val m = newModel(dir)
        val entry = finish(m, daily(m))
        until("score") { m.state.history[0].score != null }
        // L'état écrit par `complete`, avant le calcul du score.
        val cut = PersistedState(history = mutableListOf(entry.copy(score = null, scorePending = true)),
            dailyResults = m.state.dailyResults.mapValues { it.value.copy(score = null) }.toMutableMap())
        main.writeText(json.encodeToString(PersistedState.serializer(), cut))

        val first = newModel(dir)
        assertNull(first.state.history[0].score)
        until("reprise") { first.state.history[0].score != null }
        val score = first.state.history[0].score!!.total
        assertEquals(score, first.state.scoreTotal)
        assertEquals(score, first.dailyResult(first.today)?.score)
        val boards = entry.boards!!.filter { it != LeaderboardId.DAILY }
        for (b in boards) assertEquals(score, first.state.bestScores[b])

        val second = newModel(dir)
        delay(500)
        assertEquals(score, second.state.scoreTotal)
        assertEquals(first.state.scoredCodes, second.state.scoredCodes)
        assertEquals(first.state.bestScores, second.state.bestScores)
        assertEquals(1, second.state.history.size)
    }

    /** Ni `boards` ni `scorePending` (avant le score), entraînement, ancienne version : affichage seulement. */
    @Test fun oldWinsAreScoredForDisplayOnly() = runBlocking {
        val m = newModel(dir)
        val entry = finish(m, daily(m))
        until("score") { m.state.history[0].score != null }
        val score = m.state.history[0].score!!
        val stale = score.copy(version = 1)
        suspend fun total(e: HistoryEntry): Int {
            main.writeText(json.encodeToString(PersistedState.serializer(), PersistedState(history = mutableListOf(e))))
            val r = newModel(dir)
            until("recalcul") { r.state.history[0].score.let { it != null && it.version == score.version } }
            delay(100)
            assertEquals(r.state.scoredCodes.isEmpty(), r.state.bestScores.isEmpty())
            return r.state.scoreTotal
        }
        val base = entry.copy(score = null, scorePending = false)
        assertEquals("avant le score", 0, total(base.copy(boards = null)))
        assertEquals("entraînement", 0, total(base.copy(practice = true)))
        assertEquals("ancienne version", 0, total(base.copy(score = stale)))
        assertEquals("classée par la 1.0.16, calcul coupé", score.total, total(base))
    }

    // --- 6. Reprise d'une partie abandonnée alors que la même grille est en cours

    @Test fun resumeAbandonedNeedsConsentToReplace() = runBlocking {
        val m = newModel(dir)
        val s = daily(m)
        put(s, empties(s)[0], s.puzzle.solution[empties(s)[0]])
        m.abandon(s)
        val entry = m.state.history[0]
        val current = daily(m)
        for (i in empties(current).take(3)) put(current, i, current.puzzle.solution[i])
        m.save(current)
        val saved = m.state.saved.getValue(entry.code)

        assertEquals(saved, m.gameInProgress(entry))
        assertNull(m.resumeAbandoned(entry))
        assertEquals("rien n'est écrasé", saved, m.state.saved[entry.code])
        assertEquals(1, m.state.history.size)

        val replaced = m.resumeAbandoned(entry, replacing = true)!!
        assertEquals(entry.abandoned!!.values, replaced.values.toList())
        assertTrue(m.state.history.isEmpty())
    }

    // --- 7. Fichier présent mais illisible pour l'instant

    @Test fun unreadableFilesAreNeverWritten() = runBlocking {
        val real = TestSupport.resource("state-1.0.16-android.json")
        for (locked in listOf(main, backup)) {
            main.writeText(real); backup.writeText(real)
            if (locked == backup) main.writeText("{")
            val mainBefore = main.readText()
            assertTrue(locked.setReadable(false, false))
            val m = newModel(dir)
            assertEquals(StorageNotice.Unavailable, m.storageNotice)
            m.save(daily(m)); m.persist(); m.persist()
            locked.setReadable(true, true)
            assertEquals("fichier principal intact", mainBefore, main.readText())
            assertEquals("copie de secours intacte", real, backup.readText())
            assertEquals(2, dir.list()!!.size)
        }
    }

    /** Une fois lisible, la sauvegarde revient et ce qui a été joué entre-temps la rejoint. */
    @Test fun retryRestoresTheSaveAndKeepsWhatWasPlayed() = runBlocking {
        main.writeText(TestSupport.resource("state-1.0.16-android.json"))
        val before = json.decodeFromString(PersistedState.serializer(), main.readText())
        main.setReadable(false, false)
        val m = newModel(dir)
        val open = daily(m)
        put(open, empties(open)[0], open.puzzle.solution[empties(open)[0]])
        assertSame("toujours illisible", open, m.retryStorage(open))
        main.setReadable(true, true)
        val shown = m.retryStorage(open)!!
        assertEquals("même partie à l'écran", open.values.toList(), shown.values.toList())
        assertTrue("l'ancienne session n'écrit plus", open.isAbandoned)
        assertNull(m.storageNotice)
        assertEquals(before.saved.keys + open.puzzle.code.string, m.state.saved.keys)
        assertEquals(before.streak.longest, m.state.streak.longest)
        assertEquals(before.stats, m.state.stats)
        assertEquals(m.state.saved.keys, newModel(dir).state.saved.keys)
    }

    @Test fun missingFileIsAFirstLaunch() = runBlocking {
        val m = newModel(dir)
        assertNull(m.storageNotice)
        m.persist()
        assertTrue(main.exists())
    }

    // --- 2 et 8. Liens

    @Test fun linkAtStart() {
        assertEquals("démarrage à froid", "lien", LinkInbox.linkAtStart("lien", restored = false, fromHistory = false, savedPending = null))
        assertNull("recréée : déjà traité", LinkInbox.linkAtStart("lien", restored = true, fromHistory = false, savedPending = null))
        assertEquals("encore en attente", "autre", LinkInbox.linkAtStart("lien", restored = true, fromHistory = false, savedPending = "autre"))
        assertNull("apps récentes", LinkInbox.linkAtStart("lien", restored = false, fromHistory = true, savedPending = null))
        assertNull(LinkInbox.linkAtStart(null, restored = false, fromHistory = false, savedPending = null))
    }

    /** `pending` reste jusqu'à l'ouverture ; un lien reçu pendant ce temps est ouvert ensuite. */
    @Test fun inboxKeepsTheLinkUntilOpened() = runBlocking {
        val scope = CoroutineScope(Dispatchers.Unconfined)
        val gate = CompletableDeferred<Unit>()
        val opened = mutableListOf<String>()
        val inbox = LinkInbox(scope) { opened.add(it); gate.await() }
        inbox.receive("a")
        assertEquals("a", inbox.pending)
        inbox.receive("b")
        assertEquals(listOf("a"), opened)
        gate.complete(Unit)
        assertEquals(listOf("a", "b"), opened)
        assertNull(inbox.pending)
        inbox.receive("b")
        assertEquals("le même lien reçu deux fois", listOf("a", "b", "b"), opened)
        scope.cancel()
    }

    /** Lien reçu pendant « Préparation de la grille… » : il attend, puis s'ouvre ; l'autre partie est enregistrée. */
    @Test fun linkDuringLoadingIsNotLost() = runBlocking {
        val m = newModel(dir)
        val scope = CoroutineScope(Dispatchers.Unconfined)
        val router = Router(scope)
        val gate = CompletableDeferred<Unit>()
        router.play("…") { gate.await(); daily(m) }
        assertNotNull(router.loadingMessage)
        val inbox = LinkInbox(scope) { router.open(it, m) }
        inbox.receive("https://sudokuno.app/p/?c=SKN1-M-0000-0003-NQK8-NE")
        delay(300)
        assertNull(router.activeGame)
        gate.complete(Unit)
        until("lien ouvert") { router.activeGame?.puzzle?.code?.string == "SKN1-M-0000-0003-NQK8-NE" }
        assertTrue(PuzzleCode.Daily(m.today).string in m.state.saved)
        until("lien traité") { inbox.pending == null }
        scope.cancel()
    }

    @Test fun httpAndWwwLinksAreRead() {
        val code = "SKN1-M-0000-0003-NQK8-NE"
        for (page in listOf("http://sudokuno.app/p/", "http://www.sudokuno.app/p/", "https://www.sudokuno.app/p", "https://sudokuno.app/p/"))
            assertEquals(page, code, ShareContent.parseUrl("$page?c=$code&t=402&h=1")?.code?.string)
        assertNull(ShareContent.parseUrl("ftp://sudokuno.app/p/?c=$code"))
        assertNull(ShareContent.parseUrl("http://exemple.com/p/?c=$code"))
    }

    // --- 3. Fin de vie du modèle

    /** Un modèle fermé n'écrit plus : son calcul en cours ne peut pas remettre un état périmé. */
    @Test fun closedModelStopsWriting() = runBlocking {
        val m = newModel(dir)
        finish(m, daily(m))
        m.close()
        val written = main.readText()
        delay(1000)
        assertEquals(written, main.readText())
    }

    // --- 8. Divers

    @Test fun dailyBefore1970IsRefused() = runBlocking {
        assertNull(PuzzleCode.parse("SKN1-J-19600101"))
        assertNull(ShareContent.parseUrl("sudokuno://p/SKN1-J-19600101"))
        val m = newModel(dir)
        val old = PuzzleCode.Daily(DayStamp.of(1960, 1, 1)!!)
        assertFalse(m.canOpen(old))
        assertEquals(LinkProblem.Invalid, m.problem(ShareContent.Link(old, null)))
        assertTrue(m.canOpen(PuzzleCode.Daily(DayStamp.of(1970, 1, 1)!!)))
    }

    @Test fun legendPracticeIsNotCountedAsStarted() = runBlocking {
        val m = newModel(dir)
        val legend = Legends.all.first()
        fun started() = m.state.stats[Level.LEGENDE.ordinal]?.started ?: 0
        m.abandon(m.newLegendGame(legend))
        assertEquals(1, started())
        assertTrue(m.newLegendGame(legend).practice)
        assertEquals(1, started())
    }

    @Test fun challengeOnTheDailyPuzzleIsCredited() = runBlocking {
        val m = newModel(dir)
        finish(m, m.sharedGame(PuzzleCode.Daily(m.today), Challenge(800, 0)))
        assertEquals(1, m.state.challengesWon)
        val lost = newModel(TestSupport.tempDir("lost"))
        finish(lost, lost.sharedGame(PuzzleCode.Daily(lost.today), Challenge(700, 0)))
        assertEquals("temps égal : pas battu", 0, lost.state.challengesWon)
    }

    @Test fun freeHintOnlyWhenHintsAreUsedAndAMistakeIsShown() = runBlocking {
        val settings = TestSupport.settings(TestContext(dir)).apply { showMistakes = true }
        val m = newModel(dir, settings)
        val s = daily(m)
        repeat(3) { repeat(3) { s.advanceHint() } }
        assertEquals(0, s.hintsRemaining)
        assertFalse(s.freeHintAvailable)
        s.advanceHint()
        assertNull("plus d'indice, pas d'erreur : rien", s.activeHint)

        val cell = empties(s).first { s.values[it] == 0 }
        put(s, cell, wrong(s, cell))
        assertTrue(s.freeHintAvailable)
        settings.showMistakes = false
        assertFalse("erreur pas affichée : rien n'est révélé", s.freeHintAvailable)
        s.advanceHint()
        assertNull(s.activeHint)
        settings.showMistakes = true
        repeat(3) { s.advanceHint() }
        assertEquals("erreur effacée", 0, s.values[cell])
        assertEquals("gratuit", 3, s.hintsUsed)
        assertFalse(s.freeHintAvailable)
    }

    @Test fun relativeDateSpans() {
        val zone = ZoneId.of("Europe/Paris")
        val now = 1_797_890_400_000L // 21 déc. 2026, 23:00 à Paris
        val minute = 60_000L
        fun span(minutes: Long) = RelativeDate.span(now - minutes * minute, now, zone)
        assertEquals(RelativeDate.Span.Now, span(0))
        assertEquals("horloge reculée", RelativeDate.Span.Now, span(-90))
        assertEquals(RelativeDate.Span.Minutes(59), span(59))
        assertEquals(RelativeDate.Span.Hours(23), span(24 * 60 - 1))
        assertEquals(RelativeDate.Span.Days(1), span(24 * 60))
        assertEquals(RelativeDate.Span.Days(6), span(6 * 24 * 60))
        assertEquals(RelativeDate.Span.Date, span(7 * 24 * 60))
    }

    /** Dons : un échec n'est pas « chargé », et un nouvel essai est possible (échec ou réponse vide), un seul à la fois. */
    @Test fun failedTipsCanBeRetried() {
        val store = com.alexafer.sudokuno.services.StoreLoad<String>()
        assertTrue(store.begin())
        assertFalse("un seul essai à la fois", store.begin())
        store.fail()
        assertFalse("échec : pas chargé", store.loaded)
        assertTrue(store.failed)
        assertTrue("nouvel essai", store.begin())
        store.succeed(emptyList())
        assertTrue(store.loaded)
        assertTrue("réponse vide : nouvel essai permis", store.begin())
        store.succeed(listOf("café"))
        assertFalse(store.failed)
        assertFalse("déjà chargé", store.begin())
        store.fail() // coupure de Google Play plus tard : les dons restent affichés
        assertFalse(store.failed)
        assertEquals(listOf("café"), store.items)
    }
}
