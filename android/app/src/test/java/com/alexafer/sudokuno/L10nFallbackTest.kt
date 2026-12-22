package com.alexafer.sudokuno

import com.alexafer.sudokuno.i18n.AppLanguage
import com.alexafer.sudokuno.i18n.L
import com.alexafer.sudokuno.i18n.L10n
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Test
import java.net.URLClassLoader
import java.util.Locale

/** L'anglais est la langue par défaut : valeurs initiales et repli d'un texte absent de la langue choisie. */
class L10nFallbackTest {
    /** Tables factices : « Seulement en anglais » n'existe qu'en anglais, « Nulle part » dans aucune table. */
    private val fakeTables = """
        {
          "en": {
            "Bonjour": "Hello",
            "Seulement en anglais": "English only",
            "%d grille(s)": {"one": "%d grid", "other": "%d grids"}
          },
          "fr": {
            "%d grille(s)": {"one": "%d grille", "other": "%d grilles"}
          },
          "nl": {
            "Bonjour": "Hallo"
          }
        }
    """.trimIndent()

    @After
    fun restore() = TestSupport.loadTranslations()

    @Test
    fun initialValuesAreEnglish() {
        assertEquals("en", L10n.DEFAULT_CODE)
        // L10n est un objet global déjà modifié par d'autres tests : on lit ses valeurs initiales dans un chargeur neuf.
        val urls = listOf(L10n::class.java, Unit::class.java, android.content.Context::class.java)
            .map { it.protectionDomain!!.codeSource.location }.toTypedArray()
        URLClassLoader(urls, null).use { loader ->
            val cls = loader.loadClass(L10n::class.java.name)
            val fresh = cls.getField("INSTANCE").get(null)
            assertEquals("en", cls.getMethod("getCode").invoke(fresh))
            assertEquals(Locale.forLanguageTag("en"), cls.getMethod("getLocale").invoke(fresh))
        }
    }

    @Test
    fun missingTextFallsBackToEnglishThenFrenchKey() {
        L10n.loadJson(fakeTables)
        L10n.apply(AppLanguage.NL)
        assertEquals("Hallo", L("Bonjour"))
        assertEquals("English only", L("Seulement en anglais"))
        assertEquals("Nulle part", L("Nulle part"))
    }

    @Test
    fun englishFallbackUsesEnglishPluralRule() {
        L10n.loadJson(fakeTables)
        L10n.apply(AppLanguage.NL)
        // Règle anglaise : 0 → « other » (la règle française donnerait « one »).
        assertEquals("0 grids", L("%d grille(s)", 0))
        assertEquals("1 grid", L("%d grille(s)", 1))
        assertEquals("2 grids", L("%d grille(s)", 2))
    }

    @Test
    fun frenchNeverFallsBackToEnglish() {
        L10n.loadJson(fakeTables)
        L10n.apply(AppLanguage.FR)
        assertEquals("Seulement en anglais", L("Seulement en anglais"))
        assertEquals("Bonjour", L("Bonjour"))
        assertEquals("0 grille", L("%d grille(s)", 0))
    }

    @Test
    fun realTranslationsFallBackToEnglish() {
        TestSupport.loadTranslations(AppLanguage.NL)
        val key = "Langue de l'appareil"
        val nl = L(key)
        // Même clé, table néerlandaise retirée : le texte anglais doit sortir, pas le français.
        val en = run { TestSupport.loadTranslations(AppLanguage.EN); L(key) }
        val json = java.io.File(System.getProperty("i18nJson") ?: "src/main/assets/i18n.json").readText()
        val withoutNl = kotlinx.serialization.json.Json.parseToJsonElement(json).let { root ->
            kotlinx.serialization.json.JsonObject((root as kotlinx.serialization.json.JsonObject) - "nl")
        }.toString()
        L10n.loadJson(withoutNl)
        L10n.apply(AppLanguage.NL)
        assertEquals(en, L(key))
        assertNotEquals(key, en)
        assertNotEquals(en, nl)
    }

    @Test
    fun systemResolutionUnchanged() {
        assertEquals("fr", L10n.resolveSystem(listOf("fr")))
        assertEquals("en", L10n.resolveSystem(listOf("de")))
        assertEquals("en", L10n.resolveSystem(emptyList()))
        assertEquals("nl", L10n.resolveSystem(listOf("de", "nl", "fr")))
        assertEquals("pt-PT", L10n.resolveSystem(listOf("pt")))
        assertEquals("zh-Hans", L10n.resolveSystem(listOf("zh")))
    }
}
