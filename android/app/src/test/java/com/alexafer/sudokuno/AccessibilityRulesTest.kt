package com.alexafer.sudokuno

import androidx.compose.ui.graphics.Color
import com.alexafer.sudokuno.i18n.AppLanguage
import com.alexafer.sudokuno.kit.Level
import com.alexafer.sudokuno.kit.Sudoku
import com.alexafer.sudokuno.ui.CellFill
import com.alexafer.sudokuno.ui.DarkPalette
import com.alexafer.sudokuno.ui.LightPalette
import com.alexafer.sudokuno.ui.Motion
import com.alexafer.sudokuno.ui.Palette
import com.alexafer.sudokuno.ui.ShareContent
import com.alexafer.sudokuno.ui.StepText
import com.alexafer.sudokuno.ui.summary
import com.alexafer.sudokuno.ui.techniques
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import kotlin.math.pow

/**
 * Règles d'interface de l'audit 04 (mêmes décisions qu'iOS, `AppearanceTests.testThemeContrast`) : une erreur garde son
 * fond rouge pâle et son cadre (I1/I2), contrastes de l'erreur sélectionnée et de la pastille d'indices en clair et en
 * sombre (I2/I3), animations réduites (C4), textes TalkBack des cases et blocs (I7 c), sous-titres des niveaux (I7 b).
 */
class AccessibilityRulesTest {

    // --- Contraste WCAG ---

    private fun channel(c: Float): Double = if (c <= 0.03928f) c / 12.92 else ((c + 0.055) / 1.055).pow(2.4)
    private fun luminance(c: Color) = 0.2126 * channel(c.red) + 0.7152 * channel(c.green) + 0.0722 * channel(c.blue)
    private fun ratio(a: Color, b: Color): Double {
        val (l1, l2) = luminance(a) to luminance(b)
        return (maxOf(l1, l2) + 0.05) / (minOf(l1, l2) + 0.05)
    }

    private val palettes = listOf("clair" to LightPalette, "sombre" to DarkPalette)

    // --- I1 / I2 : erreur ---

    @Test fun errorAlwaysKeepsItsFill() {
        for (hint in listOf(null, CellFill.HINT_CELL, CellFill.HINT_FOCUS, CellFill.HINT_REGION))
            for (selected in listOf(false, true)) for (same in listOf(false, true)) for (related in listOf(false, true)) {
                assertEquals(CellFill.ERROR_FILL, CellFill.resolve(true, hint, selected, same, related))
            }
        // Sans erreur : l'ordre d'origine (indice, sélection, même chiffre, ligne/colonne/bloc).
        assertEquals(CellFill.HINT_CELL, CellFill.resolve(false, CellFill.HINT_CELL, true, true, true))
        assertEquals(CellFill.SELECTION, CellFill.resolve(false, null, true, true, true))
        assertEquals(CellFill.SAME_DIGIT, CellFill.resolve(false, null, false, true, true))
        assertEquals(CellFill.RELATED, CellFill.resolve(false, null, false, false, true))
        assertEquals(CellFill.CLEAR, CellFill.resolve(false, null, false, false, false))
    }

    @Test fun selectedErrorGetsARing() {
        for ((_, p) in palettes) {
            assertEquals(p.accent, CellFill.ring(isError = true, isSelected = true, p = p))
            assertNull(CellFill.ring(isError = true, isSelected = false, p = p))
            assertNull("sélection sans erreur : le fond suffit", CellFill.ring(isError = false, isSelected = true, p = p))
        }
    }

    @Test fun errorContrastInLightAndDark() {
        val failures = ArrayList<String>()
        for ((mode, p) in palettes) {
            val selectedError = CellFill.resolve(true, null, isSelected = true, sameDigit = false, related = false).color(p)
            val checks = listOf(
                // Chiffre rouge en grand (≥ 3:1) sur la case sélectionnée en erreur : le fond rouge pâle est gardé.
                Triple("error-selectedErrorCell", ratio(p.error, selectedError), 3.0),
                Triple("error-errorFill", ratio(p.error, p.errorFill), 3.0),
                Triple("error-board", ratio(p.error, p.board), 3.0),
                // Contour de sélection et cadre d'erreur : éléments graphiques (≥ 3:1).
                Triple("selectionRing-errorFill", ratio(p.accent, p.errorFill), 3.0),
                Triple("errorFrame-errorFill", ratio(p.error, p.errorFill), 3.0),
            )
            for ((name, value, min) in checks) {
                println("contraste $mode/$name = ${"%.2f".format(value)}")
                if (value < min) failures.add("$mode/$name = ${"%.2f".format(value)} < $min")
            }
            // Avant l'audit, le fond de sélection passait avant l'erreur : moins de 3:1 en clair.
            if (mode == "clair") assertTrue(ratio(p.error, p.selection) < 3.0)
        }
        assertEquals(emptyList<String>(), failures)
    }

