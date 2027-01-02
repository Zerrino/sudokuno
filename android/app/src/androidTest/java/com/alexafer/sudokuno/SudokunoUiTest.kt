package com.alexafer.sudokuno

import android.content.Intent
import android.graphics.Bitmap
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull
import androidx.compose.ui.test.SemanticsNodeInteraction
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.assertIsEnabled
import androidx.compose.ui.test.assertIsNotEnabled
import androidx.compose.ui.test.hasAnyAncestor
import androidx.compose.ui.test.hasContentDescription
import androidx.compose.ui.test.hasTestTag
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.isToggleable
import androidx.compose.ui.test.junit4.ComposeTestRule
import androidx.compose.ui.test.junit4.createEmptyComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performImeAction
import androidx.compose.ui.test.performScrollTo
import androidx.compose.ui.test.performTextInput
import androidx.test.core.app.ActivityScenario
import androidx.test.platform.app.InstrumentationRegistry
import com.alexafer.sudokuno.kit.DayStamp
import com.alexafer.sudokuno.kit.coach.InferenceNode
import com.alexafer.sudokuno.ui.LinkGeometry
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import java.io.File
import kotlin.math.roundToInt

/** Parcours joués dans l'émulateur (équivalents des tests d'interface iOS), avec captures. */
class SudokunoUiTest {
    @get:Rule val rule = createEmptyComposeRule()
    private var scenario: ActivityScenario<MainActivity>? = null
    private val ctx get() = InstrumentationRegistry.getInstrumentation().targetContext

    @After fun tearDown() { scenario?.close() }

    private fun launch(prefill: Int = 0, language: String? = "fr", theme: String = "light", reset: Boolean = true, extra: Intent.() -> Unit = {}) {
        val intent = Intent(ctx, MainActivity::class.java).apply {
            if (reset) putExtra("debugReset", true)
            putExtra("debugNoGameServices", true)
            putExtra("theme", theme)
            language?.let { putExtra("appLanguage", it) }
            if (prefill > 0) putExtra("debugPrefillAllBut", prefill)
            extra()
        }
        scenario = ActivityScenario.launch(intent)
    }

    private fun snap(name: String) {
        rule.waitForIdle()
        Thread.sleep(400)
        val dir = File(ctx.getExternalFilesDir(null), "screenshots").apply { mkdirs() }
        androidx.test.uiautomator.UiDevice.getInstance(InstrumentationRegistry.getInstrumentation()).takeScreenshot(File(dir, "$name.png"))
    }

    private fun ComposeTestRule.waitTag(tag: String, timeout: Long = 30_000) =
        waitUntil(timeout) { onAllNodesWithTag(tag, useUnmergedTree = true).fetchSemanticsNodes().isNotEmpty() }

    private fun ComposeTestRule.waitText(text: String, timeout: Long = 10_000) =
        waitUntil(timeout) { onAllNodes(hasText(text, substring = true)).fetchSemanticsNodes().isNotEmpty() }

    private fun description(tag: String): String =
        rule.onNodeWithTag(tag).fetchSemanticsNode().config.getOrNull(SemanticsProperties.ContentDescription)?.joinToString() ?: ""

    private fun emptyCells(): List<String> = (0 until 81).map { "cell-$it" }.filter { description(it).contains("vide") }

    private fun useHint() {
        rule.onNodeWithTag("hintButton").performClick()
        rule.waitTag("hintNext", 5_000)
        rule.onNodeWithTag("hintNext").performClick()
        rule.onNodeWithTag("hintNext").performClick()
        rule.waitForIdle()
    }

    private fun tap(tag: String): SemanticsNodeInteraction = rule.onNodeWithTag(tag).performScrollTo().performClick()

    @Test fun t1_partieFacileComplete() {
        launch(prefill = 3)
        rule.waitTag("level-F")
        snap("01-accueil")
        rule.onNodeWithTag("level-F").performClick()
        rule.waitTag("cell-0")
        snap("02-partie")

        // Plus de bouton Annuler : on corrige avec Effacer.
        assert(rule.onAllNodesWithTag("undoButton").fetchSemanticsNodes().isEmpty())
        val target = emptyCells().first()
        rule.onNodeWithTag(target).performClick()
        val firstFree = emptyCells()[1]
        rule.onNodeWithTag(firstFree).performClick()
        val freeKey = (1..9).first { d ->
            !rule.onNodeWithTag("key-$d").fetchSemanticsNode().config.contains(SemanticsProperties.Disabled)
        }
        rule.onNodeWithTag("key-$freeKey").performClick()
        rule.waitForIdle()
        rule.onNodeWithTag("eraseButton").performClick()
        rule.waitForIdle()
        assertTrue("Effacer doit vider la case", description(firstFree).contains("vide"))
        rule.onNodeWithTag(target).performClick()
        for (d in 1..9) {
            val before = description("mistakes")
            rule.onNodeWithTag("key-$d").performClick()
            rule.waitForIdle()
            if (description("mistakes") != before) {
                snap("03-erreur")
                rule.onNodeWithTag("eraseButton").performClick()
                rule.waitForIdle()
                assertTrue(description(target).contains("vide"))
                break
            }
            break
        }
        // Notes
        emptyCells().firstOrNull()?.let { cell ->
            rule.onNodeWithTag(cell).performClick()
            rule.onNodeWithTag("notesButton").performClick()
            (1..9).map { "key-$it" }.take(3).forEach { rule.onNodeWithTag(it).performClick() }
            snap("04-notes")
            // Notes retirées : posées au hasard, elles peuvent être fausses et demander un 4e indice (il n'y en a que 3).
            (1..9).map { "key-$it" }.take(3).forEach { rule.onNodeWithTag(it).performClick() }
            rule.onNodeWithTag("notesButton").performClick()
        }
        // Indices jusqu'à la fin
        var n = 0
        while (n++ < 6) {
            rule.waitForIdle()
            if (rule.onAllNodesWithTag("completionTitle", useUnmergedTree = true).fetchSemanticsNodes().isNotEmpty()) break
            useHint()
        }
        rule.waitTag("completionTitle", 10_000)
        snap("05-victoire")
        rule.onNodeWithTag("completionHome").performClick()
        rule.waitTag("level-L")
        assertTrue("aucun niveau verrouillé", rule.onAllNodes(hasText("débloquer", substring = true)).fetchSemanticsNodes().isEmpty())
    }

