package com.alexafer.sudokuno

import androidx.compose.ui.geometry.Offset
import com.alexafer.sudokuno.i18n.AppLanguage
import com.alexafer.sudokuno.kit.Grid
import com.alexafer.sudokuno.kit.PuzzleCode
import com.alexafer.sudokuno.kit.PuzzleFactory
import com.alexafer.sudokuno.kit.Solver
import com.alexafer.sudokuno.kit.Sudoku
import com.alexafer.sudokuno.kit.coach.CellSet
import com.alexafer.sudokuno.kit.coach.Coach
import com.alexafer.sudokuno.kit.coach.CoachSolver
import com.alexafer.sudokuno.kit.coach.CoachStep
import com.alexafer.sudokuno.kit.coach.CoachedStep
import com.alexafer.sudokuno.kit.coach.InferenceNode
import com.alexafer.sudokuno.kit.coach.Say
import com.alexafer.sudokuno.kit.coach.Tactic
import com.alexafer.sudokuno.model.Settings
import com.alexafer.sudokuno.ui.CoachText
import com.alexafer.sudokuno.ui.LinkGeometry
import com.alexafer.sudokuno.ui.StepText
import com.alexafer.sudokuno.ui.displayName
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test

/** Phrases du Coach : complètes, traduites partout, et vraies sur la grille (`StepTextTests.swift`). Tracé des liens. */
class CoachTextTest {
    @Before fun french() = TestSupport.loadTranslations(AppLanguage.FR)

    private fun explain(code: String): List<CoachedStep> {
        val puzzle = PuzzleFactory.make(PuzzleCode.parse(code)!!)
        return Coach.explain(puzzle.givens, puzzle.solution)!!.steps
    }

    /**
     * « Sa ligne, sa colonne et son bloc contiennent déjà : … » ne cite que des chiffres vraiment posés, et
     * l'explication dit quand d'autres candidats ont été retirés par des étapes précédentes.
     */
    @Test fun nakedSingleSentenceIsTrue() {
        val singles = explain("SKN1-M-75TD-C9X3-P8DR-4C").filter { it.tactic == Tactic.NAKED_SINGLE }
        assertTrue(singles.isNotEmpty())
        for (s in singles) {
            val placed = Sudoku.peers[s.placements[0].cell].map { s.values[it] }.filter { it != 0 }.toSet()
            val text = s.step!!.beats.joinToString(" ") { CoachText.text(it) }
            assertEquals(text, placed.size < 8, text.contains("Des étapes précédentes"))
        }
    }

    /** Sur une grille extrême, un exemple de chaque technique qui y apparaît, essayée seule à chaque étape. */
    private fun toolbox(): List<CoachStep> {
        val grid = Grid.parse(".....6......18...66..23..1.2....8..3..9....7..3....5..3....1..2.7..4.9....5....4.")!!
        val solution = Solver.solutions(grid, limit = 2)!!.single()
        val solver = CoachSolver(grid)
        val out = LinkedHashMap<Tactic, CoachStep>()
        while (!solver.isSolved) {
            for (t in Tactic.entries) if (t !in out && t != Tactic.FORCING_NET) solver.step(t, solution)?.let { out[t] = it }
            solver.apply(solver.nextStep(solution = solution)!!)
        }
        assertTrue("${out.keys}", out.keys.count { it.family == Tactic.Family.EXOTIC } >= 2)
        return out.values.toList()
    }

    /** Aucun code de format ne reste à l'écran, dans aucune langue : une grille courte, une Diabolique, une extrême. */
    @Test fun everySentenceIsFilledIn() {
        val leftover = Regex("%|\\$[@s]")
        for (steps in listOf(explain("SKN1-M-75TD-C9X3-P8DR-4C"), explain("SKN1-D-0000-0003-NQK8-NN")).map { s -> s.mapNotNull { it.step } } + listOf(toolbox())) {
            for (language in AppLanguage.entries - AppLanguage.SYSTEM) {
                TestSupport.loadTranslations(language)
                for (step in steps) {
                    assertTrue(CoachText.title(step).isNotEmpty())
                    for (beat in step.beats) for (text in listOf(CoachText.text(beat), CoachText.spoken(beat)))
                        assertTrue(text, text.isNotEmpty() && !leftover.containsMatchIn(text))
                }
            }
        }
        assertFalse("le mode « lu » ne fuit pas", StepText.speaking)
    }

    @Test fun everyTacticHasItsOwnNameAndATip() {
        for (language in AppLanguage.entries - AppLanguage.SYSTEM) {
            TestSupport.loadTranslations(language)
            assertEquals(Tactic.entries.size, Tactic.entries.map { it.displayName }.toSet().size)
            for (t in Tactic.entries) assertTrue(CoachText.tip(t).isNotEmpty())
        }
    }

    @Test fun lists() {
        assertEquals("1", CoachText.list(listOf("1")))
        assertEquals("1, 3 et 4", CoachText.list(listOf("1", "3", "4")))
        val say = Say("Dans %1\$@, il ne reste qu'une case vide : %2\$@.", Say.Arg.Zone(2), Say.Arg.Cell(20))
        assertEquals("Dans la ligne 3, il ne reste qu'une case vide : L3C3.", CoachText.text(say))
        assertEquals("Dans la ligne 3, il ne reste qu'une case vide : ligne 3, colonne 3.", StepText.spoken { CoachText.text(say) })
    }

    @Test fun uniquenessSettingIsKept() {
        val context = TestContext(TestSupport.tempDir("uniqueness"))
        assertTrue("activé par défaut", Settings(context).uniqueness)
        Settings(context).uniqueness = false
        assertFalse(Settings(context).uniqueness)
    }

    // --- Liens entre candidats ---

    /** Une grille de 996 px (Pixel) : cases de 111 px, la dernière de 108. */
    private val board = LinkGeometry(996f, 111, 6)

    @Test fun linkEndsAreOnTheSmallDigits() {
        assertEquals(Offset(6 + 99 / 6f, 6 + 99 / 6f), board.center(InferenceNode(1, 0)))
        // Dernière case : 108 px seulement, le 9 est au milieu de son dernier tiers.
        val last = 888 + 6 + 96 * 2.5f / 3
        assertEquals(Offset(last, last), board.center(InferenceNode(9, 80)))
        // Groupe de deux cases voisines : entre les deux.
        val a = board.center(InferenceNode(5, 0))
        val b = board.center(InferenceNode(5, 1))
        assertEquals((a + b) / 2f, board.center(InferenceNode(5, CellSet.of(listOf(0, 1)))))
    }

    @Test fun linksNeverLeaveTheBoard() {
        val centers = (0 until 81).flatMap { c -> (1..9).map { board.center(InferenceNode(it, c)) } }
        fun check(p: Offset) = assertTrue("$p", p.x in 0f..996f && p.y in 0f..996f)
        for (a in centers) for (b in centers) {
            val c = board.curve(a, b) ?: continue
            for (k in 0..8) {
                val t = k / 8f
                check(c.start * ((1 - t) * (1 - t)) + c.control * (2 * t * (1 - t)) + c.end * (t * t))
            }
            val (left, right) = board.head(c)
            check(left); check(right)
        }
        assertNull(board.curve(centers[0], centers[0]))
    }
}
