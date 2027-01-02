package com.alexafer.sudokuno

import android.content.Intent
import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull
import androidx.compose.ui.test.hasContentDescription
import androidx.compose.ui.test.hasTestTag
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createEmptyComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.compose.ui.test.performTextInput
import androidx.test.core.app.ActivityScenario
import androidx.test.platform.app.InstrumentationRegistry
import androidx.test.uiautomator.UiDevice
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import java.io.File

/**
 * Niveaux notés : la note sur l'accueil, dans la partie, à la fin, dans l'historique et sur une grille reçue ; une ancienne
 * partie garde son niveau. En clair, en sombre et en très grande police (RatedLevelsUITests.swift). Captures dans
 * `files/screenshots/niveaux` de l'app, comme `SudokunoUiTest`.
 */
class RatedLevelsUiTest {
    /** Grille de la banque, notée 3,8 (`tools/puzzle-bank-corpus.txt`). */
    private val bank = "SKN1-B-HB21-6416-6826-84D8-KCN4-0A4R-6G82-H60V-MAN4-2167-F"
    private val oldCode = "SKN1-M-0000-0003-NQK8-NE"

    @get:Rule val rule = createEmptyComposeRule()
    private var scenario: ActivityScenario<MainActivity>? = null
    private val ctx get() = InstrumentationRegistry.getInstrumentation().targetContext
    private val device get() = UiDevice.getInstance(InstrumentationRegistry.getInstrumentation())

    @After fun tearDown() { scenario?.close(); device.executeShellCommand("settings put system font_scale 1.0") }

    private fun launch(theme: String, extra: Intent.() -> Unit = {}) {
        scenario?.close()
        scenario = ActivityScenario.launch(Intent(ctx, MainActivity::class.java).apply {
            putExtra("debugReset", true); putExtra("debugNoGameServices", true)
            putExtra("theme", theme); putExtra("appLanguage", "fr")
            extra()
        })
    }

    private fun snap(name: String) {
        rule.waitForIdle()
        Thread.sleep(700)
        device.takeScreenshot(File(File(ctx.getExternalFilesDir(null), "screenshots/niveaux").apply { mkdirs() }, "$name.png"))
    }

    private fun exists(tag: String) = rule.onAllNodesWithTag(tag, useUnmergedTree = true).fetchSemanticsNodes().isNotEmpty()
    private fun waitTag(tag: String, timeout: Long = 60_000) = rule.waitUntil(timeout) { exists(tag) }
    private fun waitText(text: String, timeout: Long = 30_000) =
        rule.waitUntil(timeout) { rule.onAllNodes(hasText(text, substring = true)).fetchSemanticsNodes().isNotEmpty() }
    private fun tap(tag: String) = rule.onNodeWithTag(tag).performScrollTo().performClick()
    private fun spoken(tag: String) =
        rule.onNodeWithTag(tag).fetchSemanticsNode().config.getOrNull(SemanticsProperties.ContentDescription)?.joinToString() ?: ""
    private fun text(tag: String) =
        rule.onNodeWithTag(tag).fetchSemanticsNode().config.getOrNull(SemanticsProperties.Text)?.joinToString() ?: ""
    private fun row(start: String) = rule.onNode(hasTestTag("historyRow") and hasText(start, substring = true))