    @Test fun t2_grilleDuJourEtSerie() {
        launch(prefill = 1)
        rule.waitTag("dailyPlay")
        rule.onNodeWithTag("dailyPlay").performClick()
        rule.waitTag("cell-0")
        useHint()
        rule.waitTag("completionTitle", 10_000)
        rule.waitText("1 jour de série")
        snap("06-victoire-du-jour")
        tap("completionHome")
        rule.waitText("1 jour de série")
        rule.onNodeWithTag("streakCard").performClick()
        val day = DayStamp.today().date.dayOfMonth
        rule.waitUntil(5_000) { rule.onAllNodes(hasContentDescription("$day, réussi")).fetchSemanticsNodes().isNotEmpty() }
        rule.waitUntil(5_000) { rule.onAllNodes(hasContentDescription("1, non joué")).fetchSemanticsNodes().isNotEmpty() || day == 1 }
        snap("07-serie")
    }

    @Test fun t3_codeEtModeSombre() {
        launch(theme = "dark")
        rule.waitTag("level-F")
        snap("08-accueil-sombre")
        tap("shortcut-Entrer un code")
        rule.waitTag("codeField")
        rule.onNodeWithTag("codeField").performTextInput("skn1-d-0000-0000-0000-2j")
        rule.waitText("Grille trouvée")
        snap("09-code")
        tap("playCode")
        rule.waitTag("cell-0")
        assertTrue(description("cell-0").contains("3"))
        snap("10-grille-partagee-sombre")
        // La grille reçue apparaît dans « Mes grilles ».
        rule.onNodeWithTag("closeGame").performClick()
        rule.waitTag("back")
        rule.onNodeWithTag("back").performClick()
        rule.waitTag("level-F")
        tap("shortcut-Mes grilles")
        rule.onNode(hasText("Reçues")).performClick()
        rule.waitText("Grille partagée · Difficile")
        rule.waitText("En cours")
        snap("11-mes-grilles-recues")
    }

    @Test fun t4_createur() {
        ctx.getSharedPreferences("creator", 0).edit()
            .putString("draft", ".".repeat(18) + "001806400008102900700000008006708200002609500800203009005010300").commit()
        launch()
        rule.waitTag("level-F")
        tap("shortcut-Bac à sable")
        rule.waitText("Plusieurs solutions possibles")
        snap("11-createur-plusieurs")
        rule.onNodeWithTag("create-0").performClick()
        rule.onNodeWithTag("createKey-7").performClick()
        rule.waitText("Conflit")
        snap("12-createur-conflit")
        rule.onNodeWithTag("createKey-7").performClick()
        // Suivre les suggestions : après chaque ajout, attendre que l'analyse compte un chiffre de plus.
        var clues = 25 // chiffres du brouillon
        var n = 0
        while (rule.onAllNodesWithTag("validPuzzle", useUnmergedTree = true).fetchSemanticsNodes().isEmpty() && n++ < 20) {
            if (rule.onAllNodesWithTag("addSuggestion").fetchSemanticsNodes().isEmpty()) { Thread.sleep(300); continue }
            tap("addSuggestion")
            clues++
            rule.waitText("$clues chiffres")
            rule.waitUntil(5_000) {
                rule.onAllNodesWithTag("addSuggestion").fetchSemanticsNodes().isNotEmpty() ||
                    rule.onAllNodesWithTag("validPuzzle", useUnmergedTree = true).fetchSemanticsNodes().isNotEmpty()
            }
            Thread.sleep(400)
        }
        rule.waitTag("validPuzzle", 5_000)
        rule.onNodeWithTag("customCode").performScrollTo()
        snap("13-createur-valide")
        tap("playCustom")
        rule.waitTag("cell-0")
        // Terminé : la grille est enregistrée, l'éditeur repart à vide, elle est dans « Mes grilles ».
        rule.onNodeWithTag("closeGame").performClick()
        rule.waitTag("creatorDone")
        tap("creatorDone")
        rule.waitText("Grille enregistrée")
        rule.onNodeWithTag("savedOk").performClick()
        rule.waitUntil(5_000) { rule.onAllNodesWithTag("creatorDone").fetchSemanticsNodes().isEmpty() }
        snap("13b-createur-termine")
        rule.onNodeWithTag("back").performClick()
        rule.waitTag("level-F")
        tap("shortcut-Mes grilles")
        rule.waitText("Grille créée")
        snap("13c-mes-grilles-creees")
    }

    @Test fun t5_plusieursPartiesEtHistorique() {
        launch(prefill = 30)
        repeat(2) {
            rule.waitTag("level-F")
            tap("level-F")
            rule.waitTag("cell-0")
            rule.onNodeWithTag("closeGame").performClick()
        }
        rule.waitText("+ 1 autre partie en cours")
        snap("14-deux-parties")
        tap("shortcut-Historique")
        rule.waitText("En cours")
        assertEquals(2, rule.onAllNodesWithTag("historyRow").fetchSemanticsNodes().size)
        snap("15-historique")
        rule.onAllNodesWithTag("historyRow")[0].performClick()
        rule.waitTag("cell-0", 10_000)
    }

