package com.alexafer.sudokuno

import com.alexafer.sudokuno.i18n.AppLanguage
import com.alexafer.sudokuno.i18n.L
import com.alexafer.sudokuno.i18n.L10n
import com.alexafer.sudokuno.kit.Level
import com.alexafer.sudokuno.kit.PuzzleCode
import com.alexafer.sudokuno.model.Challenge
import com.alexafer.sudokuno.model.CompletionSummary
import com.alexafer.sudokuno.model.GameMode
import com.alexafer.sudokuno.ui.ShareContent
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Assume.assumeTrue
import org.junit.Test

/** Liens de partage : forme https du site, ancienne forme `sudokuno://`, message collé (ShareContentTests.swift). */
class ShareContentTest {
    private val d = "SKN1-D-0000-0003-NQK8-NN"
    private val code = PuzzleCode.parse(d)!!
    private val web = "https://sudokuno.app/p/"

    @Test fun urlIsTheWebPage() {
        assertEquals("$web?c=$d&t=402&h=1", ShareContent.url(code, Challenge(402, 1)))
        assertEquals("$web?c=$d", ShareContent.url(code, null))
    }

    @Test fun parseOldAppLinks() {
        // Messages déjà envoyés par la 1.0.16 : ils doivent continuer de marcher.
        assertEquals(ShareContent.Link(code, Challenge(402, 1)), ShareContent.parseUrl("sudokuno://p/$d?t=402&h=1"))
        assertEquals(Challenge(402, 1), ShareContent.parseUrl("sudokuno://p/$d?h=1&t=402")?.challenge)
        assertEquals(ShareContent.Link(code, null), ShareContent.parseUrl("sudokuno://p/$d"))
        assertEquals(Challenge(402, 0), ShareContent.parseUrl("sudokuno://p/$d?t=402")?.challenge)
        assertEquals(code, ShareContent.parseUrl("SUDOKUNO://P/$d?t=402&h=1")?.code)
        assertEquals(code, ShareContent.parseUrl("sudokuno://p/${d.lowercase()}")?.code)
        // Lien entièrement encodé : relu comme un texte.
        assertEquals(Challenge(402, 1), ShareContent.parseUrl("sudokuno://p/$d%3Ft%3D402%26h%3D1")?.challenge)
        // Code tronqué ou somme de contrôle fausse : rien.
        assertNull(ShareContent.parseUrl("sudokuno://p/SKN1-D-0000-0003-NQK8-?t=402&h=1"))
        assertNull(ShareContent.parseUrl("sudokuno://p/SKN1-D-0000-0003-NQK8-NP"))
    }

    @Test fun urlConstants() {
        assertEquals("sudokuno.app", ShareContent.WEB_HOST)
        assertEquals("/p/", ShareContent.WEB_PATH)
        assertEquals("https://sudokuno.app/p/?c=$d&t=402&h=1", ShareContent.url(code, Challenge(402, 1)))
        assertEquals("https://sudokuno.app/p/?c=$d", ShareContent.url(code, null))
        assertEquals("https://sudokuno.app/p/?c=$d&t=59&h=0", ShareContent.url(code, Challenge(59, 0)))
    }

    @Test fun parseWebLinks() {
        val expected = ShareContent.Link(code, Challenge(402, 1))
        for (s in listOf("$web?c=$d&t=402&h=1", "https://sudokuno.app/p?c=$d&t=402&h=1",
            "$web?h=1&c=$d&t=402", "https://SUDOKUNO.APP/p/?c=${d.lowercase()}&t=402&h=1",
            "https://Sudokuno.App/p?c=$d&t=402&h=1",
            "https://www.sudokuno.app/p/?c=$d&t=402&h=1", "https://www.sudokuno.app/p?c=$d&t=402&h=1",
            "https://WWW.SudokunO.app/p/?c=$d&t=402&h=1")) {
            assertEquals(s, expected, ShareContent.parseUrl(s))
        }
        assertNull(ShareContent.parseUrl("$web?c=$d")!!.challenge)
        assertEquals(ShareContent.Link(code, null), ShareContent.parseUrl("https://www.sudokuno.app/p/?c=$d"))
        assertNull(ShareContent.parseUrl("$web?t=402"))
        assertNull(ShareContent.parseUrl("https://example.com/sudokuno/p/?c=$d"))
        assertNull(ShareContent.parseUrl("https://example.com/p/?c=$d"))
        assertNull(ShareContent.parseUrl("https://sudokuno.app.example.com/p/?c=$d"))
        assertNull(ShareContent.parseUrl("https://evilsudokuno.app/p/?c=$d"))
        assertNull(ShareContent.parseUrl("https://zerrino.github.io/autre/p/?c=$d"))
        assertNull(ShareContent.parseUrl("http://zerrino.github.io/sudokuno/p/?c=$d"))
        // Adresse tapée ou recopiée sans le « s » : lue pour sudokuno.app seulement.
        assertEquals(ShareContent.Link(code, null), ShareContent.parseUrl("http://sudokuno.app/p/?c=$d"))
        // Chemins inconnus sur le nouveau domaine (dont l'ancien chemin github.io).
        for (path in listOf("/", "/x/", "/p/x/", "/pp/", "/sudokuno/p/", "/privacy.html")) {
            assertNull(path, ShareContent.parseUrl("https://sudokuno.app$path?c=$d"))
        }
        assertNull(ShareContent.parseUrl("https://sudokuno.app?c=$d"))
        // L'ancien hôte n'accepte que l'ancien chemin.
        assertNull(ShareContent.parseUrl("https://zerrino.github.io/p/?c=$d"))
    }