    /** Lien reçu par l'app ouverte (`onNewIntent`), comme depuis une autre app. */
    private fun open(url: String) = ctx.startActivity(Intent(Intent.ACTION_VIEW, android.net.Uri.parse(url)).setPackage(ctx.packageName)
        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))

    /** Un indice entier : la grille n'a plus qu'une case vide. */
    private fun finish() {
        rule.onNodeWithTag("hintButton").performClick()
        repeat(2) { waitTag("hintNext", 10_000); rule.onNodeWithTag("hintNext").performClick() }
        waitTag("completionTitle", 15_000)
    }

    private fun visit(mode: String, theme: String) {
        launch(theme) { putExtra("debugPrefillAllBut", 1) }
        waitTag("dailyPlay")
        snap("$mode 01 accueil")
        tap("ratingHelp")
        waitTag("ratingExplanation")
        assertTrue(text("ratingExplanation").startsWith("La technique la plus dure"))
        snap("$mode 02 explication de la note")
        rule.onNodeWithTag("ratingHelpOk").performClick()
        rule.onNodeWithTag("level-L").performScrollTo()
        assertTrue(text("level-F").contains("Sans notes"))
        assertTrue(text("level-M").contains("sans notes"))
        snap("$mode 03 niveaux")
        tap("level-D")

        waitTag("cell-0")
        waitText("Difficile 3,")
        snap("$mode 04 partie")
        finish()
        assertTrue(spoken("gridRating"), spoken("gridRating").startsWith("Note de la grille : Difficile 3,"))
        val node = rule.onNodeWithTag("gridRating").fetchSemanticsNode()
        assertEquals("Explique la note", node.config.getOrNull(SemanticsActions.OnClick)?.label)
        assertTrue("zone de toucher de ${node.size.height} px", node.size.height >= 47 * ctx.resources.displayMetrics.density)
        waitTag("completionScore")
        snap("$mode 05 fin de partie")
        tap("gridRating")
        waitTag("ratingExplanation")
        rule.onNodeWithTag("ratingHelpOk").performClick()
        tap("completionHome")

        // Ancien code Moyen : il garde son niveau ; seul le détail dit où il se placerait aujourd'hui.
        waitTag("dailyPlay")
        open("sudokuno://p/$oldCode")
        waitTag("cell-0")
        waitText("Grille partagée · Moyen")
        finish()
        assertFalse("pas de note à la fin d'une ancienne grille", exists("gridRating"))
        tap("completionHome")
        waitTag("dailyPlay")
        tap("shortcut-Historique")
        waitText("Grille partagée · Moyen")
        assertTrue(rule.onAllNodes(hasText("nouveaux niveaux", substring = true)).fetchSemanticsNodes().isEmpty())
        snap("$mode 06 historique")
        row("Grille partagée · Moyen").performScrollTo().performClick()
        waitTag("playbackNewLevel")
        assertTrue(text("playbackNewLevel"), text("playbackNewLevel").startsWith("Avec les nouveaux niveaux : Difficile 3,"))
        assertFalse(exists("gridRating"))
        rule.onNodeWithTag("playbackSandbox").performScrollTo()
        snap("$mode 07 détail d'une ancienne partie")
        rule.onNodeWithTag("back").performClick()
        row("Difficile 3,").performScrollTo().performClick()
        waitTag("gridRating")
        Thread.sleep(1_500)
        assertFalse(exists("playbackNewLevel"))
        rule.onNodeWithTag("playbackSandbox").performScrollTo()
        snap("$mode 08 détail d'une nouvelle partie")

        // Lien B reçu, puis le même code saisi, et une grille du bac à sable.
        ctx.getSharedPreferences("creator", 0).edit()
            .putString("draft", "1...3...8.8..67....2.5...4....3896..3.......7..6742....6...5.1....81..7.5...7...9").commit()
        launch(theme) { putExtra("debugOpenURL", "sudokuno://p/$bank?t=402&h=1") }
        waitTag("cell-0")
        waitText("Défi · Difficile 3,8")
        snap("$mode 09 lien B reçu")
        rule.onNodeWithTag("gameMenu").performClick()
        waitTag("abandonItem")
        snap("$mode 10 menu de partie")
        rule.onNode(hasText("Copier le code")).performClick()
        waitText("Code copié")
        snap("$mode 11 code copié")
        rule.onNode(hasText("OK")).performClick()
        rule.onNodeWithTag("closeGame").performClick()

        waitTag("dailyPlay")
        tap("shortcut-Entrer un code")
        waitTag("codeField")
        rule.onNodeWithTag("codeField").performTextInput(bank)
        waitText("Difficile 3,8")
        rule.onNodeWithTag("playCode").performScrollTo()
        snap("$mode 12 code saisi")
        rule.onNodeWithTag("back").performClick()
        waitTag("dailyPlay")
        tap("shortcut-Mes grilles")
        rule.onNode(hasText("Reçues")).performClick()
        waitText("Grille partagée · Difficile 3,8")
        snap("$mode 13 Mes grilles")
        rule.onNodeWithTag("back").performClick()
        waitTag("dailyPlay")
        tap("shortcut-Bac à sable")
        waitTag("gridRating")
        assertEquals("Note de la grille : Difficile 3,4", spoken("gridRating"))
        rule.onNodeWithTag("explainCustom").performScrollTo()
        snap("$mode 14 bac à sable")
        rule.onNodeWithTag("back").performClick()
        waitTag("dailyPlay")
        tap("shortcut-Techniques")
        waitTag("techniqueList")
        snap("$mode 15 techniques")
    }

    @Test fun t30_noteEnClair() = visit("clair", "light")
    @Test fun t31_noteEnSombre() = visit("sombre", "dark")
    @Test fun t32_noteEnGrandTexte() {
        device.executeShellCommand("settings put system font_scale 2.0")
        visit("grand texte", "light")
    }

    /** Code B abîmé : message, rien ne s'ouvre. Note fausse : la grille s'ouvre comme une grille créée, avec sa vraie note. */
    @Test fun t33_codesBFaux() {
        launch("light") { putExtra("debugOpenURL", "sudokuno://p/${bank.dropLast(1)}G") }
        waitTag("linkProblem")
        rule.onNodeWithTag("linkProblemOk").performClick()
        // Ligne « code » du corpus : même grille qu'une Facile, note 2,5 écrite à la place.
        open("sudokuno://p/SKN1-B-JF0A-D4Q2-4EJB-50F4-KG8A-ME9T-K2RK-N0SH-3A4W-7C5V-JA4R-0S69")
        waitText("Grille créée · Facile 1,", 60_000)
        assertTrue(rule.onAllNodes(hasContentDescription("2,5", substring = true)).fetchSemanticsNodes().isEmpty())
    }
}