    @Test fun t6_abandonEtReprise() {
        launch(prefill = 30)
        rule.waitTag("level-F"); tap("level-F"); rule.waitTag("cell-0")
        // Au plus 30 cases vides : une grille Facile peut avoir jusqu'à 60 chiffres donnés.
        val empty = emptyCells().size
        assertTrue("$empty cases vides", empty in 1..30)
        val target = emptyCells().first()
        rule.onNodeWithTag(target).performClick()
        rule.onNodeWithTag("notesButton").performClick()
        rule.onNodeWithTag("key-1").performClick()
        rule.onNodeWithTag("notesButton").performClick()
        rule.onNodeWithTag("gameMenu").performClick()
        rule.waitTag("abandonItem", 5_000)
        rule.onNodeWithTag("abandonItem").performClick()
        rule.waitTag("confirmAbandon", 5_000)
        snap("16-confirmation-abandon")
        rule.onNodeWithTag("confirmAbandon").performClick()
        rule.waitTag("level-F")
        assertTrue(rule.onAllNodes(hasText("Reprendre", substring = true)).fetchSemanticsNodes().isEmpty())
        tap("shortcut-Historique")
        rule.waitText("Abandonnée")
        snap("17-historique-abandon")
        rule.onAllNodesWithTag("historyRow")[0].performClick()
        rule.waitTag("cell-0", 10_000)
        assertEquals(empty, emptyCells().size)
        val notes = description(target)
        assertTrue("notes conservées : $notes", notes.contains("notes") || !notes.contains("vide"))
        snap("18-partie-reprise")
    }

    @Test fun t7_langues() {
        launch(language = "en")
        rule.waitText("Daily Sudoku")
        rule.waitTag("level-L")
        assertTrue("no locked level", rule.onAllNodes(hasText("unlock", substring = true)).fetchSemanticsNodes().isEmpty())
        for (letter in listOf("F", "M", "D", "E", "X", "L")) rule.onNodeWithTag("level-$letter").performScrollTo().assertIsEnabled()
        snap("19-english")
        scenario?.close()
        launch(language = "zh-Hans")
        rule.waitText("每日数独")
        snap("20-chinese")
        scenario?.close()
        // Changement de langue depuis les réglages
        launch(language = null)
        rule.waitTag("settingsButton")
        rule.onNodeWithTag("settingsButton").performClick()
        tap("languagePicker")
        rule.onNodeWithText("Nederlands").performClick()
        rule.waitText("Instellingen")
        snap("21-instellingen")
        tap("languagePicker")
        rule.onNodeWithText("Français").performClick()
        rule.waitText("Réglages")
        rule.onNodeWithTag("legalLink").performScrollTo()
        rule.waitText("Soutenir Sudokuno")
        snap("22-reglages")
    }

    /** Niveau Légende : ouvert dès le premier lancement, liste des grilles célèbres, une grille jouée jusqu'au bout. */
    @Test fun t8_legende() {
        launch(prefill = 1)
        rule.waitTag("level-L")
        snap("90-accueil-legende")
        tap("level-L")
        rule.waitTag("legend-escargot")
        rule.waitText("Pas encore résolue")
        snap("91-liste-legendes")
        tap("legend-escargot")
        rule.waitTag("cell-0")
        rule.waitText("AI Escargot")
        snap("92-partie-escargot")
        // Légende : mode validation. Rien n'est signalé, et la grille pleine ne se termine pas toute seule.
        rule.onNodeWithTag("strictMode", useUnmergedTree = true).assertExists()
        // Légende : ni bouton ni compteur d'indices.
        assertTrue(rule.onAllNodesWithTag("hintButton").fetchSemanticsNodes().isEmpty())
        rule.onNode(hasText("Sans aide", substring = true), useUnmergedTree = true).assertExists()
        // Une seule case vide : le seul chiffre encore disponible sur le pavé est le bon.
        rule.onNodeWithTag(emptyCells().first()).performClick()
        (1..9).first { !rule.onNodeWithTag("key-$it").fetchSemanticsNode().config.contains(SemanticsProperties.Disabled) }
            .let { rule.onNodeWithTag("key-$it").performClick() }
        rule.waitTag("validateButton", 10_000)
        assert(rule.onAllNodesWithTag("completionTitle", useUnmergedTree = true).fetchSemanticsNodes().isEmpty())
        rule.onNodeWithTag("validateButton").performClick()
        rule.waitTag("completionTitle", 10_000)
        snap("93-legende-reussie")
        tap("completionHome")
        rule.waitTag("legend-escargot")
        rule.waitText("Résolue")
        snap("94-legende-resolue")
    }

    @Test fun t9_explicationEtAidesDuCreateur() {
        // Créateur : complétion automatique, chiffres en trop, puis résolution expliquée de la grille créée.
        ctx.getSharedPreferences("creator", 0).edit()
            .putString("draft", ".".repeat(18) + "001806400008102900700000008006708200002609500800203009005010300").commit()
        launch()
        rule.waitTag("level-F")
        tap("shortcut-Bac à sable")
        rule.waitTag("autoComplete")
        tap("autoComplete")
        rule.waitTag("validPuzzle", 10_000)
        rule.waitTag("explainCustom", 10_000)
        rule.onNodeWithTag("explainCustom").performScrollTo()
        snap("95-createur-aides")
        tap("explainCustom")
        rule.waitTag("explainProgress")
        rule.waitText("Étape 1 sur")
        snap("96-explication-debut")
        tap("explainNext")
        rule.waitText("Étape 2 sur")
        tap("explainPrevious")
        rule.waitText("Étape 1 sur")
        rule.onNodeWithTag("back").performClick()
        rule.waitTag("validPuzzle")
        scenario?.close()

        // Grille Diabolique : on saute aux étapes clés, puis on va jusqu'au bout.
        launch { putExtra("debugExplain", ".146..2....72.5...5.....8.64....9....9.1.3.7....4....11.2.....4...8.29....8..476.") }
        rule.waitTag("explainProgress")
        rule.waitText("sur 61")
        var keys = 0
        while (rule.onAllNodesWithTag("explainNextKey").fetchSemanticsNodes().isNotEmpty() && keys < 40) {
            tap("explainNextKey")
            rule.waitForIdle()
            if (keys == 0) rule.onNodeWithTag("explainTechnique").assertExists()
            if (++keys == 6) snap("97-explication-chaine")
        }
        assert(keys in 5..30) { "étapes clés : $keys" }
        var guard = 0
        while (rule.onAllNodesWithTag("explainDone").fetchSemanticsNodes().isEmpty() && guard++ < 80) {
            tap("explainNext")
            rule.waitForIdle()
        }
        rule.waitTag("explainDone")
        rule.waitText("Grille résolue")
        snap("98-explication-fin")
        scenario?.close()

        // Fin de partie : le bouton mène à la résolution expliquée de la grille jouée.
        launch(prefill = 1)
        rule.waitTag("level-F")
        tap("level-F")
        rule.waitTag("cell-0")
        useHint()
        rule.waitTag("completionExplain", 10_000)
        tap("completionExplain")
        rule.waitTag("explainProgress")
        rule.waitText("Étape 1 sur")
    }

