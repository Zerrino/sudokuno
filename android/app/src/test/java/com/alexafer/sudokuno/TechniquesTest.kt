package com.alexafer.sudokuno

import com.alexafer.sudokuno.i18n.AppLanguage
import com.alexafer.sudokuno.kit.Grid
import com.alexafer.sudokuno.kit.coach.Tactic
import com.alexafer.sudokuno.kit.coach.guide
import com.alexafer.sudokuno.ui.CoachText
import com.alexafer.sudokuno.ui.ExplainState
import com.alexafer.sudokuno.ui.Route
import com.alexafer.sudokuno.ui.Router
import com.alexafer.sudokuno.ui.TechniqueList
import com.alexafer.sudokuno.ui.TechniqueState
import com.alexafer.sudokuno.ui.displayName
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.runBlocking
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertSame
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test

/** Écran « Techniques » : les 124 fiches, la recherche, et l'état des écrans gardé hors de la composition. */
class TechniquesTest {
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Unconfined)

    @Before fun french() = TestSupport.loadTranslations(AppLanguage.FR)
    @After fun cancel() = scope.cancel()

    private fun found(search: String) = TechniqueList.sections(search).flatMap { it.tactics }

    // --- Liste ---

    @Test fun everyTechniqueIsListedOnce() {
        assertEquals(124, Tactic.entries.size)
        assertEquals(Tactic.entries.toSet(), TechniqueList.order.toSet())
        assertEquals(124, TechniqueList.order.size)
        assertEquals("même ordre que les boutons suivante et précédente", TechniqueList.order, found(""))
        assertEquals(Tactic.Family.entries, TechniqueList.sections("").map { it.family })
        for (s in TechniqueList.sections("")) assertEquals("de la plus simple à la plus difficile", s.tactics.sorted(), s.tactics)
    }

    /** Une fiche complète dans chaque langue, sans code de format oublié. */
    @Test fun everyGuideIsComplete() {
        val leftover = Regex("%|\\$[@s]")
        for (language in AppLanguage.entries - AppLanguage.SYSTEM) {
            TestSupport.loadTranslations(language)
            assertEquals(Tactic.Family.entries.size, Tactic.Family.entries.map { it.displayName }.toSet().size)
            for (t in Tactic.entries) {
                val guide = t.guide
                assertNotNull("${t.id} : pas de fiche", guide)
                assertNotNull("${t.id} : pas d'exemple", guide!!.example)
                assertTrue(t.id, guide.spotting.size >= 2)
                for (say in listOf(guide.idea, guide.whenToLook, guide.why, guide.trap) + guide.spotting) {
                    val text = CoachText.text(say)
                    assertTrue("${t.id} : $text", text.length > 5 && !leftover.containsMatchIn(text))
                }
            }
        }
    }

    // --- Recherche ---

    @Test fun searchIgnoresAccentsAndCase() {
        assertEquals(listOf(Tactic.MEDUSA), found("MEDUSE"))
        assertEquals(listOf(Tactic.MEDUSA), found("  méduse "))
        assertTrue(Tactic.entries.filter { "nageoire" in it.displayName }.let { it.isNotEmpty() && found("Nageoire") == it.sortedBy { t -> TechniqueList.order.indexOf(t) } })
        assertTrue(Tactic.UNIQUE_RECTANGLE_1 in found("rectangle unique"))
        assertTrue(found("zzz").isEmpty())
    }

    /** Un nom de famille montre la famille entière, même les techniques qui ne le portent pas. */
    @Test fun familyNameShowsTheWholeFamily() {
        val fish = found("poissons")
        assertEquals(Tactic.entries.filter { it.family == Tactic.Family.FISH }, fish)
        assertTrue(Tactic.X_WING in fish)
        // Dans la langue choisie.
        TestSupport.loadTranslations(AppLanguage.ZH)
        assertEquals(listOf(Tactic.MEDUSA), found(Tactic.MEDUSA.displayName))
    }

    // --- Fiche ---

    @Test fun exampleOpensOnItsFirstBeatAndNextStartsOver() = runBlocking {
        val state = TechniqueState(Tactic.X_WING)
        assertNull(state.example)
        state.load()
        val example = state.example!!
        assertEquals(Tactic.X_WING, example.step.tactic)
        assertEquals(0, state.reading.beat)
        // Rotation : la même fiche n'est pas recalculée et garde sa place.
        state.reading.show(1)
        state.load()
        assertSame(example, state.example)
        assertEquals(1, state.reading.beat)
        state.show(Tactic.FULL_HOUSE)
        assertNull("l'ancien exemple ne reste pas", state.example)
        assertEquals(0, state.reading.beat)
        state.load()
        assertEquals(Tactic.FULL_HOUSE, state.example!!.step.tactic)
    }

    @Test fun proofOpensOnItsOverview() = runBlocking {
        val state = TechniqueState(Tactic.FORCING_CHAIN)
        state.load()
        assertNotNull(state.example!!.step.step!!.proof)
        assertNull(state.reading.beat)
        state.reading.walk(2)
        assertEquals(2, state.reading.walked)
        state.reading.show(0)
        assertNull("jamais les deux à la fois", state.reading.walked)
    }

    /** Une technique pas encore portée (recherche à `null`) : la fiche s'affiche sans exemple, rien ne plante. */
    @Test fun everyExampleLoadsOrIsLeftOut() = runBlocking {
        val missing = ArrayList<String>()
        for (t in Tactic.entries) {
            val state = TechniqueState(t)
            val start = System.nanoTime()
            state.load()
            val ms = (System.nanoTime() - start) / 1_000_000
            assertTrue(t.id, state.searched)
            val step = state.example?.step
            if (step == null) { missing.add(t.id); continue }
            if (ms > 300) println("exemple lent : ${t.id} $ms ms")
            assertEquals(t, step.tactic)
            assertTrue(t.id, step.step!!.beats.isNotEmpty())
        }
        println("exemples calculés : ${Tactic.entries.size - missing.size}, sans exemple pour l'instant (${missing.size}) : $missing")
        assertTrue("les techniques portées ont leur exemple", missing.size <= 45)
    }

    // --- Navigation et rotation (l'état vit dans `Router`, gardé par `AppViewModel`) ---

    @Test fun sheetOpensOverTheCurrentScreen() {
        val router = Router(scope)
        router.push(Route.TECHNIQUES)
        router.openTechnique(Tactic.X_WING)
        assertEquals(Route.TECHNIQUES, router.current)
        assertEquals(Tactic.X_WING, router.technique!!.tactic)
        router.closeTechnique()
        assertNull(router.technique)
        assertEquals(Route.TECHNIQUES, router.current)
    }

    @Test fun explanationIsComputedOnceAndKeepsItsPlace() {
        val grid = Grid.parse("530070000600195000098000060800060003400803001700020006060000280000419005000080079")!!
        val state = ExplainState(grid, scope)
        state.start(true)
        val limit = System.currentTimeMillis() + 20_000
        while (state.explanation == null && System.currentTimeMillis() < limit) Thread.sleep(10)
        val count = state.explanation!!.steps.size
        assertEquals(count, state.steps.size)
        state.reading.show(0)
        state.go(3)
        assertEquals(3, state.index)
        assertNull("une autre étape peut avoir moins de temps", state.reading.beat)
        state.start(true)
        Thread.sleep(200)
        assertEquals("pas de second calcul après une rotation", count, state.steps.size)
        assertEquals(3, state.index)
    }

    @Test fun impossibleGridIsReported() {
        val state = ExplainState(Grid(IntArray(81)), scope)
        state.start(true)
        val limit = System.currentTimeMillis() + 20_000
        while (!state.failed && System.currentTimeMillis() < limit) Thread.sleep(10)
        assertTrue(state.failed)
        assertFalse(state.steps.isNotEmpty())
    }

    /** Quitter l'explication arrête son calcul : plus aucune étape n'arrive ensuite. */
    @Test fun leavingStopsTheWork() {
        val router = Router(scope)
        router.explain(Grid.parse("100007090030020008009600500005300900010080002600004000300000010040000007007000300")!!)
        val state = router.explained!!
        state.start(true)
        val limit = System.currentTimeMillis() + 20_000
        while (state.steps.isEmpty() && System.currentTimeMillis() < limit) Thread.sleep(2)
        router.pop()
        assertEquals(Route.HOME, router.current)
        var last = -1
        while (last != state.steps.size && System.currentTimeMillis() < limit) { last = state.steps.size; Thread.sleep(1500) }
        assertTrue("${state.steps.size} étapes : la grille n'est pas finie", state.steps.last().values.count { it != 0 } < 80)
    }
}
