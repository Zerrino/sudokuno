package com.alexafer.sudokuno

import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.lerp
import com.alexafer.sudokuno.kit.CandidateRef
import com.alexafer.sudokuno.kit.Placement
import com.alexafer.sudokuno.kit.coach.Beat
import com.alexafer.sudokuno.kit.coach.CoachStep
import com.alexafer.sudokuno.kit.coach.CoachedStep
import com.alexafer.sudokuno.kit.coach.Paint
import com.alexafer.sudokuno.kit.coach.Tactic
import com.alexafer.sudokuno.kit.coach.guide
import com.alexafer.sudokuno.ui.DarkPalette
import com.alexafer.sudokuno.ui.LegendKind
import com.alexafer.sudokuno.ui.LightPalette
import com.alexafer.sudokuno.ui.LinkGeometry
import com.alexafer.sudokuno.ui.Marks
import com.alexafer.sudokuno.ui.legendKind
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** Couleurs et dessins de l'explication : mêmes priorités que `ExplainBoard.Marks` en Swift, en clair et en sombre. */
class MarksTest {
    private val palettes = listOf(LightPalette, DarkPalette)
    private fun marks(paint: Paint, p: com.alexafer.sudokuno.ui.Palette = LightPalette, removed: List<CandidateRef> = emptyList(),
                      placed: List<Placement> = emptyList(), coloring: Boolean = false) = Marks(paint, removed, placed, coloring, p)
    private fun step(t: Tactic): CoachedStep = t.guide!!.example!!.step(t)!!.first

    // --- Fond des cases ---

    /** Chaque fond l'emporte sur tous ceux qui le suivent : la case 0 les reçoit tous, puis on retire le premier. */
    @Test fun backgroundPriority() {
        for (p in palettes) {
            val removed = listOf(CandidateRef(0, 1))
            val all = Paint(units = listOf(0), otherUnits = listOf(9), cells = listOf(0), otherCells = listOf(0), showsResult = true)
            assertEquals(p.hintCell, marks(all, p, removed, listOf(Placement(0, 2))).background(0))
            assertEquals(p.hintCell.copy(alpha = 0.45f), marks(all, p, removed).background(0))
            assertEquals(p.freeze.copy(alpha = 0.16f), marks(all.copy(cells = emptyList()), p, removed).background(0))
            val zones = all.copy(cells = emptyList(), otherCells = emptyList())
            assertEquals(p.errorFill, marks(zones, p, removed).background(0))
            // Ligne 1 et colonne 1 : mélange à leur croisement, chacune sa teinte ailleurs, rien en dehors.
            val m = marks(zones, p)
            assertEquals(lerp(p.hintRegion, p.coverRegion, 0.5f), m.background(0))
            assertEquals(p.hintRegion, m.background(1))
            assertEquals(p.coverRegion, m.background(9))
            assertEquals(Color.Transparent, m.background(10))
            assertEquals(4, setOf(m.background(0), m.background(1), m.background(9), m.background(10)).size)
        }
    }

    // --- Candidats ---

    /** Posé, puis retiré, exclu, vrai, faux, mis de côté. */
    @Test fun candidatePriority() {
        for (p in palettes) {
            val r = listOf(CandidateRef(40, 5))
            val paint = Paint(faded = r, off = r, on = r, excluded = r)
            assertEquals(p.error, marks(paint, p).color(40, 5))
            assertEquals(p.success, marks(paint.copy(excluded = emptyList()), p).color(40, 5))
            assertEquals(p.freeze, marks(paint.copy(excluded = emptyList(), on = emptyList()), p).color(40, 5))
            assertEquals(p.note.copy(alpha = 0.35f), marks(Paint(faded = r), p).color(40, 5))
            assertNull(marks(Paint(), p).color(40, 5))
            assertEquals("retiré passe devant vrai", p.error, marks(Paint(on = r, showsResult = true), p, removed = r).color(40, 5))
            assertEquals("posé passe devant exclu", p.success, marks(paint.copy(showsResult = true), p, placed = listOf(Placement(40, 5))).color(40, 5))
        }
    }

    /** Le résultat n'apparaît qu'au temps qui le montre ; barrés : les exclus en chemin, puis les retirés à la fin. */
    @Test fun resultOnlyWhenShown() {
        val out = listOf(CandidateRef(3, 4))
        val removed = listOf(CandidateRef(7, 8))
        val before = marks(Paint(excluded = out), removed = removed, placed = listOf(Placement(9, 1)))
        assertEquals(out, before.struck)
        assertNull(before.color(7, 8)); assertNull(before.color(9, 1))
        assertEquals(Color.Transparent, before.background(7)); assertEquals(Color.Transparent, before.background(9))
        val after = marks(Paint(excluded = out, showsResult = true), removed = removed, placed = listOf(Placement(9, 1)))
        assertEquals(removed, after.struck)
        assertEquals(LightPalette.errorFill, after.background(7))
        assertEquals(LightPalette.hintCell, after.background(9))
    }