    @Test fun t10_historiqueErreursEtReplay() {
        launch(prefill = 3)
        rule.waitTag("level-F")
        tap("level-F")
        rule.waitTag("cell-0")
        // Deux chiffres différents dans la même case : au moins l'un des deux est une erreur.
        val target = emptyCells().first()
        rule.onNodeWithTag(target).performClick()
        val keys = (1..9).filter { d -> !rule.onNodeWithTag("key-$d").fetchSemanticsNode().config.contains(SemanticsProperties.Disabled) }
        for (d in keys.take(2)) { rule.onNodeWithTag("key-$d").performClick(); rule.waitForIdle() }
        rule.onNodeWithTag("eraseButton").performClick()
        rule.waitForIdle()
        var n = 0
        while (n++ < 4 && rule.onAllNodesWithTag("completionTitle", useUnmergedTree = true).fetchSemanticsNodes().isEmpty()) useHint()
        rule.waitTag("completionTitle", 10_000)
        tap("completionHome")
        rule.waitTag("level-F")
        tap("shortcut-Historique")
        // L'historique affiche le nombre d'erreurs de la partie.
        rule.waitText("erreur")
        snap("99-historique-erreurs")
        // Toucher la partie terminée montre la grille telle qu'elle a été laissée : pleine, avec ses erreurs comptées.
        rule.onAllNodesWithTag("historyRow")[0].performClick()
        rule.waitTag("playbackProgress")
        rule.waitTag("playbackSummary")
        rule.waitText("erreur")
        assert(rule.onAllNodes(hasText("Coup 0 sur", substring = true)).fetchSemanticsNodes().isEmpty()) { "on doit ouvrir sur la fin de la partie" }
        tap("playbackNextMistake")
        rule.waitText("pas le bon chiffre")
        snap("99b-replay-erreur")
        tap("playbackNext")
        rule.waitForIdle()
        tap("playbackPrevious")
        rule.waitText("pas le bon chiffre")
    }

    @Test fun t11_legendeExpliqueeParLAbsurde() {
        // AI Escargot : plus aucune case « révélée », les coups durs sont des preuves par l'absurde rédigées.
        launch { putExtra("debugExplain", "100007090030020008009600500005300900010080002600004000300000010040000007007000300") }
        rule.waitTag("explainProgress", 60_000)
        var found = false
        val end = System.currentTimeMillis() + 120_000
        while (!found && System.currentTimeMillis() < end) {
            found = rule.onAllNodesWithTag("explainProof", useUnmergedTree = true).fetchSemanticsNodes().isNotEmpty()
            if (found) break
            if (rule.onAllNodesWithTag("explainNextKey").fetchSemanticsNodes().isNotEmpty()) tap("explainNextKey") else Thread.sleep(500)
            rule.waitForIdle()
        }
        assertTrue("Une preuve par l'absurde doit être affichée", found)
        rule.waitText("On raisonne par l'absurde")
        rule.waitText("Contradiction")
        snap("99c-explication-legende")
        // Le coach : comment repérer la technique, puis l'hypothèse déroulée sur la grille.
        rule.onNodeWithTag("explainTip", useUnmergedTree = true).assertExists()
        tap("explainWalk")
        rule.waitTag("explainHypothesis")
        repeat(3) { if (rule.onAllNodesWithTag("explainWalkForward").fetchSemanticsNodes().isNotEmpty()) tap("explainWalkForward"); rule.waitForIdle() }
        snap("99d-hypothese-deroulee")
        tap("explainWalkStop")
        rule.waitTag("explainBoard")
    }

    /** Le raisonnement suivi sur la grille, temps par temps, sur une grille qui demande une chaîne (`test11b` d'iOS). */
    @Test fun t11b_coachTempsParTemps() = coach("light")
    @Test fun t11c_coachTempsParTempsSombre() = coach("dark")

    private fun has(tag: String) = rule.onAllNodesWithTag(tag, useUnmergedTree = true).fetchSemanticsNodes().isNotEmpty()
    private fun text(tag: String) =
        rule.onNodeWithTag(tag).fetchSemanticsNode().config.getOrNull(SemanticsProperties.Text)?.joinToString() ?: ""

    private fun coach(theme: String) {
        val grid = "9..31..8.....7...586.5.4..16.......2...84....3....7.....1...2...8....37..9.....18"
        ctx.getSharedPreferences("creator", 0).edit().putString("draft", grid).commit()
        launch(theme = theme)
        rule.waitTag("level-F")
        tap("shortcut-Bac à sable")
        rule.waitTag("explainCustom", 10_000)
        tap("explainCustom")
        rule.waitTag("explainProgress")
        rule.waitUntil(60_000) { !has("explainComputing") }
        assertTrue("pas de légende hors des chaînes", !has("explainLegend"))
        snap("97a-coach-premiere-etape-$theme")
        var tries = 0
        while (!text("explainTechnique").contains("AIC") && tries++ < 40) { tap("explainNextKey"); rule.waitForIdle() }
        assertTrue("La grille demande une chaîne", text("explainTechnique").contains("AIC"))
        // Nouvelle étape : on relit depuis le haut, sans avoir à remonter.
        rule.onNodeWithTag("explainTechnique").assertIsDisplayed()
        snap("97b-coach-chaine-ensemble-$theme")
        checkNotesAreWhereLinksEnd()
        assertTrue(description("explainBeat-1").contains("ligne 2, colonne 2"))
        tap("explainBeats")
        rule.waitTag("explainCurrentBeat")
        rule.onNodeWithTag("explainTechnique").assertIsDisplayed()
        assertTrue("seule la phrase en cours est affichée", !has("explainReason") && !has("explainBeat-1"))
        rule.onNodeWithTag("explainBeatBack").assertIsNotEnabled()
        rule.waitText("1 / 10")
        tap("explainBeatForward")
        tap("explainBeatForward")
        rule.waitText("3 / 10")
        rule.onNodeWithTag("explainLegend").assertExists()
        snap("97c-coach-deuxieme-lien-$theme")
        repeat(7) { tap("explainBeatForward") }
        rule.waitText("10 / 10")
        rule.onNodeWithTag("explainBeatForward").assertIsNotEnabled()
        snap("97d-coach-conclusion-$theme")
        // L'étape suivante a moins de temps : on revient à sa vue d'ensemble.
        val progress = text("explainProgress")
        tap("explainNext")
        rule.waitUntil(5_000) { text("explainProgress") != progress }
        assertTrue(has("explainReason") && !has("explainCurrentBeat"))
        tap("explainPrevious")
        // Toucher un temps le montre directement.
        rule.waitTag("explainBeat-1")
        tap("explainBeat-1")
        rule.waitTag("explainCurrentBeat")
        rule.waitText("2 / 10")
        tap("explainBeatStop")
        rule.waitTag("explainBeats")
    }