    // --- I3 : pastille du nombre d'indices (chiffre blanc, petit : 4,5:1) ---

    @Test fun hintBadgeReadableInLightAndDark() {
        for ((mode, p) in palettes) {
            val full = ratio(Color.White, p.accentStrong)
            val empty = ratio(Color.White, p.badgeEmpty)
            println("contraste $mode/hintBadge-white = ${"%.2f".format(full)}, hintBadgeEmpty-white = ${"%.2f".format(empty)}")
            assertTrue("$mode : pastille $full", full >= 4.5)
            assertTrue("$mode : pastille vide $empty", empty >= 4.5)
        }
        // Avant : blanc sur l'accent clair du mode sombre (illisible).
        assertTrue(ratio(Color.White, DarkPalette.accent) < 4.5)
    }

    // --- C4 : animations réduites ---

    @Test fun reducedMotionFollowsTheSystemScale() {
        assertTrue(Motion.isReduced(0f))
        assertFalse(Motion.isReduced(1f))
        assertFalse(Motion.isReduced(0.5f))
    }

    // --- I7 c : TalkBack lit les cases et les blocs en clair, l'écran garde la notation courte ---

    @Test fun spokenCellsAndBoxes() {
        TestSupport.loadTranslations(AppLanguage.FR)
        val i = 1 * 9 + 4 // ligne 2, colonne 5
        assertEquals("L2C5", StepText.cell(i))
        assertEquals("ligne 2, colonne 5", StepText.spoken { StepText.cell(i) })
        val box0 = (0 until 27).first { Sudoku.unitName(it) is Sudoku.UnitKind.Box && (Sudoku.unitName(it) as Sudoku.UnitKind.Box).index == 0 }
        assertEquals("le bloc 1", StepText.unit(box0))
        assertEquals("le bloc en haut à gauche", StepText.spoken { StepText.unit(box0) })
        assertEquals("le bloc en bas à droite", StepText.spoken { StepText.boxName(8) })
        assertFalse("le mode « lu » ne fuit pas", StepText.speaking)
        TestSupport.loadTranslations(AppLanguage.EN)
        assertEquals("row 2, column 5", StepText.spoken { StepText.cell(i) })
        assertEquals("the top-left box", StepText.spoken { StepText.boxName(0) })
    }

    // --- I7 b : niveaux en mots simples, techniques en second ---

    @Test fun levelSubtitlesInPlainWords() {
        TestSupport.loadTranslations(AppLanguage.FR)
        assertEquals(listOf("Pour débuter", "Pour prendre de l'assurance", "Pour joueurs confirmés", "Pour joueurs aguerris",
            "Très difficile : tu valides à la fin", "Les grilles les plus dures du monde"), Level.entries.map { it.summary })
        assertEquals(listOf("Sans notes : chercher où va un chiffre", "Toujours sans notes, mais plus serré", "Intersections, paires, triplets",
            "X-Wing, gratte-ciel, ailes, coloriage", "Poissons à nageoire, ensembles, chaînes", null), Level.entries.map { it.techniques })
        TestSupport.loadTranslations(AppLanguage.EN)
        assertEquals("For beginners", Level.FACILE.summary)
        assertEquals("No notes: find where a number goes", Level.FACILE.techniques)
    }

    // --- C9 : pas d'émoji dans les textes de l'app, ils restent dans les messages partagés ---

    @Test fun hintsTextWithoutEmojiInTheApp() {
        TestSupport.loadTranslations(AppLanguage.FR)
        assertEquals("sans indice", ShareContent.hintsPlain(0, true))
        assertEquals("2 indices", ShareContent.hintsPlain(2, true))
        assertEquals("sans aide", ShareContent.hintsPlain(1, false))
        assertTrue(ShareContent.hintsText(0, true).startsWith("💡"))
    }

    @Suppress("unused") private val keep: Palette = LightPalette
}