    /** Aucune technique (chiffre tiré de la solution) : la case est montrée. Un temps hors limites donne la vue d'ensemble. */
    @Test fun revealAndOutOfRangeBeat() {
        val reveal = CoachedStep(IntArray(81), IntArray(81), null, Placement(12, 6))
        assertEquals(LightPalette.hintCell, Marks(reveal, null, LightPalette).background(12))
        assertEquals(LightPalette.success, Marks(reveal, null, LightPalette).color(12, 6))
        val s = step(Tactic.X_WING)
        val overview = Marks(s, null, LightPalette)
        val outside = Marks(s, 99, LightPalette)
        assertEquals(s.eliminations, overview.struck)
        assertEquals(overview.struck, outside.struck)
        assertEquals((0 until 81).map { overview.background(it) }, (0 until 81).map { outside.background(it) })
        // Le premier temps ne montre pas encore le résultat.
        assertTrue(Marks(s, 0, LightPalette).struck.isEmpty())
    }

    // --- Formes ---

    @Test fun shapesOnlyForColoring() {
        val paint = Paint(on = listOf(CandidateRef(1, 1)), off = listOf(CandidateRef(2, 1)))
        val colored = marks(paint, coloring = true)
        assertEquals(paint.on, colored.circles); assertEquals(paint.off, colored.squares)
        assertTrue(colored.hasDrawing)
        val plain = marks(paint)
        assertTrue(plain.circles.isEmpty() && plain.squares.isEmpty())
        assertFalse(plain.hasDrawing)
        // Par le vrai chemin : un coup de coloriage a ses deux formes, un X-Wing n'en a pas.
        val m = Marks(step(Tactic.SIMPLE_COLORING), null, LightPalette)
        assertTrue(m.circles.isNotEmpty() && m.squares.isNotEmpty())
        assertTrue(Marks(step(Tactic.X_WING), null, LightPalette).circles.isEmpty())
    }

    /** Quatre coins fermés : un cadre. Une boucle plus longue, ou ouverte : un trait. */
    @Test fun rectangleOutline() {
        assertEquals(0..3 to 1..5, marks(Paint(path = listOf(1, 5, 32, 28, 1))).rectangle)
        assertNull("ouvert", marks(Paint(path = listOf(1, 5, 32, 28))).rectangle)
        assertNull("boucle de six", marks(Paint(path = listOf(1, 5, 32, 34, 7, 3, 1))).rectangle)
        assertNull("trois colonnes", marks(Paint(path = listOf(1, 5, 33, 28, 1))).rectangle)
        assertTrue(marks(Paint(path = listOf(1, 5))).hasDrawing)
        assertTrue(Marks(step(Tactic.UNIQUE_RECTANGLE_1), 0, LightPalette).rectangle != null)
    }

    /** Une grille de 996 px : cases de 111 px, la dernière de 108 (`LinkGeometry`). */
    @Test fun outlineGeometry() {
        val g = LinkGeometry(996f, 111, 6)
        val inset = 996 / 9f * 0.04f
        assertEquals(Rect(0f, 0f, 996f, 996f).deflate(inset), g.frame(0..8, 0..8))
        assertEquals(Rect(111f, 222f, 333f, 444f).deflate(inset), g.frame(2..3, 1..2))
        assertEquals(Offset(55.5f, 55.5f), g.center(0))
        val (a, b) = g.segment(0, 3)
        assertEquals("le trait part hors du chiffre", 55.5f + 0.4f * 996 / 9, a.x, 0.01f)
        assertEquals(55.5f + 333 - 0.4f * 996 / 9, b.x, 0.01f)
    }

    // --- Vraies explications ---

    /** Un poisson montre ses deux sortes de zones, et la case commune se distingue des deux. */
    @Test fun finnedFishShowsBothKindsOfZones() {
        val s = step(Tactic.FINNED_X_WING)
        val paints = s.step!!.beats.map { it.paint } + s.step!!.overview
        assertTrue(paints.any { it.units.isNotEmpty() && it.otherUnits.isNotEmpty() })
        for (p in palettes) assertNotEquals(p.hintRegion, p.coverRegion)
    }

    /** La légende ne dit que ce que le coup montre. */
    @Test fun legendOnlyWhenUseful() {
        assertNull(legendKind(step(Tactic.FULL_HOUSE).step!!))
        assertEquals(LegendKind.LINKS, legendKind(step(Tactic.XY_CHAIN).step!!))
        val excluding = Tactic.entries.filter { it < Tactic.X_CHAIN }.mapNotNull { t -> t.guide!!.example!!.step(t)?.first?.step }
            .filter { s: CoachStep -> s.links.isEmpty() && s.branches.isEmpty() && s.beats.any { b: Beat -> b.paint.excluded.isNotEmpty() } }
        assertTrue(excluding.isNotEmpty())
        for (s in excluding) assertEquals(LegendKind.EXCLUDED, legendKind(s))
    }
}