    /** Les petits chiffres sont, au pixel près, là où les liens commencent et finissent (`LinkGeometry`). */
    private fun checkNotesAreWhereLinksEnd() {
        val frame = rule.onNodeWithTag("explainBoard").fetchSemanticsNode()
        val side = frame.size.width
        val density = ctx.resources.displayMetrics.density
        val cell = side / density / 9
        val geometry = LinkGeometry(side.toFloat(), (cell * density).roundToInt(), (cell * 0.05f * density).roundToInt())
        var notes = 0
        var worst = 0f
        for (node in rule.onAllNodes(hasAnyAncestor(hasTestTag("explainBoard")), useUnmergedTree = true).fetchSemanticsNodes()) {
            val digit = node.config.getOrNull(SemanticsProperties.Text)?.joinToString()?.toIntOrNull() ?: continue
            // Position dans la fenêtre, sans la coupe des bords ; un chiffre posé est deux fois plus haut qu'une note.
            if (node.size.height > side / 9 * 0.45f) continue
            val center = node.positionInRoot - frame.positionInRoot + Offset(node.size.width / 2f, node.size.height / 2f)
            val index = (center.y / (side / 9f)).toInt() * 9 + (center.x / (side / 9f)).toInt()
            worst = maxOf(worst, (geometry.center(InferenceNode(digit, index)) - center).getDistance())
            notes++
        }
        android.util.Log.i("SudokunoUiTest", "notes mesurées : $notes, écart maximal avec les liens : $worst px (case : ${side / 9f} px)")
        assertTrue("$notes notes mesurées", notes > 80)
        assertTrue("écart de $worst px", worst <= 2f)
    }

    /** Accueil → Techniques → une fiche, son exemple déroulé jusqu'au bout, puis la technique suivante (`test15` d'iOS). */
    @Test fun t15b_fichesDeTechniques() {
        launch()
        rule.waitTag("level-F")
        tap("shortcut-Techniques")
        rule.waitTag("technique-fullHouse")
        snap("100-techniques-liste")
        rule.onNodeWithTag("techniqueSearch").performTextInput("x-wing")
        rule.waitTag("technique-xWing")
        rule.onNodeWithTag("technique-xWing").performClick()
        rule.waitTag("explainCurrentBeat", 10_000)
        assertEquals("X-Wing", text("techniqueName"))
        var guard = 0
        while (!rule.onNodeWithTag("explainBeatForward").fetchSemanticsNode().config.contains(SemanticsProperties.Disabled) && guard++ < 20) tap("explainBeatForward")
        rule.onNodeWithTag("explainBoard").assertIsDisplayed()
        snap("101-fiche-x-wing")
        // Changer de technique depuis le dernier temps : le nouvel exemple peut en avoir moins.
        tap("techniqueNext")
        rule.waitUntil(5_000) { text("techniqueName") == "Swordfish" }
        rule.onNodeWithTag("back").performClick()
        rule.waitTag("technique-xWing") // la recherche est gardée
        assertTrue(!has("technique-fullHouse"))
    }

    /** Le réglage « Techniques de solution unique » change l'explication. */
    @Test fun t11d_sansSolutionUnique() {
        val grid = "9..31..8.....7...586.5.4..16.......2...84....3....7.....1...2...8....37..9.....18"
        fun usesUniqueness(): Boolean {
            launch { putExtra("debugExplain", grid) }
            rule.waitTag("explainProgress")
            rule.waitText("Techniques utilisées", 60_000)
            val found = rule.onAllNodes(hasText("Rectangle caché")).fetchSemanticsNodes().isNotEmpty()
            scenario?.close()
            return found
        }
        fun toggle() {
            launch()
            rule.waitTag("settingsButton")
            rule.onNodeWithTag("settingsButton").performClick()
            rule.waitTag("uniquenessToggle")
            rule.onNodeWithTag("uniquenessToggle").performScrollTo()
            rule.onNode(isToggleable() and hasAnyAncestor(hasTestTag("uniquenessToggle"))).performClick()
            snap("97e-reglage-solution-unique")
            scenario?.close()
        }
        assertTrue("activé par défaut", usesUniqueness())
        toggle()
        try { assertTrue("désactivé : un autre chemin", !usesUniqueness()) } finally { toggle() }
    }