    /** Liens envoyés par la 1.0.16 (page github.io) : toujours lus. */
    @Test fun parseLegacyGithubLinks() {
        val expected = ShareContent.Link(code, Challenge(402, 1))
        for (s in listOf("https://zerrino.github.io/sudokuno/p/?c=$d&t=402&h=1",
            "https://zerrino.github.io/sudokuno/p?c=$d&t=402&h=1",
            "https://zerrino.github.io/sudokuno/p/?h=1&c=$d&t=402",
            "https://ZERRINO.github.io/sudokuno/p/?c=${d.lowercase()}&t=402&h=1")) {
            assertEquals(s, expected, ShareContent.parseUrl(s))
        }
        assertEquals(ShareContent.Link(code, null), ShareContent.parseUrl("https://zerrino.github.io/sudokuno/p/?c=$d"))
        // Message collé contenant l'ancien lien.
        assertEquals(expected, ShareContent.parse("Code : $d\nhttps://zerrino.github.io/sudokuno/p/?c=$d&t=402&h=1"))
    }

    @Test fun challengeBounds() {
        assertNull(ShareContent.challenge("-5", "1"))
        assertNull(ShareContent.challenge("abc", "1"))
        assertNull(ShareContent.challenge(null, "1"))
        assertNull(ShareContent.challenge("0", "1"))
        assertNull(ShareContent.challenge("360000", "1"))
        assertEquals(Challenge(1, 3), ShareContent.challenge("1", "3"))
        assertEquals(Challenge(359_999, 0), ShareContent.challenge("359999", null))
        assertEquals(Challenge(402, 0), ShareContent.challenge("402", "99"))
        assertEquals(Challenge(402, 0), ShareContent.challenge("402", "4"))
        // Hors bornes dans un lien : défi ignoré, grille ouverte quand même.
        assertEquals(ShareContent.Link(code, null), ShareContent.parseUrl("sudokuno://p/$d?t=999999&h=1"))
    }

    /** Le défi se lit quel que soit l'ordre de `t` et `h`, et avec `&amp;`, pour les deux formes de lien. */
    @Test fun parseTextAnyOrderAndAmp() {
        val expected = Challenge(402, 1)
        for (link in listOf("sudokuno://p/$d?h=1&t=402", "sudokuno://p/$d?t=402&amp;h=1", "sudokuno://p/$d?h=1&amp;t=402",
            "$web?c=$d&h=1&t=402", "$web?c=$d&amp;t=402&amp;h=1")) {
            val l = ShareContent.parse("Code : $d\n$link")
            assertEquals(link, code, l?.code)
            assertEquals(link, expected, l?.challenge)
        }
        // Invitation (sans défi) : le lien https ne contient que `c`.
        assertNull(ShareContent.parse("Code : $d\n$web?c=$d")!!.challenge)
    }

    /** Les deux messages gardent la ligne « Code : … » et portent le lien https, dans les 5 langues. */
    @Test fun messagesInFiveLanguages() {
        TestSupport.loadTranslations()
        val codeLine = mapOf(AppLanguage.FR to "Code : $d", AppLanguage.EN to "Code: $d", AppLanguage.NL to "Code: $d",
            AppLanguage.PT to "Código: $d", AppLanguage.ZH to "代码：$d")
        val summary = CompletionSummary(402, 0, 1, true, Level.DIFFICILE, code, GameMode.LevelGame)
        for ((lang, line) in codeLine) {
            L10n.apply(lang)
            val result = ShareContent.resultMessage(summary, 0)
            val invite = ShareContent.inviteMessage(code, "Difficile")
            for (message in listOf(result, invite)) {
                assertTrue("$lang: $message", message.contains(line))
                assertFalse("$lang: $message", message.contains("sudokuno://"))
            }
            assertTrue(result, result.endsWith("\n$web?c=$d&t=402&h=1"))
            assertTrue(invite, invite.endsWith("\n$web?c=$d"))
            // Collé dans « Grille partagée », le message redonne la grille et le défi.
            assertEquals(ShareContent.Link(code, Challenge(402, 1)), ShareContent.parse(result))
        }
        L10n.apply(AppLanguage.FR)
    }

    /** « 1 chiffre faux » au singulier, pluriel juste dans les 5 langues (traductions régénérées nécessaires). */
    @Test fun wrongDigitsPlural() {
        val key = "Ta grille contenait %lld chiffres faux au moment de la validation."
        TestSupport.loadTranslations(AppLanguage.EN)
        assumeTrue("i18n.json pas encore régénéré avec cette clé (python3 tools/translations.py)", L(key, 1) != L10n.toJava(key).format(1))
        val expected = mapOf(
            AppLanguage.FR to ("Ta grille contenait 1 chiffre faux au moment de la validation." to "Ta grille contenait 2 chiffres faux au moment de la validation."),
            AppLanguage.EN to ("Your grid had 1 wrong number when you checked it." to "Your grid had 2 wrong numbers when you checked it."),
            AppLanguage.NL to ("Je rooster bevatte 1 fout cijfer toen je het controleerde." to "Je rooster bevatte 2 foute cijfers toen je het controleerde."),
            AppLanguage.PT to ("A tua grelha tinha 1 número errado no momento da validação." to "A tua grelha tinha 2 números errados no momento da validação."),
            AppLanguage.ZH to ("提交检查时，你的盘面有 1 个错误数字。" to "提交检查时，你的盘面有 2 个错误数字。"),
        )
        for ((lang, forms) in expected) {
            L10n.apply(lang)
            assertEquals(forms.first, L(key, 1))
            assertEquals(forms.second, L(key, 2))
        }
        L10n.apply(AppLanguage.FR)
    }
}