    @Test fun t12_limiteDErreursEtGrilleRatee() {
        // Facile : 5 erreurs tolérées, la sixième rate la grille. Depuis Scoring v4, une case ne compte qu'une erreur tant
        // qu'elle n'a pas reçu son chiffre juste : il faut donc des chiffres faux dans six cases différentes.
        launch(prefill = 14)
        rule.waitTag("level-F")
        tap("level-F")
        rule.waitTag("cell-0")
        fun failed() = rule.onAllNodesWithTag("failureTitle", useUnmergedTree = true).fetchSemanticsNodes().isNotEmpty()
        for (cell in emptyCells()) {
            if (failed()) break
            rule.onNodeWithTag(cell).performClick()
            for (d in 1..9) {
                if (failed()) break
                val key = rule.onNodeWithTag("key-$d")
                if (key.fetchSemanticsNode().config.contains(SemanticsProperties.Disabled)) continue
                val before = description("mistakes")
                key.performClick()
                rule.waitForIdle()
                // Une erreur de plus, ou le bon chiffre posé : on passe à la case suivante.
                if (failed() || description("mistakes") != before || !description(cell).contains("vide")) break
            }
        }
        rule.waitTag("failureTitle", 5_000)
        rule.waitText("maximum de 5")
        snap("99e-grille-ratee")
        // On peut regarder ses erreurs, puis rouvrir l'écran ; la grille ne se joue plus.
        tap("failureShow")
        rule.waitTag("failureReopen")
        assertTrue(description("mistakes").contains("6"))
        rule.onNodeWithTag("failureReopen").performClick()
        rule.waitTag("failureHome")
        tap("failureHome")
        rule.waitTag("level-F")
        // Pas de victoire comptée ; l'historique la montre comme ratée.
        tap("shortcut-Statistiques")
        rule.waitText("Objectif · 0/5 victoires en Facile")
        rule.onNodeWithTag("back").performClick()
        rule.waitTag("level-F")
        tap("shortcut-Historique")
        rule.waitText("Ratée")
    }

    @Test fun t13_modeDifficileValidationEtScore() {
        // Mode difficile : une grille pleine mais fausse ne dit rien tant qu'on ne la valide pas.
        launch { putExtra("debugHardMode", true); putExtra("debugFillWithError", true) }
        rule.waitTag("level-F")
        tap("level-F")
        rule.waitTag("validateButton", 30_000)
        rule.onNodeWithTag("strictMode", useUnmergedTree = true).assertExists()
        assert(rule.onAllNodesWithTag("mistakes", useUnmergedTree = true).fetchSemanticsNodes().isEmpty()) { "aucun compteur d'erreurs en mode validation" }
        assert(rule.onAllNodesWithTag("failureTitle", useUnmergedTree = true).fetchSemanticsNodes().isEmpty())
        rule.onNodeWithTag("validateButton").performClick()
        rule.waitTag("failureTitle", 5_000)
        // Singulier (traductions régénérées par tools/translations.py).
        rule.waitText("contenait 1 chiffre faux")
        snap("99f-validation-ratee")
        tap("failureHome")
        scenario?.close()

        // Même mode, grille juste : la validation gagne la partie, et le score s'affiche.
        launch(prefill = 1) { putExtra("debugHardMode", true) }
        rule.waitTag("level-F")
        tap("level-F")
        rule.waitTag("cell-0")
        useHint()
        rule.waitTag("validateButton", 10_000)
        rule.onNodeWithTag("validateButton").performClick()
        rule.waitTag("completionTitle", 10_000)
        rule.waitTag("completionScore", 30_000)
        snap("99g-score")
        tap("completionHome")
        scenario?.close()

        // Grand écran : la partie s'affiche et reste jouable.
        launch(prefill = 2) { putExtra("debugBigScreen", true) }
        rule.waitTag("level-F")
        tap("level-F")
        rule.waitTag("cell-0")
        rule.onNodeWithTag("key-1").assertExists()
        rule.onNodeWithTag("eraseButton").assertExists()
        snap("99h-grand-ecran")
    }

    @Test fun t14_bacASableImportEtHistorique() {
        // Importer une grille copiée (81 caractères) dans le bac à sable : elle est analysée aussitôt.
        val grid = ".1.9..5..6.3.58...89.41..36.59.214..1..3.58...82.497..56..8...4...56...1.37..2.5."
        InstrumentationRegistry.getInstrumentation().runOnMainSync {
            val cm = ctx.getSystemService(android.content.Context.CLIPBOARD_SERVICE) as android.content.ClipboardManager
            cm.setPrimaryClip(android.content.ClipData.newPlainText("sudoku", grid))
        }
        launch()
        rule.waitTag("level-F")
        tap("shortcut-Bac à sable")
        rule.waitTag("sandboxImport")
        rule.onNodeWithTag("sandboxImport").performClick()
        rule.waitTag("validPuzzle", 10_000)
        rule.waitText("38 chiffres")
        snap("99i-bac-a-sable-import")
    }

    private fun setClipboard(text: String) = InstrumentationRegistry.getInstrumentation().runOnMainSync {
        val cm = ctx.getSystemService(android.content.Context.CLIPBOARD_SERVICE) as android.content.ClipboardManager
        cm.setPrimaryClip(android.content.ClipData.newPlainText("sudoku", text))
    }

    private val tomorrow get() = com.alexafer.sudokuno.kit.PuzzleCode.Daily(DayStamp.today().adding(1)).string

    /** Lien coupé, grille du jour à venir : un message traduit, jamais le silence. */
    @Test fun t15_lienInvalide() {
        launch { putExtra("debugOpenURL", "sudokuno://p/SKN1-D-0000-0003-NQK8-?t=402&h=1") }
        rule.waitTag("linkProblem", 30_000)
        rule.waitText("Il a peut-être été coupé")
        snap("99j-lien-coupe")
        rule.onNodeWithTag("linkProblemOk").performClick()
        rule.waitTag("level-F")
        scenario?.close()

        launch { putExtra("debugOpenURL", "sudokuno://p/$tomorrow") }
        rule.waitTag("linkProblem", 30_000)
        rule.waitText("pas encore disponible")
        snap("99k-lien-jour-a-venir")
    }

    /** Lien https du site avec défi (ordre h puis t) ; lien du jour avec défi : le défi est affiché. */
    @Test fun t16_lienHttpsEtDefiDuJour() {
        launch { putExtra("debugOpenURL", "https://sudokuno.app/p/?h=1&c=SKN1-M-0000-0003-NQK8-NE&t=300") }
        rule.waitTag("challengeLabel", 30_000)
        rule.waitText("Battre 5:00")

        // Lien reçu pendant une partie (vrai intent VIEW, livré à l'activité ouverte par onNewIntent).
        val today = com.alexafer.sudokuno.kit.PuzzleCode.Daily(DayStamp.today()).string
        ctx.startActivity(Intent(Intent.ACTION_VIEW, android.net.Uri.parse("sudokuno://p/$today?t=402&h=1"))
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        rule.waitText("Du jour", 30_000)
        rule.waitTag("challengeLabel", 30_000)
        rule.waitText("Battre 6:42")
        snap("99l-defi-du-jour")
    }

    /** Lien vers une grille en cours avec un autre défi : la partie est reprise telle quelle, le défi remplacé. */
    @Test fun t17_lienRepriseSansRemiseAZero() {
        val url = "sudokuno://p/SKN1-M-0000-0003-NQK8-NE"
        launch(prefill = 20) { putExtra("debugOpenURL", "$url?t=300&h=0") }
        rule.waitTag("challengeLabel", 30_000)
        rule.onNodeWithTag(emptyCells().first()).performClick()
        rule.onNodeWithTag("key-1").performClick()
        rule.waitForIdle()
        val before = (0 until 81).map { description("cell-$it") }
        val mistakes = description("mistakes")
        rule.onNodeWithTag("closeGame").performClick()
        scenario?.close()

        launch(reset = false) { putExtra("debugOpenURL", "$url?t=999&h=3") }
        rule.waitText("Battre 16:39", 30_000)
        assertEquals("cases et erreurs gardées", before, (0 until 81).map { description("cell-$it") })
        assertEquals(mistakes, description("mistakes"))
        snap("99m-lien-reprise")
    }

    /** Grille partagée : après Coller, le clavier se ferme et le bouton reste touchable ; Entrée valide. */
    @Test fun t18_grillePartageeCollerEtEntree() {
        setClipboard("À toi de battre mon temps ! Code : SKN1-D-0000-0003-NQK8-NN\nhttps://sudokuno.app/p/?c=SKN1-D-0000-0003-NQK8-NN&t=402&h=1")
        launch()
        rule.waitTag("level-F")
        tap("shortcut-Entrer un code")
        rule.waitTag("codeField")
        rule.onNodeWithTag("codeField").performClick()
        rule.onNodeWithTag("pasteCode").performClick()
        rule.waitText("Relever le défi")
        rule.waitForIdle()
        assertTrue("le champ n'a plus le focus (clavier fermé)",
            rule.onNodeWithTag("codeField").fetchSemanticsNode().config.getOrNull(SemanticsProperties.Focused) != true)
        snap("99n-grille-partagee-collee")
        rule.onNodeWithTag("playCode").performClick()
        rule.waitText("Battre 6:42", 30_000)
        rule.onNodeWithTag("closeGame").performClick()
        scenario?.close()

        launch()
        rule.waitTag("level-F")
        tap("shortcut-Entrer un code")
        rule.waitTag("codeField")
        rule.onNodeWithTag("codeField").performTextInput("SKN1-D-0000-0003-NQK8-NN")
        rule.onNodeWithTag("codeField").performImeAction()
        rule.waitTag("cell-0", 30_000)
    }

    /** Légende : les Réglages et la liste des Légendes disent qu'il n'y a pas d'indice. */
    @Test fun t19_legendeSansIndiceDansLesTextes() {
        launch()
        rule.waitTag("level-L")
        rule.onNodeWithTag("settingsButton").performClick()
        rule.onNode(hasText("Les indices ne sont pas proposés au niveau Légende.", substring = true)).performScrollTo().assertExists()
        rule.onNodeWithTag("back").performClick()
        rule.waitTag("level-L")
        tap("level-L")
        rule.waitTag("legendsIntro")
        rule.waitText("Les indices ne sont pas proposés au niveau Légende.")
    }

    /** Indice « note fausse » : trois étapes, puis le bon chiffre rejoint les notes de la case. */
    @Test fun t20_indiceNoteFausse() {
        launch { putExtra("debugOpenURL", "sudokuno://p/SKN1-M-0000-0000-00C1-SS") }
        rule.waitTag("cell-15", 30_000)
        rule.onNodeWithTag("notesButton").performClick()
        rule.onNodeWithTag("cell-15").performClick()
        for (d in listOf(1, 5, 7)) rule.onNodeWithTag("key-$d").performClick()
        rule.onNodeWithTag("notesButton").performClick()
        rule.onNodeWithTag("hintButton").performClick()
        rule.waitTag("hintTitle", 5_000)
        rule.waitText("Une de tes notes est fausse")
        snap("99o-indice-note-fausse")
        rule.onNodeWithTag("hintNext").performClick()
        rule.waitText("Corriger la note")
        rule.onNodeWithTag("hintNext").performClick()
        rule.waitUntil(5_000) { description("cell-15").contains("notes 1 2 5 7") }
    }

    /** Bac à sable : un code de grille du jour à venir est refusé. */
    @Test fun t21_bacASableRefuseLeJourAVenir() {
        setClipboard(tomorrow)
        launch()
        rule.waitTag("level-F")
        tap("shortcut-Bac à sable")
        rule.waitTag("sandboxImport")
        rule.onNodeWithTag("sandboxImport").performClick()
        rule.waitTag("importProblem", 5_000)
        rule.waitText("pas encore disponible")
    }

    /** Fichier d'état tronqué à 300 octets : gardé sous un autre nom, le joueur est prévenu. */
    @Test fun t22_sauvegardeIllisible() {
        val files = ctx.filesDir
        File(files, "sudokuno-state.backup.json").delete()
        File(files, "sudokuno-state.json").writeText("{\"streak\":{\"current\":12," + "x".repeat(275))
        launch(reset = false)
        rule.waitTag("storageNotice", 30_000)
        rule.waitText("sudokuno-state.damaged-")
        snap("99p-sauvegarde-illisible")
        rule.onNodeWithTag("storageNoticeOk").performClick()
        assertTrue(files.list()!!.any { it.startsWith("sudokuno-state.damaged-") })
    }

    // --- Relecture de la 1.1.0

    private val sharedUrl = "https://sudokuno.app/p/?c=SKN1-M-0000-0003-NQK8-NE"
    private fun shell(command: String) =
        androidx.test.uiautomator.UiDevice.getInstance(InstrumentationRegistry.getInstrumentation()).executeShellCommand(command)
    private fun gone(tag: String) = rule.onAllNodesWithTag(tag, useUnmergedTree = true).fetchSemanticsNodes().isEmpty()

    /** Activity recréée (rotation) : la partie et l'écran restent, et le lien déjà ouvert n'est pas rejoué. */
    @Test fun t23_rotation() {
        launch { putExtra("debugOpenURL", sharedUrl) }
        rule.waitTag("cell-0", 30_000)
        val cell = emptyCells().first()
        rule.onNodeWithTag(cell).performClick()
        rule.onNodeWithTag("notesButton").performClick()
        rule.onNodeWithTag("key-4").performClick()
        rule.waitForIdle()
        val noted = description(cell)
        scenario!!.recreate()
        rule.waitTag("cell-0", 10_000)
        assertEquals("partie gardée", noted, description(cell))

        rule.onNodeWithTag("closeGame").performClick()
        rule.waitTag("shortcut-Historique")
        tap("shortcut-Historique")
        rule.waitTag("historyRow")
        scenario!!.recreate()
        rule.waitTag("historyRow", 10_000)
        Thread.sleep(2_000)
        assertTrue("lien rejoué", gone("cell-0"))
    }

    /** Téléphone : l'écran reste en portrait même si l'appareil est couché. */
    @Test fun t27_telephoneEnPortrait() {
        val device = androidx.test.uiautomator.UiDevice.getInstance(InstrumentationRegistry.getInstrumentation())
        launch { putExtra("debugOpenURL", sharedUrl) }
        rule.waitTag("cell-0", 30_000)
        org.junit.Assume.assumeTrue(ctx.resources.configuration.smallestScreenWidthDp < 600)
        try {
            device.setOrientationLeft()
            Thread.sleep(2_000)
            rule.waitTag("cell-0", 10_000)
            scenario!!.onActivity {
                assertEquals(android.content.res.Configuration.ORIENTATION_PORTRAIT, it.resources.configuration.orientation)
            }
            snap("99z-telephone-couche")
        } finally {
            device.setOrientationNatural()
            device.unfreezeRotation()
        }
    }

    /** L'alerte « lien impossible » ne revient pas à la rotation. */
    @Test fun t24_alerteDeLienPasRejouee() {
        launch { putExtra("debugOpenURL", "https://sudokuno.app/p/?c=NIMPORTE") }
        rule.waitTag("linkProblemOk", 30_000)
        rule.onNodeWithTag("linkProblemOk").performClick()
        rule.waitUntil(5_000) { gone("linkProblem") }
        scenario!!.recreate()
        rule.waitTag("level-F", 10_000)
        Thread.sleep(2_000)
        assertTrue("alerte rejouée", gone("linkProblem"))
    }

    /** Reprendre une partie abandonnée alors que la même grille est en cours : le joueur choisit. */
    @Test fun t25_conflitDeReprise() {
        launch { putExtra("debugOpenURL", sharedUrl) }
        rule.waitTag("cell-0", 30_000)
        val cell = emptyCells().first()
        fun note(key: Int) {
            rule.onNodeWithTag(cell).performClick()
            rule.onNodeWithTag("notesButton").performClick()
            rule.onNodeWithTag("key-$key").performClick()
            rule.waitForIdle()
        }
        note(4)
        val abandoned = description(cell)
        rule.onNodeWithTag("gameMenu").performClick()
        rule.waitTag("abandonItem", 5_000)
        rule.onNodeWithTag("abandonItem").performClick()
        rule.waitTag("confirmAbandon", 5_000)
        rule.onNodeWithTag("confirmAbandon").performClick()
        rule.waitTag("level-F")

        scenario!!.onActivity { it.startActivity(Intent(it, MainActivity::class.java).setAction(Intent.ACTION_VIEW)
            .setData(android.net.Uri.parse(sharedUrl)).addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP)) }
        rule.waitTag("cell-0", 30_000)
        note(7)
        val current = description(cell)
        rule.onNodeWithTag("closeGame").performClick()
        rule.waitTag("shortcut-Historique")
        tap("shortcut-Historique")
        rule.waitText("Abandonnée")
        rule.waitText("maintenant") // date dans la langue de l'app, pas celle du téléphone
        rule.onAllNodesWithTag("historyRow")[1].performScrollTo().performClick()
        rule.waitTag("resumeConflict", 5_000)
        snap("99q-conflit-de-reprise")
        rule.onNodeWithTag("conflictOpen").performClick()
        rule.waitTag("cell-0", 10_000)
        assertEquals("partie en cours ouverte", current, description(cell))
        rule.onNodeWithTag("closeGame").performClick()
        rule.waitTag("historyRow")
        rule.onAllNodesWithTag("historyRow")[1].performScrollTo().performClick()
        rule.waitTag("conflictReplace", 5_000)
        rule.onNodeWithTag("conflictReplace").performClick()
        rule.waitTag("cell-0", 10_000)
        assertEquals("partie abandonnée reprise", abandoned, description(cell))
    }

    /** Petit écran : le bandeau d'indice ne recouvre pas la grille, dont les cases gardent au moins 22 dp. */
    @Test fun t26_bandeauSousLaGrilleSurPetitEcran() {
        try {
            shell("wm size 720x1280"); shell("wm density 320")
            launch { putExtra("debugOpenURL", sharedUrl) }
            rule.waitTag("cell-80", 30_000)
            rule.onNodeWithTag("hintButton").performClick()
            repeat(2) {
                rule.waitTag("hintTitle", 5_000)
                rule.waitForIdle()
                val first = rule.onNodeWithTag("cell-0").fetchSemanticsNode().boundsInRoot
                val last = rule.onNodeWithTag("cell-80").fetchSemanticsNode().boundsInRoot
                val title = rule.onNodeWithTag("hintTitle", useUnmergedTree = true).fetchSemanticsNode().boundsInRoot
                assertTrue("bandeau à ${title.top}, grille jusqu'à ${last.bottom}", title.top >= last.bottom)
                assertTrue("case de ${first.width} px", first.width >= 21.5f * 2)
                assertEquals("cases carrées", first.width, first.height, 1.5f)
                if (it == 0) rule.onNodeWithTag("hintNext").performClick()
            }
        } finally {
            shell("wm size reset"); shell("wm density reset")
        }
    }
}
